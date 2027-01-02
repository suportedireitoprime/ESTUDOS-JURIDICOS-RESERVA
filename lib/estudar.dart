// Estudar e Praticar, convertidos do Vacatio real (Estudar.tsx e
// Praticar.tsx). Arquivo novo, sem editar lib/estudo.dart.
//
// Decisoes do Mason preservadas:
// - Aprender fora do publico: este hub nao expoe Aprender nem aulas.
// - Praticar so para admin, igual ao real, que redireciona quem nao e
//   admin. Aqui a tela bloqueia sem expor conteudo e o item Praticar so
//   aparece no hub para admin.
// - Flashcards e questoes existentes entram por callbacks injetaveis.
//   Sem callback, o padrao abre TelaFlashcards e TelaQuestoes do
//   lib/estudo.dart ja existente.
// - Mapa Mental abre o seletor de lei e artigo de lib/estudos.dart e
//   Praticar navega para area, lei e sessao de lib/praticar.dart, com
//   o contexto da lei, igual as rotas reais.
import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_config.dart';
import 'conta_planos.dart';
import 'estudos.dart' show EstudosGateway, TelaSelecionarLeiMapaMentalVacatio;
import 'estudo.dart' show TelaFlashcards, TelaQuestoes;
import 'praticar.dart';

export 'praticar.dart'
    show
        AreaPraticarVacatio,
        LeiPraticarVacatio,
        areaDaLeiPraticar,
        areasPraticarVacatio;

/// Item do menu do Estudar real: Questoes, Flashcards e Mapa Mental.
class ItemEstudarVacatio {
  const ItemEstudarVacatio({
    required this.id,
    required this.rotulo,
    required this.descricao,
    required this.icone,
    required this.cor,
    required this.corFinal,
  });

  final String id;
  final String rotulo;
  final String descricao;
  final IconData icone;
  final Color cor;
  final Color corFinal;
}

const itensEstudarVacatio = <ItemEstudarVacatio>[
  ItemEstudarVacatio(
    id: 'questoes',
    rotulo: 'Questões',
    descricao: '6 tipos de questão por artigo',
    icone: Icons.gps_fixed_outlined,
    cor: Color(0xFFF43F5E),
    corFinal: Color(0xFFB91C1C),
  ),
  ItemEstudarVacatio(
    id: 'flashcards',
    rotulo: 'Flashcards',
    descricao: 'Cards com animação flip',
    icone: Icons.layers_outlined,
    cor: Color(0xFFF59E0B),
    corFinal: Color(0xFFEA580C),
  ),
  ItemEstudarVacatio(
    id: 'mapa_mental',
    rotulo: 'Mapa Mental',
    descricao: 'Visualização hierárquica',
    icone: Icons.hub_outlined,
    cor: Color(0xFF9333EA),
    corFinal: Color(0xFF581C87),
  ),
];

/// Descobre se a conta logada e admin, mesma regra do real: e-mail na
/// lista de administradores. Sem login ou sem chave, nao e admin.
Future<bool> ehAdminLogadoVacatio() async {
  if (supabaseAnonKeyVacatio.isEmpty) return false;
  try {
    final usuario = Supabase.instance.client.auth.currentUser;
    return ehEmailAdminVacatio(usuario?.email);
  } catch (_) {
    return false;
  }
}

/// Hub Estudar igual ao real: painel, menu de ferramentas e, somente
/// para admin, a entrada do Praticar. Aprender nao aparece aqui.
class TelaEstudarVacatio extends StatefulWidget {
  const TelaEstudarVacatio({
    super.key,
    this.onQuestoes,
    this.onFlashcards,
    this.onMapaMental,
    this.onDesempenho,
    this.onPraticar,
    this.verificarAdmin,
    this.estudosGateway,
    this.praticarGateway,
  });

  final VoidCallback? onQuestoes;
  final VoidCallback? onFlashcards;

  /// Sem callback abre o seletor de lei e artigo do Mapa Mental.
  final VoidCallback? onMapaMental;
  final VoidCallback? onDesempenho;
  final VoidCallback? onPraticar;

  /// Injecao para teste e integracao. Padrao: e-mail admin logado.
  final Future<bool> Function()? verificarAdmin;
  final EstudosGateway? estudosGateway;
  final PraticarGateway? praticarGateway;

  @override
  State<TelaEstudarVacatio> createState() => _TelaEstudarVacatioState();
}

class _TelaEstudarVacatioState extends State<TelaEstudarVacatio> {
  bool _admin = false;

  @override
  void initState() {
    super.initState();
    (widget.verificarAdmin ?? ehAdminLogadoVacatio)().then((admin) {
      if (mounted) setState(() => _admin = admin);
    }).catchError((_) {});
  }

  void _abrir(String id) {
    switch (id) {
      case 'questoes':
        if (widget.onQuestoes != null) {
          widget.onQuestoes!();
        } else {
          Navigator.push(
              context, MaterialPageRoute(builder: (_) => const TelaQuestoes()));
        }
      case 'flashcards':
        if (widget.onFlashcards != null) {
          widget.onFlashcards!();
        } else {
          Navigator.push(context,
              MaterialPageRoute(builder: (_) => const TelaFlashcards()));
        }
      case 'mapa_mental':
        if (widget.onMapaMental != null) {
          widget.onMapaMental!();
        } else {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => TelaSelecionarLeiMapaMentalVacatio(
                  gateway: widget.estudosGateway),
            ),
          );
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: corFundoConta,
      body: Column(
        children: [
          const CabecalhoAreaVacatio(
            titulo: 'Estudar',
            subtitulo:
                'Questões e flashcards por artigo',
            icone: Icons.school_outlined,
            cor: Color(0xFFBE123C),
          ),
          Expanded(
            child: ListView(
              padding:
                  const EdgeInsets.fromLTRB(margemConta, 16, margemConta, 32),
              children: [
                for (final item in itensEstudarVacatio) ...[
                  _ItemMenuEstudar(
                    icone: item.icone,
                    rotulo: item.rotulo,
                    descricao: item.descricao,
                    cor: item.cor,
                    corFinal: item.corFinal,
                    onTap: () => _abrir(item.id),
                  ),
                  const SizedBox(height: 8),
                ],
                if (widget.onDesempenho != null) ...[
                  _ItemMenuEstudar(
                    icone: Icons.bar_chart_outlined,
                    rotulo: 'Desempenho',
                    descricao: 'Seu progresso em questões e flashcards',
                    cor: const Color(0xFF0EA5E9),
                    onTap: widget.onDesempenho!,
                  ),
                  const SizedBox(height: 10),
                ],
                // Praticar so aparece para admin, igual ao real.
                if (_admin) ...[
                  const SizedBox(height: 8),
                  const Text(
                    'TESTE INTERNO',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.8,
                      color: corMutedTextoConta,
                    ),
                  ),
                  const SizedBox(height: 10),
                  _ItemMenuEstudar(
                    icone: Icons.gps_fixed_outlined,
                    rotulo: 'Praticar',
                    descricao: 'Tiro ao alvo na lei seca, só para admin',
                    cor: const Color(0xFFDC2626),
                    onTap: () {
                      if (widget.onPraticar != null) {
                        widget.onPraticar!();
                      } else {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => TelaPraticarVacatio(
                              verificarAdmin: widget.verificarAdmin,
                              gateway: widget.praticarGateway,
                            ),
                          ),
                        );
                      }
                    },
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ItemMenuEstudar extends StatelessWidget {
  const _ItemMenuEstudar({
    required this.icone,
    required this.rotulo,
    required this.descricao,
    required this.cor,
    this.corFinal,
    required this.onTap,
  });

  final IconData icone;
  final String rotulo;
  final String descricao;
  final Color cor;
  final Color? corFinal;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: corCardConta,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: corBordaConta),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [cor, corFinal ?? Color.lerp(cor, Colors.black, 0.35)!],
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icone, color: Colors.white, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      rotulo,
                      style: const TextStyle(
                        fontFamily: 'PlusJakartaSans',
                        fontSize: 14,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(descricao,
                        style: const TextStyle(
                            color: corMutedTextoConta, fontSize: 11)),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right,
                  color: corMutedTextoConta, size: 16),
            ],
          ),
        ),
      );
}

/// Praticar somente para admin, igual ao Praticar.tsx real, que manda
/// quem nao e admin de volta. Sem admin, nada do conteudo aparece.
class TelaPraticarVacatio extends StatefulWidget {
  const TelaPraticarVacatio({
    super.key,
    this.verificarAdmin,
    this.leisInjetadas,
    this.onAbrirLei,
    this.onAbrirArea,
    this.onSessaoAleatoria,
    this.gateway,
  });

  final Future<bool> Function()? verificarAdmin;

  /// Injecao para teste e integracao. Padrao: vade_mecum_leis do
  /// Supabase, com o mesmo cache local do real, praticar:leis:v1.
  final List<LeiPraticarVacatio>? leisInjetadas;
  final void Function(LeiPraticarVacatio lei)? onAbrirLei;
  final void Function(AreaPraticarVacatio area, List<LeiPraticarVacatio> leis)?
      onAbrirArea;
  final void Function(LeiPraticarVacatio lei)? onSessaoAleatoria;
  final PraticarGateway? gateway;

  @override
  State<TelaPraticarVacatio> createState() => _TelaPraticarVacatioState();
}

class _TelaPraticarVacatioState extends State<TelaPraticarVacatio> {
  bool? _admin;
  List<LeiPraticarVacatio> _leis = const [];
  bool _carregando = true;
  String _busca = '';

  @override
  void initState() {
    super.initState();
    _iniciar();
  }

  Future<void> _iniciar() async {
    final admin = await (widget.verificarAdmin ?? ehAdminLogadoVacatio)()
        .catchError((_) => false);
    if (!mounted) return;
    setState(() => _admin = admin);
    if (!admin) {
      setState(() => _carregando = false);
      return;
    }
    if (widget.leisInjetadas != null) {
      setState(() {
        _leis = widget.leisInjetadas!;
        _carregando = false;
      });
      return;
    }
    await _carregarLeis();
  }

  Future<void> _carregarLeis() async {
    final gateway = widget.gateway ?? SupabasePraticarGateway();
    final leis = await gateway.leis();
    if (!mounted) return;
    setState(() {
      _leis = leis;
      _carregando = false;
    });
  }

  void _abrirLei(LeiPraticarVacatio lei) {
    if (widget.onAbrirLei != null) {
      widget.onAbrirLei!(lei);
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => TelaPraticarLeiVacatio(
            leiSlug: lei.slugOuId,
            leiInjetada: lei,
            gateway: widget.gateway,
          ),
        ),
      );
    }
  }

  void _abrirArea(AreaPraticarVacatio area, List<LeiPraticarVacatio> leis) {
    if (widget.onAbrirArea != null) {
      widget.onAbrirArea!(area, leis);
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => TelaPraticarAreaVacatio(
            areaSlug: area.slug,
            leisInjetadas: _leis,
            gateway: widget.gateway,
          ),
        ),
      );
    }
  }

  void _aleatoria() {
    if (_leis.isEmpty) return;
    final lei = _leis[Random().nextInt(_leis.length)];
    if (widget.onSessaoAleatoria != null) {
      widget.onSessaoAleatoria!(lei);
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => TelaPraticarSessaoVacatio(
            leiSlug: lei.slugOuId,
            leiInjetada: lei,
            gateway: widget.gateway,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_admin == null) {
      return const Scaffold(
        backgroundColor: corFundoConta,
        body: Center(
          child: CircularProgressIndicator(color: corPrincipalConta),
        ),
      );
    }
    if (_admin == false) {
      return Scaffold(
        backgroundColor: corFundoConta,
        body: Column(
          children: [
            const CabecalhoAreaVacatio(
              titulo: 'Praticar',
              subtitulo: 'Tiro ao alvo na lei seca',
              icone: Icons.gps_fixed_outlined,
              cor: Color(0xFF991B1B),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(margemConta),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.lock_outline,
                        size: 40, color: corMutedTextoConta),
                    const SizedBox(height: 14),
                    const Text(
                      'O Praticar está em teste interno e ainda não foi '
                      'liberado para todos.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 15, height: 1.45),
                    ),
                    const SizedBox(height: 18),
                    OutlinedButton.icon(
                      onPressed: () => Navigator.maybePop(context),
                      icon: const Icon(Icons.arrow_back),
                      label: const Text('Voltar'),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    }

    final termo = _busca.trim().toLowerCase();
    final filtradas = termo.isEmpty
        ? _leis
        : _leis.where((l) => l.nome.toLowerCase().contains(termo)).toList();
    final porArea = <String, List<LeiPraticarVacatio>>{};
    for (final lei in _leis) {
      porArea.putIfAbsent(areaDaLeiPraticar(lei), () => []).add(lei);
    }

    return Scaffold(
      backgroundColor: corFundoConta,
      body: Column(
        children: [
          const CabecalhoAreaVacatio(
            titulo: 'Praticar',
            subtitulo: 'Tiro ao alvo na lei seca',
            icone: Icons.gps_fixed_outlined,
            cor: Color(0xFF991B1B),
          ),
          Expanded(
            child: ListView(
              padding:
                  const EdgeInsets.fromLTRB(margemConta, 16, margemConta, 32),
              children: [
                // Painel hero igual ao PraticarHeroPanel real.
                Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color(0xFFBE1818),
                        corVermelhoClaroPraticar,
                        Color(0xFFD93A1E),
                      ],
                      stops: [0, 0.55, 1],
                    ),
                    borderRadius: BorderRadius.all(Radius.circular(16)),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Stack(
                    children: [
                      Positioned(
                        right: -8,
                        bottom: 0,
                        width: 150,
                        child: Image.asset(
                          'assets/images/praticar/mira-arma.webp',
                          fit: BoxFit.contain,
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 20),
                        child: Column(
                          children: [
                            const Text('SEU PAINEL',
                                style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 2,
                                    color: Color(0xD9FFFFFF))),
                            const SizedBox(height: 4),
                            const Text('MIRE NA LEI SECA',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                    fontFamily: 'PlusJakartaSans',
                                    fontSize: 26,
                                    fontWeight: FontWeight.w900,
                                    color: Colors.white)),
                            const SizedBox(height: 4),
                            const SizedBox(
                              width: 240,
                              child: Text(
                                  'Tiro ao alvo nos artigos que caem de verdade.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w400,
                                      color: Color(0xE6FFFFFF))),
                            ),
                            const SizedBox(height: 16),
                            SizedBox(
                              width: 320,
                              child: Row(
                                children: [
                                  for (final (icone, valor, rotulo) in [
                                    (
                                      Icons.gps_fixed_outlined,
                                      _leis.length,
                                      'Leis'
                                    ),
                                    (
                                      Icons.emoji_events_outlined,
                                      0,
                                      'Dominados'
                                    ),
                                    (
                                      Icons.local_fire_department_outlined,
                                      0,
                                      'Streak'
                                    ),
                                  ])
                                    Expanded(
                                      child: Container(
                                        margin: const EdgeInsets.symmetric(
                                            horizontal: 4),
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 8, vertical: 8),
                                        decoration: BoxDecoration(
                                          color: const Color(0x40000000),
                                          borderRadius:
                                              BorderRadius.circular(12),
                                          border: Border.all(
                                              color: const Color(0x33FFFFFF)),
                                        ),
                                        child: Column(
                                          children: [
                                            Row(
                                              mainAxisAlignment:
                                                  MainAxisAlignment.center,
                                              children: [
                                                Icon(icone,
                                                    size: 14,
                                                    color: const Color(
                                                        0xE6FFFFFF)),
                                                const SizedBox(width: 4),
                                                Text('$valor',
                                                    style: const TextStyle(
                                                        fontFamily:
                                                            'PlusJakartaSans',
                                                        fontSize: 18,
                                                        fontWeight:
                                                            FontWeight.w700,
                                                        color: Colors.white)),
                                              ],
                                            ),
                                            const SizedBox(height: 4),
                                            Text(rotulo.toUpperCase(),
                                                style: const TextStyle(
                                                    fontSize: 10,
                                                    fontWeight: FontWeight.w600,
                                                    letterSpacing: 0.8,
                                                    color: Color(0xBFFFFFFF))),
                                          ],
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 16),
                            FilledButton.icon(
                              onPressed: _leis.isEmpty ? null : _aleatoria,
                              icon: const Icon(Icons.gps_fixed_outlined,
                                  size: 16),
                              label: const Text('Sessão aleatória'),
                              style: FilledButton.styleFrom(
                                backgroundColor: const Color(0xF2FFFFFF),
                                foregroundColor: const Color(0xFFB91C1C),
                                minimumSize: const Size(0, 40),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(99)),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  onChanged: (v) => setState(() => _busca = v),
                  decoration: const InputDecoration(
                    hintText: 'Pesquisar lei ou código...',
                    prefixIcon: Icon(Icons.search),
                  ),
                ),
                const SizedBox(height: 16),
                if (_carregando)
                  const Center(
                    child: CircularProgressIndicator(color: corPrincipalConta),
                  )
                else if (termo.isNotEmpty) ...[
                  for (final lei in filtradas)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: InkWell(
                        onTap: () => _abrirLei(lei),
                        borderRadius: BorderRadius.circular(14),
                        child: CartaoVacatio(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 14),
                          child: Row(
                            children: [
                              const Icon(Icons.gps_fixed_outlined,
                                  color: Color(0xFFEF4444), size: 20),
                              const SizedBox(width: 12),
                              Expanded(child: Text(lei.nome)),
                              const Icon(Icons.chevron_right,
                                  color: corMutedTextoConta),
                            ],
                          ),
                        ),
                      ),
                    ),
                  if (filtradas.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 24),
                      child: Center(
                        child: Text('Nada encontrado.',
                            style: TextStyle(color: corMutedTextoConta)),
                      ),
                    ),
                ] else ...[
                  const Text(
                    'POR ÁREA DO DIREITO',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.8,
                      color: corMutedTextoConta,
                    ),
                  ),
                  const SizedBox(height: 12),
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 0.8,
                    children: [
                      for (final area in areasPraticarVacatio)
                        if ((porArea[area.slug] ?? const []).isNotEmpty)
                          InkWell(
                            onTap: () => _abrirArea(area, porArea[area.slug]!),
                            borderRadius: BorderRadius.circular(16),
                            child: Container(
                              decoration: BoxDecoration(
                                color: area.cor,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: corBordaConta),
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  Image.asset(area.capa,
                                      fit: BoxFit.cover,
                                      opacity:
                                          const AlwaysStoppedAnimation(0.4)),
                                  const DecoratedBox(
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.bottomCenter,
                                        end: Alignment.topCenter,
                                        colors: [
                                          Color(0xCC000000),
                                          Color(0x4D000000),
                                          Colors.transparent,
                                        ],
                                      ),
                                    ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.all(12),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisAlignment: MainAxisAlignment.end,
                                      children: [
                                        // Regra 701: nome em 1 linha.
                                        FittedBox(
                                          fit: BoxFit.scaleDown,
                                          alignment: Alignment.centerLeft,
                                          child: Text(
                                            area.nome,
                                            maxLines: 1,
                                            softWrap: false,
                                            style: const TextStyle(
                                              fontFamily: 'PlusJakartaSans',
                                              fontSize: 14,
                                              fontWeight: FontWeight.w400,
                                              color: Colors.white,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          '${porArea[area.slug]!.length} '
                                          '${porArea[area.slug]!.length == 1 ? 'lei' : 'leis'}',
                                          style: const TextStyle(
                                              color: Color(0xD9FFFFFF),
                                              fontSize: 11,
                                              fontWeight: FontWeight.w400),
                                        ),
                                        const SizedBox(height: 8),
                                        Container(
                                          height: 6,
                                          decoration: BoxDecoration(
                                            color: const Color(0x33FFFFFF),
                                            borderRadius:
                                                BorderRadius.circular(99),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
