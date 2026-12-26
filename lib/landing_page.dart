// Landing page 100% igual a do Vacatio (src/pages/Landing.tsx),
// ordem de Mason em 2026-12-23: mesma estrutura, mesma ordem de
// secoes, mesmos textos, design e mecanica. Unicas trocas: nome
// Vacatio vira Estudos Juridicos, logo do Estudos e planos do
// Estudos (Mensal R$ 29,90, Anual R$ 99,90, Vitalicio R$ 149,90)
// na mesma estrutura de planos do Vacatio. Nenhuma funcao abre
// sem login: os botoes so chamam onIniciarJornada e onEntrar.
import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'motion_cenas_estudos.dart';
import 'precos_planos_estudos.dart';

// Tokens do Vacatio (index.css): foreground hsl(0 0% 98%),
// primary hsl(348 80% 50%), secondary hsl(0 0% 18%), muted
// hsl(0 0% 14%), muted-foreground hsl(0 0% 62%), border
// hsl(0 0% 20%). Fundo e card seguem o cinza global do Estudos
// (regras 94, 176 e 353 de Mason): pagina 0xFF181819 e card
// 0xFF2E3036, nunca o quase preto do Vacatio web.
const _fundo = Color(0xFF181819);
const _texto = Color(0xFFFAFAFA);
const _card = Color(0xFF2E3036);
const _primaria = Color(0xFFE61942);
const _primariaClara = Color(0xFFEB4768);
const _secundaria = Color(0xFF2E2E2E);
const _mutedTexto = Color(0xFF9E9E9E);
const _borda = Color(0xFF333333);
const _rosaTag = Color(0xFFF65A79); // hsl(348 90% 66%)
const _gradiente1 = Color(0xFFB12F40); // hsl(352 58% 44%)
const _gradiente2 = Color(0xFFC11538); // hsl(348 80% 42%)

const _logo = 'assets/images/logo-estudos-juridicos.webp';
const _imgTribunal = 'assets/images/landing/auth-courtroom-scene.webp';
const _imgTrabalho = 'assets/images/landing/direito-do-trabalho.webp';
const _imgLeiGrifada = 'assets/images/landing/landing-lei-grifada.webp';
const _imgEstudoApp = 'assets/images/landing/landing-estudo-app.webp';
const _imgVideoaulas = 'assets/images/landing/landing-videoaulas.webp';
const _imgBrasao = 'assets/images/brasao-republica.webp';

const _palavrasRotativas = [
  'COMENTADA',
  'NARRADA',
  'GRIFADA',
  'EXPLICADA',
  'NA SUA MÃO',
];

const _brasoesCargos = <(String, String)>[
  ('assets/images/landing/cargos/policia-federal.webp', 'Polícia Federal'),
  (
    'assets/images/landing/cargos/policia-rodoviaria-federal.webp',
    'Polícia Rodoviária Federal',
  ),
  ('assets/images/landing/cargos/policia-civil-df.webp', 'Polícia Civil DF'),
  (
    'assets/images/landing/cargos/policia-militar-sp.webp',
    'Polícia Militar SP',
  ),
  ('assets/images/landing/cargos/policia-civil-ce.webp', 'Polícia Civil CE'),
  ('assets/images/landing/cargos/policia-civil-ma.webp', 'Polícia Civil MA'),
  ('assets/images/landing/cargos/policia-penal-rs.webp', 'Polícia Penal RS'),
];

const _tagsHero = <(String, String)>[
  ('CF/1988', 'Constituição Federal'),
  ('DL 2.848/1940', 'Código Penal'),
  ('DL 3.689/1941', 'CPP'),
  ('DL 5.452/1943', 'CLT'),
  ('Lei 10.406/2002', 'Código Civil'),
  ('Lei 13.105/2015', 'CPC'),
  ('Lei 8.078/1990', 'CDC'),
  ('Lei 8.069/1990', 'ECA'),
  ('Lei 11.340/2006', 'Maria da Penha'),
  ('Lei 5.172/1966', 'CTN'),
  ('Lei 11.343/2006', 'Lei de Drogas'),
  ('Lei 7.210/1984', 'LEP'),
  ('Lei 8.906/1994', 'Estatuto da OAB'),
  ('Lei 9.099/1995', 'Juizados Especiais'),
  ('Lei 9.503/1997', 'CTB'),
  ('Lei 12.965/2014', 'Marco Civil'),
  ('Lei 13.709/2018', 'LGPD'),
  ('Lei 8.112/1990', 'RJU'),
  ('Lei 14.133/2021', 'Nova Licitações'),
  ('Lei 8.666/1993', 'Licitações'),
  ('Lei 9.784/1999', 'Proc. Administrativo'),
  ('Lei 9.605/1998', 'Crimes Ambientais'),
  ('Lei 12.850/2013', 'Org. Criminosas'),
  ('Lei 8.429/1992', 'Improbidade'),
  ('Lei 14.230/2021', 'Nova Improbidade'),
  ('Lei 12.527/2011', 'LAI'),
  ('Lei 10.257/2001', 'Estatuto da Cidade'),
  ('Lei 10.741/2003', 'Estatuto do Idoso'),
  ('Lei 13.146/2015', 'Estatuto da PCD'),
  ('Lei 12.288/2010', 'Igualdade Racial'),
  ('Lei 11.101/2005', 'Recuperação Judicial'),
  ('Lei 9.279/1996', 'Propriedade Industrial'),
  ('Lei 9.610/1998', 'Direitos Autorais'),
  ('Lei 8.245/1991', 'Locações'),
  ('Lei 6.404/1976', 'S.A.'),
  ('Lei 4.737/1965', 'Código Eleitoral'),
  ('Lei 9.504/1997', 'Lei das Eleições'),
  ('Lei 8.213/1991', 'Previdência'),
  ('Lei 8.080/1990', 'SUS'),
  ('Lei 9.394/1996', 'LDB'),
  ('Lei 13.467/2017', 'Reforma Trabalhista'),
  ('Lei 13.964/2019', 'Pacote Anticrime'),
  ('Lei 12.318/2010', 'Alienação Parental'),
  ('Lei 11.419/2006', 'Proc. Eletrônico'),
  ('Lei 13.869/2019', 'Abuso de Autoridade'),
  ('Lei 12.846/2013', 'Anticorrupção'),
  ('Lei 8.137/1990', 'Crimes Tributários'),
  ('Lei 9.296/1996', 'Interceptações'),
  ('Lei 11.417/2006', 'Súmula Vinculante'),
  ('Lei 13.140/2015', 'Mediação'),
];

TextStyle _display(double tamanho, {Color cor = _texto, double altura = 1}) =>
    TextStyle(
      fontFamily: 'PlusJakartaSans',
      fontSize: tamanho,
      height: altura,
      fontWeight: FontWeight.w600,
      letterSpacing: -0.01 * tamanho,
      color: cor,
    );

TextStyle _corpo(
  double tamanho, {
  Color cor = _texto,
  FontWeight peso = FontWeight.w400,
  double? altura,
}) => TextStyle(
  fontFamily: 'Barlow',
  fontSize: tamanho,
  height: altura,
  fontWeight: peso,
  color: cor,
);

/// Landing publica de apresentacao, espelho da landing do Vacatio.
/// Ela nao abre funcao nenhuma: Iniciar jornada, Comecar agora,
/// Assinar e Entrar apenas chamam o fluxo de conta existente.
class TelaLandingPageEstudos extends StatefulWidget {
  const TelaLandingPageEstudos({
    super.key,
    required this.onIniciarJornada,
    required this.onEntrar,
  });

  final VoidCallback onIniciarJornada;
  final VoidCallback onEntrar;

  @override
  State<TelaLandingPageEstudos> createState() => _TelaLandingPageEstudosState();
}

class _TelaLandingPageEstudosState extends State<TelaLandingPageEstudos> {
  final _rolagem = ScrollController();
  final _chaveRecursos = GlobalKey();
  final _chaveComoFunciona = GlobalKey();
  final _chavePlanos = GlobalKey();
  final _chaveFaq = GlobalKey();
  bool _rolou = false;

  @override
  void initState() {
    super.initState();
    _rolagem.addListener(() {
      final rolou = _rolagem.offset > 20;
      if (rolou != _rolou && mounted) setState(() => _rolou = rolou);
    });
  }

  @override
  void dispose() {
    _rolagem.dispose();
    super.dispose();
  }

  void _irPara(GlobalKey chave) {
    final contexto = chave.currentContext;
    if (contexto == null) return;
    Scrollable.ensureVisible(
      contexto,
      duration: const Duration(milliseconds: 600),
      curve: Curves.easeInOut,
      alignment: 0.02,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: const ValueKey('landing-page'),
      backgroundColor: _fundo,
      body: Stack(
        children: [
          SingleChildScrollView(
            controller: _rolagem,
            physics: const ClampingScrollPhysics(),
            child: Column(
              children: [
                _Hero(
                  onIniciarJornada: widget.onIniciarJornada,
                  onVerRecursos: () => _irPara(_chaveRecursos),
                ),
                const _StatsTicker(),
                _FeatureVadeMecum(chave: _chaveRecursos),
                const _FeatureIA(),
                const _FeatureBiblioteca(),
                const _FeatureVideoaulas(),
                const _FeatureRadar(),
                const _FeatureNarracao(),
                _HowItWorks(chave: _chaveComoFunciona),
                const _Testimonials(),
                _Pricing(
                  chave: _chavePlanos,
                  onIniciarJornada: widget.onIniciarJornada,
                ),
                _Faq(chave: _chaveFaq),
                _FinalCta(onIniciarJornada: widget.onIniciarJornada),
                _Footer(
                  onEntrar: widget.onEntrar,
                  onRecursos: () => _irPara(_chaveRecursos),
                  onPlanos: () => _irPara(_chavePlanos),
                  onFaq: () => _irPara(_chaveFaq),
                  onTermos: () =>
                      Navigator.of(context).pushNamed('/termos'),
                  onPrivacidade: () =>
                      Navigator.of(context).pushNamed('/privacidade'),
                ),
              ],
            ),
          ),
          _TopBar(
            rolou: _rolou,
            onIniciarJornada: widget.onIniciarJornada,
            onRecursos: () => _irPara(_chaveRecursos),
            onComoFunciona: () => _irPara(_chaveComoFunciona),
            onPlanos: () => _irPara(_chavePlanos),
            onFaq: () => _irPara(_chaveFaq),
          ),
        ],
      ),
    );
  }
}

/// Barra fixa do topo: transparente, ao rolar mais de 20px ganha
/// fundo translucido com blur e borda inferior vermelha.
class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.rolou,
    required this.onIniciarJornada,
    required this.onRecursos,
    required this.onComoFunciona,
    required this.onPlanos,
    required this.onFaq,
  });

  final bool rolou;
  final VoidCallback onIniciarJornada;
  final VoidCallback onRecursos;
  final VoidCallback onComoFunciona;
  final VoidCallback onPlanos;
  final VoidCallback onFaq;

  @override
  Widget build(BuildContext context) {
    final largura = MediaQuery.sizeOf(context).width;
    final desktop = largura >= 1024;
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        decoration: BoxDecoration(
          color: rolou ? _fundo.withValues(alpha: 0.85) : Colors.transparent,
          border: rolou
              ? Border(
                  bottom: BorderSide(color: _primaria.withValues(alpha: 0.2)),
                )
              : null,
        ),
        child: SafeArea(
          bottom: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1152),
              child: SizedBox(
                width: double.infinity,
                height: 64,
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: desktop ? 32 : 16),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: Image.asset(
                          _logo,
                          width: 36,
                          height: 36,
                          fit: BoxFit.cover,
                          cacheWidth: 108,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'ESTUDOS JURÍDICOS',
                                style: _display(desktop ? 24 : 19),
                              ),
                              Text(
                                'VADE MECUM 2026',
                                style: _corpo(
                                  desktop ? 12 : 10,
                                  cor: Colors.white.withValues(alpha: 0.8),
                                ).copyWith(letterSpacing: 2.16),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const Spacer(),
                      if (desktop) ...[
                        _LinkTopo(texto: 'Recursos', onTap: onRecursos),
                        const SizedBox(width: 32),
                        _LinkTopo(
                          texto: 'Como funciona',
                          onTap: onComoFunciona,
                        ),
                        const SizedBox(width: 32),
                        _LinkTopo(texto: 'Planos', onTap: onPlanos),
                        const SizedBox(width: 32),
                        _LinkTopo(texto: 'FAQ', onTap: onFaq),
                        const SizedBox(width: 32),
                        _BotaoPrimario(
                          texto: 'COMEÇAR AGORA',
                          tamanho: 16,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 8,
                          ),
                          raio: 6,
                          onPressed: onIniciarJornada,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LinkTopo extends StatefulWidget {
  const _LinkTopo({required this.texto, required this.onTap});
  final String texto;
  final VoidCallback onTap;

  @override
  State<_LinkTopo> createState() => _LinkTopoState();
}

class _LinkTopoState extends State<_LinkTopo> {
  bool _sobre = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _sobre = true),
      onExit: (_) => setState(() => _sobre = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: Text(
          widget.texto,
          style: _corpo(14, cor: _sobre ? _primaria : _mutedTexto),
        ),
      ),
    );
  }
}

class _BotaoPrimario extends StatefulWidget {
  const _BotaoPrimario({
    required this.texto,
    required this.onPressed,
    this.tamanho = 18,
    this.padding = const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
    this.raio = 12,
    this.iconeSeta = false,
    this.gradiente = false,
    this.brilho = false,
    this.chave,
  });

  final String texto;
  final VoidCallback onPressed;
  final double tamanho;
  final EdgeInsets padding;
  final double raio;
  final bool iconeSeta;
  final bool gradiente;
  final bool brilho;
  final Key? chave;

  @override
  State<_BotaoPrimario> createState() => _BotaoPrimarioState();
}

class _BotaoPrimarioState extends State<_BotaoPrimario>
    with SingleTickerProviderStateMixin {
  bool _sobre = false;
  bool _pressionado = false;
  late final AnimationController _brilhoControle;

  @override
  void initState() {
    super.initState();
    _brilhoControle = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.brilho && !MediaQuery.disableAnimationsOf(context)) {
      if (!_brilhoControle.isAnimating) _brilhoControle.repeat();
    } else {
      _brilhoControle.stop();
    }
  }

  @override
  void dispose() {
    _brilhoControle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final conteudo = Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Flexible(
          child: Text(
            widget.texto,
            textAlign: TextAlign.center,
            style: _display(
              widget.tamanho,
              cor: Colors.white,
            ).copyWith(letterSpacing: 0.4),
          ),
        ),
        if (widget.iconeSeta) ...[
          const SizedBox(width: 8),
          AnimatedSlide(
            offset: _sobre ? const Offset(0.2, 0) : Offset.zero,
            duration: const Duration(milliseconds: 200),
            child: const Icon(
              Icons.arrow_forward,
              color: Colors.white,
              size: 20,
            ),
          ),
        ],
      ],
    );
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _sobre = true),
      onExit: (_) => setState(() => _sobre = false),
      child: GestureDetector(
        key: widget.chave,
        onTap: widget.onPressed,
        onTapDown: (_) => setState(() => _pressionado = true),
        onTapUp: (_) => setState(() => _pressionado = false),
        onTapCancel: () => setState(() => _pressionado = false),
        child: AnimatedScale(
          scale: _pressionado ? 0.95 : 1,
          duration: const Duration(milliseconds: 150),
          child: Container(
            padding: widget.padding,
            decoration: BoxDecoration(
              color: widget.gradiente
                  ? null
                  : (_sobre ? _primariaClara : _primaria),
              gradient: widget.gradiente
                  ? const LinearGradient(colors: [_gradiente1, _gradiente2])
                  : null,
              borderRadius: BorderRadius.circular(widget.raio),
              boxShadow: [
                BoxShadow(
                  color: _primaria.withValues(alpha: 0.45),
                  blurRadius: 40,
                  offset: const Offset(0, 12),
                ),
              ],
            ),
            child: widget.brilho
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(widget.raio),
                    child: Stack(
                      children: [
                        conteudo,
                        Positioned.fill(
                          child: AnimatedBuilder(
                            animation: _brilhoControle,
                            builder: (context, _) {
                              final v = _brilhoControle.value;
                              return Align(
                                alignment: Alignment(-1.6 + v * 3.2, 0),
                                child: Transform.rotate(
                                  angle: -0.31,
                                  child: Container(
                                    width: 60,
                                    height: 120,
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        colors: [
                                          Colors.transparent,
                                          Colors.white.withValues(alpha: 0.45),
                                          Colors.transparent,
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  )
                : conteudo,
          ),
        ),
      ),
    );
  }
}

/// Fita listrada vermelha e preta (hazard-tape do Vacatio).
class _FitaListrada extends StatelessWidget {
  const _FitaListrada({this.altura = 12});
  final double altura;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: altura,
      width: double.infinity,
      child: CustomPaint(painter: _PintorFita()),
    );
  }
}

class _PintorFita extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFF0A0A0A),
    );
    final tinta = Paint()..color = _primaria.withValues(alpha: 0.9);
    for (double x = -size.height; x < size.width; x += 28) {
      final caminho = Path()
        ..moveTo(x, size.height)
        ..lineTo(x + size.height, 0)
        ..lineTo(x + size.height + 14, 0)
        ..lineTo(x + 14, size.height)
        ..close();
      canvas.drawPath(caminho, tinta);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Icones juridicos flutuando ao redor do hero, opacidade e
/// deslocamento em ciclo, como o LegalIconsBackdrop do Vacatio.
class _LegalIconsBackdrop extends StatefulWidget {
  const _LegalIconsBackdrop();

  @override
  State<_LegalIconsBackdrop> createState() => _LegalIconsBackdropState();
}

class _LegalIconsBackdropState extends State<_LegalIconsBackdrop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controle;

  @override
  void initState() {
    super.initState();
    _controle = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controle.stop();
    } else if (!_controle.isAnimating) {
      _controle.repeat();
    }
  }

  @override
  void dispose() {
    _controle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final desktop = MediaQuery.sizeOf(context).width >= 1024;
    // (icone, esquerda frac, topo frac, tamanho, fase)
    final icones = <(IconData, double, double, double, double)>[
      (Icons.balance, 0.05, 0.08, desktop ? 128 : 64, 0),
      (Icons.scale, 0.84, 0.10, desktop ? 112 : 56, 0.13),
      (Icons.gavel, 0.03, 0.45, desktop ? 96 : 56, 0.23),
      (Icons.account_balance, 0.88, 0.42, desktop ? 80 : 48, 0.33),
      (Icons.emoji_events, 0.08, 0.78, desktop ? 112 : 64, 0.08),
      (Icons.menu_book, 0.82, 0.76, desktop ? 112 : 64, 0.3),
      if (desktop) (Icons.edit_note, 0.42, 0.64, 64, 0.42),
      (Icons.shield, 0.47, 0.04, desktop ? 80 : 56, 0.2),
    ];
    return IgnorePointer(
      child: LayoutBuilder(
        builder: (context, limites) {
          return AnimatedBuilder(
            animation: _controle,
            builder: (context, _) {
              return Stack(
                children: [
                  for (final icone in icones)
                    Positioned(
                      left: limites.maxWidth * icone.$2,
                      top:
                          limites.maxHeight * icone.$3 +
                          math.sin((_controle.value + icone.$5) * 2 * math.pi) *
                              -5,
                      child: Opacity(
                        opacity:
                            0.15 +
                            0.2 *
                                (0.5 +
                                    0.5 *
                                        math.sin(
                                          (_controle.value + icone.$5) *
                                              2 *
                                              math.pi,
                                        )),
                        child: Icon(
                          icone.$1,
                          size: icone.$4,
                          color: _primaria.withValues(alpha: 0.7),
                        ),
                      ),
                    ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

/// Palavra rotativa do hero: troca a cada 2200ms, sobe com fade.
class _PalavraRotativa extends StatefulWidget {
  const _PalavraRotativa({required this.estilo});
  final TextStyle estilo;

  @override
  State<_PalavraRotativa> createState() => _PalavraRotativaState();
}

class _PalavraRotativaState extends State<_PalavraRotativa> {
  int _indice = 0;
  Timer? _timer;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _timer?.cancel();
    if (!MediaQuery.disableAnimationsOf(context)) {
      _timer = Timer.periodic(const Duration(milliseconds: 2200), (_) {
        if (mounted) {
          setState(() => _indice = (_indice + 1) % _palavrasRotativas.length);
        }
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palavra = _palavrasRotativas[_indice];
    return SizedBox(
      height: (widget.estilo.fontSize ?? 40) * 1.02,
      child: ClipRect(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 500),
          switchInCurve: const Cubic(0.2, 0.8, 0.2, 1),
          switchOutCurve: const Cubic(0.2, 0.8, 0.2, 1),
          transitionBuilder: (filho, animacao) {
            final entrando = filho.key == ValueKey(palavra);
            return SlideTransition(
              position: Tween<Offset>(
                begin: Offset(0, entrando ? 1 : -1),
                end: Offset.zero,
              ).animate(animacao),
              child: FadeTransition(opacity: animacao, child: filho),
            );
          },
          child: Text(
            palavra,
            key: ValueKey(palavra),
            textAlign: TextAlign.center,
            style: widget.estilo.copyWith(
              color: _primaria,
              shadows: [
                Shadow(
                  color: _primaria.withValues(alpha: 0.7),
                  blurRadius: 14,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Letreiro infinito: o conteudo repetido desliza sem parar.
/// fracao e quanto da largura total anda por ciclo (1/2 ou 1/3).
class _Letreiro extends StatefulWidget {
  const _Letreiro({
    required this.filhos,
    required this.duracao,
    required this.fracao,
    required this.altura,
  });

  final List<Widget> filhos;
  final Duration duracao;
  final double fracao;
  final double altura;

  @override
  State<_Letreiro> createState() => _LetreiroState();
}

class _LetreiroState extends State<_Letreiro>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controle;
  final _chaveFila = GlobalKey();
  double _larguraFila = 0;

  @override
  void initState() {
    super.initState();
    _controle = AnimationController(vsync: this, duration: widget.duracao);
    WidgetsBinding.instance.addPostFrameCallback((_) => _medir());
  }

  void _medir() {
    final caixa = _chaveFila.currentContext?.findRenderObject() as RenderBox?;
    if (caixa != null && caixa.hasSize && mounted) {
      setState(() => _larguraFila = caixa.size.width);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controle.stop();
    } else if (!_controle.isAnimating) {
      _controle.repeat();
    }
  }

  @override
  void dispose() {
    _controle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: widget.altura,
      child: ClipRect(
        child: OverflowBox(
          alignment: Alignment.centerLeft,
          minWidth: 0,
          maxWidth: double.infinity,
          child: AnimatedBuilder(
            animation: _controle,
            builder: (context, filho) {
              return Transform.translate(
                offset: Offset(
                  -_larguraFila * widget.fracao * _controle.value,
                  0,
                ),
                child: filho,
              );
            },
            child: Row(
              key: _chaveFila,
              mainAxisSize: MainAxisSize.min,
              children: widget.filhos,
            ),
          ),
        ),
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.onIniciarJornada, required this.onVerRecursos});
  final VoidCallback onIniciarJornada;
  final VoidCallback onVerRecursos;

  @override
  Widget build(BuildContext context) {
    final tamanho = MediaQuery.sizeOf(context);
    if (tamanho.width >= 1024) {
      return _HeroDesktop(
        altura: tamanho.height,
        onIniciarJornada: onIniciarJornada,
        onVerRecursos: onVerRecursos,
      );
    }
    return _HeroMobile(
      alturaTela: tamanho.height,
      onIniciarJornada: onIniciarJornada,
    );
  }
}

class _HeroDesktop extends StatelessWidget {
  const _HeroDesktop({
    required this.altura,
    required this.onIniciarJornada,
    required this.onVerRecursos,
  });

  final double altura;
  final VoidCallback onIniciarJornada;
  final VoidCallback onVerRecursos;

  @override
  Widget build(BuildContext context) {
    final largura = MediaQuery.sizeOf(context).width;
    final painel = largura * (largura >= 1280 ? 0.40 : 0.42);
    final titulo = altura < 760 ? 56.0 : (largura >= 1280 ? 68.0 : 60.0);
    return Container(
      constraints: BoxConstraints(minHeight: altura),
      color: Colors.black,
      child: Stack(
        children: [
          Positioned(
            left: 0,
            top: 64,
            bottom: 0,
            width: painel,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.asset(_imgLeiGrifada, fit: BoxFit.cover, alignment: Alignment.centerLeft, cacheWidth: 880),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [
                        Color(0xF2000000),
                        Color(0x4D000000),
                        Color(0x99000000),
                      ],
                      stops: [0, 0.55, 1],
                    ),
                  ),
                ),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                      colors: [
                        Color(0x80000000),
                        Color(0xB3000000),
                        Colors.black,
                      ],
                      stops: [0, 0.55, 1],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            right: 0,
            top: 64,
            bottom: 0,
            width: painel,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.asset(_imgEstudoApp, fit: BoxFit.cover, alignment: Alignment.centerRight, cacheWidth: 880),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [
                        Color(0xF2000000),
                        Color(0x4D000000),
                        Color(0x99000000),
                      ],
                      stops: [0, 0.55, 1],
                    ),
                  ),
                ),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.centerRight,
                      end: Alignment.centerLeft,
                      colors: [
                        Color(0x80000000),
                        Color(0xB3000000),
                        Colors.black,
                      ],
                      stops: [0, 0.55, 1],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Positioned.fill(child: _LegalIconsBackdrop()),
          Padding(
            padding: const EdgeInsets.only(top: 64, bottom: 12),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: altura - 76),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 672),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: _primaria.withValues(alpha: 0.5),
                                  width: 2,
                                ),
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(6),
                                child: Image.asset(
                                  _logo,
                                  width: 44,
                                  height: 44,
                                  fit: BoxFit.cover,
                                  cacheWidth: 132,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Container(
                              width: 80,
                              height: 1,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    _primaria.withValues(alpha: 0.6),
                                    Colors.transparent,
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Text(
                              'EST. 2026',
                              style: _corpo(
                                10,
                                cor: _rosaTag,
                              ).copyWith(letterSpacing: 3),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'TODAS AS LEIS',
                          textAlign: TextAlign.center,
                          style: _display(titulo, altura: 0.9),
                        ),
                        Text(
                          'DO BRASIL',
                          textAlign: TextAlign.center,
                          style: _display(titulo, altura: 0.9),
                        ),
                        _PalavraRotativa(estilo: _display(titulo, altura: 0.9)),
                        const SizedBox(height: 16),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 512),
                          child: Text.rich(
                            TextSpan(
                              children: [
                                TextSpan(
                                  text: 'Comentada, narrada e sempre atualizada para você dominar o direito onde estiver.',
                                  style: _corpo(
                                    largura >= 1280 ? 20 : 18,
                                    peso: FontWeight.w400,
                                    altura: 1.35,
                                  ),
                                ),
                                TextSpan(
                                  text:
                                      ' Consulte, estude e tire dúvidas com a ',
                                  style: _corpo(
                                    largura >= 1280 ? 20 : 18,
                                    cor: Colors.white.withValues(alpha: 0.85),
                                    altura: 1.35,
                                  ),
                                ),
                                TextSpan(
                                  text: 'IA Jurídica',
                                  style: _corpo(
                                    largura >= 1280 ? 20 : 18,
                                    cor: _primaria,
                                    peso: FontWeight.w400,
                                    altura: 1.35,
                                  ),
                                ),
                                TextSpan(
                                  text: ' 24/7.',
                                  style: _corpo(
                                    largura >= 1280 ? 20 : 18,
                                    cor: Colors.white.withValues(alpha: 0.85),
                                    altura: 1.35,
                                  ),
                                ),
                              ],
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                        const SizedBox(height: 24),
                        Wrap(
                          alignment: WrapAlignment.center,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 16,
                          runSpacing: 12,
                          children: [
                            _BotaoPrimario(
                              chave: const ValueKey('landing-iniciar-jornada'),
                              texto: 'INICIAR JORNADA',
                              tamanho: 18,
                              gradiente: true,
                              brilho: true,
                              iconeSeta: true,
                              onPressed: onIniciarJornada,
                            ),
                            MouseRegion(
                              cursor: SystemMouseCursors.click,
                              child: GestureDetector(
                                onTap: onVerRecursos,
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.play_circle_outline,
                                      size: 20,
                                      color: Colors.white.withValues(
                                        alpha: 0.75,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      'Ver como funciona',
                                      style: _corpo(
                                        14,
                                        cor: Colors.white.withValues(
                                          alpha: 0.75,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.star, size: 16, color: _primaria),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text.rich(
                                TextSpan(
                                  children: [
                                    TextSpan(
                                      text: '+10.000',
                                      style: _corpo(14, peso: FontWeight.w400),
                                    ),
                                    TextSpan(
                                      text: ' juristas, estudantes e concurseiros já estudam aqui',
                                      style: _corpo(
                                        14,
                                        cor: Colors.white.withValues(
                                          alpha: 0.7,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          const Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: _FitaListrada(altura: 12),
          ),
        ],
      ),
    );
  }
}

class _HeroMobile extends StatelessWidget {
  const _HeroMobile({required this.alturaTela, required this.onIniciarJornada});
  final double alturaTela;
  final VoidCallback onIniciarJornada;

  @override
  Widget build(BuildContext context) {
    final largura = MediaQuery.sizeOf(context).width;
    final alturaCapa = (alturaTela * 0.40).clamp(300.0, 400.0);
    final titulo = (largura * 0.10).clamp(34.0, 44.0);
    return Container(
      color: Colors.black,
      padding: const EdgeInsets.only(top: 64),
      child: Column(
        children: [
          SizedBox(
            height: alturaCapa,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.asset(_imgLeiGrifada, fit: BoxFit.cover, alignment: Alignment.centerLeft, cacheWidth: 880),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [
                        Colors.black,
                        Color(0x8C000000),
                        Color(0x40000000),
                      ],
                      stops: [0, 0.55, 1],
                    ),
                  ),
                ),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0x80000000),
                        Colors.transparent,
                        Colors.black,
                      ],
                      stops: [0, 0.5, 1],
                    ),
                  ),
                ),
                const Positioned.fill(child: _LegalIconsBackdrop()),
                Positioned(
                  left: 16,
                  right: 16,
                  bottom: 20,
                  child: Column(
                    children: [
                      Opacity(
                        opacity: 0.4,
                        child: Image.asset(
                          _imgBrasao,
                          width: 96,
                          cacheWidth: 288,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'A BÍBLIA JURÍDICA DIGITAL',
                        style: _corpo(
                          10,
                          cor: _rosaTag,
                        ).copyWith(letterSpacing: 4),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'TODAS AS LEIS',
                        textAlign: TextAlign.center,
                        style: _display(titulo, altura: 0.9),
                      ),
                      Text(
                        'DO BRASIL',
                        textAlign: TextAlign.center,
                        style: _display(titulo, altura: 0.9),
                      ),
                      _PalavraRotativa(estilo: _display(titulo, altura: 0.9)),
                      const SizedBox(height: 12),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 320),
                        child: Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(
                                text: 'Narrada, comentada e sempre atualizada — para você ',
                                style: _corpo(
                                  13.5,
                                  cor: Colors.white.withValues(alpha: 0.8),
                                  altura: 1.35,
                                ),
                              ),
                              TextSpan(
                                text: 'dominar o Direito',
                                style: _corpo(
                                  13.5,
                                  peso: FontWeight.w400,
                                  altura: 1.35,
                                ),
                              ),
                              TextSpan(
                                text: ' onde estiver.',
                                style: _corpo(
                                  13.5,
                                  cor: Colors.white.withValues(alpha: 0.8),
                                  altura: 1.35,
                                ),
                              ),
                            ],
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
            child: Column(
              children: [
                SizedBox(
                  width: double.infinity,
                  child: _BotaoPrimario(
                    chave: const ValueKey('landing-iniciar-jornada'),
                    texto: 'INICIAR JORNADA',
                    tamanho: 19,
                    raio: 16,
                    gradiente: true,
                    brilho: true,
                    iconeSeta: true,
                    onPressed: onIniciarJornada,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.star, size: 14, color: _primaria),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: '+10.000',
                              style: _corpo(11.5, peso: FontWeight.w400),
                            ),
                            TextSpan(
                              text: ' juristas estudam aqui',
                              style: _corpo(
                                11.5,
                                cor: Colors.white.withValues(alpha: 0.7),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Container(
            decoration: BoxDecoration(
              color: Colors.black,
              border: Border.symmetric(
                horizontal: BorderSide(
                  color: _primaria.withValues(alpha: 0.15),
                ),
              ),
            ),
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Stack(
              children: [
                _Letreiro(
                  duracao: const Duration(seconds: 60),
                  fracao: 1 / 3,
                  altura: 64,
                  filhos: [
                    for (var volta = 0; volta < 3; volta++)
                      for (final brasao in _brasoesCargos)
                        Padding(
                          padding: const EdgeInsets.only(right: 32),
                          child: Semantics(
                            label: brasao.$2,
                            image: true,
                            child: Image.asset(
                              brasao.$1,
                              height: 64,
                              fit: BoxFit.contain,
                              cacheWidth: 192,
                            ),
                          ),
                        ),
                  ],
                ),
                Positioned(
                  left: 0,
                  top: 0,
                  bottom: 0,
                  width: 48,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Colors.black,
                          Colors.black.withValues(alpha: 0),
                        ],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  right: 0,
                  top: 0,
                  bottom: 0,
                  width: 48,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Colors.black.withValues(alpha: 0),
                          Colors.black,
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const _TagsHeroMarquee(),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: 'Comentada, narrada e sempre atualizada para você dominar o direito onde estiver.',
                    style: _corpo(14.5, peso: FontWeight.w400, altura: 1.6),
                  ),
                  TextSpan(
                    text: ' Estude e tire dúvidas com nosso time de especialistas.',
                    style: _corpo(
                      14.5,
                      cor: Colors.white.withValues(alpha: 0.8),
                      altura: 1.6,
                    ),
                  ),
                ],
              ),
              textAlign: TextAlign.center,
            ),
          ),
          const _FitaListrada(altura: 8),
        ],
      ),
    );
  }
}

/// Letreiro com as leis do hero (HERO_TAGS do Vacatio).
class _TagsHeroMarquee extends StatelessWidget {
  const _TagsHeroMarquee();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black,
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: _Letreiro(
        duracao: const Duration(seconds: 90),
        fracao: 0.5,
        altura: 34,
        filhos: [
          for (var volta = 0; volta < 2; volta++)
            for (final tag in _tagsHero)
              Container(
                margin: const EdgeInsets.only(right: 12),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: _card,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: _primaria.withValues(alpha: 0.35)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(tag.$1, style: _display(13, cor: _primaria)),
                    const SizedBox(width: 8),
                    Text(
                      tag.$2,
                      style: _corpo(
                        12,
                        cor: Colors.white.withValues(alpha: 0.75),
                      ),
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}

const _estatisticas = <(String, String)>[
  ('+10.000', 'Alunos ativos'),
  ('+200', 'Leis catalogadas'),
  ('24/7', 'IA disponível'),
  ('+1.200', 'Artigos comentados'),
  ('+500', 'Videoaulas'),
  ('AO VIVO', 'Radar legislativo'),
];

class _StatsTicker extends StatelessWidget {
  const _StatsTicker();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: _primaria,
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: _Letreiro(
        duracao: const Duration(seconds: 30),
        fracao: 0.5,
        altura: 38,
        filhos: [
          for (var volta = 0; volta < 2; volta++)
            for (final stat in _estatisticas)
              Padding(
                padding: const EdgeInsets.only(right: 48),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(stat.$1, style: _display(30, cor: Colors.white)),
                    const SizedBox(width: 12),
                    Text(
                      '— ${stat.$2}',
                      style: _display(
                        18,
                        cor: Colors.white,
                      ).copyWith(letterSpacing: 0.4),
                    ),
                    const SizedBox(width: 24),
                    Text(
                      '/',
                      style: _display(
                        24,
                        cor: Colors.white.withValues(alpha: 0.4),
                      ),
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}

/// Moldura de secao: largura maxima 1152, respiro vertical igual
/// ao Vacatio (py-24, lg py-32).
class _Secao extends StatelessWidget {
  const _Secao({
    required this.child,
    this.cor,
    this.chave,
    this.larguraMaxima = 1152,
    this.respiroVertical,
    this.fitas = false,
  });

  final Widget child;
  final Color? cor;
  final Key? chave;
  final double larguraMaxima;
  final double? respiroVertical;
  final bool fitas;

  @override
  Widget build(BuildContext context) {
    final largura = MediaQuery.sizeOf(context).width;
    final desktop = largura >= 1024;
    final vertical = respiroVertical ?? (desktop ? 128.0 : 96.0);
    return Container(
      key: chave,
      color: cor,
      child: Stack(
        children: [
          if (fitas) ...[
            const Positioned(top: 0, left: 0, right: 0, child: _FitaListrada()),
            const Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: _FitaListrada(),
            ),
          ],
          Padding(
            padding: EdgeInsets.fromLTRB(
              desktop ? 32 : 20,
              vertical,
              desktop ? 32 : 20,
              vertical,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: larguraMaxima),
                child: SizedBox(width: double.infinity, child: child),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Duas colunas no desktop, empilhado no celular. ordemCelular
/// troca quem vem primeiro, igual ao order do Vacatio.
class _DuasColunas extends StatelessWidget {
  const _DuasColunas({
    required this.esquerda,
    required this.direita,
    this.direitaPrimeiroCelular = false,
  });

  final Widget esquerda;
  final Widget direita;
  final bool direitaPrimeiroCelular;

  @override
  Widget build(BuildContext context) {
    final desktop = MediaQuery.sizeOf(context).width >= 1024;
    if (desktop) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(child: esquerda),
          const SizedBox(width: 48),
          Expanded(child: direita),
        ],
      );
    }
    final filhos = direitaPrimeiroCelular
        ? [direita, const SizedBox(height: 48), esquerda]
        : [esquerda, const SizedBox(height: 48), direita];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: filhos,
    );
  }
}

class _SectionTag extends StatelessWidget {
  const _SectionTag({required this.numero, required this.rotulo});
  final String numero;
  final String rotulo;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Row(
        children: [
          Text(
            numero,
            style: _display(30, cor: _primaria).copyWith(letterSpacing: 1.2),
          ),
          const SizedBox(width: 12),
          Container(
            width: 80,
            height: 1,
            color: _primaria.withValues(alpha: 0.6),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              rotulo.toUpperCase(),
              style: _corpo(12, cor: _rosaTag).copyWith(letterSpacing: 3.6),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeadline extends StatelessWidget {
  const _SectionHeadline({required this.linhas});
  // Cada linha: lista de (texto, vermelho).
  final List<List<(String, bool)>> linhas;

  @override
  Widget build(BuildContext context) {
    final desktop = MediaQuery.sizeOf(context).width >= 1024;
    final tamanho = desktop ? 72.0 : 48.0;
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final linha in linhas)
            Text.rich(
              TextSpan(
                children: [
                  for (final parte in linha)
                    TextSpan(
                      text: parte.$1.toUpperCase(),
                      style: _display(
                        tamanho,
                        cor: parte.$2 ? _primaria : _texto,
                        altura: 0.95,
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _SectionCopy extends StatelessWidget {
  const _SectionCopy({required this.partes});
  // (texto, negrito)
  final List<(String, bool)> partes;

  @override
  Widget build(BuildContext context) {
    final desktop = MediaQuery.sizeOf(context).width >= 1024;
    final tamanho = desktop ? 18.0 : 16.0;
    const base = _mutedTexto;
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Text.rich(
        TextSpan(
          children: [
            for (final parte in partes)
              TextSpan(
                text: parte.$1,
                style: _corpo(
                  tamanho,
                  cor: parte.$2 ? _texto : base,
                  peso: parte.$2 ? FontWeight.w400 : FontWeight.w400,
                  altura: 1.65,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _FeatureVisual extends StatelessWidget {
  const _FeatureVisual({required this.imagem, required this.selo});
  final String imagem;
  final String selo;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _primaria.withValues(alpha: 0.3), width: 2),
        boxShadow: [
          BoxShadow(
            color: _primaria.withValues(alpha: 0.45),
            blurRadius: 40,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: AspectRatio(
          aspectRatio: 4 / 3,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(imagem, fit: BoxFit.cover, cacheWidth: 1200),
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.bottomLeft,
                    end: Alignment.topRight,
                    colors: [_fundo.withValues(alpha: 0.7), Colors.transparent],
                  ),
                ),
              ),
              Positioned(
                top: 12,
                left: 12,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: _fundo.withValues(alpha: 0.8),
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: _primaria.withValues(alpha: 0.4)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const _PontoPulsante(),
                      const SizedBox(width: 6),
                      Text(
                        selo.toUpperCase(),
                        style: _corpo(
                          10,
                          cor: _primaria,
                        ).copyWith(letterSpacing: 1.2),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PontoPulsante extends StatefulWidget {
  const _PontoPulsante();

  @override
  State<_PontoPulsante> createState() => _PontoPulsanteState();
}

class _PontoPulsanteState extends State<_PontoPulsante>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controle;

  @override
  void initState() {
    super.initState();
    _controle = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controle.stop();
    } else if (!_controle.isAnimating) {
      _controle.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controle,
      builder: (context, _) => Opacity(
        opacity: 0.35 + 0.65 * _controle.value,
        child: Container(
          width: 6,
          height: 6,
          decoration: const BoxDecoration(
            color: _primaria,
            shape: BoxShape.circle,
          ),
        ),
      ),
    );
  }
}

/// 01 Vade Mecum comentado, com o cartao animado do Art. 5o.
class _FeatureVadeMecum extends StatelessWidget {
  const _FeatureVadeMecum({required this.chave});
  final GlobalKey chave;

  @override
  Widget build(BuildContext context) {
    final desktop = MediaQuery.sizeOf(context).width >= 1024;
    return _Secao(
      chave: chave,
      respiroVertical: desktop ? 112 : 56,
      child: _DuasColunas(
        esquerda: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _SectionTag(numero: '01', rotulo: 'Vade Mecum comentado'),
            const _SectionHeadline(
              linhas: [
                [('Lei seca?', false)],
                [('Nunca mais.', true)],
              ],
            ),
            const _SectionCopy(
              partes: [
                (
                  'Todo artigo da Constituição, dos Códigos e das leis especiais vem com ',
                  false,
                ),
                (
                  'comentários, exemplos práticos, jurisprudência e explicação artigo por artigo',
                  true,
                ),
                (
                  ' gerada por IA jurídica treinada em milhares de decisões.',
                  false,
                ),
              ],
            ),
            for (final item in const [
              'Grifos coloridos com anotações salvas por artigo',
              'Explicação simples + explicação técnica',
              'Jurisprudência relacionada em 1 toque',
              'Modo áudio para estudar no trânsito',
            ])
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.check, size: 16, color: _primaria),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(item, style: _corpo(14, cor: _mutedTexto)),
                    ),
                  ],
                ),
              ),
          ],
        ),
        direita: const _CartaoArtigoAnimado(),
      ),
    );
  }
}

class _CartaoArtigoAnimado extends StatefulWidget {
  const _CartaoArtigoAnimado();

  @override
  State<_CartaoArtigoAnimado> createState() => _CartaoArtigoAnimadoState();
}

class _CartaoArtigoAnimadoState extends State<_CartaoArtigoAnimado>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controle;

  @override
  void initState() {
    super.initState();
    _controle = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controle.stop();
    } else if (!_controle.isAnimating) {
      _controle.repeat();
    }
  }

  @override
  void dispose() {
    _controle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const chips = <(String, Color)>[
      ('Ideia Central', Color(0xFFFCD34D)),
      ('Explicação', Color(0xFF7DD3FC)),
      ('Raio-X', Color(0xFFD8B4FE)),
      ('Audiolei', Color(0xFFFDA4AF)),
    ];
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: const Color(0xFF121215),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x66000000),
            blurRadius: 50,
            offset: Offset(0, 25),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF10B981).withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: const Color(0xFF10B981).withValues(alpha: 0.35),
                  ),
                ),
                child: Text(
                  'CF/88 · ART. 5º',
                  overflow: TextOverflow.ellipsis,
                  style: _corpo(
                    10,
                    cor: const Color(0xFF34D399),
                    peso: FontWeight.w600,
                  ).copyWith(letterSpacing: 0.6),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  'Comentado por IA',
                  overflow: TextOverflow.ellipsis,
                  style: _corpo(12, cor: Colors.white.withValues(alpha: 0.7)),
                ),
              ),
              const Spacer(),
              AnimatedBuilder(
                animation: _controle,
                builder: (context, _) => Row(
                  children: [
                    for (var barra = 0; barra < 4; barra++)
                      Container(
                        width: 4,
                        height:
                            14 *
                            (0.4 +
                                0.6 *
                                    (0.5 +
                                        0.5 *
                                            math.sin(
                                              (_controle.value * 2.17 +
                                                      barra * 0.15) *
                                                  2 *
                                                  math.pi,
                                            ))),
                        margin: const EdgeInsets.only(left: 4),
                        decoration: BoxDecoration(
                          color: _primaria,
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(height: 1, color: Colors.white.withValues(alpha: 0.1)),
          const SizedBox(height: 16),
          AnimatedBuilder(
            animation: _controle,
            builder: (context, _) {
              final alfa =
                  0.12 +
                  0.2 * (0.5 + 0.5 * math.sin(_controle.value * 2 * math.pi));
              return Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: 'Todos são iguais perante a lei, sem distinção de qualquer natureza, garantindo-se aos brasileiros e aos estrangeiros residentes no País a inviolabilidade do ',
                      style: _corpo(
                        14,
                        cor: Colors.white.withValues(alpha: 0.85),
                        altura: 1.65,
                      ),
                    ),
                    TextSpan(
                      text: 'direito à vida, à liberdade, à igualdade, à segurança e à propriedade',
                      style:
                          _corpo(
                            14,
                            cor: const Color(0xFFFDE68A),
                            peso: FontWeight.w400,
                            altura: 1.65,
                          ).copyWith(
                            backgroundColor: const Color(0xFFFACC15)
                                .withValues(alpha: alfa),
                          ),
                    ),
                    TextSpan(
                      text: '.',
                      style: _corpo(
                        14,
                        cor: Colors.white.withValues(alpha: 0.85),
                        altura: 1.65,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 20),
          AnimatedBuilder(
            animation: _controle,
            builder: (context, _) => Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (var i = 0; i < chips.length; i++)
                  Transform.translate(
                    offset: Offset(
                      0,
                      -3 *
                          (0.5 +
                              0.5 *
                                  math.sin(
                                    (_controle.value * 1.18 + i * 0.11) *
                                        2 *
                                        math.pi,
                                  )),
                    ),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: chips[i].$2.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: chips[i].$2.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Text(
                        chips[i].$1,
                        style: _corpo(
                          11,
                          cor: chips[i].$2,
                          peso: FontWeight.w400,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 02 IA Juridica, secao vermelha com fitas e cartao de chat.
class _FeatureIA extends StatelessWidget {
  const _FeatureIA();

  @override
  Widget build(BuildContext context) {
    final desktop = MediaQuery.sizeOf(context).width >= 1024;
    final titulo = desktop ? 72.0 : 48.0;
    return _Secao(
      cor: _primaria,
      fitas: true,
      child: _DuasColunas(
        direitaPrimeiroCelular: true,
        esquerda: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: _fundo,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: _fundo, width: 2),
            boxShadow: [
              BoxShadow(
                color: _primaria.withValues(alpha: 0.45),
                blurRadius: 40,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: const BoxDecoration(
                      color: _primaria,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.psychology,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Flexible(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'IA JURÍDICA',
                          style: _display(20),
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          'Assistente IA',
                          style: _corpo(12, cor: _mutedTexto),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  Text(
                    'ONLINE',
                    style: _corpo(
                      10,
                      cor: _primaria,
                    ).copyWith(letterSpacing: 1.2),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Container(height: 1, color: _borda),
              const SizedBox(height: 16),
              Align(
                alignment: Alignment.centerRight,
                child: Container(
                  constraints: const BoxConstraints(maxWidth: 380),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  decoration: const BoxDecoration(
                    color: _secundaria,
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(16),
                      topRight: Radius.circular(4),
                      bottomLeft: Radius.circular(16),
                      bottomRight: Radius.circular(16),
                    ),
                  ),
                  child: Text(
                    'Explica o Art. 5º, LXVIII, com um exemplo prático.',
                    style: _corpo(14, altura: 1.45),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Container(
                constraints: const BoxConstraints(maxWidth: 420),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: _primaria.withValues(alpha: 0.1),
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(4),
                    topRight: Radius.circular(16),
                    bottomLeft: Radius.circular(16),
                    bottomRight: Radius.circular(16),
                  ),
                  border: Border.all(color: _primaria.withValues(alpha: 0.3)),
                ),
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: 'Habeas Corpus.',
                        style: _corpo(14, peso: FontWeight.w400, altura: 1.65),
                      ),
                      TextSpan(
                        text: ' Sempre que alguém sofrer ou se achar ameaçado de sofrer violência ou coação em sua liberdade de locomoção por ilegalidade ou abuso de poder…\n\n',
                        style: _corpo(14, altura: 1.65),
                      ),
                      TextSpan(
                        text: 'Exemplo: um pedreiro preso sem flagrante nem ordem judicial pode impetrar HC imediatamente.',
                        style: _corpo(
                          14,
                          cor: _mutedTexto,
                          altura: 1.65,
                        ).copyWith(fontStyle: FontStyle.italic),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final sugestao in const [
                    'Simplifique',
                    'Cite jurisprudência',
                    'Faça uma questão',
                  ])
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: _secundaria,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        sugestao,
                        style: _corpo(11, cor: _mutedTexto),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        direita: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _SectionTag(numero: '02', rotulo: 'IA Jurídica'),
            Text(
              'SUA TUTORA',
              style: _display(titulo, cor: Colors.white, altura: 0.95),
            ),
            Text(
              '24/7.',
              style: _display(titulo, cor: Colors.white, altura: 0.95).copyWith(
                decoration: TextDecoration.underline,
                decorationColor: Colors.white,
                decorationThickness: 6,
              ),
            ),
            const SizedBox(height: 20),
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: 'Nossa IA é treinada em toda legislação brasileira. Ela ',
                    style: _corpo(
                      desktop ? 18 : 16,
                      cor: Colors.white,
                      altura: 1.65,
                    ),
                  ),
                  TextSpan(
                    text: 'explica qualquer artigo',
                    style: _corpo(
                      desktop ? 18 : 16,
                      cor: Colors.white,
                      peso: FontWeight.w400,
                      altura: 1.65,
                    ),
                  ),
                  TextSpan(
                    text: ', faz analogias, cria questões objetivas e resume decisões — direto do seu bolso.',
                    style: _corpo(
                      desktop ? 18 : 16,
                      cor: Colors.white,
                      altura: 1.65,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 448),
              child: Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (final item in const <(IconData, String)>[
                    (Icons.bolt, 'Resposta em segundos'),
                    (Icons.verified_user, 'Fontes citadas'),
                    (Icons.psychology, 'Contexto do artigo'),
                    (Icons.headphones, 'Áudio narrado'),
                  ])
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: _fundo.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.2),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(item.$1, size: 16, color: Colors.white),
                          const SizedBox(width: 8),
                          Text(item.$2, style: _corpo(14, cor: Colors.white)),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 03 Biblioteca digital, mosaico de capas reais mini
/// embutidas na build, regra 489 de Wesley em 2026-12-23:
/// abre na hora sem rede, capa cheia segue no R2.
class _FeatureBiblioteca extends StatelessWidget {
  const _FeatureBiblioteca();

  static const _capas = [
    'assets/capas-mini/012efe1bc4d1afac.webp',
    'assets/capas-mini/02398314e4603717.webp',
    'assets/capas-mini/0252262de1f0d90e.webp',
    'assets/capas-mini/030e7b8a30327ade.webp',
    'assets/capas-mini/03ae54e2ea4dad8e.webp',
    'assets/capas-mini/03f53770c1c0dd75.webp',
    'assets/capas-mini/042655aa716a64c0.webp',
    'assets/capas-mini/0473ee4cd115681a.webp',
    'assets/capas-mini/0489ec1a00841ac5.webp',
    'assets/capas-mini/048b052aee9d9e71.webp',
    'assets/capas-mini/04987e71023a689f.webp',
    'assets/capas-mini/0509c6590126f53c.webp',
    'assets/capas-mini/053592c57fc80bda.webp',
    'assets/capas-mini/05c0b5786f843d58.webp',
    'assets/capas-mini/05e6e598935734e8.webp',
    'assets/capas-mini/0643f5abf7083dda.webp',
    'assets/capas-mini/073646f35e335098.webp',
    'assets/capas-mini/075a85a470c7b184.webp',
    'assets/capas-mini/07976765a2f2c32f.webp',
    'assets/capas-mini/07e36dcab2931214.webp',
    'assets/capas-mini/088cf557686c3328.webp',
    'assets/capas-mini/097ea7fc31b29b60.webp',
    'assets/capas-mini/09a96d30431d6168.webp',
    'assets/capas-mini/0a2b0064f76577e7.webp',
  ];

  @override
  Widget build(BuildContext context) {
    final largura = MediaQuery.sizeOf(context).width;
    final colunas = largura >= 768
        ? 6
        : largura >= 640
        ? 5
        : 4;
    return _Secao(
      child: _DuasColunas(
        esquerda: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: _primaria.withValues(alpha: 0.3),
              width: 2,
            ),
            boxShadow: [
              BoxShadow(
                color: _primaria.withValues(alpha: 0.45),
                blurRadius: 40,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: AspectRatio(
              aspectRatio: 4 / 3,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Color(0xFF1C1917),
                          Color(0xFF0C0A09),
                          Colors.black,
                        ],
                      ),
                    ),
                    padding: const EdgeInsets.all(8),
                    child: GridView.count(
                      crossAxisCount: colunas,
                      mainAxisSpacing: 6,
                      crossAxisSpacing: 6,
                      physics: const NeverScrollableScrollPhysics(),
                      children: [
                        for (final capa in _capas)
                          ClipRRect(
                            borderRadius: BorderRadius.circular(2),
                            child: Image.asset(
                              capa,
                              fit: BoxFit.cover,
                              cacheWidth: 240,
                              gaplessPlayback: true,
                              errorBuilder: (_, _, _) => const ColoredBox(
                                color: Color(0xFF2E3036),
                                child: SizedBox.expand(),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.bottomCenter,
                        end: Alignment.topCenter,
                        colors: [
                          Color(0xB3000000),
                          Colors.transparent,
                          Color(0x4D000000),
                        ],
                        stops: [0, 0.5, 1],
                      ),
                    ),
                  ),
                  Positioned(
                    top: 12,
                    left: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: _fundo.withValues(alpha: 0.8),
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(
                          color: _primaria.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const _PontoPulsante(),
                          const SizedBox(width: 6),
                          Text(
                            'CLÁSSICOS DO DIREITO',
                            style: _corpo(
                              10,
                              cor: _primaria,
                            ).copyWith(letterSpacing: 1.2),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        direita: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _SectionTag(numero: '03', rotulo: 'Biblioteca digital'),
            const _SectionHeadline(
              linhas: [
                [('Mais de ', false), ('500', true)],
                [('livros', false)],
                [('jurídicos.', false)],
              ],
            ),
            const _SectionCopy(
              partes: [
                ('Dos ', false),
                ('clássicos que formaram o Direito', true),
                (
                  ' às doutrinas mais atuais — todo o acervo que um jurista de verdade precisa, na palma da sua mão, pronto para ler, estudar e citar em qualquer lugar.',
                  false,
                ),
              ],
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final tema in const [
                  'Clássicos',
                  'Doutrinas',
                  'Estudos',
                  'Liderança',
                  'Oratória',
                ])
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: _primaria.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Text(tema, style: _corpo(12, cor: _primaria)),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// 04 Videoaulas + Transcricao IA.
class _FeatureVideoaulas extends StatelessWidget {
  const _FeatureVideoaulas();

  @override
  Widget build(BuildContext context) {
    return _Secao(
      cor: _card,
      child: _DuasColunas(
        esquerda: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _SectionTag(
              numero: '04',
              rotulo: 'Videoaulas + Transcrição IA',
            ),
            const _SectionHeadline(
              linhas: [
                [('Assiste,', false)],
                [('transcreve,', false)],
                [('resume.', true)],
              ],
            ),
            const _SectionCopy(
              partes: [
                ('Aulas curadas do YouTube com ', false),
                (
                  'transcrição automática, resumo por IA e geração de flashcards',
                  true,
                ),
                (' — assistir vira estudo estruturado.', false),
              ],
            ),
            Row(
              children: [
                const Icon(
                  Icons.play_circle_outline,
                  size: 20,
                  color: _primaria,
                ),
                const SizedBox(width: 12),
                Text(
                  '+500 aulas indexadas',
                  style: _corpo(14, cor: _mutedTexto),
                ),
              ],
            ),
          ],
        ),
        direita: const _FeatureVisual(imagem: _imgVideoaulas, selo: 'Preview'),
      ),
    );
  }
}

/// 05 Radar legislativo, lista ao vivo.
class _FeatureRadar extends StatelessWidget {
  const _FeatureRadar();

  static const _proposicoes = <(String, String, String)>[
    ('PL 2338/2023', 'Marco legal da IA', 'Em votação'),
    ('PL 1904/2024', 'Reforma tributária', 'Aprovado CCJ'),
    ('PLP 108/2024', 'Estatuto do Advogado', 'Relatoria'),
    ('PL 4/2025', 'Redução de pena', 'Aguardando'),
  ];

  @override
  Widget build(BuildContext context) {
    return _Secao(
      child: _DuasColunas(
        direitaPrimeiroCelular: true,
        esquerda: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: _card,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: _primaria.withValues(alpha: 0.3),
              width: 2,
            ),
            boxShadow: [
              BoxShadow(
                color: _primaria.withValues(alpha: 0.45),
                blurRadius: 40,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: Column(
            children: [
              Row(
                children: [
                  const _PontoPulsante(),
                  const SizedBox(width: 8),
                  Text(
                    'AO VIVO',
                    style: _display(
                      16,
                      cor: _primaria,
                    ).copyWith(letterSpacing: 0.8),
                  ),
                  const Spacer(),
                  const Icon(Icons.radar, size: 20, color: _primaria),
                ],
              ),
              const SizedBox(height: 16),
              for (final proposicao in _proposicoes)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _ItemRadar(proposicao: proposicao),
                ),
            ],
          ),
        ),
        direita: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _SectionTag(numero: '05', rotulo: 'Radar legislativo'),
            const _SectionHeadline(
              linhas: [
                [('Câmara,', false)],
                [('Senado,', false)],
                [('tempo real.', true)],
              ],
            ),
            const _SectionCopy(
              partes: [
                (
                  'Monitore proposições, votações e alterações legislativas assim que elas acontecem. IA gera manchetes contextuais e resume o que ',
                  false,
                ),
                ('pode mudar na lei', true),
                ('.', false),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ItemRadar extends StatefulWidget {
  const _ItemRadar({required this.proposicao});
  final (String, String, String) proposicao;

  @override
  State<_ItemRadar> createState() => _ItemRadarState();
}

class _ItemRadarState extends State<_ItemRadar> {
  bool _sobre = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _sobre = true),
      onExit: (_) => setState(() => _sobre = false),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: _secundaria.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: _sobre ? _primaria.withValues(alpha: 0.4) : _borda,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.proposicao.$1,
                    style: _display(18, cor: _primaria),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    widget.proposicao.$2,
                    style: _corpo(12, cor: _mutedTexto),
                  ),
                ],
              ),
            ),
            Text(
              widget.proposicao.$3.toUpperCase(),
              style: _corpo(
                10,
                cor: _texto.withValues(alpha: 0.8),
              ).copyWith(letterSpacing: 1.2),
            ),
          ],
        ),
      ),
    );
  }
}

/// 07 Narracao em audio, forma de onda animada.
class _FeatureNarracao extends StatefulWidget {
  const _FeatureNarracao();

  @override
  State<_FeatureNarracao> createState() => _FeatureNarracaoState();
}

class _FeatureNarracaoState extends State<_FeatureNarracao>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controle;

  @override
  void initState() {
    super.initState();
    _controle = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controle.stop();
    } else if (!_controle.isAnimating) {
      _controle.repeat();
    }
  }

  @override
  void dispose() {
    _controle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _Secao(
      child: _DuasColunas(
        esquerda: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: _card,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: _primaria.withValues(alpha: 0.3),
              width: 2,
            ),
            boxShadow: [
              BoxShadow(
                color: _primaria.withValues(alpha: 0.45),
                blurRadius: 40,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: Column(
            children: [
              Row(
                children: [
                  AnimatedBuilder(
                    animation: _controle,
                    builder: (context, filho) => Stack(
                      alignment: Alignment.center,
                      children: [
                        Container(
                          width: 48 + 24 * _controle.value,
                          height: 48 + 24 * _controle.value,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: _primaria.withValues(
                              alpha: 0.35 * (1 - _controle.value),
                            ),
                          ),
                        ),
                        filho!,
                      ],
                    ),
                    child: Container(
                      width: 48,
                      height: 48,
                      decoration: const BoxDecoration(
                        color: _primaria,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.play_circle_outline,
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Flexible(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Art. 5º · CF/88',
                          style: _display(20),
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          'Narrado por IA · 2:14',
                          style: _corpo(12, cor: _mutedTexto),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 64,
                child: AnimatedBuilder(
                  animation: _controle,
                  builder: (context, _) => Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      for (var i = 0; i < 40; i++)
                        Expanded(
                          child: Container(
                            margin: const EdgeInsets.symmetric(horizontal: 2),
                            height:
                                64 *
                                (0.2 +
                                    0.8 *
                                        (0.5 +
                                            0.5 *
                                                math.sin(
                                                  (_controle.value +
                                                          (i * 60 % 900) /
                                                              900) *
                                                      2 *
                                                      math.pi,
                                                ))),
                            decoration: BoxDecoration(
                              color: _primaria,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        direita: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _SectionTag(numero: '07', rotulo: 'Narração em áudio'),
            const _SectionHeadline(
              linhas: [
                [('Ouça a lei', false)],
                [('como podcast.', true)],
              ],
            ),
            const _SectionCopy(
              partes: [
                (
                  'Narração natural gerada com Gemini TTS de qualquer artigo, com ',
                  false,
                ),
                ('playlist offline', true),
                (' para estudar no trânsito, na academia, onde for.', false),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Como funciona, secao vermelha em tres passos.
class _HowItWorks extends StatelessWidget {
  const _HowItWorks({required this.chave});
  final GlobalKey chave;

  static const _passos = <(String, String, String)>[
    (
      '01',
      'Abra qualquer lei',
      'Constituição, Códigos, Estatutos e leis especiais — indexadas, atualizadas e pesquisáveis por artigo.',
    ),
    (
      '02',
      'Consulte do seu jeito',
      'Ouça a narração, leia os comentários, grife em 5 cores, anote, veja jurisprudência ou pergunte à IA.',
    ),
    (
      '03',
      'Domine o Direito',
      'Flashcards, mapas mentais e videoaulas — tudo gerado a partir do artigo que você está lendo.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final largura = MediaQuery.sizeOf(context).width;
    final desktop = largura >= 1024;
    return _Secao(
      chave: chave,
      cor: _primaria,
      child: Column(
        children: [
          Text(
            'COMO FUNCIONA',
            style: _corpo(12, cor: Colors.white).copyWith(letterSpacing: 3.6),
          ),
          const SizedBox(height: 12),
          Text(
            'CONSULTE A LEI.',
            textAlign: TextAlign.center,
            style: _display(desktop ? 96 : 48, cor: Colors.white, altura: 0.9),
          ),
          Text(
            'DOMINE O DIREITO.',
            textAlign: TextAlign.center,
            style: _display(desktop ? 96 : 48, cor: Colors.white, altura: 0.9),
          ),
          const SizedBox(height: 64),
          LayoutBuilder(
            builder: (context, limites) {
              final colunas = limites.maxWidth >= 1024 ? 3 : 1;
              final larguraCartao =
                  (limites.maxWidth - (colunas - 1) * 32) / colunas;
              return Wrap(
                spacing: 32,
                runSpacing: 32,
                children: [
                  for (final passo in _passos)
                    SizedBox(
                      width: larguraCartao,
                      child: Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: _fundo.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: _fundo.withValues(alpha: 0.2),
                            width: 2,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              passo.$1,
                              style: _display(
                                72,
                                cor: Colors.white.withValues(alpha: 0.4),
                              ),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              passo.$2.toUpperCase(),
                              style: _display(30, cor: Colors.white),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              passo.$3,
                              style: _corpo(
                                14,
                                cor: Colors.white.withValues(alpha: 0.8),
                                altura: 1.65,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

/// 08 Depoimentos.
class _Testimonials extends StatelessWidget {
  const _Testimonials();

  static const _itens = <(String, String, String)>[
    (
      'Rafaela M.',
      'Aprovada OAB 40',
      'A IA me acompanhou os 6 meses inteiros. Passei na 1ª tentativa.',
    ),
    (
      'Diego S.',
      'Estudante 8º semestre',
      'Nunca mais abri PDF de lei. Aqui tudo é comentado e narrado.',
    ),
    (
      'Camila R.',
      'Advogada tributarista',
      'O radar legislativo me economiza umas 3h por semana lendo diário oficial.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final desktop = MediaQuery.sizeOf(context).width >= 1024;
    final titulo = desktop ? 72.0 : 48.0;
    return _Secao(
      child: Column(
        children: [
          const Align(
            alignment: Alignment.centerLeft,
            child: _SectionTag(numero: '08', rotulo: 'Depoimentos'),
          ),
          Text(
            'QUEM ESTUDA,',
            textAlign: TextAlign.center,
            style: _display(titulo),
          ),
          Text(
            'RECOMENDA.',
            textAlign: TextAlign.center,
            style: _display(titulo, cor: _primaria),
          ),
          const SizedBox(height: 56),
          LayoutBuilder(
            builder: (context, limites) {
              final colunas = limites.maxWidth >= 768 ? 3 : 1;
              final larguraCartao =
                  (limites.maxWidth - (colunas - 1) * 20) / colunas;
              return Wrap(
                spacing: 20,
                runSpacing: 20,
                children: [
                  for (final item in _itens)
                    SizedBox(
                      width: larguraCartao,
                      child: _CartaoDepoimento(item: item),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _CartaoDepoimento extends StatefulWidget {
  const _CartaoDepoimento({required this.item});
  final (String, String, String) item;

  @override
  State<_CartaoDepoimento> createState() => _CartaoDepoimentoState();
}

class _CartaoDepoimentoState extends State<_CartaoDepoimento> {
  bool _sobre = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _sobre = true),
      onExit: (_) => setState(() => _sobre = false),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: _card,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: _sobre ? _primaria.withValues(alpha: 0.6) : _borda,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                for (var i = 0; i < 5; i++)
                  const Icon(Icons.star, size: 16, color: _primaria),
              ],
            ),
            const SizedBox(height: 12),
            Text('"${widget.item.$3}"', style: _corpo(16, altura: 1.65)),
            const SizedBox(height: 16),
            Container(height: 1, color: _borda),
            const SizedBox(height: 16),
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: _primaria.withValues(alpha: 0.2),
                    shape: BoxShape.circle,
                    border: Border.all(color: _primaria),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    widget.item.$1[0],
                    style: _display(16, cor: _primaria),
                  ),
                ),
                const SizedBox(width: 12),
                Flexible(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.item.$1.toUpperCase(),
                        style: _display(18),
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        widget.item.$2,
                        style: _corpo(12, cor: _mutedTexto),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// 09 Planos: estrutura do Vacatio, precos do Estudos.
class _Pricing extends StatelessWidget {
  const _Pricing({required this.chave, required this.onIniciarJornada});
  final GlobalKey chave;
  final VoidCallback onIniciarJornada;

  static const _planos = <(String, String, String, bool, List<String>, String)>[
    (
      'Mensal',
      precoMensalTextoEstudos,
      '/mês',
      false,
      [
        'Vade Mecum completo',
        'IA Jurídica ilimitada',
        'Biblioteca completa',
        'Narração em áudio ilimitada',
      ],
      'ASSINAR MENSAL',
    ),
    (
      'Anual',
      precoAnualTextoEstudos,
      '/ano',
      true,
      [
        'Tudo do plano mensal',
        'IA Jurídica ilimitada',
        'Biblioteca completa',
        'Videoaulas + resumos IA',
        'Narração em áudio ilimitada',
        'Sincronização entre dispositivos',
      ],
      'ASSINAR ANUAL',
    ),
    (
      'Vitalício',
      precoVitalicioTextoEstudos,
      'pagamento único',
      false,
      [
        'Tudo do plano anual',
        'IA Jurídica ilimitada',
        'Biblioteca completa',
        'Videoaulas + resumos IA',
        'Narração em áudio ilimitada',
        'Sincronização entre dispositivos',
      ],
      'ASSINAR VITALÍCIO',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final desktop = MediaQuery.sizeOf(context).width >= 1024;
    final titulo = desktop ? 72.0 : 48.0;
    return _Secao(
      chave: chave,
      cor: _card,
      larguraMaxima: 1024,
      child: Column(
        children: [
          const Align(
            alignment: Alignment.centerLeft,
            child: _SectionTag(numero: '09', rotulo: 'Planos'),
          ),
          Text(
            'UM PREÇO',
            textAlign: TextAlign.center,
            style: _display(titulo),
          ),
          Text(
            'PARA DOMINAR TUDO.',
            textAlign: TextAlign.center,
            style: _display(titulo, cor: _primaria),
          ),
          const SizedBox(height: 56),
          LayoutBuilder(
            builder: (context, limites) {
              final colunas = limites.maxWidth >= 900
                  ? 3
                  : limites.maxWidth >= 640
                  ? 2
                  : 1;
              final larguraCartao =
                  (limites.maxWidth - (colunas - 1) * 24) / colunas;
              return Wrap(
                spacing: 24,
                runSpacing: 24,
                alignment: WrapAlignment.center,
                children: [
                  for (final plano in _planos)
                    SizedBox(
                      width: larguraCartao,
                      child: _CartaoPlano(
                        plano: plano,
                        onPressed: onIniciarJornada,
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _CartaoPlano extends StatefulWidget {
  const _CartaoPlano({required this.plano, required this.onPressed});
  final (String, String, String, bool, List<String>, String) plano;
  final VoidCallback onPressed;

  @override
  State<_CartaoPlano> createState() => _CartaoPlanoState();
}

class _CartaoPlanoState extends State<_CartaoPlano> {
  bool _sobreBotao = false;

  @override
  Widget build(BuildContext context) {
    final plano = widget.plano;
    final recomendado = plano.$4;
    // Fatia decorativa motion: feixe de borda so no plano
    // recomendado, pausando fora de vista na rolagem.
    return CenaPausavelMotion(
      filho: FeixeBordaMotion(
        ativo: recomendado,
        raio: 12,
        filho: Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(32),
          decoration: BoxDecoration(
            color: recomendado ? _fundo : _fundo.withValues(alpha: 0.6),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: recomendado ? _primaria : _borda,
              width: 2,
            ),
            boxShadow: recomendado
                ? [
                    BoxShadow(
                      color: _primaria.withValues(alpha: 0.45),
                      blurRadius: 40,
                      offset: const Offset(0, 12),
                    ),
                  ]
                : null,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                plano.$1.toUpperCase(),
                style: _display(30).copyWith(letterSpacing: 0.6),
              ),
              const SizedBox(height: 8),
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.end,
                spacing: 4,
                children: [
                  Text(plano.$2, style: _display(56, cor: _primaria)),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(plano.$3, style: _corpo(14, cor: _mutedTexto)),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              for (final recurso in plano.$5)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.check, size: 16, color: _primaria),
                      const SizedBox(width: 8),
                      Expanded(child: Text(recurso, style: _corpo(14))),
                    ],
                  ),
                ),
              const SizedBox(height: 20),
              MouseRegion(
                cursor: SystemMouseCursors.click,
                onEnter: (_) => setState(() => _sobreBotao = true),
                onExit: (_) => setState(() => _sobreBotao = false),
                child: GestureDetector(
                  onTap: widget.onPressed,
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: recomendado
                          ? (_sobreBotao ? _primariaClara : _primaria)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(6),
                      border: recomendado
                          ? null
                          : Border.all(color: _sobreBotao ? _primaria : _borda),
                    ),
                    child: Text(
                      plano.$6,
                      textAlign: TextAlign.center,
                      style: _display(
                        18,
                        cor: recomendado ? Colors.white : _texto,
                      ).copyWith(letterSpacing: 0.4),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (recomendado)
          Positioned(
            top: -12,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: _primaria,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  'RECOMENDADO',
                  style: _display(
                    12,
                    cor: Colors.white,
                  ).copyWith(letterSpacing: 1.2),
                ),
              ),
            ),
          ),
        ],
        ),
      ),
    );
  }
}

/// 10 Duvidas frequentes, abre e fecha igual ao Vacatio.
class _Faq extends StatelessWidget {
  const _Faq({required this.chave});
  final GlobalKey chave;

  static const _itens = <(String, String)>[
    (
      'A legislação fica atualizada?',
      'Sim. Sincronizamos com o Planalto e a Câmara diariamente e sinalizamos artigos revogados na hora.',
    ),
    (
      'A IA erra?',
      'Ela cita as fontes de cada resposta. Se algo estiver impreciso, o botão de feedback treina o modelo e você recebe correção.',
    ),
    (
      'Funciona offline?',
      'Vade Mecum, grifos e anotações funcionam 100% offline. Áudios ficam em cache local depois da 1ª geração.',
    ),
    (
      'Posso cancelar quando quiser?',
      'Sim. Plano comprado no aplicativo cancela na sua conta, em Minha Assinatura. Plano comprado em loja cancela na própria loja. Sem multa, sem fidelidade.',
    ),
    (
      'Serve para OAB e concursos?',
      'Sim. Temos cronograma inteligente adaptável a qualquer edital, resumos, mapas mentais e questões geradas por IA.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final desktop = MediaQuery.sizeOf(context).width >= 1024;
    final titulo = desktop ? 72.0 : 48.0;
    return _Secao(
      chave: chave,
      larguraMaxima: 768,
      child: Column(
        children: [
          const Align(
            alignment: Alignment.centerLeft,
            child: _SectionTag(numero: '10', rotulo: 'Dúvidas frequentes'),
          ),
          Text(
            'PERGUNTAS',
            textAlign: TextAlign.center,
            style: _display(titulo),
          ),
          Text(
            'RÁPIDAS.',
            textAlign: TextAlign.center,
            style: _display(titulo, cor: _primaria),
          ),
          const SizedBox(height: 48),
          for (final item in _itens)
            _FaqItem(pergunta: item.$1, resposta: item.$2),
        ],
      ),
    );
  }
}

class _FaqItem extends StatefulWidget {
  const _FaqItem({required this.pergunta, required this.resposta});
  final String pergunta;
  final String resposta;

  @override
  State<_FaqItem> createState() => _FaqItemState();
}

class _FaqItemState extends State<_FaqItem> {
  bool _aberto = false;

  @override
  Widget build(BuildContext context) {
    final desktop = MediaQuery.sizeOf(context).width >= 1024;
    return Container(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: _borda)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MouseRegion(
            cursor: SystemMouseCursors.click,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => setState(() => _aberto = !_aberto),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        widget.pergunta.toUpperCase(),
                        style: _display(desktop ? 24 : 20)
                            .copyWith(letterSpacing: 0.4),
                      ),
                    ),
                    const SizedBox(width: 16),
                    AnimatedRotation(
                      turns: _aberto ? 0.5 : 0,
                      duration: const Duration(milliseconds: 250),
                      child: const Icon(
                        Icons.keyboard_arrow_down,
                        size: 20,
                        color: _primaria,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          AnimatedCrossFade(
            duration: const Duration(milliseconds: 250),
            crossFadeState: _aberto
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            firstChild: const SizedBox(width: double.infinity),
            secondChild: Padding(
              padding: const EdgeInsets.only(bottom: 20),
              child: Text(
                widget.resposta,
                style: _corpo(14, cor: _mutedTexto, altura: 1.65),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Chamada final vermelha com fita no topo.
class _FinalCta extends StatelessWidget {
  const _FinalCta({required this.onIniciarJornada});
  final VoidCallback onIniciarJornada;

  @override
  Widget build(BuildContext context) {
    final desktop = MediaQuery.sizeOf(context).width >= 1024;
    return Container(
      color: _primaria,
      // Fatia decorativa motion: unico shader desta tela, nos
      // feixes sobre a chamada final, pausando fora de vista.
      child: CenaPausavelMotion(
        filho: FeixesLuzMotion(
          intensidade: 0.55,
          filho: Stack(
        children: [
          const Positioned(top: 0, left: 0, right: 0, child: _FitaListrada()),
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: desktop ? 32 : 20,
              vertical: desktop ? 160 : 112,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 896),
                child: SizedBox(
                  width: double.infinity,
                  child: Column(
                    children: [
                      Text(
                        'COMECE HOJE.',
                        textAlign: TextAlign.center,
                        style: _display(
                          desktop ? 128 : 60,
                          cor: Colors.white,
                          altura: 0.9,
                        ),
                      ),
                      Text(
                        'CHEGUE LÁ.',
                        textAlign: TextAlign.center,
                        style: _display(
                          desktop ? 128 : 60,
                          cor: Colors.white,
                          altura: 0.9,
                        ),
                      ),
                      const SizedBox(height: 24),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 576),
                        child: Text(
                          'Grátis para sempre no plano básico. Sem cartão, sem enrolação — só estudo de verdade.',
                          textAlign: TextAlign.center,
                          style: _corpo(
                            desktop ? 20 : 18,
                            cor: Colors.white,
                            altura: 1.6,
                          ),
                        ),
                      ),
                      const SizedBox(height: 40),
                      _BotaoFinal(onPressed: onIniciarJornada),
                    ],
                  ),
                ),
              ),
            ),
          ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BotaoFinal extends StatefulWidget {
  const _BotaoFinal({required this.onPressed});
  final VoidCallback onPressed;

  @override
  State<_BotaoFinal> createState() => _BotaoFinalState();
}

class _BotaoFinalState extends State<_BotaoFinal> {
  bool _sobre = false;
  bool _pressionado = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _sobre = true),
      onExit: (_) => setState(() => _sobre = false),
      child: GestureDetector(
        key: const ValueKey('landing-iniciar-jornada-final'),
        onTap: widget.onPressed,
        onTapDown: (_) => setState(() => _pressionado = true),
        onTapUp: (_) => setState(() => _pressionado = false),
        onTapCancel: () => setState(() => _pressionado = false),
        child: AnimatedScale(
          scale: _pressionado ? 0.95 : (_sobre ? 1.05 : 1),
          duration: const Duration(milliseconds: 200),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 20),
            decoration: BoxDecoration(
              color: _fundo,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      'INICIAR JORNADA',
                      style: _display(20).copyWith(letterSpacing: 0.4),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(Icons.arrow_forward, size: 24, color: _texto),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Rodape igual ao Vacatio, nome e logo do Estudos.
class _Footer extends StatelessWidget {
  const _Footer({
    required this.onEntrar,
    required this.onRecursos,
    required this.onPlanos,
    required this.onFaq,
    required this.onTermos,
    required this.onPrivacidade,
  });

  final VoidCallback onEntrar;
  final VoidCallback onRecursos;
  final VoidCallback onPlanos;
  final VoidCallback onFaq;
  final VoidCallback onTermos;
  final VoidCallback onPrivacidade;

  @override
  Widget build(BuildContext context) {
    final desktop = MediaQuery.sizeOf(context).width >= 1024;
    final marca = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: Image.asset(
            _logo,
            width: 36,
            height: 36,
            fit: BoxFit.cover,
            cacheWidth: 108,
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('ESTUDOS JURÍDICOS', style: _display(20)),
                Text(
                  'Vade Mecum Jurídico · 2026',
                  style: _corpo(12, cor: _mutedTexto),
                ),
              ],
            ),
          ),
        ),
      ],
    );
    final links = Wrap(
      alignment: WrapAlignment.center,
      spacing: 24,
      runSpacing: 8,
      children: [
        _LinkTopo(texto: 'Recursos', onTap: onRecursos),
        _LinkTopo(texto: 'Planos', onTap: onPlanos),
        _LinkTopo(texto: 'FAQ', onTap: onFaq),
        _LinkTopo(texto: 'Termos de Uso', onTap: onTermos),
        _LinkTopo(texto: 'Privacidade', onTap: onPrivacidade),
        _LinkTopo(texto: 'Entrar', onTap: onEntrar),
      ],
    );
    final direitos = Text(
      '© 2026 Estudos Jurídicos · Todos os direitos reservados',
      textAlign: TextAlign.center,
      style: _corpo(12, cor: _mutedTexto),
    );
    return Container(
      key: const ValueKey('landing-rodape'),
      decoration: const BoxDecoration(
        color: _fundo,
        border: Border(top: BorderSide(color: _borda)),
      ),
      padding: EdgeInsets.symmetric(
        horizontal: desktop ? 32 : 20,
        vertical: 48,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1152),
          child: SizedBox(
            width: double.infinity,
            child: desktop
                ? Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(child: marca),
                      const SizedBox(width: 24),
                      links,
                      const SizedBox(width: 24),
                      Flexible(child: direitos),
                    ],
                  )
                : Column(
                    children: [
                      marca,
                      const SizedBox(height: 24),
                      links,
                      const SizedBox(height: 24),
                      direitos,
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
