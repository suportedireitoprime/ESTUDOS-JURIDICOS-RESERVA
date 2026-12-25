// Formula no estilo equacao aprovado por Wesley pelo print
// da Sumula 2 do STF em 2026-12-23: selo da fonte, titulo
// Equacao, condicoes em caixas grandes com icone, sinal de
// mais em quadrado ambar, igual em quadrado ambar sobre a
// linha, resultado largo azul com check, frase para guardar
// em pilula verde e explicacao embaixo. Componente unico do
// player Lei Seca, das sumulas e da aba Formula do Vade
// Mecum, para o estilo nunca divergir entre os lugares.
import 'package:material_ui/material_ui.dart';

import 'design_vacatio.dart' show PesoNormalSemNegritoForcadoEstudos;

class FormulaArtefatoEstudos extends StatelessWidget {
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

  Widget _caixaCondicao(String texto) {
    return Container(
      key: Key('formula-condicao-$texto'),
      constraints: const BoxConstraints(minHeight: 92),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      decoration: BoxDecoration(
        color: _caixa,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _borda),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(_iconeCondicao(texto), size: 24, color: const Color(0xFFB9BEC9)),
          const SizedBox(height: 9),
          Text(
            texto,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Color(0xFFF4F5F7),
              fontSize: 15,
              height: 1.3,
              fontWeight: FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }

  Widget _sinalQuadrado(String sinal) {
    return Container(
      key: Key('formula-sinal-$sinal'),
      width: 30,
      height: 30,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: _ambar.withValues(alpha: .16),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: _ambar.withValues(alpha: .65)),
      ),
      child: Text(
        sinal,
        style: const TextStyle(
          color: _ambar,
          fontSize: 18,
          height: 1,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _condicoes(List<String> condicoes) {
    if (condicoes.isEmpty) return const SizedBox.shrink();
    return LayoutBuilder(
      builder: (context, limites) {
        // Duas condicoes lado a lado igual ao print. Mais
        // condicoes quebram em linhas de duas, nunca
        // espremem o texto nem cortam a lateral.
        final porLinha = limites.maxWidth >= 300 ? 2 : 1;
        final linhas = <Widget>[];
        for (var i = 0; i < condicoes.length; i += porLinha) {
          final fatia = condicoes.skip(i).take(porLinha).toList();
          if (linhas.isNotEmpty) {
            linhas.add(const SizedBox(height: 10));
            linhas.add(Center(child: _sinalQuadrado('+')));
            linhas.add(const SizedBox(height: 10));
          }
          linhas.add(
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var j = 0; j < fatia.length; j++) ...[
                    if (j > 0) ...[
                      const SizedBox(width: 10),
                      Center(child: _sinalQuadrado('+')),
                      const SizedBox(width: 10),
                    ],
                    Expanded(child: _caixaCondicao(fatia[j])),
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

  Widget _igualNaLinha(String sinal) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Row(
        children: [
          const Expanded(child: Divider(color: _borda, height: 1)),
          const SizedBox(width: 12),
          _sinalQuadrado(sinal),
          const SizedBox(width: 12),
          const Expanded(child: Divider(color: _borda, height: 1)),
        ],
      ),
    );
  }

  Widget _resultado(String resultado, {required bool comExplicacao}) {
    // Explicacao longa nao mora mais dentro da caixa azul:
    // ela desce para bloco proprio em peso normal, para a
    // caixa do resultado ficar curta igual ao print aprovado.
    return Container(
      // Formula com varias equacoes repete o resultado azul:
      // a chave fica so no ultimo, senao chave duplicada quebra
      // a folha inteira (build 173.7, CP art. 1 com duas contas).
      key: comExplicacao ? const Key('formula-resultado-azul') : null,
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      decoration: BoxDecoration(
        color: _azul.withValues(alpha: .13),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _azul, width: 1.4),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.only(top: 2),
                child: Icon(Icons.check_rounded, size: 21, color: _azulClaro),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  resultado,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: _azulClaro,
                    fontSize: 16,
                    height: 1.35,
                    fontWeight: FontWeight.w400,
                  ),
                ),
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
    return PesoNormalSemNegritoForcadoEstudos(
      child: Container(
      key: const Key('formula-equacao-sumula2'),
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
      decoration: BoxDecoration(
        color: _fundo,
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
          Text(
            titulo,
            style: const TextStyle(
              color: Color(0xFFF4F5F7),
              fontSize: 19,
              height: 1.25,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 16),
          Container(
            key: const Key('formula-matematica'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < equacoes.length; i++) ...[
                  if (i > 0) const SizedBox(height: 22),
                  _condicoes(equacoes[i].condicoes),
                  if (equacoes[i].condicoes.isNotEmpty)
                    _igualNaLinha(equacoes[i].sinal),
                  _resultado(
                    equacoes[i].resultado,
                    comExplicacao: i == equacoes.length - 1,
                  ),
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
                        color: _azul,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        '${i + 1}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w400,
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
