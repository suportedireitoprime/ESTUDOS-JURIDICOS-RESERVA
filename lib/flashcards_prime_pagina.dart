// Pagina Flashcards APP.PRIME: Historico, Decks, Revisao e Progresso,
// filtro por disciplina, assuntos, tipo, status e quantidade, ligado
// ao Supabase Estudos. Trilhas ja montadas ficam internas em Decks,
// sem atalho proprio. Sem chave ou sem tabela, vazio honesto.
import 'registro_erros.dart';
import 'motion_estudo_estudos.dart';
import 'dart:async' show Timer, unawaited;
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_config.dart';
import 'contagem_inicio_praticar.dart';
import 'folha_atalho_estudos.dart';
import 'fase2_conta_local.dart';
import 'main.dart';
import 'paginacao_postgrest.dart';
import 'praticar_padrao_estudos.dart';
import 'questoes_flashcards_prime.dart';
import 'rolagem_fluida.dart';
import 'trilha_praticar.dart';

const _azul = Color(0xFF0EA5E9);
const _azulClaro = Color(0xFF38BDF8);
const _azulEscuro = Color(0xFF0369A1);
const _fundo = Color(0xFF181819);

String _s(Object? v) => v?.toString().trim() ?? '';
int _i(Object? v) => v is num ? v.toInt() : int.tryParse(_s(v)) ?? 0;
List<Map<String, dynamic>> _linhas(Object? v) => v is List
    ? v.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
    : const [];
String _fmt(int n) => n.toString().replaceAllMapped(
    RegExp(r'(\d)(?=(\d{3})+$)'), (m) => '${m[1]}.');
String _nomeArea(String nome) {
  final limpo = nome.replaceFirst(
      RegExp(r'^Direito\s+(do\s+|da\s+|de\s+)?', caseSensitive: false), '');
  return limpo.isEmpty ? nome : '${limpo[0].toUpperCase()}${limpo.substring(1)}';
}

String _normalizarBusca(String texto) {
  var t = texto.toLowerCase().trim();
  const acentos = {
    'á': 'a', 'à': 'a', 'â': 'a', 'ã': 'a', 'é': 'e', 'ê': 'e',
    'í': 'i', 'ó': 'o', 'ô': 'o', 'õ': 'o', 'ú': 'u', 'ç': 'c',
  };
  acentos.forEach((k, v) => t = t.replaceAll(k, v));
  return t;
}

IconData _iconeArea(String area) {
  final a = area.toLowerCase();
  if (a.contains('penal') && !a.contains('processual')) return Icons.gavel;
  if (a.contains('constitucional')) return Icons.account_balance;
  if (a.contains('civil') && !a.contains('processual')) return Icons.home_work_outlined;
  if (a.contains('processual')) return Icons.description_outlined;
  if (a.contains('trabalho')) return Icons.work_outline;
  if (a.contains('tribut') || a.contains('financeiro')) return Icons.payments_outlined;
  if (a.contains('administrativo')) return Icons.apartment_outlined;
  if (a.contains('empresarial') || a.contains('concorrencial')) return Icons.business_center_outlined;
  if (a.contains('previdenci')) return Icons.umbrella_outlined;
  if (a.contains('eleitoral')) return Icons.how_to_vote_outlined;
  if (a.contains('ambiental')) return Icons.eco_outlined;
  if (a.contains('humanos')) return Icons.favorite_outline;
  if (a.contains('internacional')) return Icons.public;
  if (a.contains('portugu')) return Icons.menu_book_outlined;
  if (a.contains('filosofia') || a.contains('teoria')) return Icons.psychology_outlined;
  if (a.contains('urban')) return Icons.location_city_outlined;
  if (a.contains('desportivo')) return Icons.sports_soccer_outlined;
  if (a.contains('oab') || a.contains('prática') || a.contains('pratica')) return Icons.school_outlined;
  return Icons.account_balance_outlined;
}

String _chaveArea(String nome) {
  var s = nome.toLowerCase().trim();
  const acentos = {
    'á': 'a', 'à': 'a', 'â': 'a', 'ã': 'a', 'é': 'e', 'ê': 'e',
    'í': 'i', 'ó': 'o', 'ô': 'o', 'õ': 'o', 'ú': 'u', 'ç': 'c',
  };
  acentos.forEach((k, v) => s = s.replaceAll(k, v));
  s = s.replaceFirst(RegExp(r'^direitos?\s+(do\s+|da\s+|de\s+)?'), '');
  return s.replaceAll(RegExp(r'[^a-z0-9]+'), ' ').trim();
}

class _Area {
  const _Area(this.nome, this.total, this.compreendidos, this.revisar,
      [this.revisados = 0]);
  final String nome;
  final int total;
  final int compreendidos;
  final int revisar;
  final int revisados;
  int get revisadosEfetivos {
    final minimo = compreendidos + revisar;
    return revisados > minimo ? revisados : minimo;
  }

  double get pct =>
      total == 0 ? 0 : (revisadosEfetivos / total).clamp(0.0, 1.0).toDouble();
}

// Reserva embutida conferida no Supabase Estudos em 2026-12-29,
// regra 663: flashcards_cards 411.079 cards em 72 areas reais.
// As materias principais somam 303.578 e Outras areas fecha a
// conta com os 107.501 restantes das demais areas, para a soma
// da reserva bater com o total, sem area zerada fingindo fato.
// A leitura do banco pela RPC flashcards_resumo_areas substitui
// a reserva inteira e fica salva em cache local.
const _areasReserva = <_Area>[
  _Area('Direito Administrativo', 31144, 0, 0),
  _Area('Direito Ambiental', 10382, 0, 0),
  _Area('Direito Civil', 41207, 0, 0),
  _Area('Direito Constitucional', 24858, 0, 0),
  _Area('Direito do Consumidor', 2299, 0, 0),
  _Area('Direito do Trabalho', 26019, 0, 0),
  _Area('Direito Eleitoral', 12287, 0, 0),
  _Area('Direito Empresarial', 16285, 0, 0),
  _Area('Direito Financeiro', 3362, 0, 0),
  _Area('Direito Internacional', 13300, 0, 0),
  _Area('Direito Militar', 188, 0, 0),
  _Area('Direito Penal', 19304, 0, 0),
  _Area('Direito Previdenciário', 17768, 0, 0),
  _Area('Direito Processual Civil', 27604, 0, 0),
  _Area('Direito Processual Penal', 17526, 0, 0),
  _Area('Direito Tributário', 24517, 0, 0),
  _Area('Direito Urbanístico', 3212, 0, 0),
  _Area('Direito Desportivo', 3165, 0, 0),
  _Area('Direitos Humanos', 7204, 0, 0),
  _Area('Lei Penal Especial', 1588, 0, 0),
  _Area('Português', 359, 0, 0),
  _Area('Outras áreas', 107501, 0, 0),
];
const _totalReserva = 411079;

// Slugs que a tela de Flashcards linka, regra 663. Todos conferidos
// no banco em 2026-12-29 com cards lei_seca ou sumula, adct 540
// incluido mesmo fora do catalogo vade_mecum_leis.
const _slugsLeisFlashcards = <String>[
  'cf', 'adct', 'cp', 'cc', 'cpc', 'cpp', 'clt', 'ctn', 'cdc', 'ctb',
  'ce', 'estatuto-oab', 'codigo-etica-oab-2015', 'regulamento-geral-oab',
  'estatuto-eca', 'estatuto-idoso', 'estatuto-pessoa-deficiencia',
  'estatuto-cidade', 'estatuto-igualdade-racial', 'estatuto-desporto',
  'lei-maria-penha', 'lei-drogas', 'lei-lep', 'lei-lgpd',
  'lei-meio-ambiente', 'cadh', 'sumula-vinculante', 'sumula-stf',
  'sumula-stj', 'sumula-tst', 'sumula-tse', 'sumula-stm',
];

String _percentualProgresso(double pct) {
  final valor = pct * 100;
  if (valor > 0 && valor < 1) {
    return '${valor.toStringAsFixed(1).replaceAll('.', ',')}%';
  }
  return '${valor.round()}%';
}

class _Dash {
  const _Dash({this.total = 0, this.estudados = 0, this.compreendidos = 0,
    this.revisar = 0, this.hoje = 0, this.streak = 0,
    this.atividade = const [], this.criticos = const []});
  final int total, estudados, compreendidos, revisar, hoje, streak;
  final List<int> atividade;
  final List<Map<String, dynamic>> criticos;
  int get retencao => estudados == 0 ? 0 : (compreendidos * 100 / estudados).round();
}


/// Icones Lucide desenhados em codigo, traco 2 em grade 24, mesmo
/// pacote visual do Vacatio e do APP.PRIME: History, Layers,
/// RefreshCw, TrendingUp, Filter, X, ChevronLeft, Check, Lock e
/// ChevronRight. Sem pacote novo para nao travar o preview.
class _IconeLucideFlashcards extends StatelessWidget {
  const _IconeLucideFlashcards(this.nome,
      {super.key, this.tamanho = 24, this.cor = Colors.white});
  final String nome;
  final double tamanho;
  final Color cor;
  @override
  Widget build(BuildContext context) => SizedBox(
        width: tamanho,
        height: tamanho,
        child: CustomPaint(painter: _PintorLucideFlashcards(nome, cor)),
      );
}

class _PintorLucideFlashcards extends CustomPainter {
  _PintorLucideFlashcards(this.nome, this.cor);
  final String nome;
  final Color cor;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24, size.height / 24);
    final tinta = Paint()
      ..color = cor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    void linha(List<Offset> pontos) {
      final caminho = Path()..moveTo(pontos.first.dx, pontos.first.dy);
      for (final p in pontos.skip(1)) {
        caminho.lineTo(p.dx, p.dy);
      }
      canvas.drawPath(caminho, tinta);
    }

    switch (nome) {
      case 'historico':
        canvas.drawArc(const Rect.fromLTWH(3, 3, 18, 18), -2.35, 5.5, false, tinta);
        linha(const [Offset(3, 3), Offset(3, 8), Offset(8, 8)]);
        linha(const [Offset(12, 7), Offset(12, 12), Offset(16, 14)]);
      case 'decks':
        linha(const [
          Offset(12, 2), Offset(22, 7), Offset(12, 12), Offset(2, 7), Offset(12, 2)
        ]);
        linha(const [Offset(2, 12), Offset(12, 17), Offset(22, 12)]);
        linha(const [Offset(2, 17), Offset(12, 22), Offset(22, 17)]);
      case 'revisao':
        canvas.drawArc(const Rect.fromLTWH(3, 3, 18, 18), -1.9, 2.5, false, tinta);
        linha(const [Offset(21, 3), Offset(21, 8), Offset(16, 8)]);
        canvas.drawArc(const Rect.fromLTWH(3, 3, 18, 18), 1.24, 2.5, false, tinta);
        linha(const [Offset(3, 21), Offset(3, 16), Offset(8, 16)]);
      case 'progresso':
        linha(const [
          Offset(2, 17), Offset(8, 11), Offset(13, 16), Offset(21.5, 7.5)
        ]);
        linha(const [Offset(16, 7), Offset(22, 7), Offset(22, 13)]);
      case 'favoritos':
        linha(const [
          Offset(12, 20), Offset(4, 12), Offset(6.5, 5.5), Offset(12, 8),
          Offset(17.5, 5.5), Offset(20, 12), Offset(12, 20)
        ]);
      case 'filtro':
        linha(const [
          Offset(22, 3), Offset(2, 3), Offset(10, 12.5), Offset(10, 19),
          Offset(14, 21), Offset(14, 12.5), Offset(22, 3)
        ]);
      case 'fechar':
        linha(const [Offset(18, 6), Offset(6, 18)]);
        linha(const [Offset(6, 6), Offset(18, 18)]);
      case 'voltar':
        linha(const [Offset(15, 18), Offset(9, 12), Offset(15, 6)]);
      case 'chevron':
        linha(const [Offset(9, 18), Offset(15, 12), Offset(9, 6)]);
      case 'check':
        linha(const [Offset(20, 6), Offset(9, 17), Offset(4, 12)]);
      case 'cadeado':
        canvas.drawRRect(
            RRect.fromRectAndRadius(
                const Rect.fromLTWH(4, 11, 16, 10), const Radius.circular(2)),
            tinta);
        canvas.drawArc(const Rect.fromLTWH(7, 3, 10, 14), 3.14, 3.14, false, tinta);
    }
  }

  @override
  bool shouldRepaint(_PintorLucideFlashcards old) =>
      old.nome != nome || old.cor != cor;
}

Route<T> _rotaFiltroDireita<T>(Widget pagina) => PageRouteBuilder<T>(
      opaque: false,
      barrierColor: Colors.black54,
      transitionDuration: const Duration(milliseconds: 320),
      reverseTransitionDuration: const Duration(milliseconds: 260),
      pageBuilder: (_, __, ___) => RolagemPaginaEstudos(child: pagina),
      transitionsBuilder: (_, animacao, __, filho) => SlideTransition(
        position: Tween<Offset>(begin: const Offset(1, 0), end: Offset.zero)
            .animate(CurvedAnimation(parent: animacao, curve: Curves.easeOutCubic)),
        child: filho,
      ),
    );

typedef _OpcaoFiltroFlashcards = ({
  String valor,
  String rotulo,
  String? descricao,
  String? selo
});

String _assuntoLimpo(String tema) =>
    tema.replaceFirst(RegExp(r'^\d+[\.\-\s]+'), '').trim();

class _SelecaoFiltroFlashcardsPagina extends StatefulWidget {
  const _SelecaoFiltroFlashcardsPagina({
    required this.titulo,
    required this.opcoes,
    required this.selecionados,
    this.unica = false,
    this.buscavel = false,
    this.carregando = false,
    this.vazio = 'Nada encontrado.',
  });
  final String titulo;
  final List<_OpcaoFiltroFlashcards> opcoes;
  final Set<String> selecionados;
  final bool unica;
  final bool buscavel;
  final bool carregando;
  final String vazio;
  @override
  State<_SelecaoFiltroFlashcardsPagina> createState() =>
      _SelecaoFiltroFlashcardsPaginaState();
}

class _SelecaoFiltroFlashcardsPaginaState
    extends State<_SelecaoFiltroFlashcardsPagina> {
  late Set<String> _local = {...widget.selecionados};
  String _busca = '';
  Timer? _timerBusca;
  // Regra 705: lista filtrada memoizada por opcoes e termo.
  // Antes o getter recalculava no itemCount e em cada item.
  List<_OpcaoFiltroFlashcards>? _listaCache;
  List<_OpcaoFiltroFlashcards>? _opcoesListaCache;
  String? _termoListaCache;

  List<_OpcaoFiltroFlashcards> get _lista {
    final termo = _busca.trim().toLowerCase();
    final cache = _listaCache;
    if (cache != null &&
        identical(_opcoesListaCache, widget.opcoes) &&
        _termoListaCache == termo) {
      return cache;
    }
    final lista = termo.isEmpty
        ? widget.opcoes
        : widget.opcoes
            .where((o) => o.rotulo.toLowerCase().contains(termo))
            .toList();
    _listaCache = lista;
    _opcoesListaCache = widget.opcoes;
    _termoListaCache = termo;
    return lista;
  }

  @override
  void dispose() {
    _timerBusca?.cancel();
    super.dispose();
  }

  void _aoBuscar(String valor) {
    _timerBusca?.cancel();
    if (valor.isEmpty) {
      setState(() => _busca = valor);
      return;
    }
    _timerBusca = Timer(const Duration(milliseconds: 180), () {
      if (mounted) setState(() => _busca = valor);
    });
  }

  void _alternar(String valor) {
    setState(() {
      if (widget.unica) {
        _local = _local.contains(valor) ? {} : {valor};
      } else if (!_local.remove(valor)) {
        _local.add(valor);
      }
    });
  }

  Widget _caixa(bool ativo) => Container(
        width: 26,
        height: 26,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: ativo ? _azul : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
              color: ativo ? _azul : const Color(0xFF3F3F46), width: 2),
        ),
        child: ativo
            ? const _IconeLucideFlashcards('check',
                tamanho: 16, cor: Colors.white)
            : null,
      );

  @override
  Widget build(BuildContext context) {
    final largura = MediaQuery.sizeOf(context).width;
    final lista = _lista;
    return Material(
      color: Colors.transparent,
      child: Align(
        alignment: Alignment.centerRight,
        child: Container(
          width: largura < 448 ? largura : 448,
          height: double.infinity,
          decoration: const BoxDecoration(
            color: Color(0xFF181819),
            border: Border(left: BorderSide(color: Color(0xFF27272A))),
          ),
          child: SafeArea(
            child: Column(children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
                child: Row(children: [
                  BotaoVoltarEstudos(key: const Key('flashcards-filtro-voltar'), onPressed: () => Navigator.of(context).pop()),
                  Expanded(
                    child: Text(widget.titulo,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            fontSize: 18, fontWeight: FontWeight.w700)),
                  ),
                  TextButton(
                    onPressed: () => setState(() => _local = {}),
                    child: const Text('Limpar',
                        style: TextStyle(
                            color: Color(0xFF60A5FA),
                            fontWeight: FontWeight.w700)),
                  ),
                ]),
              ),
              if (widget.buscavel)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                  child: TextField(
                    key: const Key('flashcards-filtro-busca'),
                    onChanged: _aoBuscar,
                    decoration: InputDecoration(
                      hintText: 'Buscar ${widget.titulo.toLowerCase()}',
                      prefixIcon: const Icon(Icons.search, size: 20),
                      filled: true,
                      fillColor: corFundoPraticar,
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(color: corBordaPraticar)),
                      enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(color: corBordaPraticar)),
                    ),
                  ),
                ),
              Expanded(
                child: widget.carregando
                    ? const Center(
                        child: CircularProgressIndicator(color: _azul))
                    : lista.isEmpty
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Text(widget.vazio,
                                  textAlign: TextAlign.center,
                                  style:
                                      const TextStyle(color: corMutedTexto)),
                            ),
                          )
                        : Material(
                            color: Colors.transparent,
                            // Builder: assunto pode passar de cem
                            // opcoes e a lista antiga montava todas
                            // de uma vez a cada tecla da busca.
                            child: ListView.builder(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            itemCount: lista.length,
                            itemBuilder: (context, indice) {
                              final opcao = lista[indice];
                              return ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  title: Text(opcao.rotulo,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w400)),
                                  subtitle: opcao.descricao == null &&
                                          opcao.selo == null
                                      ? null
                                      : Text(
                                          [opcao.descricao, opcao.selo]
                                              .whereType<String>()
                                              .join(' · '),
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                              color: corMutedTexto,
                                              fontSize: 12)),
                                  trailing: _caixa(_local.contains(opcao.valor)),
                                  onTap: () => _alternar(opcao.valor),
                                );
                            },
                            ),
                          ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                child: SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: FilledButton(
                    key: const Key('flashcards-filtro-confirmar'),
                    style: FilledButton.styleFrom(
                        backgroundColor: _azul,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16))),
                    onPressed: () => Navigator.of(context).pop(
                        widget.opcoes
                            .where((o) => _local.contains(o.valor))
                            .map((o) => o.valor)
                            .toSet()),
                    child: const Text('Confirmar seleção',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w400)),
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

class _FiltroRapidoFlashcardsPagina extends StatefulWidget {
  const _FiltroRapidoFlashcardsPagina({
    required this.areas,
    required this.areaInicial,
    required this.carregarContagens,
    required this.onAplicar,
  });
  final List<_Area> areas;
  final String? areaInicial;
  final Future<Map<String, dynamic>> Function({
    String? segmento,
    String? area,
    String? materia,
  }) carregarContagens;
  final ValueChanged<FiltroFlashcardsPrime> onAplicar;
  @override
  State<_FiltroRapidoFlashcardsPagina> createState() =>
      _FiltroRapidoFlashcardsPaginaState();
}

class _FiltroRapidoFlashcardsPaginaState
    extends State<_FiltroRapidoFlashcardsPagina> {
  String? _segmento;
  String? _disciplina;
  String? _materia;
  Set<String> _assuntos = {};
  String? _status;
  int _quantidade = 20;
  Map<String, dynamic> _counts = const {};
  bool _carregandoCounts = false;
  bool _countsErro = false;
  final Map<String, Map<String, dynamic>> _cacheCounts = {};

  static const _statusOpcoes = <_OpcaoFiltroFlashcards>[
    (valor: 'novos', rotulo: 'Novos (Não fiz)', descricao: null, selo: null),
    (valor: 'revisar', rotulo: 'Em revisão (Para revisar)', descricao: null, selo: null),
    (valor: 'compreendidos', rotulo: 'Compreendidos (Já fiz)', descricao: null, selo: null),
  ];

  @override
  void initState() {
    super.initState();
    _disciplina = widget.areaInicial;
    _carregarCounts();
  }

  Map<String, int> _mapaCounts(String chave) {
    final bruto = _counts[chave];
    if (bruto is! Map) return const {};
    return {
      for (final e in bruto.entries)
        e.key.toString(): e.value is num
            ? (e.value as num).toInt()
            : int.tryParse(e.value.toString()) ?? 0,
    };
  }

  int get _totalCounts => _counts['total'] is num
      ? (_counts['total'] as num).toInt()
      : int.tryParse('${_counts['total']}') ?? 0;

  bool get _completo =>
      _segmento != null &&
      _disciplina != null &&
      _materia != null &&
      _assuntos.isNotEmpty;

  int get _feitosObrigatorios =>
      (_segmento == null ? 0 : 1) +
      (_disciplina == null ? 0 : 1) +
      (_materia == null ? 0 : 1) +
      (_assuntos.isEmpty ? 0 : 1);

  Future<void> _carregarCounts() async {
    final chave = '$_segmento|$_disciplina|$_materia';
    final cache = _cacheCounts[chave];
    if (cache != null) {
      setState(() {
        _counts = cache;
        _carregandoCounts = false;
        _countsErro = false;
      });
      return;
    }
    setState(() {
      _carregandoCounts = true;
      _countsErro = false;
    });
    try {
      final counts = await widget
          .carregarContagens(
            segmento: _segmento,
            area: _disciplina,
            materia: _materia,
          )
          .timeout(const Duration(seconds: 10));
      if (!mounted || chave != '$_segmento|$_disciplina|$_materia') return;
      if (counts.isNotEmpty) _cacheCounts[chave] = counts;
      setState(() {
        _counts = counts;
        _carregandoCounts = false;
        _countsErro = counts.isEmpty;
      });
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'flashcards_filtro_counts');
      if (!mounted || chave != '$_segmento|$_disciplina|$_materia') return;
      setState(() {
        _carregandoCounts = false;
        _countsErro = true;
      });
    }
  }

  List<_OpcaoFiltroFlashcards> _opcoesCounts(String chave) {
    final counts = _mapaCounts(chave);
    final nomes = counts.keys.where((e) => e.isNotEmpty).toList()
      ..sort((a, b) {
        final porTotal = counts[b]!.compareTo(counts[a]!);
        return porTotal != 0 ? porTotal : a.compareTo(b);
      });
    return [
      for (final nome in nomes)
        (
          valor: nome,
          rotulo: _assuntoLimpo(nome),
          descricao: null,
          selo: '${_fmt(counts[nome] ?? 0)} cards',
        ),
    ];
  }

  Future<Set<String>?> _selecionar({
    required String titulo,
    required List<_OpcaoFiltroFlashcards> opcoes,
    required Set<String> selecionados,
    bool unica = false,
    bool buscavel = false,
    bool carregando = false,
    String vazio = 'Nada encontrado.',
  }) =>
      Navigator.of(context).push<Set<String>>(_rotaFiltroDireita(
        _SelecaoFiltroFlashcardsPagina(
          titulo: titulo,
          opcoes: opcoes,
          selecionados: selecionados,
          unica: unica,
          buscavel: buscavel,
          carregando: carregando,
          vazio: vazio,
        ),
      ));

  void _limparDependentes({bool area = false, bool materia = false}) {
    if (area) _disciplina = null;
    if (materia) _materia = null;
    _assuntos = {};
    _status = null;
    _quantidade = 20;
  }

  Future<void> _abrirSegmento() async {
    final counts = _mapaCounts('segmentos');
    final escolha = await _selecionar(
      titulo: 'Segmento',
      unica: true,
      selecionados: _segmento == null ? {} : {_segmento!},
      carregando: _carregandoCounts && counts.isEmpty,
      vazio: _countsErro
          ? 'Não consegui carregar os segmentos agora. Feche e tente de novo.'
          : 'Nenhum segmento encontrado.',
      opcoes: [
        (
          valor: 'materias',
          rotulo: 'Matérias',
          descricao: 'Cards por área, matéria e assunto',
          selo: counts['materias'] == null
              ? null
              : '${_fmt(counts['materias']!)} cards',
        ),
        (
          valor: 'lei_artigo',
          rotulo: 'Lei e artigo',
          descricao: 'Cards ligados a artigo de lei',
          selo: counts['lei_artigo'] == null
              ? null
              : '${_fmt(counts['lei_artigo']!)} cards',
        ),
      ],
    );
    if (escolha == null || escolha.isEmpty || !mounted) return;
    if (escolha.first == _segmento) return;
    setState(() {
      _segmento = escolha.first;
      _limparDependentes(
        area: widget.areaInicial == null,
        materia: true,
      );
      if (widget.areaInicial != null) _disciplina = widget.areaInicial;
    });
    _carregarCounts();
  }

  Future<void> _abrirDisciplina() async {
    if (_segmento == null) {
      await _abrirSegmento();
      return;
    }
    var opcoes = _opcoesCounts('areas');
    if (opcoes.isEmpty) {
      final areas = [...widget.areas]
        ..sort((a, b) => a.nome.toLowerCase().compareTo(b.nome.toLowerCase()));
      opcoes = [
        for (final area in areas)
          (
            valor: area.nome,
            rotulo: area.nome,
            descricao: null,
            selo: area.total > 0 ? '${_fmt(area.total)} cards' : null,
          ),
      ];
    }
    final escolha = await _selecionar(
      titulo: 'Área',
      buscavel: true,
      unica: true,
      selecionados: _disciplina == null ? {} : {_disciplina!},
      carregando: _carregandoCounts && _mapaCounts('areas').isEmpty,
      vazio: 'Nenhuma área com cards neste segmento.',
      opcoes: opcoes,
    );
    if (escolha == null || escolha.isEmpty || !mounted) return;
    if (escolha.first == _disciplina) return;
    setState(() {
      _disciplina = escolha.first;
      _limparDependentes(materia: true);
    });
    _carregarCounts();
  }

  Future<void> _abrirMateria() async {
    if (_segmento == null) {
      await _abrirSegmento();
      return;
    }
    if (_disciplina == null) {
      await _abrirDisciplina();
      return;
    }
    final escolha = await _selecionar(
      titulo: 'Matéria',
      buscavel: true,
      unica: true,
      selecionados: _materia == null ? {} : {_materia!},
      carregando: _carregandoCounts,
      vazio: _countsErro
          ? 'Não consegui carregar as matérias agora. Feche e tente de novo.'
          : 'Nenhuma matéria com cards nesta área.',
      opcoes: _opcoesCounts('materias'),
    );
    if (escolha == null || escolha.isEmpty || !mounted) return;
    if (escolha.first == _materia) return;
    setState(() {
      _materia = escolha.first;
      _limparDependentes();
    });
    _carregarCounts();
  }

  Future<void> _abrirAssuntos() async {
    if (_materia == null) {
      await _abrirMateria();
      return;
    }
    final escolha = await _selecionar(
      titulo: 'Assunto',
      buscavel: true,
      selecionados: _assuntos,
      carregando: _carregandoCounts,
      vazio: _countsErro
          ? 'Não consegui carregar os assuntos agora. Feche e tente de novo.'
          : 'Nenhum assunto com cards nesta matéria.',
      opcoes: _opcoesCounts('assuntos'),
    );
    if (escolha != null && mounted) {
      setState(() {
        _assuntos = escolha;
        _status = null;
        _quantidade = 20;
      });
    }
  }

  Future<void> _abrirStatus() async {
    if (!_completo) {
      await _abrirAssuntos();
      return;
    }
    final escolha = await _selecionar(
      titulo: 'Status',
      opcoes: _statusOpcoes,
      selecionados: _status == null ? {} : {_status!},
      unica: true,
    );
    if (escolha != null && mounted) {
      setState(() => _status = escolha.isEmpty ? null : escolha.first);
    }
  }

  Future<void> _abrirQuantidade() async {
    if (!_completo) {
      await _abrirAssuntos();
      return;
    }
    final escolha = await _selecionar(
      titulo: 'Quantidade',
      unica: true,
      selecionados: {'$_quantidade'},
      opcoes: const [
        (valor: '10', rotulo: '10 flashcards', descricao: null, selo: null),
        (valor: '20', rotulo: '20 flashcards, padrão', descricao: null, selo: null),
        (valor: '50', rotulo: '50 flashcards', descricao: null, selo: null),
        (valor: '100', rotulo: '100 flashcards', descricao: null, selo: null),
      ],
    );
    if (escolha == null || escolha.isEmpty || !mounted) return;
    setState(() => _quantidade = int.tryParse(escolha.first) ?? 20);
  }

  void _limpar() {
    setState(() {
      _segmento = null;
      _disciplina = widget.areaInicial;
      _materia = null;
      _assuntos = {};
      _status = null;
      _quantidade = 20;
    });
    _carregarCounts();
  }

  void _aplicar() {
    if (!_completo) return;
    final filtro = FiltroFlashcardsPrime(
      modo: _status ?? 'todos',
      segmento: _segmento,
      area: _disciplina,
      tema: _materia,
      temas: [_materia!],
      assuntos: _assuntos.toList(),
      quantidade: _quantidade,
    );
    Navigator.of(context).pop();
    WidgetsBinding.instance
        .addPostFrameCallback((_) => widget.onAplicar(filtro));
  }

  Widget _passo({
    required int numero,
    required String rotulo,
    required String dica,
    required bool feito,
    required bool ativo,
    required VoidCallback onTap,
    bool bloqueado = false,
    int? selo,
  }) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: InkWell(
          key: Key('flashcards-filtro-passo-$numero'),
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: ativo
                  ? _azul.withValues(alpha: .10)
                  : corFundoPraticar,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                  color: ativo || feito
                      ? _azul.withValues(alpha: .55)
                      : corBordaPraticar),
            ),
            child: Row(children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: feito || ativo ? _azul : const Color(0xFF27272A),
                  shape: BoxShape.circle,
                ),
                child: feito
                    ? const _IconeLucideFlashcards('check',
                        tamanho: 20, cor: Colors.white)
                    : Text('$numero',
                        style: const TextStyle(
                            fontWeight: FontWeight.w400, color: Colors.white)),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(rotulo,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 15, fontWeight: FontWeight.w400)),
                      const SizedBox(height: 2),
                      Text(dica,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: corMutedTexto, fontSize: 13)),
                    ]),
              ),
              if (selo != null && selo > 0) ...[
                Container(
                  constraints: const BoxConstraints(minWidth: 24),
                  height: 24,
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(horizontal: 7),
                  decoration: BoxDecoration(
                      color: _azul,
                      borderRadius: BorderRadius.circular(99)),
                  child: Text('$selo',
                      style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w400,
                          color: Colors.white)),
                ),
                const SizedBox(width: 8),
              ],
              _IconeLucideFlashcards(bloqueado ? 'cadeado' : 'chevron',
                  tamanho: 20, cor: corMutedTexto),
            ]),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final largura = MediaQuery.sizeOf(context).width;
    final selecionados = _feitosObrigatorios;
    return Material(
      color: Colors.transparent,
      child: Align(
        alignment: Alignment.centerRight,
        child: Container(
          width: largura < 448 ? largura : 448,
          height: double.infinity,
          decoration: const BoxDecoration(
            color: Color(0xFF181819),
            border: Border(left: BorderSide(color: Color(0xFF27272A))),
          ),
          child: SafeArea(
            child: Column(children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
                child: Row(children: [
                  IconButton(
                    key: const Key('flashcards-filtro-fechar'),
                    tooltip: 'Fechar filtro',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Container(
                      width: 48,
                      height: 48,
                      alignment: Alignment.center,
                      decoration: const BoxDecoration(
                          color: corMuted, shape: BoxShape.circle),
                      child: const _IconeLucideFlashcards('fechar', tamanho: 22),
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(children: [
                            _IconeLucideFlashcards('filtro',
                                tamanho: 20, cor: Color(0xFF60A5FA)),
                            SizedBox(width: 8),
                            Flexible(
                              child: Text('Filtro Flashcards',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.w700)),
                            ),
                          ]),
                          SizedBox(height: 2),
                          Text('Segmento, área, matéria e assunto. Status é opcional.',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                  color: corMutedTexto, fontSize: 13)),
                        ]),
                  ),
                  TextButton(
                    onPressed: _limpar,
                    child: const Text('Limpar',
                        style: TextStyle(
                            color: Color(0xFF60A5FA),
                            fontWeight: FontWeight.w400)),
                  ),
                ]),
              ),
              const Divider(height: 1, color: corBordaPraticar),
              Expanded(
                child: ListView(
                  key: const Key('flashcards-filtro-lista'),
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                  children: [
                    _passo(
                      numero: 1,
                      rotulo: 'Segmento',
                      dica: _segmento == null
                          ? 'Escolha um segmento'
                          : _segmento == 'lei_artigo'
                              ? 'Lei e artigo'
                              : 'Matérias',
                      feito: _segmento != null,
                      ativo: _segmento == null,
                      selo: _segmento == null ? null : 1,
                      onTap: _abrirSegmento,
                    ),
                    _passo(
                      numero: 2,
                      rotulo: 'Área',
                      dica: _segmento == null
                          ? 'Escolha o segmento primeiro'
                          : _disciplina ?? 'Escolha uma área',
                      feito: _disciplina != null,
                      ativo: _segmento != null && _disciplina == null,
                      bloqueado: _segmento == null,
                      selo: _disciplina == null ? null : 1,
                      onTap: _abrirDisciplina,
                    ),
                    _passo(
                      numero: 3,
                      rotulo: 'Matéria',
                      dica: _disciplina == null
                          ? 'Escolha a área primeiro'
                          : _carregandoCounts && _materia == null
                              ? 'Carregando matérias...'
                              : _materia == null
                                  ? 'Escolha uma matéria'
                                  : _assuntoLimpo(_materia!),
                      feito: _materia != null,
                      ativo: _disciplina != null && _materia == null,
                      bloqueado: _disciplina == null,
                      selo: _materia == null ? null : 1,
                      onTap: _abrirMateria,
                    ),
                    _passo(
                      numero: 4,
                      rotulo: 'Assunto',
                      dica: _materia == null
                          ? 'Escolha a matéria primeiro'
                          : _carregandoCounts && _assuntos.isEmpty
                              ? 'Carregando assuntos...'
                              : _assuntos.length == 1
                                  ? _assuntoLimpo(_assuntos.first)
                                  : _assuntos.length > 1
                                      ? '${_assuntos.length} selecionados'
                                      : 'Escolha um ou mais assuntos desta matéria',
                      feito: _assuntos.isNotEmpty,
                      ativo: _materia != null && _assuntos.isEmpty,
                      bloqueado: _materia == null,
                      selo: _assuntos.length,
                      onTap: _abrirAssuntos,
                    ),
                    _passo(
                      numero: 5,
                      rotulo: 'Status',
                      dica: !_completo
                          ? 'Escolha os assuntos primeiro'
                          : _status == null
                              ? 'Opcional, sem filtro de status'
                              : _statusOpcoes
                                  .firstWhere((o) => o.valor == _status)
                                  .rotulo,
                      feito: _status != null,
                      ativo: false,
                      bloqueado: !_completo,
                      selo: _status == null ? null : 1,
                      onTap: _abrirStatus,
                    ),
                    _passo(
                      numero: 6,
                      rotulo: 'Quantidade',
                      dica: !_completo
                          ? 'Escolha os assuntos primeiro'
                          : '$_quantidade flashcards${_quantidade == 20 ? ', padrão' : ''}',
                      feito: _completo,
                      ativo: false,
                      bloqueado: !_completo,
                      selo: null,
                      onTap: _abrirQuantidade,
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                child: Row(children: [
                  Expanded(
                    child: SizedBox(
                      height: 56,
                      child: FilledButton.icon(
                        key: const Key('flashcards-filtro-aplicar'),
                        style: FilledButton.styleFrom(
                            backgroundColor: _azul,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16))),
                        onPressed: _completo ? _aplicar : null,
                        icon: const _IconeLucideFlashcards('filtro',
                            tamanho: 20, cor: Colors.white),
                        label: Text(
                            _completo
                                ? _totalCounts > 0
                                    ? 'Aplicar filtros  ${_fmt(_totalCounts)}'
                                    : 'Aplicar filtros'
                                : 'Preencha $selecionados de 4',
                            style: const TextStyle(
                                fontSize: 16, fontWeight: FontWeight.w400)),
                      ),
                    ),
                  ),
                  ...[
                    const SizedBox(width: 12),
                    Container(
                      width: 56,
                      height: 56,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: _azul.withValues(alpha: .15),
                        borderRadius: BorderRadius.circular(16),
                        border:
                            Border.all(color: _azul.withValues(alpha: .35)),
                      ),
                      child: Text('$selecionados/4',
                          style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w400,
                              color: Color(0xFF60A5FA))),
                    ),
                  ],
                ]),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

class TelaFlashcardsPrimePagina extends StatefulWidget {
  const TelaFlashcardsPrimePagina({super.key, this.gateway});
  final QuestoesFlashcardsGateway? gateway;
  @override
  State<TelaFlashcardsPrimePagina> createState() => _PaginaState();
}

class _PaginaState extends State<TelaFlashcardsPrimePagina> {
  QuestoesFlashcardsGateway get _gateway =>
      widget.gateway ?? SupabaseQuestoesFlashcardsGateway();
  SupabaseClient? get _db {
    if (supabaseAnonKeyVacatio.isEmpty) return null;
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }

  bool _carregando = false;
  _Dash _dash = const _Dash(total: _totalReserva);
  List<_Area> _areas = _areasReserva;
  Set<String> _favAreas = {};
  List<String> _recentes = const [];
  String _busca = '';
  final _buscaCtrl = TextEditingController();
  String _modoRapido = 'todos';
  // Regra 663: contagem por lei vem da RPC flashcards_resumo_leis,
  // agrupada por lei_slug no servidor. Nunca length de linhas, o
  // PostgREST corta em 1000 e o CP nascia 1000, e nunca zero fixo
  // para lei que tem card no banco. Cache guarda a ultima leitura
  // real para a tela nao zerar sem rede.
  Map<String, ({int total, int revisados})> _resumoLeis = const {};
  bool _resumoLeisCarregado = false;
  int _totalLei(String slug) => _resumoLeis[slug]?.total ?? 0;
  int _revisadosLei(String slug) => _resumoLeis[slug]?.revisados ?? 0;
  double _fracaoLei(String slug) {
    final total = _totalLei(slug);
    return total == 0
        ? 0
        : (_revisadosLei(slug) / total).clamp(0.0, 1.0).toDouble();
  }

  int _totalLeis(List<String> slugs) =>
      slugs.fold(0, (soma, slug) => soma + _totalLei(slug));
  double _fracaoLeis(List<String> slugs) {
    final total = _totalLeis(slugs);
    if (total == 0) return 0;
    final feitos =
        slugs.fold(0, (soma, slug) => soma + _revisadosLei(slug));
    return (feitos / total).clamp(0.0, 1.0).toDouble();
  }
  bool _mostrarTodasLeis = false;
  // Memo por identidade do resumo: carrossel de decks chamava
  // _slugsCategoriaFlashcards 14 vezes por quadro, varrendo e
  // ordenando as 167 leis a cada tecla da busca.
  Map<String, ({int total, int revisados})>? _resumoMemoFonte;
  final _slugsCategoriaMemo = <String, List<String>>{};
  List<(String, String, int)>? _leisMaisCobradasMemo;

  void _invalidarMemoResumo() {
    if (!identical(_resumoMemoFonte, _resumoLeis)) {
      _resumoMemoFonte = _resumoLeis;
      _slugsCategoriaMemo.clear();
      _leisMaisCobradasMemo = null;
    }
  }
  List<Map<String, dynamic>> _trilhas = const [];
  List<Map<String, dynamic>> _decks = const [];
  List<Map<String, dynamic>> _historico = const [];

  @override
  void initState() {
    super.initState();
    // Primeiro quadro imediato com reserva e estrutura, regra 529:
    // rede so atualiza em segundo plano, sem tela de carregamento.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _carregar();
    });
  }

  Future<List<Map<String, dynamic>>> _prefsLista(String chave) async {
    final prefs = await SharedPreferences.getInstance();
    try {
      return _linhas(jsonDecode(prefs.getString(chave) ?? '[]'));
    } catch (_) {
      return const [];
    }
  }

  Future<void> _salvarPrefs(String chave, Object valor) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(chave, jsonEncode(valor));
  }

  Future<void> _carregar() async {
    final prefs = await SharedPreferences.getInstance();
    var totalCache =
        prefs.getInt('flashcards_banco_total_cache_v1') ?? _totalReserva;
    if (totalCache <= 0) totalCache = _totalReserva;
    var dash = _Dash(total: totalCache);
    var totalDoBanco = false;
    var dashboardOk = false;
    var areasDoBanco = false;
    // Cache da ultima leitura real do banco: sem chave no preview,
    // as materias nao zeram.
    var areas = _linhas(jsonDecode(
            prefs.getString('flashcards_areas_cache_v1') ?? '[]'))
        .map((r) => _Area(_s(r['nome']), _i(r['total']),
            _i(r['compreendidos']), _i(r['revisar']), _i(r['revisados'])))
        .where((a) => a.nome.isNotEmpty)
        .toList();
    final areasCache = areas;
    try {
      final bruto = jsonDecode(
          prefs.getString('flashcards_resumo_leis_cache_v1') ?? '{}');
      if (bruto is Map && bruto.isNotEmpty && !_resumoLeisCarregado) {
        _resumoLeis = {
          for (final e in bruto.entries)
            if (e.value is Map)
              '${e.key}': (
                total: _i((e.value as Map)['total']),
                revisados: _i((e.value as Map)['revisados']),
              ),
        };
        // Cache da ultima leitura real ja e contagem valida na
        // abertura: sem marcar, RPC falhando disparava a reserva
        // de 32 count exact mesmo com cache bom na tela. A RPC
        // que responder substitui o cache do mesmo jeito.
        if (_resumoLeis.isNotEmpty) _resumoLeisCarregado = true;
      }
    } catch (_) {}
    if (mounted) {
      setState(() {
        _dash = dash;
        if (areas.isNotEmpty) _areas = areas;
        _favAreas = {...(prefs.getStringList('flashcards_favoritos_areas') ?? [])};
        _recentes =
            prefs.getStringList('flashcards_recentes_areas_v1') ?? const [];
      });
    }
    final db = _db;
    if (db != null) {
      // Dashboard e resumo em paralelo, regra 529: antes eram esperas
      // em fila atras do indicador, cada ida ao servidor somando.
      final dashboardFuture = db.rpc('flashcards_dashboard').then<Object?>(
          (v) => v,
          onError: (Object erro, StackTrace stack) {
        registrarErroEstudos(erro, stack, 'flashcards_prime_pagina');
        return null;
      });
      final leisFuture = db.rpc('flashcards_resumo_leis').then<Object?>(
          (v) => v,
          onError: (Object erro, StackTrace stack) {
        registrarErroEstudos(erro, stack, 'flashcards_prime_pagina');
        return null;
      });
      final resumoFuture = db.rpc('flashcards_resumo_areas').then<Object?>(
          (v) => v,
          onError: (Object erro, StackTrace stack) {
        registrarErroEstudos(erro, stack, 'flashcards_prime_pagina');
        return null;
      });
      try {
        final d = await dashboardFuture;
        final row = d is List && d.isNotEmpty
            ? Map<String, dynamic>.from(d.first as Map)
            : d is Map
                ? Map<String, dynamic>.from(d)
                : const <String, dynamic>{};
        dashboardOk = _i(row['total_cards']) > 0;
        totalDoBanco = dashboardOk;
        dash = _Dash(
          total: dashboardOk ? _i(row['total_cards']) : totalCache,
          estudados: _i(row['estudados']),
          compreendidos: _i(row['compreendidos']),
          revisar: _i(row['a_revisar']),
          hoje: _i(row['hoje']),
          streak: _i(row['streak']),
          atividade: _linhas(row['atividade_30d']).map((e) => _i(e['total'])).toList(),
          criticos: _linhas(row['temas_criticos']),
        );
      } catch (erro, stack) { registrarErroEstudos(erro, stack, 'flashcards_prime_pagina'); }
      try {
        final areasBanco = _linhas(await resumoFuture)
            .map((r) => _Area(
                _s(r['area']),
                _i(r['total_cards']),
                _i(r['compreendidos']),
                _i(r['a_revisar']),
                _i(r['revisados'] ?? r['estudados'] ?? r['total_revisados'])))
            .where((a) => a.nome.isNotEmpty)
            .toList();
        if (areasBanco.isNotEmpty) {
          areas = areasBanco;
          areasDoBanco = true;
        }
      } catch (erro, stack) { registrarErroEstudos(erro, stack, 'flashcards_prime_pagina'); }
      try {
        final leisBanco = <String, ({int total, int revisados})>{};
        for (final r in _linhas(await leisFuture)) {
          final slug = _s(r['lei_slug']);
          if (slug.isEmpty) continue;
          leisBanco[slug] = (
            total: _i(r['total_cards']),
            revisados: _i(r['revisados']),
          );
        }
        if (leisBanco.isNotEmpty) {
          _resumoLeis = leisBanco;
          _resumoLeisCarregado = true;
          await prefs.setString(
              'flashcards_resumo_leis_cache_v1',
              jsonEncode({
                for (final e in leisBanco.entries)
                  e.key: {'total': e.value.total, 'revisados': e.value.revisados}
              }));
        }
      } catch (erro, stack) { registrarErroEstudos(erro, stack, 'flashcards_prime_pagina'); }
      if (!_resumoLeisCarregado) {
        // Reserva contando exato no servidor por slug conhecido,
        // nunca length de linhas cortadas em 1000.
        try {
          final reserva = <String, ({int total, int revisados})>{};
          // Lotes de 12 em paralelo: em fila eram 168 idas ao
          // servidor segurando a abertura quando a RPC faltava.
          for (var i = 0; i < _slugsLeisFlashcards.length; i += 12) {
            final lote = _slugsLeisFlashcards.skip(i).take(12).toList();
            final totais = await Future.wait([
              for (final slug in lote)
                db
                    .from('flashcards_cards')
                    .count(CountOption.exact)
                    .eq('lei_slug', slug)
                    .inFilter('tipo', const ['lei_seca', 'sumula']),
            ]);
            for (var j = 0; j < lote.length; j++) {
              if (totais[j] > 0) {
                reserva[lote[j]] = (total: totais[j], revisados: 0);
              }
            }
          }
          if (reserva.isNotEmpty) {
            _resumoLeis = reserva;
            _resumoLeisCarregado = true;
          }
        } catch (erro, stack) { registrarErroEstudos(erro, stack, 'flashcards_prime_pagina'); }
      }
      if (!areasDoBanco) {
        // RPCs flashcards_dashboard/resumo ainda nao importadas no banco
        // novo (404 conferido): ler tabelas reais direto, sem inventar.
        // Cache local nao bloqueia a atualizacao quando ha chave/login.
        try {
          final areasBanco = _linhas(await db
                  .from('flashcards_areas')
                  .select('area,total_cards,ordem')
                  .order('ordem')
                  .limit(100))
              .map((r) => _Area(_s(r['area']), _i(r['total_cards']), 0, 0))
              .where((a) => a.nome.isNotEmpty)
              .toList();
          if (areasBanco.isNotEmpty) {
            areas = areasBanco;
            areasDoBanco = true;
          }
        } catch (erro, stack) { registrarErroEstudos(erro, stack, 'flashcards_prime_pagina'); }
      }
      if (areas.isNotEmpty) {
        var estudados = dash.estudados;
        var compreendidos = dash.compreendidos;
        var revisar = dash.revisar;
        try {
          final uid = db.auth.currentUser?.id;
          if (uid != null && !areasDoBanco) {
            // Progresso real por area direto da conta: card distinto
            // revisado, compreendido e a revisar. Cobre a RPC de
            // resumo ainda ausente, sem percentual inventado.
            final prog = await paginarPostgrest(
              (inicio, fim) => db
                  .from('flashcards_progresso')
                  .select('card_id,area,status')
                  .eq('user_id', uid)
                  .order('card_id', ascending: true)
                  .range(inicio, fim),
            );
            if (prog.isNotEmpty) {
              estudados = prog.length;
              compreendidos =
                  prog.where((r) => _s(r['status']) == 'compreendido').length;
              revisar =
                  prog.where((r) => _s(r['status']) == 'revisar').length;
              final porArea = <String, Map<String, Set<String>>>{};
              for (final r in prog) {
                final chave = _chaveArea(_s(r['area']));
                final card = _s(r['card_id']);
                if (chave.isEmpty || card.isEmpty) continue;
                final grupo = porArea.putIfAbsent(
                    chave,
                    () => {
                          'revisados': <String>{},
                          'compreendidos': <String>{},
                          'revisar': <String>{},
                        });
                grupo['revisados']!.add(card);
                if (_s(r['status']) == 'compreendido') {
                  grupo['compreendidos']!.add(card);
                }
                if (_s(r['status']) == 'revisar') {
                  grupo['revisar']!.add(card);
                }
              }
              areas = [
                for (final a in areas)
                  _Area(
                    a.nome,
                    a.total,
                    porArea[_chaveArea(a.nome)]?['compreendidos']?.length ??
                        a.compreendidos,
                    porArea[_chaveArea(a.nome)]?['revisar']?.length ??
                        a.revisar,
                    porArea[_chaveArea(a.nome)]?['revisados']?.length ??
                        a.revisados,
                  ),
              ];
            }
          }
        } catch (erro, stack) { registrarErroEstudos(erro, stack, 'flashcards_prime_pagina'); }
        final totalAreas =
            areas.fold<int>(0, (soma, a) => soma + a.total);
        totalDoBanco = areasDoBanco && totalAreas > 0;
        dash = _Dash(
          total: dashboardOk
              ? dash.total
              : totalDoBanco
                  ? totalAreas
                  : totalCache,
          estudados: estudados,
          compreendidos: compreendidos,
          revisar: revisar,
          hoje: dash.hoje,
          streak: dash.streak,
          atividade: dash.atividade,
          criticos: dash.criticos,
        );
      }
    }
    if (areas.isEmpty) {
      try {
        areas = (await _gateway.areasFlashcards())
            .map((n) => _Area(n, 0, 0, 0))
            .toList();
      } catch (erro, stack) { registrarErroEstudos(erro, stack, 'flashcards_prime_pagina'); }
    }
    if (areasDoBanco &&
        areas.any((a) => a.total > 0) &&
        !identical(areas, areasCache)) {
      await prefs.setString(
          'flashcards_areas_cache_v1',
          jsonEncode([
            for (final a in areas)
              {
                'nome': a.nome,
                'total': a.total,
                'compreendidos': a.compreendidos,
                'revisar': a.revisar,
                'revisados': a.revisadosEfetivos,
              }
          ]));
    }
    if (!areasDoBanco) {
      // Sem leitura do banco, gateway ou cache podem vir parciais.
      // Mescla a reserva embutida das 22 areas reais, com os totais
      // conferidos, sem duplicar nem apagar area extra que veio.
      final porChave = {
        for (final a in areas) _chaveArea(a.nome): a,
      };
      areas = [
        for (final reserva in _areasReserva)
          if (porChave[_chaveArea(reserva.nome)] == null ||
              porChave[_chaveArea(reserva.nome)]!.total == 0)
            _Area(
                reserva.nome,
                reserva.total,
                porChave[_chaveArea(reserva.nome)]?.compreendidos ?? 0,
                porChave[_chaveArea(reserva.nome)]?.revisar ?? 0,
                porChave[_chaveArea(reserva.nome)]?.revisados ?? 0)
          else
            porChave[_chaveArea(reserva.nome)]!,
        for (final a in areas)
          if (!_areasReserva
              .any((r) => _chaveArea(r.nome) == _chaveArea(a.nome)))
            a,
      ];
    }
    if (totalDoBanco && dash.total > 0) {
      await prefs.setInt('flashcards_banco_total_cache_v1', dash.total);
    }
    if (dash.total <= 0) {
      dash = _Dash(
        total: _totalReserva,
        estudados: dash.estudados,
        compreendidos: dash.compreendidos,
        revisar: dash.revisar,
        hoje: dash.hoje,
        streak: dash.streak,
        atividade: dash.atividade,
        criticos: dash.criticos,
      );
    }
    // Fila local ainda nao enviada tambem e progresso real da
    // pessoa neste aparelho. Junta por card distinto, com dono e
    // dedupe, e a soma nunca passa do total da area.
    try {
      final fila = await itensFilaOffline('flashcards_progresso_fila_v1');
      if (fila.isNotEmpty) {
        final locais = <String, Map<String, Set<String>>>{};
        for (final r in fila) {
          final chave = _chaveArea(_s(r['area']));
          final card = _s(r['card_id']);
          if (chave.isEmpty || card.isEmpty) continue;
          final grupo = locais.putIfAbsent(
              chave,
              () => {
                    'revisados': <String>{},
                    'compreendidos': <String>{},
                    'revisar': <String>{},
                  });
          grupo['revisados']!.add(card);
          if (_s(r['status']) == 'compreendido') {
            grupo['compreendidos']!.add(card);
          }
          if (_s(r['status']) == 'revisar') grupo['revisar']!.add(card);
        }
        int teto(int valor, int total) =>
            total > 0 && valor > total ? total : valor;
        areas = [
          for (final a in areas)
            _Area(
              a.nome,
              a.total,
              teto(
                  a.compreendidos +
                      (locais[_chaveArea(a.nome)]?['compreendidos']?.length ??
                          0),
                  a.total),
              teto(
                  a.revisar +
                      (locais[_chaveArea(a.nome)]?['revisar']?.length ?? 0),
                  a.total),
              teto(
                  a.revisadosEfetivos +
                      (locais[_chaveArea(a.nome)]?['revisados']?.length ?? 0),
                  a.total),
            ),
        ];
      }
    } catch (erro, stack) { registrarErroEstudos(erro, stack, 'flashcards_prime_pagina'); }
    // Decks e historico em paralelo e fora do caminho da abertura.
    Future<List<Map<String, dynamic>>> buscarDecks() async {
      if (db == null) return const [];
      try {
        return _linhas(
            await db.from('flashcards_decks').select().limit(100));
      } catch (erro, stack) {
        registrarErroEstudos(erro, stack, 'flashcards_prime_pagina');
        return const [];
      }
    }

    Future<List<Map<String, dynamic>>> buscarHistorico() async {
      final uid = db?.auth.currentUser?.id;
      if (db == null || uid == null) return const [];
      try {
        return _linhas(await db
            .from('flashcards_sessoes_historico')
            .select()
            .eq('user_id', uid)
            .order('data_ultimo_acesso', ascending: false)
            .limit(30));
      } catch (erro, stack) {
        registrarErroEstudos(erro, stack, 'flashcards_prime_pagina');
        return const [];
      }
    }

    // Dash e areas publicam ja, sem esperar decks e historico:
    // antes a tela so atualizava depois da consulta mais lenta
    // das duas, mesmo com o resumo pronto.
    final decksHistoricoFuture =
        Future.wait([buscarDecks(), buscarHistorico()]);
    if (!mounted) return;
    setState(() {
      _dash = dash;
      _areas = areas;
      _favAreas = {...(prefs.getStringList('flashcards_favoritos_areas') ?? [])};
      _recentes = prefs.getStringList('flashcards_recentes_areas_v1') ?? const [];
      _carregando = false;
    });
    final decksHistorico = await decksHistoricoFuture;
    final decksBanco = decksHistorico[0];
    final historicoBanco = decksHistorico[1];
    if (!mounted) return;
    final trilhasLocais = await _prefsLista('flashcards_trilhas_v1');
    final decksLocais = await _prefsLista('flashcards_decks_locais_v1');
    final histLocal = await _prefsLista('APP_PRIME_FLASHCARDS_SESSOES');
    // Trilhas montadas: no APP.PRIME elas nascem no aparelho. Aqui a
    // leitura tambem confere o banco em flashcards_decks, aceitando
    // linhas com filtros.tipo igual a trilha, e mescla sem duplicar.
    // O atalho saiu, mas trilha ja montada nao some: fica dentro de
    // Decks. Linha comum de deck continua sendo deck.
    final decksNormais = <Map<String, dynamic>>[];
    final trilhasPorChave = <String, Map<String, dynamic>>{};
    String chaveTrilha(Map<String, dynamic> t) {
      final id = _s(t['id']);
      return id.isNotEmpty ? id : '${_s(t['nome'])}|${_s(t['area'])}|${_s(t['tema'])}';
    }
    for (final d in decksBanco) {
      final filtros = d['filtros'] is Map
          ? Map<String, dynamic>.from(d['filtros'] as Map)
          : const <String, dynamic>{};
      if (_s(filtros['tipo']) == 'trilha') {
        final trilha = <String, dynamic>{
          ...filtros,
          'id': d['id'],
          'nome': _s(d['nome']).isEmpty ? filtros['nome'] : d['nome'],
        };
        trilhasPorChave[chaveTrilha(trilha)] = trilha;
      } else {
        decksNormais.add(d);
      }
    }
    for (final t in trilhasLocais) {
      // Aparelho manda no progresso de dias ja marcado localmente.
      trilhasPorChave[chaveTrilha(t)] = {
        ...?trilhasPorChave[chaveTrilha(t)],
        ...t,
      };
    }
    final trilhasMescladas = trilhasPorChave.values.toList();
    if (trilhasMescladas.isNotEmpty) {
      await _salvarPrefs('flashcards_trilhas_v1', trilhasMescladas);
    }
    if (mounted) {
      setState(() {
        _trilhas = trilhasMescladas;
        _decks = decksNormais.isNotEmpty ? decksNormais : decksLocais;
        _historico = historicoBanco.isNotEmpty ? historicoBanco : histLocal;
      });
    }
  }

  Future<ResultadoEtapaTrilha?> _estudar(FiltroFlashcardsPrime filtro,
      {String? rotulo}) async {
    // Toque abre a sessao na hora: recente, historico local e
    // upsert do historico andam em segundo plano, encadeados.
    // Antes o toque esperava preferencia e rede sem nenhum
    // retorno na tela, parecendo botao morto.
    if (filtro.area != null) {
      final recentes = [filtro.area!, ..._recentes.where((e) => e != filtro.area)];
      if (mounted) setState(() => _recentes = recentes.take(12).toList());
      unawaited(
        SharedPreferences.getInstance().then(
          (prefs) => prefs.setStringList(
            'flashcards_recentes_areas_v1',
            recentes.take(12).toList(),
          ),
        ),
      );
    }
    final id = DateTime.now().millisecondsSinceEpoch.toString();
    final sessao = {
      'id': id,
      'dataInicio': DateTime.now().toIso8601String(),
      'dataUltimoAcesso': DateTime.now().toIso8601String(),
      'filtroAplicado': rotulo ??
          [filtro.area, filtro.tema, '${filtro.quantidade} Cards']
              .where((e) => _s(e).isNotEmpty)
              .join(' · '),
      'cardsRevisados': 0,
      'totalCards': filtro.quantidade,
    };
    final hist = [sessao, ..._historico].take(30).toList();
    final db = _db;
    final uid = db?.auth.currentUser?.id;
    if (!mounted) return null;
    setState(() => _historico = hist);
    var revisadosSessao = 0;
    var compreendidosSessao = 0;
    // Gravacao inicial entra na mesma fila das atualizacoes da
    // sessao: upsert de abertura nunca chega depois e apaga a
    // contagem ja gravada.
    Future<void> gravacaoSessao = () async {
      await _salvarPrefs('APP_PRIME_FLASHCARDS_SESSOES', hist);
      if (db != null && uid != null) {
        try {
          await db.from('flashcards_sessoes_historico').upsert({
            'sessao_id': id,
            'user_id': uid,
            'data_inicio': sessao['dataInicio'],
            'data_ultimo_acesso': sessao['dataUltimoAcesso'],
            'query_string': 'area=${filtro.area ?? ''}&tema=${filtro.tema ?? ''}&limite=${filtro.quantidade}',
            'filtro_aplicado': sessao['filtroAplicado'],
            'cards_revisados': 0,
            'total_cards': filtro.quantidade,
          }, onConflict: 'sessao_id,user_id');
        } catch (erro, stack) { registrarErroEstudos(erro, stack, 'flashcards_prime_pagina'); }
      }
    }();
    unawaited(gravacaoSessao);
    var sessaoAberta = false;
    Future<void> atualizarSessao(
      int revisados,
      int compreendidos,
      int revisar,
      bool concluida,
    ) async {
      revisadosSessao = revisados;
      compreendidosSessao = compreendidos;
      final atualizado = <String, dynamic>{
        ...sessao,
        'dataUltimoAcesso': DateTime.now().toIso8601String(),
        'cardsRevisados': revisados,
        'compreendidos': compreendidos,
        'revisar': revisar,
        'concluida': concluida,
      };
      final novoHistorico = [
        atualizado,
        ..._historico.where((e) => _s(e['id']) != id),
      ].take(30).toList();
      await _salvarPrefs('APP_PRIME_FLASHCARDS_SESSOES', novoHistorico);
      // Pagina coberta pela sessao nao redesenha a cada card
      // respondido: guarda o historico e publica no retorno.
      _historico = novoHistorico;
      if (mounted && !sessaoAberta) setState(() {});
      if (db != null && uid != null) {
        try {
          await db.from('flashcards_sessoes_historico').upsert({
            'sessao_id': id,
            'user_id': uid,
            'data_inicio': sessao['dataInicio'],
            'data_ultimo_acesso': atualizado['dataUltimoAcesso'],
            'query_string':
                'area=${filtro.area ?? ''}&tema=${filtro.tema ?? ''}&limite=${filtro.quantidade}',
            'filtro_aplicado': sessao['filtroAplicado'],
            'cards_revisados': revisados,
            'total_cards': filtro.quantidade,
          }, onConflict: 'sessao_id,user_id');
        } catch (erro, stack) {
          registrarErroEstudos(erro, stack, 'flashcards_prime_pagina');
        }
      }
    }

    sessaoAberta = true;
    await Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => ContagemInicioPraticar(
        titulo: 'Flashcards',
        cor: corAreaFlashcard(filtro.area),
        capaVermelhaRapida: true,
        filho: TelaFlashcardsPrime(
          gateway: widget.gateway,
          filtroInicial: filtro,
          aoAtualizarSessao: (revisados, compreendidos, revisar, concluida) {
            gravacaoSessao = gravacaoSessao.then(
              (_) => atualizarSessao(
                revisados,
                compreendidos,
                revisar,
                concluida,
              ),
            );
          },
        ),
      ),
    ));
    sessaoAberta = false;
    if (mounted) setState(() {});
    // Voltar nao espera gravacao nem recarga inteira da pagina:
    // contagem da sessao ja esta na memoria e a recarga atualiza
    // a tela em segundo plano, sem segurar a trilha no retorno.
    // Recarga depois da gravacao, ainda no fundo, para a leitura
    // do historico nao voltar por cima da contagem da sessao.
    unawaited(gravacaoSessao.then((_) => _carregar()));
    if (revisadosSessao <= 0) return null;
    return ResultadoEtapaTrilha(
      feitos: revisadosSessao.clamp(0, filtro.quantidade),
      acertos: compreendidosSessao.clamp(0, revisadosSessao),
    );
  }

  Future<void> _favoritarArea(String nome) async {
    setState(() {
      _favAreas = {..._favAreas};
      if (!_favAreas.remove(nome)) _favAreas.add(nome);
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('flashcards_favoritos_areas', _favAreas.toList());
  }

  void _folha(Widget filho) => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: const Color(0xFF181819),
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
        builder: (context) => SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(context).height * .92),
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                  20, 12, 20, 24 + MediaQuery.viewInsetsOf(context).bottom),
              child: filho,
            ),
          ),
        ),
      );

  Widget _alca() => Center(
        child: Container(
          width: 44,
          height: 5,
          margin: const EdgeInsets.only(bottom: 18),
          decoration: BoxDecoration(
              color: Colors.white24, borderRadius: BorderRadius.circular(99)),
        ),
      );

  void _filtroRapido({_Area? area, VoidCallback? aoAtualizar}) {
    Navigator.of(context).push(_rotaFiltroDireita(
      _FiltroRapidoFlashcardsPagina(
        areas: _areas,
        areaInicial: area?.nome,
        carregarContagens: _gateway.contagensFiltroFlashcards,
        onAplicar: (filtro) =>
            _estudar(filtro).then((_) => aoAtualizar?.call()),
      ),
    ));
  }

  void _modalArea(_Area area, {VoidCallback? aoAtualizar}) {
    _folha(Column(mainAxisSize: MainAxisSize.min, children: [
      SizedBox(
        height: 48,
        child: Stack(alignment: Alignment.topCenter, children: [
          Padding(padding: const EdgeInsets.only(top: 2), child: _alca()),
          Positioned(
            right: 0,
            top: 0,
            child: IconButton(
              key: const Key('flashcards-area-fechar'),
              tooltip: 'Fechar',
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.close),
            ),
          ),
        ]),
      ),
      Icon(_iconeArea(area.nome), size: 44, color: corAreaFlashcard(area.nome)),
      const SizedBox(height: 12),
      Text(_nomeArea(area.nome),
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
      const SizedBox(height: 6),
      Text(
          area.total > 0
              ? '${_fmt(area.total)} flashcards · ${area.compreendidos} compreendidos'
              : 'Flashcards desta área no banco novo',
          style: const TextStyle(color: corMutedTexto)),
      if (area.total > 0) ...[
        const SizedBox(height: 16),
        LinearProgressIndicator(
            value: area.pct,
            color: corAreaFlashcard(area.nome),
            backgroundColor: corBordaPraticar,
            minHeight: 6,
            borderRadius: BorderRadius.circular(99)),
        const SizedBox(height: 8),
        Row(children: [
          const Expanded(
            child: Text('Progresso da matéria',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: corMutedTexto, fontSize: 12)),
          ),
          const SizedBox(width: 8),
          Text(
              '${_percentualProgresso(area.pct)} (${area.revisadosEfetivos}/${area.total})',
              style: TextStyle(
                  color: corAreaFlashcard(area.nome),
                  fontWeight: FontWeight.w400)),
        ]),
      ],
      if (area.nome == 'Outras áreas') ...[
        const SizedBox(height: 16),
        const Text(
          'Soma das demais áreas na reserva conferida. '
          'A lista completa entra quando o banco responder.',
          textAlign: TextAlign.center,
          style: TextStyle(color: corMutedTexto),
        ),
      ] else ...[
      const SizedBox(height: 24),
      // Mesma cor da materia em tudo do modal, regra 482, sem
      // amarelo fixo misturado com a cor da area.
      _linhaAcao(Icons.filter_alt_outlined, corAreaFlashcard(area.nome),
          'Filtrar Assuntos', 'Escolha temas, tipos e quantidade', () {
        Navigator.pop(context);
        _filtroRapido(area: area, aoAtualizar: aoAtualizar);
      }),
      const SizedBox(height: 12),
      _linhaAcao(Icons.route_outlined, corAreaFlashcard(area.nome), 'Trilhas',
          'Assuntos em ordem, um passo de cada vez', () {
        Navigator.pop(context);
        _verTrilhaTemas(area).then((_) => aoAtualizar?.call());
      }),
      ],
    ]));
  }

  Widget _linhaAcao(IconData icone, Color cor, String titulo, String sub,
          VoidCallback onTap) =>
      InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
              color: corFundoPraticar,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: corBordaPraticar)),
          child: Row(children: [
            Icon(icone, color: cor, size: 28),
            const SizedBox(width: 14),
            Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(titulo,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w400)),
              Text(sub,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: corMutedTexto, fontSize: 12)),
            ])),
            const Icon(Icons.chevron_right, color: corMutedTexto),
          ]),
        ),
      );

  List<String> _ordenarTemasTrilha(List<String> temas) {
    List<int>? numeroInicial(String tema) {
      final m = RegExp(r'^\s*(\d+(?:[.\-]\d+)*)\b').firstMatch(tema);
      if (m == null) return null;
      return m.group(1)!.split(RegExp(r'[.\-]')).map(int.parse).toList();
    }

    final indexados = [
      for (var i = 0; i < temas.length; i++) (indice: i, tema: temas[i])
    ];
    indexados.sort((a, b) {
      final na = numeroInicial(a.tema);
      final nb = numeroInicial(b.tema);
      if (na != null && nb != null) {
        for (var i = 0; i < na.length && i < nb.length; i++) {
          final c = na[i].compareTo(nb[i]);
          if (c != 0) return c;
        }
        final c = na.length.compareTo(nb.length);
        if (c != 0) return c;
      } else if (na != null) {
        return -1;
      } else if (nb != null) {
        return 1;
      }
      // Sem numeracao no assunto, preserva a ordem cronologica da fonte.
      return a.indice.compareTo(b.indice);
    });
    return [for (final e in indexados) e.tema];
  }

  Future<void> _verTrilhaTemas(_Area area) async {
    var temas = <String>[];
    try {
      temas = _ordenarTemasTrilha(await _gateway.temasFlashcards(area.nome));
    } catch (erro, stack) { registrarErroEstudos(erro, stack, 'flashcards_prime_pagina'); }
    if (!mounted) return;
    // Trilha igual as Licoes e a de Questoes, ordem de Mason em
    // 2026-12-21: bolinha numerada por tema, tres estrelas pelo
    // acerto e porcentagem. Cada etapa estuda 20 cards do tema.
    await Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => TelaTrilhaPraticar(
        titulo: 'Trilhas · ${_nomeArea(area.nome)}',
        subtitulo:
            'Siga os assuntos nesta ordem. Acertou tudo, 3 estrelas.',
        cor: corAreaFlashcard(area.nome),
        chaveProgresso: 'trilha_flashcards_${_chaveArea(area.nome)}_v1',
        rotuloItem: 'cards',
        etapas: [
          for (final tema in temas)
            EtapaTrilhaPraticar(
              id: tema,
              titulo: tema,
              subtitulo: 'Etapa de 20 cards deste assunto',
              capitulo:
                  RegExp(
                    r'^(cap[ií]tulo|t[ií]tulo)[^·:]*',
                    caseSensitive: false,
                  ).firstMatch(tema)?.group(0)?.trim() ??
                  '',
              total: 20,
            ),
        ],
        onEtapa: (etapa) => _estudar(
          FiltroFlashcardsPrime(
            area: area.nome,
            tema: etapa.id,
            quantidade: 20,
          ),
          rotulo: 'Trilha · ${_nomeArea(area.nome)} · ${etapa.titulo}',
        ),
      ),
    ));
  }

  // Trilhas da lei, regra 663: temas filtrados por lei_slug no
  // gateway e etapa estudando so cards daquela lei e tema, nunca
  // a materia inteira misturada.
  Future<void> _verTrilhaLei(String slug, String titulo) async {
    var temas = <String>[];
    try {
      temas = _ordenarTemasTrilha(await _gateway.temasFlashcardsLei(slug));
    } catch (erro, stack) { registrarErroEstudos(erro, stack, 'flashcards_prime_pagina'); }
    if (!mounted) return;
    await Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => TelaTrilhaPraticar(
        titulo: 'Trilhas · $titulo',
        subtitulo:
            'Siga os assuntos desta lei nesta ordem. Acertou tudo, 3 estrelas.',
        cor: _azul,
        chaveProgresso: 'trilha_flashcards_lei_${slug}_v1',
        rotuloItem: 'cards',
        etapas: [
          for (final tema in temas)
            EtapaTrilhaPraticar(
              id: tema,
              titulo: tema,
              subtitulo: 'Etapa de 20 cards deste assunto',
              capitulo:
                  RegExp(
                    r'^(cap[ií]tulo|t[ií]tulo)[^·:]*',
                    caseSensitive: false,
                  ).firstMatch(tema)?.group(0)?.trim() ??
                  '',
              total: 20,
            ),
        ],
        onEtapa: (etapa) => _estudar(
          FiltroFlashcardsPrime(
            leiSlug: slug,
            leiNome: titulo,
            tema: etapa.id,
            quantidade: 20,
          ),
          rotulo: 'Trilha · $titulo · ${etapa.titulo}',
        ),
      ),
    ));
  }

  void _sheetStat(String titulo, String texto, String valor) {
    _folha(Column(mainAxisSize: MainAxisSize.min, children: [
      _alca(),
      Text(titulo, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
      const SizedBox(height: 12),
      Text(valor,
          style: const TextStyle(
              fontSize: 36, fontWeight: FontWeight.w900, color: Color(0xFF60A5FA))),
      const SizedBox(height: 8),
      Text(texto, textAlign: TextAlign.center, style: const TextStyle(color: corMutedTexto)),
    ]));
  }

  Widget _hero() {
    final total = _dash.total > 0 ? _dash.total : _totalReserva;
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
            colors: [_azulClaro, _azul, _azulEscuro],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
      ),
      child: Column(children: [
        Stack(children: [
          Positioned.fill(child: Align(alignment: Alignment.centerRight, child: FractionallySizedBox(widthFactor: .44, child: Image.asset('assets/images/praticar/praticar-flashcards.webp', cacheWidth: 360, fit: BoxFit.contain, gaplessPlayback: true, alignment: Alignment.bottomRight, errorBuilder: (_, __, ___) => const SizedBox.shrink())))),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
          child: Row(children: [
            // Circulo direto sobre o painel, sem quadrado atras, regra 529.
            SizedBox(
              width: 72,
              height: 72,
              child: Stack(alignment: Alignment.center, children: [SizedBox(width: 64, height: 64, child: CircularProgressIndicator(value: _dash.retencao / 100, strokeWidth: 4.5, color: Colors.white, backgroundColor: Colors.white24)), Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Text('${_dash.retencao}%',
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w400)),
                const Text('RETENÇÃO',
                    style: TextStyle(fontSize: 7, fontWeight: FontWeight.w400, color: Color(0xFFE0F2FE))),
              ])]),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Padding(padding: const EdgeInsets.only(right: 48), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text.rich(TextSpan(children: [
                  TextSpan(text: 'FLASHCARDS ',
                      style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          fontStyle: FontStyle.italic)),
                  TextSpan(text: 'INTERATIVOS',
                      style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w300,
                          color: Color(0xFFBFDBFE))),
                ]))),
                const SizedBox(height: 4),
                const Text('Revise, compreenda e fixe no seu ritmo.',
                    maxLines: 2,
                    style: TextStyle(color: Colors.white, fontSize: 12)),
              ])),
            ),
          ]),
        ),
        ]),
        Container(
          decoration: const BoxDecoration(
              color: Colors.black45,
              border: Border(top: BorderSide(color: Colors.white12))),
          child: Row(children: [
            _statHero('REVISADOS', _fmt(_dash.estudados),
                () => _sheetStat('Cards Revisados',
                    'Total de cartões que você já revisou.', _fmt(_dash.estudados))),
            _statHero('RETENÇÃO', '${_dash.retencao}%',
                () => _sheetStat('Taxa de Retenção',
                    'Nível de fixação atual, compreendidos sobre revisados.',
                    '${_dash.retencao}%'), corValor: const Color(0xFF67E8F9)),
            _statHero('BANCO TOTAL', _fmt(total),
                () => _sheetStat('Banco de Flashcards',
                    'Flashcards cobrindo disciplinas jurídicas, artigos de lei, súmulas e jurisprudência com repetição espaçada.',
                    _fmt(total))),
          ]),
        ),
      ]),
    );
  }

  Widget _statHero(String rotulo, String valor, VoidCallback onTap, {Color corValor = Colors.white}) => Expanded(
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
            child: Column(children: [
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Flexible(child: FittedBox(fit: BoxFit.scaleDown, child: Text(rotulo, maxLines: 1,
                    style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w400,
                        color: Colors.white70)))),
                const Icon(Icons.chevron_right, size: 14, color: Colors.white54),
              ]),
              FittedBox(fit: BoxFit.scaleDown, child: Text(valor, maxLines: 1,
                  style: TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w700, color: corValor))),
            ]),
          ),
        ),
      );

  Widget _categorias() {
    final busca = _normalizarBusca(_busca);
    final buscando = busca.isNotEmpty;
    final lista = _areas
        .where((a) => _normalizarBusca(a.nome).contains(busca))
        .toList();
    final recente = _recentes.isEmpty
        ? null
        : _areas.where((a) => a.nome == _recentes.first).firstOrNull;
    // Materias em sliver preguiçoso: antes as 72 areas montavam
    // de uma vez dentro da Column, na abertura e a cada tecla
    // da busca, mesmo fora da tela. Visual igual, so monta o
    // que aparece e o que a rolagem alcanca.
    return CustomScrollView(
      key: const Key('flashcards-lista-principal'),
      slivers: [
        SliverToBoxAdapter(child: _hero()),
        SliverPadding(
          padding: EdgeInsets.fromLTRB(margemPaginaPraticarEstudos(context), 20, margemPaginaPraticarEstudos(context), 0),
          sliver: SliverToBoxAdapter(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              _atalho('historico', 'Histórico', _historicoPagina),
              _atalho('decks', 'Decks', _decksPagina),
              _atalho('revisao', 'Revisão', _revisaoPagina),
              _atalho('progresso', 'Desempenho', _progressoPagina),
              _atalho('favoritos', 'Favoritos', _favoritosPagina),
            ]),
            const SizedBox(height: respiroBlocoPraticarEstudos),
            BuscaPraticarEstudos(
              key: const Key('flashcards-busca-materias'),
              dica: 'Buscar matéria ou lei',
              controller: _buscaCtrl,
              mostrarLimpar: _busca.isNotEmpty,
              onLimpar: () => setState(() {
                _buscaCtrl.clear();
                _busca = '';
              }),
              onChanged: (v) => setState(() => _busca = v),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                key: const Key('flashcards-filtro-avancado'),
                onPressed: () => _filtroRapido(),
                icon: const Icon(Icons.tune_rounded, size: 18),
                label: const Text('Filtro avançado'),
              ),
            ),
            const SizedBox(height: respiroSecaoPraticarEstudos),
            // Carrossel de decks igual Aprenda em audio, regra 552:
            // leis em cards antes das materias, barra de porcentagem
            // no meio do card, estudar em 1 toque.
            const TituloListaPraticarEstudos(
              texto: 'DECKS POR CATEGORIA',
              cor: _azul,
              direita: 'Toque e escolha a lei',
            ),
            const SizedBox(height: respiroItemPraticarEstudos),
            SizedBox(
              height: alturaDeckPraticarEstudos(context),
              child: ListView(
                key: const Key('flashcards-carrossel-decks'),
                scrollDirection: Axis.horizontal,
                children: [
                  DeckCategoriaPraticarEstudos(
                    key: const Key('flashcards-deck-constituicao'),
                    titulo: 'Constituição',
                    sub: '${_fmt(_totalCategoriaFlashcards('constituicao', const ['cf', 'adct']))} flashcards',
                    fracao: _fracaoCategoriaFlashcards('constituicao', const ['cf', 'adct']),
                    cores: const [Color(0xFF0EA5E9), Color(0xFF0C4A6E)],
                    icone: Icons.account_balance_outlined,
                    rotuloAcao: 'Escolher tema',
                    onTap: () => _escolhaLeiFlashcards('constituicao'),
                  ),
                  DeckCategoriaPraticarEstudos(
                    key: const Key('flashcards-deck-codigos'),
                    titulo: 'Códigos',
                    sub: '${_fmt(_totalCategoriaFlashcards('codigos', const ['cp', 'cc', 'cpc', 'cpp', 'clt', 'ctn', 'cdc', 'ctb', 'ce']))} flashcards',
                    fracao: _fracaoCategoriaFlashcards('codigos', const ['cp', 'cc', 'cpc', 'cpp', 'clt', 'ctn', 'cdc', 'ctb', 'ce']),
                    cores: const [Color(0xFF38BDF8), Color(0xFF0369A1)],
                    icone: Icons.menu_book_outlined,
                    rotuloAcao: 'Escolher código',
                    onTap: () => _escolhaLeiFlashcards('codigos'),
                  ),
                  DeckCategoriaPraticarEstudos(
                    key: const Key('flashcards-deck-estatutos'),
                    titulo: 'Estatutos',
                    sub: '${_fmt(_totalCategoriaFlashcards('estatutos', const ['estatuto-eca', 'estatuto-idoso', 'estatuto-pessoa-deficiencia', 'estatuto-cidade', 'estatuto-igualdade-racial', 'estatuto-desporto']))} flashcards',
                    fracao: _fracaoCategoriaFlashcards('estatutos', const ['estatuto-eca', 'estatuto-idoso', 'estatuto-pessoa-deficiencia', 'estatuto-cidade', 'estatuto-igualdade-racial', 'estatuto-desporto']),
                    cores: const [Color(0xFF34D399), Color(0xFF065F46)],
                    icone: Icons.gavel_outlined, rotuloAcao: 'Escolher estatuto',
                    onTap: () => _escolhaLeiFlashcards('estatutos'),
                  ),
                  DeckCategoriaPraticarEstudos(
                    key: const Key('flashcards-deck-sumulas'),
                    titulo: 'Súmulas',
                    sub: '${_fmt(_totalCategoriaFlashcards('sumulas', const ['sumula-vinculante', 'sumula-stf', 'sumula-stj', 'sumula-tst', 'sumula-tse', 'sumula-stm']))} flashcards',
                    fracao: _fracaoCategoriaFlashcards('sumulas', const ['sumula-vinculante', 'sumula-stf', 'sumula-stj', 'sumula-tst', 'sumula-tse', 'sumula-stm']),
                    cores: const [Color(0xFF818CF8), Color(0xFF3730A3)],
                    icone: Icons.balance_outlined, rotuloAcao: 'Escolher súmula',
                    onTap: () => _escolhaLeiFlashcards('sumulas'),
                  ),
                  DeckCategoriaPraticarEstudos(
                    key: const Key('flashcards-deck-penais-especiais'),
                    titulo: 'Leis Penais Especiais',
                    sub: '${_fmt(_totalCategoriaFlashcards('penais-especiais', const ['lei-maria-penha', 'lei-drogas', 'lei-lep']))} flashcards',
                    fracao: _fracaoCategoriaFlashcards('penais-especiais', const ['lei-maria-penha', 'lei-drogas', 'lei-lep']),
                    cores: const [Color(0xFFE11D48), Color(0xFF881337)],
                    icone: Icons.gavel_outlined, rotuloAcao: 'Escolher tema',
                    onTap: () => _escolhaLeiFlashcards('penais-especiais'),
                  ),
                  DeckCategoriaPraticarEstudos(
                    key: const Key('flashcards-deck-leis-especiais'),
                    titulo: 'Leis Especiais',
                    sub: '${_fmt(_totalCategoriaFlashcards('leis-especiais', const ['lei-lgpd', 'lei-meio-ambiente', 'cadh']))} flashcards',
                    fracao: _fracaoCategoriaFlashcards('leis-especiais', const ['lei-lgpd', 'lei-meio-ambiente', 'cadh']),
                    cores: const [Color(0xFFFBBF24), Color(0xFF92400E)],
                    icone: Icons.description_outlined, rotuloAcao: 'Escolher tema',
                    onTap: () => _escolhaLeiFlashcards('leis-especiais'),
                  ),
                  DeckCategoriaPraticarEstudos(
                    key: const Key('flashcards-deck-oab'),
                    titulo: 'OAB',
                    sub: '${_fmt(_totalCategoriaFlashcards('oab', const ['estatuto-oab', 'codigo-etica-oab-2015', 'regulamento-geral-oab']))} flashcards',
                    fracao: _fracaoCategoriaFlashcards('oab', const ['estatuto-oab', 'codigo-etica-oab-2015', 'regulamento-geral-oab']),
                    cores: const [Color(0xFF0891B2), Color(0xFF164E63)],
                    icone: Icons.school_outlined, rotuloAcao: 'Escolher tema',
                    onTap: () => _escolhaLeiFlashcards('oab'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: respiroSecaoPraticarEstudos),
            const TituloListaPraticarEstudos(
              texto: 'LEIS MAIS COBRADAS',
              cor: _azul,
              direita: 'OAB e concurso',
            ),
            const SizedBox(height: respiroItemPraticarEstudos),
            const Text(
              criterioLeisMaisCobradasEstudos,
              maxLines: 1,
              style: TextStyle(color: corMutedTexto, height: 1.25),
            ),
            const SizedBox(height: respiroItemPraticarEstudos),
            Builder(builder: (context) {
              final leis = _leisMaisCobradasFlashcards()
                  .where((lei) =>
                      busca.isEmpty ||
                      _normalizarBusca(
                              nomeCompletoLeiEstudos(lei.$1, lei.$1))
                          .contains(busca))
                  .toList();
              final visiveis = _mostrarTodasLeis || busca.isNotEmpty
                  ? leis
                  : leis.take(10).toList();
              if (visiveis.isEmpty) {
                return _vazio('Nenhuma lei com esse nome.');
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final lei in visiveis) ...[
                    CardAreaPraticarEstudos(
                      compacto: true,
                      key: Key('flashcards-lei-mais-cobrada-${lei.$1}'),
                      titulo:
                          '${posicaoLeiMaisCobradaEstudos(lei.$1)} · ${nomeCompletoLeiEstudos(lei.$1, lei.$1)}',
                      icone: Icons.menu_book_outlined,
                      corIcone: _azulClaro,
                      corFuncao: _azulClaro,
                      linhaProgresso: lei.$3 == 0
                          ? 'Sem flashcards ainda'
                          : '${_fmt(lei.$3)} flashcards · toque abre as trilhas',
                      percentual: lei.$3 == 0
                          ? '0%'
                          : _percentualProgresso(_fracaoLei(lei.$1)),
                      fracao: lei.$3 == 0 ? 0 : _fracaoLei(lei.$1),
                      semanticaProgresso:
                          '${nomeCompletoLeiEstudos(lei.$1, lei.$1)}, ${lei.$3} flashcards',
                      onTap: () {
                        if (lei.$3 > 0) {
                          _verTrilhaLei(lei.$1,
                              nomeCompletoLeiEstudos(lei.$1, lei.$1));
                        }
                      },
                      acao: lei.$3 == 0
                          ? null
                          : BotaoAreaPraticarEstudos(
                              rotulo: 'Trilhas',
                              cor: _azul,
                              onTap: () => _verTrilhaLei(lei.$1,
                                  nomeCompletoLeiEstudos(lei.$1, lei.$1)),
                            ),
                    ),
                    const SizedBox(height: respiroItemPraticarEstudos),
                  ],
                  if (leis.length > 10 && busca.isEmpty)
                    OutlinedButton(
                      key: const Key('flashcards-leis-mais-cobradas-todas'),
                      onPressed: () => setState(
                          () => _mostrarTodasLeis = !_mostrarTodasLeis),
                      child: Text(_mostrarTodasLeis
                          ? 'Mostrar menos'
                          : 'Mostrar todas as ${leis.length} leis'),
                    ),
                ],
              );
            }),
            const SizedBox(height: respiroSecaoPraticarEstudos),
            TituloListaPraticarEstudos(
              texto: buscando
                  ? 'MATÉRIAS (${lista.length} de ${_areas.length})'
                  : 'MATÉRIAS (${_areas.length})',
              cor: _azul,
              direita: 'Estudar direto no botão',
            ),
            const SizedBox(height: respiroItemPraticarEstudos),
            ]),
          ),
        ),
        SliverPadding(
          padding: EdgeInsets.fromLTRB(margemPaginaPraticarEstudos(context), 0, margemPaginaPraticarEstudos(context), 40),
          sliver: lista.isEmpty
              ? SliverToBoxAdapter(
                  child: _vazio('Nenhuma matéria encontrada para essa busca.'),
                )
              : SliverList.builder(
                  itemCount: lista.length,
                  itemBuilder: (context, indice) => Padding(
                    padding: const EdgeInsets.only(
                      bottom: respiroItemPraticarEstudos,
                    ),
                    child: _linhaArea(lista[indice]),
                  ),
                ),
        ),
      ],
    );
  }

  // Item da escolha de lei, regra 663: titulo, slug, total real da
  // RPC e Trilhas da lei quando total maior que zero.
  (String, String, int, VoidCallback?) _itemLeiFlashcards(
      String titulo, String slug) {
    final total = _totalLei(slug);
    return (
      titulo,
      slug,
      total,
      total == 0 ? null : () => _verTrilhaLei(slug, titulo),
    );
  }

  // Leis mais cobradas, regra 571: mesma ordem e mesmo nome
  // completo das Licoes, contagem real de flashcards da area
  // correspondente, lei sem card nasce honesta sem inventar.
  List<(String, String, int)> _leisMaisCobradasFlashcards() {
    _invalidarMemoResumo();
    final pronta = _leisMaisCobradasMemo;
    if (pronta != null) return pronta;
    // Regra 663: total e progresso da lei pelo slug na RPC, area
    // com o nome real do banco. Nenhum zero fixo, lei zerada so
    // quando o banco nao tem card dela.
    (String, String, int) item(String slug, String area) =>
        (slug, area, _totalLei(slug));
    final leis = <(String, String, int)>[
      item('cf', 'Direito Constitucional'),
      item('cc', 'Direito Civil'),
      item('cpc', 'Direito Processual Civil'),
      item('ctn', 'Direito Tributário'),
      item('cpp', 'Direito Processual Penal'),
      item('clt', 'Direito do Trabalho'),
      item('cp', 'Direito Penal'),
      item('cdc', 'Direito do Consumidor'),
      item('estatuto-oab', 'Ética Profissional'),
      item('ce', 'Direito Eleitoral'),
      item('estatuto-eca', 'Direito da Criança e do Adolescente'),
      item('ctb', 'Direito de Trânsito'),
      item('lei-maria-penha', 'Lei Penal Especial'),
      item('lei-drogas', 'Lei Penal Especial'),
      item('lei-lep', 'Direito de Execução Penal'),
      item('estatuto-idoso', 'Direito do Idoso'),
      item('estatuto-pessoa-deficiencia', 'Direitos da Pessoa com Deficiência'),
      item('lei-lgpd', 'Direito Digital e LGPD'),
      item('estatuto-desporto', 'Direito Desportivo'),
      item('lei-meio-ambiente', 'Direito Ambiental'),
      item('estatuto-cidade', 'Direito Urbanístico'),
      item('cadh', 'Direitos Humanos'),
    ]..sort(
        (a, b) => compararLeisMaisCobradasEstudos(
          a.$1,
          nomeCompletoLeiEstudos(a.$1, a.$1),
          b.$1,
          nomeCompletoLeiEstudos(b.$1, b.$1),
        ),
      );
    return _leisMaisCobradasMemo = leis;
  }
  // Categoria de um slug de lei com flashcards, para a escolha
  // listar todas as leis que a RPC flashcards_resumo_leis
  // contou, 167 leis, e nao so as 32 da lista fixa antiga.
  String _categoriaLeiFlashcards(String slug) {
    if (slug == 'cf' || slug == 'adct') return 'constituicao';
    if (slug.startsWith('sumula-')) return 'sumulas';
    if (slug == 'estatuto-oab' ||
        slug == 'codigo-etica-oab-2015' ||
        slug == 'regulamento-geral-oab') {
      return 'oab';
    }
    const codigos = {
      'cp', 'cc', 'cpc', 'cpp', 'clt', 'ctn', 'cdc', 'ctb', 'ce',
      'cpm', 'cppm', 'ccom', 'cba', 'ca', 'cbt', 'cdm', 'cflorestal',
      'ccaca', 'cpesca', 'cpi', 'cdus',
    };
    if (codigos.contains(slug)) return 'codigos';
    if (slug.startsWith('estatuto-')) return 'estatutos';
    const penais = {
      'lei-maria-penha', 'lei-drogas', 'lei-lep',
      'lei-organizacoes-criminosas', 'lei-abuso-autoridade',
      'lei-antiterrorismo', 'lei-contravencoes',
      'lei-crimes-ambientais', 'lei-crimes-financeiro',
      'lei-crimes-hediondos', 'lei-crimes-responsabilidade',
      'lei-crimes-tributario', 'lei-feminicidio',
      'lei-interceptacao-telefonica', 'lei-lavagem-dinheiro',
      'lei-pacote-anticrime', 'lei-prisao-temporaria',
      'lei-tortura', 'lci', 'lpt', 'lrac',
    };
    if (penais.contains(slug)) return 'penais-especiais';
    return 'leis-especiais';
  }

  String _nomeLeiFlashcards(String slug) {
    final nome = nomeCompletoLeiEstudos(slug, slug);
    if (nome != slug) return nome;
    return slug
        .split('-')
        .map((parte) => parte.isEmpty
            ? parte
            : '${parte[0].toUpperCase()}${parte.substring(1)}')
        .join(' ');
  }

  /// Slugs da categoria vindos da RPC, com total maior que
  /// zero. Vazio sem RPC, e ai a escolha usa a lista reserva.
  List<String> _slugsCategoriaFlashcards(String categoria) {
    _invalidarMemoResumo();
    final pronta = _slugsCategoriaMemo[categoria];
    if (pronta != null) return pronta;
    final slugs = [
      for (final entrada in _resumoLeis.entries)
        if (entrada.value.total > 0 &&
            _categoriaLeiFlashcards(entrada.key) == categoria)
          entrada.key,
    ]..sort((a, b) => _nomeLeiFlashcards(a).compareTo(_nomeLeiFlashcards(b)));
    return _slugsCategoriaMemo[categoria] = slugs;
  }

  int _totalCategoriaFlashcards(String categoria, List<String> reserva) {
    final slugs = _slugsCategoriaFlashcards(categoria);
    return _totalLeis(slugs.isEmpty ? reserva : slugs);
  }

  double _fracaoCategoriaFlashcards(String categoria, List<String> reserva) {
    final slugs = _slugsCategoriaFlashcards(categoria);
    return _fracaoLeis(slugs.isEmpty ? reserva : slugs);
  }

  // Tela de escolha da lei, regra 557: categoria no carrossel,
  // lei especifica so aqui, contagem e porcentagem, lei escolhida
  // abre as trilhas dela. Sem flashcard ainda nasce honesto.
  void _escolhaLeiFlashcards(String categoria) {
    // Todas as leis da categoria que a RPC contou, nome
    // completo e total real. A lista fixa abaixo e so reserva
    // para quando a RPC ainda nao respondeu.
    final slugsRpc = _slugsCategoriaFlashcards(categoria);
    if (slugsRpc.isNotEmpty) {
      final tituloRpc = switch (categoria) {
        'constituicao' => 'CONSTITUIÇÃO',
        'codigos' => 'CÓDIGOS',
        'estatutos' => 'ESTATUTOS',
        'sumulas' => 'SÚMULAS',
        'penais-especiais' => 'LEIS PENAIS ESPECIAIS',
        'leis-especiais' => 'LEIS ESPECIAIS',
        _ => 'OAB',
      };
      final leisRpc = [
        for (final slug in slugsRpc)
          _itemLeiFlashcards(_nomeLeiFlashcards(slug), slug),
      ];
      _paginaEscolhaLeiFlashcards(categoria, tituloRpc, leisRpc);
      return;
    }
    final (titulo, leis) = switch (categoria) {
      'constituicao' => ('CONSTITUIÇÃO', <(String, String, int, VoidCallback?)>[
          _itemLeiFlashcards('Constituição Federal de 1988', 'cf'),
          // ADCT linkado aqui, regra 663: 540 cards no banco fora
          // do catalogo vade_mecum_leis, sem inventar lei nova.
          _itemLeiFlashcards(
              'ADCT, Ato das Disposições Constitucionais Transitórias',
              'adct'),
        ]),
      'codigos' => ('CÓDIGOS', <(String, String, int, VoidCallback?)>[
          _itemLeiFlashcards('Código Penal', 'cp'),
          _itemLeiFlashcards('Código Civil', 'cc'),
          _itemLeiFlashcards('Código de Processo Civil', 'cpc'),
          _itemLeiFlashcards('Código de Processo Penal', 'cpp'),
          _itemLeiFlashcards('CLT', 'clt'),
          _itemLeiFlashcards('Código Tributário Nacional', 'ctn'),
          _itemLeiFlashcards('Código de Defesa do Consumidor', 'cdc'),
          _itemLeiFlashcards('Código de Trânsito Brasileiro', 'ctb'),
          _itemLeiFlashcards('Código Eleitoral', 'ce'),
        ]),
      'estatutos' => ('ESTATUTOS', <(String, String, int, VoidCallback?)>[
          _itemLeiFlashcards('Estatuto da Criança e do Adolescente', 'estatuto-eca'),
          _itemLeiFlashcards('Estatuto do Idoso', 'estatuto-idoso'),
          _itemLeiFlashcards('Estatuto da Pessoa com Deficiência', 'estatuto-pessoa-deficiencia'),
          _itemLeiFlashcards('Estatuto da Cidade', 'estatuto-cidade'),
          _itemLeiFlashcards('Estatuto da Igualdade Racial', 'estatuto-igualdade-racial'),
          _itemLeiFlashcards('Estatuto do Desporto', 'estatuto-desporto'),
        ]),
      'sumulas' => ('SÚMULAS', <(String, String, int, VoidCallback?)>[
          _itemLeiFlashcards('Súmulas Vinculantes', 'sumula-vinculante'),
          _itemLeiFlashcards('Súmulas do STF', 'sumula-stf'),
          _itemLeiFlashcards('Súmulas do STJ', 'sumula-stj'),
          _itemLeiFlashcards('Súmulas do TST', 'sumula-tst'),
          _itemLeiFlashcards('Súmulas do TSE', 'sumula-tse'),
          _itemLeiFlashcards('Súmulas do STM', 'sumula-stm'),
        ]),
      'penais-especiais' => (
          'LEIS PENAIS ESPECIAIS',
          <(String, String, int, VoidCallback?)>[
            _itemLeiFlashcards('Lei Maria da Penha', 'lei-maria-penha'),
            _itemLeiFlashcards('Lei de Drogas', 'lei-drogas'),
            _itemLeiFlashcards('Lei de Execução Penal', 'lei-lep'),
          ]
        ),
      'leis-especiais' => (
          'LEIS ESPECIAIS',
          <(String, String, int, VoidCallback?)>[
            _itemLeiFlashcards('Lei Geral de Proteção de Dados', 'lei-lgpd'),
            _itemLeiFlashcards(
                'Política Nacional do Meio Ambiente', 'lei-meio-ambiente'),
            _itemLeiFlashcards('Estatuto da Cidade', 'estatuto-cidade'),
            _itemLeiFlashcards(
                'Convenção Americana sobre Direitos Humanos', 'cadh'),
          ]
        ),
      _ => ('OAB', <(String, String, int, VoidCallback?)>[
          _itemLeiFlashcards('Estatuto da OAB', 'estatuto-oab'),
          _itemLeiFlashcards(
              'Código de Ética e Disciplina', 'codigo-etica-oab-2015'),
          _itemLeiFlashcards(
              'Regulamento Geral da OAB', 'regulamento-geral-oab'),
        ]),
    };
    _paginaEscolhaLeiFlashcards(categoria, titulo, leis);
  }

  void _paginaEscolhaLeiFlashcards(
    String categoria,
    String titulo,
    List<(String, String, int, VoidCallback?)> leis,
  ) {
    _pagina(titulo, 'Buscar lei', 'flashcards-escolha-$categoria-busca', (busca, atualizar) {
      final termo = normalizarTextoBuscaEstudos(busca);
      final visiveis = [for (final lei in leis) if (termo.isEmpty || normalizarTextoBuscaEstudos(lei.$1).contains(termo)) lei];
      // Builder: categoria pode listar dezenas de leis da RPC e
      // a lista antiga montava todos os cards de uma vez.
      if (visiveis.isEmpty) {
        return ListView(
          key: Key('flashcards-escolha-$categoria'),
          padding: EdgeInsets.fromLTRB(margemPaginaPraticarEstudos(context), respiroBlocoPraticarEstudos, margemPaginaPraticarEstudos(context), 40),
          children: [_vazio('Nenhuma lei com esse nome nesta categoria.')],
        );
      }
      return ListView.builder(
        key: Key('flashcards-escolha-$categoria'),
        padding: EdgeInsets.fromLTRB(margemPaginaPraticarEstudos(context), respiroBlocoPraticarEstudos, margemPaginaPraticarEstudos(context), 40),
        itemCount: visiveis.length,
        itemBuilder: (context, indice) {
          final lei = visiveis[indice];
          return Padding(
            padding: const EdgeInsets.only(bottom: respiroItemPraticarEstudos),
            child: CardAreaPraticarEstudos(
              key: Key('flashcards-escolha-lei-${normalizarTextoBuscaEstudos(lei.$1).replaceAll(' ', '-')}'),
              titulo: lei.$1, icone: Icons.menu_book_outlined,
              corIcone: _azulClaro, corFuncao: _azulClaro,
              linhaProgresso: lei.$3 == 0 ? 'Sem flashcards ainda' : '${_fmt(lei.$3)} flashcards · toque abre as trilhas',
              percentual: lei.$3 == 0 ? '0%' : _percentualProgresso(_fracaoLei(lei.$2)),
              fracao: lei.$3 == 0 ? 0 : _fracaoLei(lei.$2),
              semanticaProgresso: '${lei.$1}, ${lei.$3} flashcards',
              onTap: lei.$4 ?? () {},
              acao: lei.$4 == null ? null : BotaoAreaPraticarEstudos(rotulo: 'Trilhas', cor: _azul, onTap: lei.$4!),
            ),
          );
        },
      );
    });
  }

  void _recentesPagina() => _pagina(
        'RECENTES',
        'Buscar matéria recente',
        'flashcards-recentes-busca',
        (busca, atualizar) {
          final termo = normalizarTextoBuscaEstudos(busca);
          final lista = [
            for (final nome in _recentes)
              ..._areas.where((a) =>
                  a.nome == nome &&
                  (termo.isEmpty ||
                      normalizarTextoBuscaEstudos(_nomeArea(a.nome))
                          .contains(termo))),
          ];
          return ListView(padding: const EdgeInsets.all(16), children: [
            if (lista.isEmpty)
              _vazio('Nenhuma matéria recente ainda.', icone: Icons.history)
            else
              for (final area in lista) ...[
                _linhaArea(area, aoAtualizar: atualizar),
                const SizedBox(height: 10),
              ],
          ]);
        },
      );

  void _favoritosPagina() => _pagina(
        'FAVORITOS',
        'Buscar matéria favorita',
        'flashcards-favoritos-busca',
        (busca, atualizar) {
          final termo = normalizarTextoBuscaEstudos(busca);
          final lista = _areas
              .where((a) =>
                  _favAreas.contains(a.nome) &&
                  (termo.isEmpty ||
                      normalizarTextoBuscaEstudos(_nomeArea(a.nome))
                          .contains(termo)))
              .toList();
          return ListView(padding: const EdgeInsets.all(16), children: [
            if (lista.isEmpty)
              _vazio('Nenhuma matéria favorita ainda. Toque no coração de uma matéria.',
                  icone: Icons.favorite_border)
            else
              for (final area in lista) ...[
                _linhaArea(area, aoAtualizar: atualizar),
                const SizedBox(height: 10),
              ],
          ]);
        },
      );

  Widget _atalho(String icone, String titulo, VoidCallback onTap) =>
      AtalhoPraticarEstudos(
        key: Key('flashcards-atalho-$icone'),
        titulo: titulo,
        icone: _IconeLucideFlashcards(icone, tamanho: 28, cor: _azulClaro),
        onTap: onTap,
      );


  Widget _linhaArea(_Area area, {VoidCallback? aoAtualizar}) {
    final ehOutras = area.nome == 'Outras áreas';
    final rotulo = area.total > 0 && area.revisadosEfetivos >= area.total
        ? 'Revisar'
        : area.revisadosEfetivos > 0
            ? 'Continuar'
            : 'Iniciar';
    return CardAreaPraticarEstudos(
      key: Key('flashcards-area-${_chaveArea(area.nome)}'),
      titulo: _nomeArea(area.nome),
      icone: _iconeArea(area.nome),
      corIcone: corAreaFlashcard(area.nome),
      corFuncao: _azulClaro,
      linhaProgresso: ehOutras
          ? '${_fmt(area.total)} flashcards nas demais áreas, '
                'lista completa aguardando o banco'
          : area.total > 0
          ? '${_fmt(area.revisadosEfetivos)} de ${_fmt(area.total)} revisados${area.revisar > 0 ? ' · ${area.revisar} a revisar' : ''}'
          : area.revisadosEfetivos > 0
              ? '${_fmt(area.revisadosEfetivos)} revisados · total aguardando banco'
              : 'Progresso aguardando banco',
      percentual: area.total > 0 ? _percentualProgresso(area.pct) : null,
      chavePercentual:
          Key('flashcards-progresso-percentual-${_chaveArea(area.nome)}'),
      chaveBarra: Key('flashcards-progresso-${_chaveArea(area.nome)}'),
      fracao: area.pct,
      semanticaProgresso: area.total > 0
          ? 'Progresso em ${area.nome}: ${area.revisadosEfetivos} de ${area.total} cards revisados, ${_percentualProgresso(area.pct)}'
          : 'Progresso em ${area.nome} aguardando total do banco',
      onTap: () => _modalArea(area, aoAtualizar: aoAtualizar),
      favorito: ehOutras
          ? null
          : IconButton(
        tooltip: 'Favoritar área',
        visualDensity: VisualDensity.compact,
        onPressed: () async {
          await _favoritarArea(area.nome);
          aoAtualizar?.call();
        },
        icon: Icon(
            _favAreas.contains(area.nome)
                ? Icons.favorite
                : Icons.favorite_border,
            size: 20,
            color: _favAreas.contains(area.nome)
                ? const Color(0xFFF43F5E)
                : corMutedTexto),
            ),
      acao: ehOutras
          ? null
          : BotaoAreaPraticarEstudos(
        key: Key('flashcards-area-iniciar-${_chaveArea(area.nome)}'),
        rotulo: rotulo == 'Iniciar' ? 'Estudar' : rotulo,
        cor: _azul,
        // Estudar direto em 1 toque, regra 552. Tocar no card abre
        // detalhe com filtro e trilhas, botao nunca abre modal.
        onTap: () async {
          await _estudar(
              FiltroFlashcardsPrime(area: area.nome, modo: _modoRapido),
              rotulo: _nomeArea(area.nome));
          aoAtualizar?.call();
        },
      ),
    );
  }

  Widget _vazio(String texto, {IconData icone = Icons.search_off_outlined}) =>
      VazioAtalhoPraticarEstudos(texto: texto, icone: icone);

  // Atalho abre o conteudo dedicado em folha de baixo para
  // cima ate 90%, fundo ofuscado e botao abaixar a direita,
  // regra 569, emenda a regra 548. Titulo, busca propria e
  // rolagem continuam os mesmos dentro da folha.
  void _pagina(
    String titulo,
    String dicaBusca,
    String chaveBusca,
    Widget Function(String busca, VoidCallback atualizar) builder,
  ) =>
      abrirFolhaAtalhoEstudos(
        context,
        fundo: _fundo,
        builder: (_) => PaginaAtalhoPraticarEstudos(
          titulo: titulo,
          dicaBusca: dicaBusca,
          chaveBusca: Key(chaveBusca),
          fundo: _fundo,
          builder: (_, busca, atualizar) => builder(busca, atualizar),
        ),
      );

  void _historicoPagina() => _pagina(
        'HISTÓRICO',
        'Buscar no histórico',
        'flashcards-historico-busca',
        (busca, atualizar) {
          final termo = normalizarTextoBuscaEstudos(busca);
          final lista = [
            for (final h in _historico)
              if (termo.isEmpty ||
                  normalizarTextoBuscaEstudos(
                          '${_s(h['filtroAplicado'] ?? h['filtro_aplicado'])} '
                          '${_s(h['dataUltimoAcesso'] ?? h['data_ultimo_acesso'])}')
                      .contains(termo))
                h,
          ];
          if (lista.isEmpty) {
            return ListView(padding: const EdgeInsets.all(16), children: [
              _vazio(
                _historico.isEmpty
                    ? 'Nenhum histórico ainda. Comece uma sessão de flashcards.'
                    : 'Nenhuma sessão encontrada para essa busca.',
                icone: Icons.history,
              ),
            ]);
          }
          return ListView(padding: const EdgeInsets.all(16), children: [
            for (final h in lista)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _linhaAcao(
                  Icons.history,
                  _azul,
                  _s(h['filtroAplicado'] ?? h['filtro_aplicado']).isEmpty
                      ? 'Sessão de flashcards'
                      : _s(h['filtroAplicado'] ?? h['filtro_aplicado']),
                  '${_i(h['cardsRevisados'] ?? h['cards_revisados'])} de ${_i(h['totalCards'] ?? h['total_cards'])} cards · ${_s(h['dataUltimoAcesso'] ?? h['data_ultimo_acesso']).split('T').first}',
                  () => _filtroRapido(aoAtualizar: atualizar),
                ),
              ),
          ]);
        },
      );

  Future<void> _apagarTrilhaMontada(
      Map<String, dynamic> trilha, VoidCallback atualizar) async {
    final novas = _trilhas.where((e) => e['id'] != trilha['id']).toList();
    await _salvarPrefs('flashcards_trilhas_v1', novas);
    final db = _db;
    if (db != null && _s(trilha['id']).isNotEmpty) {
      try {
        await db.from('flashcards_decks').delete().eq('id', trilha['id']);
      } catch (erro, stack) { registrarErroEstudos(erro, stack, 'flashcards_prime_pagina'); }
    }
    if (mounted) setState(() => _trilhas = novas);
    atualizar();
  }

  void _decksPagina() => _pagina(
        'DECKS',
        'Buscar deck ou trilha',
        'flashcards-decks-busca',
        (busca, atualizar) {
          final termo = normalizarTextoBuscaEstudos(busca);
          bool combina(Map<String, dynamic> item) =>
              termo.isEmpty ||
              normalizarTextoBuscaEstudos(
                      '${_s(item['nome'])} ${_s(item['area'])} '
                      '${_s(item['tema'])} ${_s(item['descricao'])}')
                  .contains(termo);
          final trilhas = _trilhas.where(combina).toList();
          final decks = _decks.where(combina).toList();
          return ListView(padding: const EdgeInsets.all(16), children: [
            SizedBox(
              height: 54,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: _azul),
                onPressed: () => _criarDeck(atualizar),
                icon: const Icon(Icons.add),
                label: const Text('Criar Novo Deck',
                    style: TextStyle(fontWeight: FontWeight.w700)),
              ),
            ),
            const SizedBox(height: 16),
            if (trilhas.isNotEmpty) ...[
              const Text('Trilhas montadas',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              const Text(
                  'Guardadas neste aparelho e conferidas no banco dentro de Decks.',
                  style: TextStyle(color: corMutedTexto, fontSize: 12)),
              const SizedBox(height: 12),
              for (final t in trilhas)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                        color: corFundoPraticar,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                            color: _azul.withValues(alpha: .45))),
                    child: Row(children: [
                      const _IconeLucideFlashcards('decks',
                          tamanho: 26, cor: Color(0xFF60A5FA)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                  _s(t['nome']).isEmpty
                                      ? _s(t['area'])
                                      : _s(t['nome']),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w400)),
                              Text(
                                  '${_s(t['tema'])} · ${_i(t['cardsPorDia']) == 0 ? 20 : _i(t['cardsPorDia'])} cards/dia',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      color: corMutedTexto, fontSize: 12)),
                            ]),
                      ),
                      FilledButton(
                        style: FilledButton.styleFrom(backgroundColor: _azul),
                        onPressed: () async {
                          await _estudar(
                              FiltroFlashcardsPrime(
                                  area: _s(t['area']).isEmpty ||
                                          _s(t['area']) == 'Todas as Áreas'
                                      ? null
                                      : _s(t['area']),
                                  tema: _s(t['tema']).isEmpty ||
                                          _s(t['tema']) == 'Todos os Temas'
                                      ? null
                                      : _s(t['tema']),
                                  quantidade: _i(t['cardsPorDia']) == 0
                                      ? 20
                                      : _i(t['cardsPorDia'])),
                              rotulo: _s(t['nome']).isEmpty
                                  ? _s(t['area'])
                                  : _s(t['nome']));
                          atualizar();
                        },
                        child: const Text('Estudar'),
                      ),
                      IconButton(
                        tooltip: 'Apagar trilha montada',
                        onPressed: () => _apagarTrilhaMontada(t, atualizar),
                        icon: const Icon(Icons.delete_outline,
                            color: Color(0xFFFB7185)),
                      ),
                    ]),
                  ),
                ),
              const SizedBox(height: 8),
              const Text('Decks',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
              const SizedBox(height: 12),
            ],
            if (trilhas.isEmpty && decks.isEmpty)
              _vazio(
                termo.isEmpty
                    ? 'Nenhum deck criado ainda. Crie o primeiro no botão acima.'
                    : 'Nenhum deck ou trilha encontrado para essa busca.',
                icone: Icons.style_outlined,
              ),
            for (final d in decks)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                        color: corFundoPraticar,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: corBordaPraticar)),
                    child: Row(children: [
                      Container(
                        width: 14,
                        height: 44,
                        decoration: BoxDecoration(
                            color: Color(int.tryParse(
                                    _s(d['cor']).replaceFirst('#', '0xFF')) ??
                                0xFF3B82F6),
                            borderRadius: BorderRadius.circular(99)),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(_s(d['nome']),
                                  style: const TextStyle(
                                      fontSize: 16, fontWeight: FontWeight.w400)),
                              Text(
                                  [_s(d['area']).isEmpty ? _s(d['descricao']) : _s(d['area']), _s(d['tema'])]
                                      .where((e) => e.isNotEmpty)
                                      .join(' · '),
                                  style: const TextStyle(
                                      color: corMutedTexto, fontSize: 12)),
                            ]),
                      ),
                      FilledButton(
                        style: FilledButton.styleFrom(backgroundColor: _azul),
                        onPressed: () async {
                          await _estudar(
                              FiltroFlashcardsPrime(
                                  area: _s(d['area']).isEmpty
                                      ? null
                                      : _s(d['area']),
                                  tema: _s(d['tema']).isEmpty
                                      ? null
                                      : _s(d['tema'])),
                              rotulo: _s(d['nome']));
                          atualizar();
                        },
                        child: const Text('Estudar'),
                      ),
                      IconButton(
                        tooltip: 'Apagar deck',
                        onPressed: () async {
                          final novos =
                              _decks.where((e) => e['id'] != d['id']).toList();
                          await _salvarPrefs('flashcards_decks_locais_v1', novos);
                          final db = _db;
                          if (db != null && _s(d['id']).isNotEmpty) {
                            try {
                              await db
                                  .from('flashcards_decks')
                                  .delete()
                                  .eq('id', d['id']);
                            } catch (erro, stack) { registrarErroEstudos(erro, stack, 'flashcards_prime_pagina'); }
                          }
                          if (mounted) setState(() => _decks = novos);
                          atualizar();
                        },
                        icon: const Icon(Icons.delete_outline,
                            color: Color(0xFFFB7185)),
                      ),
                    ]),
                  ),
                ),
          ]);
        },
      );

  void _criarDeck(VoidCallback atualizar) {
    final nome = TextEditingController();
    String? area;
    var cor = '#3b82f6';
    _folha(StatefulBuilder(builder: (context, setLocal) {
      return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        _alca(),
        const Text('Criar Novo Deck',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
        const SizedBox(height: 16),
        TextField(
          controller: nome,
          decoration: const InputDecoration(
            hintText: 'Nome do deck',
            filled: true,
            fillColor: corFundoPraticar,
            border: OutlineInputBorder(
                borderRadius: BorderRadius.all(Radius.circular(16)),
                borderSide: BorderSide(color: corBordaPraticar)),
          ),
        ),
        const SizedBox(height: 16),
        Wrap(spacing: 8, runSpacing: 8, children: [
          ChipGrupoPraticarEstudos(
              rotulo: 'Todas as áreas',
              selecionado: area == null,
              cor: _azul,
              onTap: () => setLocal(() => area = null)),
          for (final a in _areas.take(18))
            ChipGrupoPraticarEstudos(
                rotulo: _nomeArea(a.nome),
                selecionado: area == a.nome,
                cor: _azul,
                onTap: () => setLocal(() => area = a.nome)),
        ]),
        const SizedBox(height: 16),
        Row(children: [
          for (final c in const [
            '#3b82f6', '#10b981', '#a855f7', '#f97316', '#ec4899', '#ef4444'
          ])
            Padding(
              padding: const EdgeInsets.only(right: 10),
              child: InkWell(
                onTap: () => setLocal(() => cor = c),
                child: CircleAvatar(
                  backgroundColor: Color(int.parse(c.replaceFirst('#', '0xFF'))),
                  child: cor == c
                      ? const Icon(Icons.check, color: Colors.white, size: 18)
                      : null,
                ),
              ),
            ),
        ]),
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          height: 54,
          child: FilledButton(
            style: FilledButton.styleFrom(backgroundColor: _azul),
            onPressed: () async {
              if (nome.text.trim().isEmpty) return;
              var deck = <String, dynamic>{
                'id': DateTime.now().millisecondsSinceEpoch.toString(),
                'nome': nome.text.trim(),
                'cor': cor,
                'area': area ?? '',
                'tema': '',
              };
              final db = _db;
              final uid = db?.auth.currentUser?.id;
              if (db != null && uid != null) {
                try {
                  final inserido = await db
                      .from('flashcards_decks')
                      .insert({
                        'nome': deck['nome'],
                        'descricao': area ?? '',
                        'filtros': {'area': area, 'cor': cor},
                        'total_cards': 0,
                        'user_id': uid,
                      })
                      .select()
                      .single();
                  deck = {...deck, ...Map<String, dynamic>.from(inserido)};
                } catch (erro, stack) { registrarErroEstudos(erro, stack, 'flashcards_prime_pagina'); }
              }
              final novos = [deck, ..._decks];
              await _salvarPrefs('flashcards_decks_locais_v1', novos);
              if (mounted) setState(() => _decks = novos);
              atualizar();
              if (context.mounted) Navigator.pop(context);
            },
            child: const Text('Criar deck',
                style: TextStyle(fontWeight: FontWeight.w400)),
          ),
        ),
      ]);
    }));
  }

  void _revisaoPagina() => _pagina(
        'REVISÃO',
        'Buscar tema para revisar',
        'flashcards-revisao-busca',
        (busca, atualizar) {
          final termo = normalizarTextoBuscaEstudos(busca);
          final criticos = [
            for (final t in _dash.criticos)
              if (termo.isEmpty ||
                  normalizarTextoBuscaEstudos(
                          '${_s(t['tema'])} ${_s(t['area'])}')
                      .contains(termo))
                t,
          ];
          return ListView(padding: const EdgeInsets.all(16), children: [
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [_azul, _azulEscuro]),
                  borderRadius: BorderRadius.circular(24)),
              child: Column(children: [
                const _IconeLucideFlashcards('revisao',
                    tamanho: 48, cor: Colors.white),
                const SizedBox(height: 12),
                Text(
                    _dash.revisar > 0
                        ? '${_fmt(_dash.revisar)} cards para revisar'
                        : 'Sua revisão está 100% em dia!',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 22, fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                const Text('Volte no que errou e fixe de vez.',
                    style: TextStyle(color: Colors.white70)),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: _azulEscuro),
                    onPressed: () async {
                      await _estudar(
                          const FiltroFlashcardsPrime(modo: 'revisar'),
                          rotulo: 'Revisão');
                      atualizar();
                    },
                    child: const Text('Revisar agora',
                        style: TextStyle(fontWeight: FontWeight.w700)),
                  ),
                ),
              ]),
            ),
            const SizedBox(height: 22),
            const Text('Temas críticos',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            if (criticos.isEmpty)
              _vazio(
                _dash.criticos.isEmpty
                    ? 'Nenhum tema crítico agora. Sua revisão está em dia.'
                    : 'Nenhum tema crítico encontrado para essa busca.',
                icone: Icons.replay_outlined,
              )
            else
              for (final t in criticos)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _linhaAcao(
                    Icons.warning_amber_outlined,
                    // Cor da materia do tema critico, regra 482.
                    corAreaFlashcard(_s(t['area'])),
                    _s(t['tema']),
                    '${_s(t['area'])} · ${_i(t['total'])} a revisar',
                    () async {
                      await _estudar(
                          FiltroFlashcardsPrime(
                              modo: 'revisar',
                              area: _s(t['area']).isEmpty
                                  ? null
                                  : _s(t['area']),
                              tema: _s(t['tema']).isEmpty
                                  ? null
                                  : _s(t['tema'])),
                          rotulo: _s(t['tema']));
                      atualizar();
                    },
                  ),
                ),
          ]);
        },
      );

  void _progressoPagina() => _pagina(
        'DESEMPENHO',
        'Buscar matéria',
        'flashcards-desempenho-busca',
        (busca, atualizar) {
          final termo = normalizarTextoBuscaEstudos(busca);
          final areas = [
            for (final area in _areas)
              if (termo.isEmpty ||
                  normalizarTextoBuscaEstudos(_nomeArea(area.nome))
                      .contains(termo))
                area,
          ];
          final ordenadas = [...areas]
            ..sort((a, b) => b.pct.compareTo(a.pct));
          final evolucao = _dash.atividade.length >= 30
              ? _dash.atividade.sublist(_dash.atividade.length - 30)
              : [
                  ...List<int>.filled(30 - _dash.atividade.length, 0),
                  ..._dash.atividade,
                ];
          return ListView(padding: const EdgeInsets.all(16), children: [
            DesempenhoGraficosEstudos(
              cor: _azul,
              pct: _dash.retencao,
              resumo: _dash.estudados == 0
                  ? 'Revise alguns cards para ver sua retenção aqui.'
                  : '${_dash.compreendidos} compreendidos em ${_dash.estudados} cards revisados.',
              metricas: [
                MetricaDesempenhoEstudos(
                    'Revisados', _fmt(_dash.estudados), Icons.layers_outlined),
                MetricaDesempenhoEstudos('Compreendidos',
                    _fmt(_dash.compreendidos), Icons.check_circle_outline),
                MetricaDesempenhoEstudos(
                    'Hoje', _fmt(_dash.hoje), Icons.calendar_today_outlined),
                MetricaDesempenhoEstudos('Sequência', '${_dash.streak} dias',
                    Icons.local_fire_department_outlined),
                MetricaDesempenhoEstudos(
                    'A revisar', _fmt(_dash.revisar), Icons.replay_outlined),
                MetricaDesempenhoEstudos('Retenção', '${_dash.retencao}%',
                    Icons.psychology_outlined),
              ],
              evolucao: evolucao,
              rotuloEvolucao: 'Cards por dia',
              tituloBarras: 'Progresso por matéria',
              barras: [
                for (final area in ordenadas)
                  BarraDesempenhoEstudos(
                    _nomeArea(area.nome),
                    area.pct,
                    area.total == 0
                        ? 'Contagem aguardando banco'
                        : '${area.revisadosEfetivos} de ${area.total} revisados, ${area.revisar} a revisar',
                  ),
              ],
              vazioBarras: _areas.isEmpty
                  ? 'Nenhuma matéria carregada ainda para mostrar o progresso.'
                  : 'Nenhuma matéria encontrada para essa busca.',
              certoRotulo: 'Compreendidos',
              certo: _dash.compreendidos,
              erradoRotulo: 'A revisar',
              errado: _dash.revisar,
            ),
            const SizedBox(height: 16),
            GradeCalorMotion(
              valores: [
                for (final v in evolucao)
                  evolucao.reduce((a, b) => a > b ? a : b) == 0
                      ? 0.0
                      : v / evolucao.reduce((a, b) => a > b ? a : b),
              ],
              linhas: 5,
              rotuloSemantico: 'Cards por dia nos últimos 30 dias',
            ),
            const SizedBox(height: 16),
            GraficoTendenciaMotion(
              valores: [for (final v in evolucao) v.toDouble()],
              cor: _azul,
              cabecalho: (contexto, i) => Text(
                'Dia ${i + 1}: ${evolucao[i]} cards',
                style: const TextStyle(color: Colors.white),
              ),
              rotuloSemantico: 'Evolução de cards por dia',
            ),
          ]);
        },
      );

  Widget _miniStat(String rotulo, String valor) => Expanded(
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 4),
          padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 6),
          decoration: BoxDecoration(
              color: corFundoPraticar,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: corBordaPraticar)),
          child: Column(children: [
            Text(valor,
                style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF60A5FA))),
            const SizedBox(height: 4),
            Text(rotulo,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 11, color: corMutedTexto)),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _fundo,
      appBar: AppBar(
        backgroundColor: _fundo,
        elevation: 0,
        leadingWidth: larguraLeadingBotaoVoltarEstudos,
        leading: leadingBotaoVoltarEstudos(onPressed: () => Navigator.of(context).maybePop()),
        title: const Text('FLASHCARDS',
            style: TextStyle(
                fontSize: 17, fontWeight: FontWeight.w700, letterSpacing: 2.4)),
        centerTitle: true,
        actions: const [SizedBox(width: larguraLeadingBotaoVoltarEstudos)],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1100),
          child: _categorias(),
        ),
      ),
    );
  }
}
