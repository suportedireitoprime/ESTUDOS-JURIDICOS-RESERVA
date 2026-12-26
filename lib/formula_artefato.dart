// Formula como quadro de equacao de verdade, regra 652,
// pedido de Wesley em 2026-12-26 pelo print da Sumula:
// selo da fonte, titulo com selo sigma, guia de leitura,
// rotulos Condicoes e Resultado, termos com letra A, B, C
// e icone proprio, sinais grandes em ambar, leitura
// A + B + C = conclusao, resultado azul em destaque,
// entrada em cascata respeitando reduzir animacao, frase
// para guardar verde e explicacao embaixo. Componente
// unico do player Lei Seca, das sumulas e da aba Formula
// do Vade Mecum, para o estilo nunca divergir.
import 'package:material_ui/material_ui.dart';

import 'design_vacatio.dart' show PesoNormalSemNegritoForcadoEstudos;

class FormulaArtefatoEstudos extends StatefulWidget {
  const FormulaArtefatoEstudos({
    super.key,
    required this.frase,
    required this.explicacao,
    required this.passos,
    this.selo = '',
    this.titulo = 'Equação da Fórmula',
  });

  final String frase;
  final String explicacao;
  final List<String> passos;

  /// Identidade da fonte, por exemplo Sumula 2, STF ou
  /// Art. 1, CP. Vazio esconde o selo, sem inventar fonte.
  final String selo;
  final String titulo;

  @override
  State<FormulaArtefatoEstudos> createState() =>
      _FormulaArtefatoEstudosState();
}

class _FormulaArtefatoEstudosState extends State<FormulaArtefatoEstudos>
    with SingleTickerProviderStateMixin {
  late final AnimationController _entrada = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 950),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _entrada.value = 1;
    } else if (!_entrada.isAnimating && _entrada.value == 0) {
      _entrada.forward();
    }
  }

  @override
  void dispose() {
    _entrada.dispose();
    super.dispose();
  }

  String get frase => widget.frase;
  String get explicacao => widget.explicacao;
  List<String> get passos => widget.passos;
  String get selo => widget.selo;
  String get titulo => widget.titulo;

  /// Entrada em cascata: termo, sinal e resultado nascem
  /// um depois do outro, na ordem de leitura da equacao.
  Widget _cascata(int ordem, Widget filho) {
    final inicio = (ordem * .09).clamp(0.0, .62);
    final intervalo = Interval(
      inicio,
      (inicio + .38).clamp(0.0, 1.0),
      curve: Curves.easeOutCubic,
    );
    return AnimatedBuilder(
      animation: _entrada,
      builder: (context, child) {
        final t = intervalo.transform(_entrada.value);
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, 14 * (1 - t)),
            child: Transform.scale(scale: .97 + .03 * t, child: child),
          ),
        );
      },
      child: filho,
    );
  }

  static const _fundo = Color(0xFF181819);
  static const _borda = Color(0xFF2C3038);
  static const _caixa = Color(0xFF1B1E24);
  static const _ambar = Color(0xFFF5A623);
  static const _azul = Color(0xFF2F7BFF);
  static const _azulClaro = Color(0xFF5EA0FF);
  static const _verde = Color(0xFF22C55E);

  bool get _passosCurtos =>
      passos.isNotEmpty &&
      passos.every((p) => !p.contains('?') && p.length <= 40);

  /// Resultado da equacao sempre curto, correcao de Wesley
  /// em 2026-12-23 pelo print da Sumula Vinculante 1: frase
  /// longa gravada no banco nao entra inteira na caixa azul
  /// nem repete na frase para guardar. A conclusao curta e
  /// extraida da propria frase, sem inventar conteudo, e o
  /// texto longo aparece uma vez so, na frase para guardar
  /// separada embaixo.
  String _resultadoCurto(String texto) {
    final limpo = texto.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (limpo.length <= 90) return limpo;
    final frases = limpo
        .split(RegExp(r'(?<=[.!?])\s+'))
        .map((f) => f.trim())
        .where((f) => f.isNotEmpty)
        .toList();
    bool aberturaOuIdentificacao(String f) {
      final t = f.toLowerCase();
      return t.startsWith('para fechar') ||
          t.startsWith('para guardar') ||
          t.startsWith('a fórmula') ||
          t.startsWith('a formula') ||
          t.startsWith('essa é a') ||
          t.startsWith('esse é o') ||
          t.contains('súmula vinculante') && f.length <= 40;
    }

    final candidatas = frases
        .where(
          (f) =>
              f.length >= 18 &&
              f.length <= 90 &&
              !aberturaOuIdentificacao(f),
        )
        .toList();
    if (candidatas.isEmpty) return 'Resultado da fórmula';
    int pontos(String f) {
      final t = f.toLowerCase();
      var p = 0;
      if (t.contains(' só ') || t.contains(' somente ')) p += 4;
      if (t.contains('não ') || t.contains('nao ')) p += 2;
      if (t.contains('vale') || t.contains('cai') || t.contains('fica')) {
        p += 2;
      }
      if (f.length >= 35 && f.length <= 75) p += 2;
      return p;
    }

    candidatas.sort((a, b) {
      final d = pontos(b).compareTo(pontos(a));
      return d != 0 ? d : a.length.compareTo(b.length);
    });
    return candidatas.first;
  }

  bool _textoLongo(String texto) => texto.trim().length > 90;

  /// Linhas da equacao ja separadas em condicoes, sinal e
  /// resultado. Frase sem equacao com passos curtos usa os
  /// passos gravados como condicoes e a frase como
  /// resultado, sem inventar conteudo novo.
  List<({List<String> condicoes, String sinal, String resultado})>
  get _equacoes {
    final linhas = frase
        .trim()
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();
    final temEquacao = linhas.any((l) => RegExp(r'\s(=|≠|→)\s').hasMatch(l));
    if (!temEquacao && _passosCurtos) {
      return [
        (
          condicoes: passos.map((p) => p.trim()).toList(),
          sinal: '=',
          resultado: _resultadoCurto(frase),
        ),
      ];
    }
    return [
      for (final linha in linhas)
        () {
          final corte = RegExp(r'\s(=|≠|→)\s').firstMatch(linha);
          if (corte == null) {
            return (
              condicoes: const <String>[],
              sinal: '=',
              resultado: _resultadoCurto(linha),
            );
          }
          return (
            condicoes: linha
                .substring(0, corte.start)
                .split(RegExp(r'\s\+\s'))
                .map((c) => c.trim())
                .where((c) => c.isNotEmpty)
                .toList(),
            sinal: corte.group(1)!,
            resultado: _resultadoCurto(linha.substring(corte.end)),
          );
        }(),
    ];
  }

  IconData _iconeCondicao(String texto) {
    final t = texto.toLowerCase();
    if (t.contains('ato jurídico') || t.contains('ato juridico')) {
      return Icons.verified_outlined;
    }
    if (t.contains('caso concreto') || t.contains('exame concreto')) {
      return Icons.fact_check_outlined;
    }
    if (t.contains('adesão') || t.contains('adesao') ||
        t.contains('acordo') || t.contains('termo')) {
      return Icons.assignment_turned_in_outlined;
    }
    if (t.contains('súmula') || t.contains('sumula')) {
      return Icons.balance_rounded;
    }
    if (t.contains('preso') || t.contains('prisão') || t.contains('prisao')) {
      return Icons.lock_outline_rounded;
    }
    if (t.contains('dia') ||
        t.contains('tempo') ||
        t.contains('prazo') ||
        t.contains('anterior') ||
        t.contains('depois') ||
        t.contains('vigência') ||
        t.contains('vigencia')) {
      return Icons.schedule_rounded;
    }
    if (t.contains('lei') || t.contains('regra')) {
      return Icons.menu_book_outlined;
    }
    if (t.contains('crime') || t.contains('conduta') || t.contains('fato')) {
      return Icons.gavel_rounded;
    }
    if (t.contains('pena') || t.contains('punição') || t.contains('punicao')) {
      return Icons.balance_rounded;
    }
    if (t.contains('território') ||
        t.contains('territorio') ||
        t.contains('navio') ||
        t.contains('avião') ||
        t.contains('aviao')) {
      return Icons.public_rounded;
    }
    if (t.contains('liberdade') || t.contains('soltura')) {
      return Icons.lock_open_rounded;
    }
    return Icons.check_circle_outline_rounded;
  }

  Widget _caixaCondicao(String texto, int indice) {
    final letra = String.fromCharCode(65 + (indice % 26));
    return Container(
      key: Key('formula-condicao-$texto'),
      constraints: const BoxConstraints(minHeight: 108),
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF232833), Color(0xFF171B22)],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF39404D)),
        boxShadow: const [
          BoxShadow(color: Color(0x33000000), blurRadius: 10, offset: Offset(0, 4)),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                key: Key('formula-letra-$letra'),
                width: 24,
                height: 24,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: _ambar,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  letra,
                  style: const TextStyle(
                    color: Color(0xFF1A1206),
                    fontSize: 13,
                    height: 1,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Icon(_iconeCondicao(texto), size: 23, color: _ambar),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            texto,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Color(0xFFF4F5F7),
              fontSize: 15.5,
              height: 1.32,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _sinalQuadrado(String sinal, {bool grande = false, int ordem = 0}) {
    final tamanho = grande ? 42.0 : 34.0;
    return Container(
      // Chave simples so no primeiro sinal de cada tipo, os
      // irmaos ganham sufixo para nunca duplicar chave.
      key: ordem == 0
          ? Key('formula-sinal-$sinal')
          : Key('formula-sinal-$sinal-$ordem'),
      width: tamanho,
      height: tamanho,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFC44D), Color(0xFFF08C00)],
        ),
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: _ambar.withValues(alpha: .38),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Text(
        sinal,
        style: TextStyle(
          color: const Color(0xFF1A1206),
          fontSize: grande ? 24 : 21,
          height: 1,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  Widget _rotulo(String texto, Color cor) {
    return Text(
      texto,
      style: TextStyle(
        color: cor,
        fontSize: 11,
        height: 1.2,
        letterSpacing: 1.6,
        fontWeight: FontWeight.w700,
      ),
    );
  }

  Widget _condicoes(List<String> condicoes, int ordemBase) {
    if (condicoes.isEmpty) return const SizedBox.shrink();
    return LayoutBuilder(
      builder: (context, limites) {
        final largura = limites.maxWidth;
        // Desktop largo: todos os termos numa linha so, como
        // equacao escrita. Celular: dois por linha e o termo
        // impar final centrado com a largura de um termo,
        // nunca esticado de ponta a ponta como no print.
        final porLinha = largura < 300
            ? 1
            : (largura >= 720 && condicoes.length <= 4
                  ? condicoes.length
                  : 2);
        var sinais = 0;
        var ordem = ordemBase;
        int proximaOrdem() => ordem++;
        final linhas = <Widget>[];
        for (var i = 0; i < condicoes.length; i += porLinha) {
          final fatia = condicoes.skip(i).take(porLinha).toList();
          if (linhas.isNotEmpty) {
            linhas.add(const SizedBox(height: 10));
            linhas.add(
              Center(
                child: _cascata(
                  proximaOrdem(),
                  _sinalQuadrado('+', ordem: sinais++),
                ),
              ),
            );
            linhas.add(const SizedBox(height: 10));
          }
          final larguraTermo = porLinha == 1
              ? largura
              : (largura - 50 * (porLinha - 1)) / porLinha;
          linhas.add(
            IntrinsicHeight(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var j = 0; j < fatia.length; j++) ...[
                    if (j > 0) ...[
                      const SizedBox(width: 8),
                      Center(
                        child: _cascata(
                          proximaOrdem(),
                          _sinalQuadrado('+', ordem: sinais++),
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],
                    SizedBox(
                      width: larguraTermo,
                      child: _cascata(
                        proximaOrdem(),
                        _caixaCondicao(fatia[j], i + j),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
        }
        return Column(children: linhas);
      },
    );
  }

  Widget _igualNaLinha(String sinal, int ordem) {
    Widget linha(bool esquerda) => Expanded(
      child: Container(
        height: 2,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: esquerda ? Alignment.centerLeft : Alignment.centerRight,
            end: esquerda ? Alignment.centerRight : Alignment.centerLeft,
            colors: [
              _ambar.withValues(alpha: 0),
              _ambar.withValues(alpha: .75),
            ],
          ),
          borderRadius: BorderRadius.circular(999),
        ),
      ),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Row(
        children: [
          linha(true),
          const SizedBox(width: 12),
          _cascata(ordem, _sinalQuadrado(sinal, grande: true)),
          const SizedBox(width: 12),
          linha(false),
        ],
      ),
    );
  }

  /// Leitura da equacao em letras, para a pessoa guardar a
  /// conta: A + B + C = conclusao.
  Widget _leitura(int totalCondicoes, String sinal, {required bool ultima}) {
    if (totalCondicoes == 0) return const SizedBox.shrink();
    final letras = [
      for (var i = 0; i < totalCondicoes; i++)
        String.fromCharCode(65 + (i % 26)),
    ].join(' + ');
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Center(
        child: Container(
          key: ultima ? const Key('formula-leitura') : null,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          decoration: BoxDecoration(
            color: _ambar.withValues(alpha: .12),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: _ambar.withValues(alpha: .45)),
          ),
          child: Text(
            '$letras $sinal conclusão',
            style: const TextStyle(
              color: Color(0xFFFFD38A),
              fontSize: 13,
              height: 1.2,
              letterSpacing: .4,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }

  Widget _resultado(String resultado, {required bool comExplicacao}) {
    // Resultado como conclusao da conta: rotulo, check em
    // selo, texto maior e sigma de fundo como marca do
    // quadro, sem competir com a leitura.
    return Container(
      key: comExplicacao ? const Key('formula-resultado-azul') : null,
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _azul.withValues(alpha: .30),
            _azul.withValues(alpha: .12),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _azul, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: _azul.withValues(alpha: .28),
            blurRadius: 16,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -6,
            top: -22,
            child: Text(
              'Σ',
              style: TextStyle(
                color: _azulClaro.withValues(alpha: .14),
                fontSize: 92,
                height: 1,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          Column(
            children: [
              _rotulo('RESULTADO', _azulClaro),
              const SizedBox(height: 9),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 26,
                    height: 26,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                      color: _azul,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.check_rounded,
                      size: 17,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Flexible(
                    child: Text(
                      resultado,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Color(0xFFDCEBFF),
                        fontSize: 17,
                        height: 1.38,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  TextSpan _trechoPasso(String passo) {
    const base = TextStyle(
      color: Color(0xFFDFE2E8),
      fontSize: 14,
      height: 1.5,
      fontWeight: FontWeight.w400,
    );
    final corte = passo.indexOf('?');
    if (corte < 0) {
      return TextSpan(
        text: passo.trim(),
        style: base.copyWith(fontWeight: FontWeight.w400),
      );
    }
    return TextSpan(
      children: [
        TextSpan(
          text: passo.substring(0, corte + 1),
          style: base.copyWith(fontWeight: FontWeight.w400),
        ),
        TextSpan(text: passo.substring(corte + 1), style: base),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final equacoes = _equacoes;
    // Frase para guardar separada: texto longo aparece uma
    // vez so aqui, em cartao retangular. Frase curta de
    // equacao continua na pilula, sem repetir texto longo.
    final fraseCompleta = frase.trim().replaceAll(RegExp(r'\s+'), ' ');
    final fraseGuardar = _textoLongo(fraseCompleta)
        ? fraseCompleta
        : (equacoes.isEmpty ? '' : equacoes.last.resultado.trim());
    final explicacaoLimpa = explicacao.trim();
    final mostrarExplicacao =
        explicacaoLimpa.isNotEmpty && explicacaoLimpa != fraseGuardar;
    // Passos curtos ja viraram as caixas de condicao, nao
    // repetem embaixo. Passos longos continuam numerados.
    final passosLongos = _passosCurtos ? const <String>[] : passos;
    // Ordem da cascata calculada antes do layout: termos e
    // sinais intercalados, depois igual e resultado. O
    // LayoutBuilder das condicoes roda depois do build, por
    // isso contador compartilhado inverteria a entrada.
    final basesCascata = <int>[];
    var acumuladoCascata = 0;
    for (final equacao in equacoes) {
      basesCascata.add(acumuladoCascata);
      final n = equacao.condicoes.length;
      acumuladoCascata += n == 0 ? 1 : 2 * n + 1;
    }
    return PesoNormalSemNegritoForcadoEstudos(
      child: Container(
      key: const Key('formula-equacao-sumula2'),
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1D2026), _fundo],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _borda),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (selo.trim().isNotEmpty) ...[
            Align(
              alignment: Alignment.centerLeft,
              child: Container(
                key: const Key('formula-selo-fonte'),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: _caixa,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: _borda),
                ),
                child: Text(
                  selo.trim(),
                  style: const TextStyle(
                    color: Color(0xFFB9BEC9),
                    fontSize: 12.5,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                key: const Key('formula-selo-sigma'),
                width: 42,
                height: 42,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFFFFC44D), Color(0xFFF08C00)],
                  ),
                  borderRadius: BorderRadius.circular(13),
                  boxShadow: [
                    BoxShadow(
                      color: _ambar.withValues(alpha: .35),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: const Text(
                  'Σ',
                  style: TextStyle(
                    color: Color(0xFF1A1206),
                    fontSize: 24,
                    height: 1,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      titulo,
                      style: const TextStyle(
                        color: Color(0xFFF4F5F7),
                        fontSize: 20,
                        height: 1.25,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    const Text(
                      'Some as condições. O resultado é a conclusão.',
                      style: TextStyle(
                        color: Color(0xFFB9BEC9),
                        fontSize: 13,
                        height: 1.35,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            key: const Key('formula-matematica'),
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 16),
            decoration: BoxDecoration(
              color: const Color(0xFF121419),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: _ambar.withValues(alpha: .28)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < equacoes.length; i++) ...[
                  if (i > 0) const SizedBox(height: 24),
                  if (equacoes[i].condicoes.isNotEmpty) ...[
                    Center(child: _rotulo('CONDIÇÕES', _ambar)),
                    const SizedBox(height: 11),
                  ],
                  _condicoes(equacoes[i].condicoes, basesCascata[i]),
                  if (equacoes[i].condicoes.isNotEmpty)
                    _igualNaLinha(equacoes[i].sinal, basesCascata[i] + 2 * equacoes[i].condicoes.length - 1),
                  _cascata(
                    basesCascata[i] +
                        (equacoes[i].condicoes.isEmpty
                            ? 0
                            : 2 * equacoes[i].condicoes.length),
                    _resultado(
                      equacoes[i].resultado,
                      comExplicacao: i == equacoes.length - 1,
                    ),
                  ),
                  _leitura(equacoes[i].condicoes.length, equacoes[i].sinal, ultima: i == equacoes.length - 1),
                ],
              ],
            ),
          ),
          if (mostrarExplicacao) ...[
            const SizedBox(height: 14),
            Container(
              key: const Key('formula-explicacao'),
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
              decoration: BoxDecoration(
                color: _caixa,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: _borda),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Por que funciona',
                    style: TextStyle(
                      color: Color(0xFFB9BEC9),
                      fontSize: 12.5,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    explicacaoLimpa,
                    style: const TextStyle(
                      color: Color(0xFFDFE2E8),
                      fontSize: 14.5,
                      height: 1.5,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (fraseGuardar.isNotEmpty) ...[
            const SizedBox(height: 14),
            Container(
              key: const Key('formula-frase-guardar'),
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
              decoration: BoxDecoration(
                color: _verde.withValues(alpha: .12),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: _verde.withValues(alpha: .5)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 1),
                    child: Icon(
                      Icons.check_circle_outline_rounded,
                      size: 18,
                      color: _verde,
                    ),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Frase para guardar',
                          style: TextStyle(
                            color: _verde,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          fraseGuardar,
                          style: const TextStyle(
                            color: Color(0xFFD9F7E3),
                            fontSize: 14.5,
                            height: 1.45,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (passosLongos.isNotEmpty) ...[
            const SizedBox(height: 16),
            for (var i = 0; i < passosLongos.length; i++) ...[
              if (i > 0) const SizedBox(height: 9),
              Container(
                key: Key('formula-passo-${i + 1}'),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: _caixa,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: _borda),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 26,
                      height: 26,
                      alignment: Alignment.center,
                      decoration: const BoxDecoration(
                        color: _ambar,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        '${i + 1}',
                        style: const TextStyle(
                          color: Color(0xFF1A1206),
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 11),
                    Expanded(child: Text.rich(_trechoPasso(passosLongos[i]))),
                  ],
                ),
              ),
            ],
          ],
        ],
      ),
      ),
    );
  }
}
