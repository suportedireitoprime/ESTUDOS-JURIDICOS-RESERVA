// Parte de resumos.dart, regra 598: arquivo gigante quebrado por
// tela, lista, player e dados, mesma biblioteca, sem mudar
// comportamento. Nao importar direto, importar resumos.dart.

part of 'resumos.dart';

/// Markdown leve do conteudo real: titulo, lista, citacao, negrito e
/// paragrafo. Sem pacote novo, porque o pubspec nao muda aqui.
class TextoMarkdownVacatio extends StatelessWidget {
  const TextoMarkdownVacatio({
    super.key,
    required this.texto,
    this.escala = 1,
    this.corTexto = const Color(0xE6FFFFFF),
  });
  final String texto;
  final double escala;
  final Color corTexto;

  List<TextSpan> _trechos(String linha, TextStyle base) {
    final trechos = <TextSpan>[];
    final padrao = RegExp(
      r'(\*\*[^*]+\*\*|__[^_]+__|\*[^*\n]+\*|_[^_\n]+_|`[^`]+`|\[[^\]]+\]\([^)]*\))',
    );
    var inicio = 0;
    void adicionar(String texto, TextStyle estilo) {
      if (texto.isNotEmpty) trechos.add(TextSpan(text: texto, style: estilo));
    }

    for (final achado in padrao.allMatches(linha)) {
      adicionar(linha.substring(inicio, achado.start), base);
      final bruto = achado.group(0)!;
      if (bruto.startsWith('**') || bruto.startsWith('__')) {
        adicionar(
          bruto.substring(2, bruto.length - 2),
          base.copyWith(fontWeight: FontWeight.w400, color: Colors.white),
        );
      } else if (bruto.startsWith('`')) {
        adicionar(
          bruto.substring(1, bruto.length - 1),
          base.copyWith(
            fontFamily: 'monospace',
            color: const Color(0xFF6EE7B7),
          ),
        );
      } else if (bruto.startsWith('[')) {
        final fim = bruto.indexOf(']');
        adicionar(
          bruto.substring(1, fim),
          base.copyWith(
            color: const Color(0xFF6EE7B7),
            decoration: TextDecoration.underline,
          ),
        );
      } else {
        adicionar(
          bruto.substring(1, bruto.length - 1),
          base.copyWith(fontStyle: FontStyle.italic, color: Colors.white70),
        );
      }
      inicio = achado.end;
    }
    adicionar(linha.substring(inicio), base);
    return trechos;
  }

  Widget _texto(String linha, TextStyle base) => Text.rich(
        TextSpan(children: _trechos(linha, base)),
      );

  @override
  Widget build(BuildContext context) {
    final base = TextStyle(
        fontSize: 15 * escala, height: 1.8, color: corTexto);
    final blocos = <Widget>[];
    final limpo = texto.replaceAll(RegExp(r'<!--[\s\S]*?-->'), '');
    final linhas = limpo.split('\n');
    for (var indice = 0; indice < linhas.length; indice++) {
      final bruta = linhas[indice];
      final linha = bruta.trim();
      if (linha.isEmpty) {
        blocos.add(const SizedBox(height: 8));
        continue;
      }
      final imagem = RegExp(r'^!\[([^\]]*)\]\(([^)]+)\)$').firstMatch(linha);
      if (imagem != null) {
        final url = normalizarUrlR2Compartilhado(imagem.group(2));
        blocos.add(Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: LayoutBuilder(builder: (contexto, limites) {
            final largura = limites.maxWidth.isFinite
                ? limites.maxWidth
                : MediaQuery.sizeOf(contexto).width - 40;
            return ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Image.network(
                url,
                width: largura,
                fit: BoxFit.cover,
                cacheWidth: (largura * MediaQuery.devicePixelRatioOf(contexto))
                    .round()
                    .clamp(320, 1600),
                semanticLabel: imagem.group(1),
                errorBuilder: (_, __, ___) => const SizedBox.shrink(),
              ),
            );
          }),
        ));
        continue;
      }
      if (linha.startsWith('|') && linha.endsWith('|')) {
        final linhasTabela = <List<String>>[];
        while (indice < linhas.length) {
          final atual = linhas[indice].trim();
          if (!atual.startsWith('|') || !atual.endsWith('|')) break;
          final celulas = atual
              .substring(1, atual.length - 1)
              .split('|')
              .map((celula) => celula.trim())
              .toList();
          final separador = celulas.every(
            (celula) => RegExp(r'^:?-{3,}:?$').hasMatch(celula),
          );
          if (!separador) linhasTabela.add(celulas);
          indice++;
        }
        indice--;
        if (linhasTabela.isNotEmpty) {
          final colunas = linhasTabela.fold<int>(
            0,
            (maior, linhaTabela) =>
                linhaTabela.length > maior ? linhaTabela.length : maior,
          );
          blocos.add(Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Table(
                defaultColumnWidth: const IntrinsicColumnWidth(),
                border: TableBorder.all(color: _borda),
                children: [
                  for (var l = 0; l < linhasTabela.length; l++)
                    TableRow(
                      decoration: BoxDecoration(
                        color: l == 0
                            ? corPainelResumos.withValues(alpha: 0.16)
                            : Colors.transparent,
                      ),
                      children: [
                        for (var c = 0; c < colunas; c++)
                          ConstrainedBox(
                            constraints: const BoxConstraints(
                              minWidth: 96,
                              maxWidth: 260,
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(10),
                              child: _texto(
                                c < linhasTabela[l].length
                                    ? linhasTabela[l][c]
                                    : '',
                                l == 0
                                    ? base.copyWith(
                                        fontWeight: FontWeight.w400,
                                        color: Colors.white,
                                      )
                                    : base,
                              ),
                            ),
                          ),
                      ],
                    ),
                ],
              ),
            ),
          ));
        }
        continue;
      }
      if (RegExp(r'^(---+|\*\*\*+|___+)$').hasMatch(linha)) {
        blocos.add(const Padding(
          padding: EdgeInsets.symmetric(vertical: 14),
          child: Divider(height: 1, color: _borda),
        ));
        continue;
      }
      if (linha.startsWith('#')) {
        final nivel = RegExp(r'^#{1,6}').firstMatch(linha)!.group(0)!.length;
        final textoTitulo = linha.replaceAll(RegExp(r'^#{1,6}\s*'), '').trim();
        if (blocos.isNotEmpty) {
          final ultimo = blocos.last;
          if (ultimo.key == ValueKey('resumos-heading-$textoTitulo')) {
            continue;
          }
        }
        final tamanho = switch (nivel) {
          1 => 21.0,
          2 => 19.0,
          3 => 17.0,
          _ => 15.5,
        };
        blocos.add(Padding(
          key: ValueKey('resumos-heading-$textoTitulo'),
          padding: EdgeInsets.only(top: nivel == 1 ? 22 : 18, bottom: 7),
          child: _texto(
            textoTitulo,
            TextStyle(
              fontSize: tamanho * escala,
              height: 1.3,
              fontWeight: FontWeight.w400,
              color: Colors.white,
            ),
          ),
        )); 
      } else if (RegExp(r'^[-*+]\s+').hasMatch(linha) ||
          RegExp(r'^\d+[.)]\s+').hasMatch(linha)) {
        final numerada = RegExp(r'^(\d+[.)])\s+(.*)$').firstMatch(linha);
        final recuo = (bruta.length - bruta.trimLeft().length).clamp(0, 8);
        blocos.add(Padding(
          padding: EdgeInsets.only(left: 8 + recuo * 2.0, bottom: 5),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(
              width: numerada == null ? 18 : 30,
              child: numerada == null
                  ? Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Container(
                        width: 5,
                        height: 5,
                        decoration: const BoxDecoration(
                          color: corPainelResumos,
                          shape: BoxShape.circle,
                        ),
                      ),
                    )
                  : Text(
                      numerada.group(1)!,
                      style: base.copyWith(
                        color: corPainelResumos,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
            ),
            Expanded(
              child: _texto(
                numerada?.group(2) ?? linha.replaceFirst(RegExp(r'^[-*+]\s+'), ''),
                base,
              ),
            ),
          ]),
        )); 
      } else if (linha.startsWith('>')) {
        var conteudo = linha.replaceFirst(RegExp(r'^>\s?'), '').trim();
        // Alerta de prova vem em duas linhas de citacao: a primeira
        // so com [!WARNING] e a seguinte com o texto. Juntar as
        // linhas seguidas da citacao num bloco so, senao o marcador
        // era descartado como vazio e o texto abria sem o alerta.
        while (indice + 1 < linhas.length &&
            linhas[indice + 1].trim().startsWith('>')) {
          indice++;
          final seguinte = linhas[indice]
              .trim()
              .replaceFirst(RegExp(r'^>\s?'), '')
              .trim();
          if (seguinte.isNotEmpty) {
            conteudo = conteudo.isEmpty ? seguinte : '$conteudo\n$seguinte';
          }
        }
        final alerta = RegExp(r'^\[!(WARNING|NOTE|TIP|IMPORTANT)\]\s*',
                caseSensitive: false)
            .firstMatch(conteudo);
        final ehAlerta = alerta != null;
        if (alerta != null) conteudo = conteudo.substring(alerta.end).trim();
        if (conteudo.isEmpty) continue;
        final cor = ehAlerta ? const Color(0xFFF59E0B) : corPainelResumos;
        final temAlerta = blocos.any(
            (b) => b.key == const Key('resumos-alerta-prova'));
        blocos.add(Container(
          key: ehAlerta
              ? (temAlerta
                  ? Key('resumos-alerta-prova-${blocos.length}')
                  : const Key('resumos-alerta-prova'))
              : null,
          width: double.infinity,
          margin: const EdgeInsets.symmetric(vertical: 6),
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
          decoration: BoxDecoration(
            color: cor.withValues(alpha: ehAlerta ? 0.13 : 0.08),
            border: Border(left: BorderSide(color: cor, width: 4)),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (ehAlerta) ...[
              Icon(Icons.warning_amber_rounded, color: cor, size: 20),
              const SizedBox(width: 9),
            ],
            Expanded(child: _texto(conteudo, base)),
          ]),
        ));
      } else {
        final parFicha = RegExp(r'^([^:]{2,36}):\s+(.+)$').firstMatch(linha);
        if (parFicha != null && !linha.startsWith('http')) {
          final rotulo = parFicha.group(1)!.trim();
          final valor = parFicha.group(2)!.trim();
          blocos.add(Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.035),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: _borda),
            ),
            child: LayoutBuilder(
              builder: (_, limites) {
                final largo = limites.maxWidth >= 600;
                final wRotulo = Text(
                  rotulo,
                  style: base.copyWith(
                    color: corPainelResumos,
                    fontWeight: FontWeight.w400,
                  ),
                );
                if (largo) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(width: 170, child: wRotulo),
                      const SizedBox(width: 12),
                      Expanded(child: _texto(valor, base)),
                    ],
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    wRotulo,
                    const SizedBox(height: 3),
                    _texto(valor, base),
                  ],
                );
              },
            ),
          ));
        } else {
          blocos.add(Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _texto(linha, base),
          ));
        }
      }
    }
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 760),
      child: SelectionArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: blocos,
        ),
      ),
    );
  }
}

typedef CarregadorConteudoResumoR2 = Future<SubtemaCatalogoPrime?> Function({
  required String area,
  required String tema,
  required String id,
  String? subtema,
});

