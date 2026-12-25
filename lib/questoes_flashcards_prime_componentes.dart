// Parte de questoes_flashcards_prime.dart, regra 598: arquivo gigante quebrado por
// tela, lista, player e dados, mesma biblioteca, sem mudar
// comportamento. Nao importar direto, importar questoes_flashcards_prime.dart.

part of 'questoes_flashcards_prime.dart';

class _CabecalhoTemaTopico extends StatefulWidget {
  const _CabecalhoTemaTopico({
    required this.tema,
    required this.topico,
    required this.chave,
    this.corDestaque = corCartaoFlashcardRoxo,
    this.rotuloTema = 'TEMA',
    this.rotuloTopico = 'TÓPICO',
    this.linhaExtra,
  });
  final String? tema;
  final String? topico;
  final String chave;
  final String rotuloTema;
  final String rotuloTopico;
  final (String, String)? linhaExtra;
  final Color corDestaque;
  @override
  State<_CabecalhoTemaTopico> createState() => _CabecalhoTemaTopicoState();
}

class _CabecalhoTemaTopicoState extends State<_CabecalhoTemaTopico> {
  bool _expandido = false;

  @override
  Widget build(BuildContext context) {
    final temas = partesTemaTopicoPrime(widget.tema);
    final topicos = partesTemaTopicoPrime(widget.topico);
    final temaPrincipal = temas.isEmpty ? '' : temas.first;
    final topicoPrincipal = topicos.isEmpty ? '' : topicos.first;
    final mostrarTopico = topicoPrincipal.isNotEmpty &&
        topicoPrincipal.toLowerCase() != temaPrincipal.toLowerCase();
    if (temaPrincipal.isEmpty && !mostrarTopico && widget.linhaExtra == null) {
      return const SizedBox.shrink();
    }
    final principais = {
      temaPrincipal.toLowerCase(),
      if (mostrarTopico) topicoPrincipal.toLowerCase(),
    };
    final extras = <String>[];
    for (final parte in [...temas.skip(1), ...topicos.skip(1)]) {
      if (principais.contains(parte.toLowerCase())) continue;
      if (extras.any((e) => e.toLowerCase() == parte.toLowerCase())) {
        continue;
      }
      extras.add(parte);
    }
    // Sem negrito em texto nenhum do cabecalho, ordem de Mason em
    // 2026-12-19: rotulo e valor em peso normal, so a cor separa.
    Widget linha(String rotulo, String valor) => Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: PesoNormalSemNegritoForcadoEstudos(
        child: RichText(
        text: TextSpan(
          style: const TextStyle(height: 1.35, fontWeight: FontWeight.w400),
          children: [
            TextSpan(
              text: '$rotulo  ',
              style: TextStyle(
                color: widget.corDestaque,
                fontSize: 11,
                fontWeight: FontWeight.w400,
                letterSpacing: 1.2,
              ),
            ),
            TextSpan(
              text: valor,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.w400,
              ),
            ),
          ],
        ),
        ),
      ),
    );
    return Container(
      key: Key(widget.chave),
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 11, 14, 6),
      decoration: BoxDecoration(
        color: Color.lerp(widget.corDestaque, Colors.black, .82)!,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: widget.corDestaque.withValues(alpha: .55),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (temaPrincipal.isNotEmpty) linha(widget.rotuloTema, temaPrincipal),
          if (mostrarTopico) linha(widget.rotuloTopico, topicoPrincipal),
          if (widget.linhaExtra != null)
            linha(widget.linhaExtra!.$1, widget.linhaExtra!.$2),
          if (extras.isNotEmpty) ...[
            InkWell(
              key: Key('${widget.chave}-expandir'),
              borderRadius: BorderRadius.circular(8),
              onTap: () => setState(() => _expandido = !_expandido),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _expandido
                          ? 'Mostrar menos'
                          : 'Ver todos os temas e tópicos (+${extras.length})',
                      style: TextStyle(
                        color: widget.corDestaque,
                        fontSize: 13,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    const SizedBox(width: 4),
                    AnimatedRotation(
                      turns: _expandido ? .5 : 0,
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeOutCubic,
                      child: const Icon(
                        Icons.expand_more,
                        size: 18,
                        color: corCartaoFlashcardRoxo,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 260),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: _expandido
                  ? Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (final extra in extras)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 4),
                              child: Text(
                                '•  $extra',
                                style: const TextStyle(
                                  color: corMutedTexto,
                                  fontSize: 13.5,
                                  height: 1.4,
                                  fontWeight: FontWeight.w400,
                                ),
                              ),
                            ),
                        ],
                      ),
                    )
                  : const SizedBox(width: double.infinity),
            ),
          ],
        ],
      ),
    );
  }
}


/// Rotulos do cabecalho do flashcard, regra 557: card de lei
/// mostra a lei e o artigo onde a pessoa esta, com a parte
/// correta do artigo, caput, paragrafo, inciso ou alinea
/// conforme a origem. Card de materia continua tema e topico.
/// Sem metadado de artigo, nada e inventado.
(String, String, String, String, (String, String)?) rotulosFlashcardPrime(
    FlashcardPrime c) {
  final base = _s(c.baseLegal);
  final artigoBruto = _s(c.artigoNumero);
  var lei = _s(c.leiNome);
  if (lei.isEmpty) {
    final m = RegExp(
            r'(Código Penal|Código Civil|Código de Processo Civil|Código de Processo Penal|Constituição Federal|CLT|Código Tributário Nacional|Código de Defesa do Consumidor|Código de Trânsito Brasileiro|Estatuto[^,;]*)',
            caseSensitive: false)
        .firstMatch(base);
    if (m != null) lei = m.group(1)!;
  }
  if (lei.isEmpty &&
      artigoBruto.isNotEmpty &&
      _s(c.tipo).toLowerCase() == 'conceitual' &&
      _s(c.area).toLowerCase().contains('penal')) {
    lei = 'Código Penal';
  }
  if (lei.isEmpty) {
    return (
      'TEMA',
      _s(c.area).isNotEmpty ? c.area! : _s(c.tema),
      'TÓPICO',
      _s(c.subtema).isNotEmpty ? c.subtema! : _s(c.tema),
      null,
    );
  }
  var artigo = artigoBruto;
  if (artigo.isEmpty) {
    final m = RegExp(r'art(?:igo)?\.?\s*([0-9]+[A-Za-z\-]*)',
            caseSensitive: false)
        .firstMatch(base);
    if (m != null) artigo = m.group(1)!;
  }
  final fonteParte = '${_s(c.parteArtigo)} $base ${_s(c.subtema)} ${_s(c.tema)}';
  String? parte;
  final paragrafo =
      RegExp(r'(§\s*[0-9]+[ºo]?|parágrafo único)', caseSensitive: false)
          .firstMatch(fonteParte);
  final inciso = RegExp(r'inciso\s+([IVXLCDM]+)', caseSensitive: false)
      .firstMatch(fonteParte);
  final alinea =
      RegExp(r'alínea\s+["“]?([a-z])', caseSensitive: false)
          .firstMatch(fonteParte);
  if (alinea != null) {
    parte = 'Alínea ${alinea.group(1)}';
  } else if (inciso != null) {
    parte = 'Inciso ${inciso.group(1)!.toUpperCase()}';
  } else if (paragrafo != null) {
    parte = paragrafo.group(1)!.toLowerCase().contains('único')
        ? 'Parágrafo único'
        : paragrafo.group(1)!;
  } else if (fonteParte.toLowerCase().contains('caput')) {
    parte = 'Caput';
  } else if (artigo.isNotEmpty) {
    parte = 'Caput';
  }
  return (
    'LEI',
    lei,
    artigo.isEmpty ? 'TEMA' : 'ARTIGO',
    artigo.isEmpty ? _s(c.tema) : 'Art. $artigo',
    parte == null ? null : ('PARTE', parte),
  );
}


/// Blocos do verso sem repeticao, regra 557: exemplo, base
/// legal, dica e reforco so aparecem uma vez e nunca repetem
/// texto ja presente na resposta, comparando sem acento, sem
/// caixa e sem o rotulo do bloco.
List<String> extrasFlashcardPrime(FlashcardPrime c) {
  String normalizar(String v) {
    var t = limparMarkdown(v).toLowerCase();
    const acentos = {'á':'a','à':'a','â':'a','ã':'a','é':'e','ê':'e','í':'i','ó':'o','ô':'o','õ':'o','ú':'u','ç':'c'};
    acentos.forEach((k, v) => t = t.replaceAll(k, v));
    t = t.replaceFirst(RegExp(r'^(exemplo|base legal|dica|efeito)\s*:\s*'), '');
    return t.replaceAll(RegExp(r'[^a-z0-9 ]'), ' ').replaceAll(RegExp(r'\s+'), ' ').trim();
  }
  final resposta = normalizar(c.resposta);
  final vistos = <String>[];
  final saida = <String>[];
  for (final bloco in [
    if (_s(c.exemplo).isNotEmpty) 'Exemplo: ${c.exemplo}',
    if (_s(c.baseLegal).isNotEmpty) 'Base legal: ${c.baseLegal}',
    if (_s(c.dica).isNotEmpty) 'Dica: ${c.dica}',
    if (_s(c.reforco).isNotEmpty) c.reforco!,
  ]) {
    final chave = normalizar(bloco);
    if (chave.isEmpty) continue;
    if (resposta.contains(chave) || chave.contains(resposta)) continue;
    if (vistos.any((v) => v == chave || v.contains(chave) || chave.contains(v))) continue;
    vistos.add(chave);
    saida.add(bloco);
  }
  return saida;
}


/// Lista numerada embutida em texto corrido, regra 557: itens
/// 1, 2, 3 em sequencia quebram linha com respiro entre itens,
/// no verso do flashcard e na explicacao da questao. Artigo de
/// lei, decimal e numero comum nao quebram, so sequencia que
/// comeca em 1 e sobe de um em um com maiuscula depois.
String formatarListaNumeradaEstudos(String texto) {
  final padrao = RegExp(r'(^|[\s;:])([1-9]\d?)[.)]\s+(?=[A-ZÁÀÂÃÉÊÍÓÔÕÚÇ])');
  final achados = padrao.allMatches(texto).toList();
  if (achados.length < 2) return texto;
  var esperado = 1;
  final cortes = <Match>[];
  for (final m in achados) {
    final numero = int.parse(m.group(2)!);
    if (numero == esperado) {
      cortes.add(m);
      esperado++;
    }
  }
  if (cortes.length < 2 || cortes.first.group(2) != '1') return texto;
  final saida = StringBuffer();
  var posicao = 0;
  for (final m in cortes) {
    final inicioNumero = m.start + m.group(1)!.length;
    saida.write(texto.substring(posicao, inicioNumero).trimRight());
    if (saida.isNotEmpty) saida.write('\n\n');
    posicao = inicioNumero;
  }
  saida.write(texto.substring(posicao));
  return saida.toString();
}

/// Botao Ver comentario completo com reflexo varrendo, regra 562.
/// Mesmo desenho do Ver boletim regra 555, reduzir movimento para.
class _BotaoVerComentarioCompleto extends StatefulWidget {
  const _BotaoVerComentarioCompleto({
    required this.acertou,
    required this.onPressed,
  });
  final bool acertou;
  final VoidCallback onPressed;
  @override
  State<_BotaoVerComentarioCompleto> createState() =>
      _BotaoVerComentarioCompletoState();
}

class _BotaoVerComentarioCompletoState
    extends State<_BotaoVerComentarioCompleto>
    with SingleTickerProviderStateMixin {
  late final AnimationController _reflexo = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  );
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _reflexo.stop();
      _reflexo.value = 0;
    } else if (!_reflexo.isAnimating) {
      _reflexo.repeat();
    }
  }

  @override
  void dispose() {
    _reflexo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final semMovimento = MediaQuery.disableAnimationsOf(context);
    final cor = widget.acertou
        ? const Color(0xFF8FD6AC)
        : const Color(0xFFF0A3A3);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: cor.withValues(alpha: .28),
            blurRadius: 16,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Material(
        color: cor.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: const Key('sessao-comentario'),
          onTap: widget.onPressed,
          child: Container(
            height: 56,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: cor.withValues(alpha: .55)),
            ),
            child: LayoutBuilder(
              builder: (context, caixa) => AnimatedBuilder(
                animation: _reflexo,
                builder: (context, _) => Stack(
                  children: [
                    Positioned(
                      key: const Key('sessao-comentario-reflexo'),
                      left: -90 + _reflexo.value * (caixa.maxWidth + 180),
                      top: -10,
                      bottom: -10,
                      width: 74,
                      child: Transform.rotate(
                        angle: .42,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                Colors.transparent,
                                Colors.white.withValues(
                                  alpha: semMovimento ? 0 : .34,
                                ),
                                Colors.transparent,
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    // Build 176 erro 2: icone mais rotulo estouravam
                    // 11 a 33px na largura da sessao. FittedBox
                    // encolhe o conjunto so o necessario, sem cortar
                    // o texto nem encostar nas bordas.
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.chat_bubble_outline,
                                color: cor,
                                size: 21,
                              ),
                              const SizedBox(width: 9),
                              Text(
                                'Ver comentário completo',
                                maxLines: 1,
                                style: TextStyle(
                                  color: cor,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w400,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

