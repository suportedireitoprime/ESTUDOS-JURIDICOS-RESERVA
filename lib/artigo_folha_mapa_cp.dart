import 'package:material_ui/material_ui.dart';

import 'artigo_micro_animacao.dart';
import 'conteudo_remoto.dart';
import 'tema_estudos.dart';

/// Folha completa no mesmo estilo do Mapa Mental PDF versao 2,
/// mas sem o branco do papel, ordem de Mason em 2026-12-19: fundo
/// cinza em largura toda, exatamente igual ao fundo global do
/// aplicativo, corFundo, sem retangulo mais claro por cima dele.
/// Selo do formato, titulo central
/// em pilula vermelha principal, personagem exclusivo do
/// artigo, selo amarelo compacto com o numero, resumo em uma
/// linha e ramos ligados por
/// espinha pontilhada com no amarelo numerado e seta. Diferente
/// dos cards escuros antigos, aqui o conteudo inteiro da aba fica
/// visivel de uma vez, como uma folha de PDF, sem esconder parte
/// atras de alternancia nem atras de toque para o detalhe.
class RamoFolhaMapaArtigoCp {
  const RamoFolhaMapaArtigoCp({
    required this.titulo,
    required this.palavraChave,
    required this.resumo,
    this.itens = const [],
    this.nota = '',
    this.icone,
    this.destaques = const [],
    this.tabela,
    this.fluxo = const [],
  });

  final String titulo;
  final String palavraChave;
  final String resumo;
  final List<String> itens;
  final String nota;
  final IconData? icone;
  // Identificacao visual pedida por Mason em 2026-12-20 as
  // 16:09: grifos nas partes importantes, tabela rapida e
  // flechas de fluxo onde ajudam, sem poluir a folha.
  final List<String> destaques;
  final TabelaFolhaMapaArtigoCp? tabela;
  final List<String> fluxo;
}

class TabelaFolhaMapaArtigoCp {
  const TabelaFolhaMapaArtigoCp({
    required this.titulo,
    required this.colunas,
    required this.linhas,
  });

  final String titulo;
  final List<String> colunas;
  final List<List<String>> linhas;
}

/// Zoom suave de entrada da foto emoldurada, ordem de Mason em
/// 2026-12-20 as 16:09: toda vez que a imagem surge ela da um
/// zoom uma vez, sem zoom constante, sem cortar moldura nem
/// legenda, parado em reducao de movimento.
class ZoomEntradaImagemFolha extends StatelessWidget {
  const ZoomEntradaImagemFolha({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return ClipRect(child: child);
    }
    return ClipRect(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 1.14, end: 1),
        duration: const Duration(milliseconds: 900),
        curve: Curves.easeOutCubic,
        builder: (context, escala, filho) =>
            Transform.scale(scale: escala, child: filho),
        child: child,
      ),
    );
  }
}

// Personagem da folha e a mesma imagem JPG do mapa mental do
// artigo, correcao de Mason em 2026-12-20 as 15:43: mesmo
// estilo e qualidade do mapa, nunca variante vazada pixelada
// nem personagem generica desenhada em codigo.
/// URL da cena no R2, com cache local na exibicao. Nada
/// pesado na build, arquitetura de Mason em 2026-12-21. O
/// nome antigo fica, agora devolvendo URL e nao asset.
String assetPersonagemArtigoCp(int numero) => urlR2Conteudo(
  switch (numero) {
    1 => 'mapas/personagem-codigo-penal-art1-legalidade.jpg',
    2 => 'mapas/personagem-codigo-penal-art2-tempo.jpg',
    _ => 'mapas/cp/personagem-cp-art-$numero.jpg',
  },
);

class FolhaMapaArtigoCp extends StatelessWidget {
  const FolhaMapaArtigoCp({
    super.key,
    required this.numero,
    required this.formato,
    required this.tituloCentral,
    required this.resumoCentral,
    required this.ramos,
    required this.fonte,
    this.rodape,
    this.imagemCena,
    this.mostrarPersonagem = true,
    this.leiNome = 'Código Penal',
    this.rotuloArtigo,
    this.seloTexto,
    this.assetPersonagem,
    this.identificador,
  });

  final int numero;
  final String formato;
  final String tituloCentral;
  final String resumoCentral;
  final List<RamoFolhaMapaArtigoCp> ramos;
  final double fonte;
  final Widget? rodape;
  final Widget? imagemCena;
  final bool mostrarPersonagem;
  // Generalizacao de 2026-12-20: a mesma folha aprovada do piloto
  // CP serve qualquer lei alimentada pela tabela, sem trocar o
  // formato ao trocar a fonte. Sem estes campos, o comportamento
  // do CP continua identico, caminho, personagem e selo de antes.
  final String leiNome;
  final String? rotuloArtigo;
  final String? seloTexto;
  final String? assetPersonagem;
  final String? identificador;

  String get _id => identificador ?? 'cp-art$numero';
  String get _rotulo => rotuloArtigo ?? 'Art. $numeroº';
  String get _selo => seloTexto ?? '$numeroº';
  String get _asset => assetPersonagem ?? assetPersonagemArtigoCp(numero);

  // Vermelho principal do aplicativo na folha, ordem de Mason em
  // 2026-12-19 depois do print do art. 3: trocar o azul por
  // vermelho para combinar com a aba e com o fundo cinza. Titulo
  // central, selo do formato e titulo de ramo usam a familia
  // vermelha, nunca azul nem azul-marinho nesta folha.
  static const _vermelho = corPrincipal;
  static const _vermelhoEscuro = Color(0xFF701526);
  static const _amarelo = Color(0xFFFFD400);
  // Fundo da folha igual ao fundo global, correcao de Mason em
  // 2026-12-19 depois do print do art. 3: nada de cinza um tom
  // acima nem superficie de card. E o proprio token corFundo do
  // tema, 0xFF181819, e a borda da folha usa a mesma cor para a
  // folha nao desenhar retangulo sobre o fundo. So as caixas
  // internas de resumo e atencao ficam um tom acima, como card.
  // Texto claro e vermelho claro para o contraste continuar forte.
  static const _fundoFolha = corFundo;
  static const _fundoInterno = Color(0xFF24262B);
  static const _bordaFolha = corFundo;
  static const _vermelhoClaro = Color(0xFFFF8FA3);
  static const _texto = Color(0xFFFAFAFA);
  static const _textoSuave = Color(0xFFD7DCE6);
  static const _icones = <IconData>[
    Icons.balance_outlined,
    Icons.gavel_outlined,
    Icons.menu_book_outlined,
    Icons.account_tree_outlined,
    Icons.warning_amber_outlined,
    Icons.school_outlined,
  ];

  String get _slug => formato
      .toLowerCase()
      .replaceAll('ç', 'c')
      .replaceAll('ã', 'a')
      .replaceAll(' ', '-');

  int get _totalElementos =>
      ramos.length +
      ramos.fold<int>(0, (total, ramo) => total + ramo.itens.length);

  double get _corpo => fonte.clamp(14.0, 17.0).toDouble();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (contexto, restricoes) {
        final largo = restricoes.maxWidth >= 720;
        // Cabecalho apresentavel, correcao de Mason em
        // 2026-12-20 as 15:57 a partir do print do Entenda do
        // CPC art. 2: titulo respirando em largura toda e foto
        // grande em bloco proprio emoldurado abaixo dele,
        // nunca foto apertada ao lado do titulo.
        return Container(
          key: Key('folha-mapa-artigo-$_id-$_slug'),
          width: double.infinity,
          padding: EdgeInsets.fromLTRB(
            largo ? 30 : 18,
            20,
            largo ? 30 : 18,
            24,
          ),
          decoration: const BoxDecoration(
            color: _fundoFolha,
            border: Border.symmetric(
              horizontal: BorderSide(color: _bordaFolha),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: _vermelhoEscuro,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      formato.toUpperCase(),
                      maxLines: 1,
                      softWrap: false,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              EntradaElegante(
                child: Container(
                  key: Key('titulo-central-folha-$_id-$_slug'),
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    color: _vermelho,
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: [
                      BoxShadow(
                        color: _vermelho.withValues(alpha: .22),
                        blurRadius: 22,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Text(
                    tituloCentral,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: largo ? 25 : 21,
                      fontWeight: FontWeight.w400,
                      height: 1.28,
                    ),
                  ),
                ),
              ),
              if (resumoCentral.isNotEmpty) ...[
                const SizedBox(height: 14),
                Text(
                  resumoCentral,
                  style: TextStyle(
                    color: _textoSuave,
                    fontSize: _corpo,
                    fontWeight: FontWeight.w400,
                    height: 1.5,
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 2,
                runSpacing: 2,
                children: [
                  Text(
                    leiNome,
                    style: TextStyle(
                      color: _textoSuave,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right,
                    size: 15,
                    color: _vermelhoClaro,
                  ),
                  Text(
                    _rotulo,
                    style: const TextStyle(
                      color: _vermelhoClaro,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ],
              ),
              if (mostrarPersonagem) ...[
                const SizedBox(height: 18),
                EntradaElegante(
                  indice: 1,
                  child: Container(
                    key: Key('moldura-foto-folha-$_id-$_slug'),
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: _fundoInterno,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: _vermelhoClaro.withValues(alpha: .48),
                        width: 1.2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: .34),
                          blurRadius: 26,
                          offset: const Offset(0, 12),
                        ),
                        BoxShadow(
                          color: _vermelho.withValues(alpha: .13),
                          blurRadius: 30,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(17),
                          child: AspectRatio(
                            aspectRatio: 4 / 3,
                            child: ColoredBox(
                              color: Colors.white,
                              child: Semantics(
                                label:
                                    'Personagem do mapa: cena do $_rotulo de $leiNome',
                                child: _asset.isEmpty
                                    ? Container(
                                        key: Key('personagem-sem-imagem-$_id'),
                                        alignment: Alignment.center,
                                        child: const Column(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              Icons.image_outlined,
                                              size: 44,
                                              color: corMutedTexto,
                                            ),
                                            SizedBox(height: 10),
                                            Text(
                                              'Imagem ainda não gerada para este artigo.',
                                              textAlign: TextAlign.center,
                                              style: TextStyle(
                                                color: corMutedTexto,
                                                fontSize: 13.5,
                                                height: 1.4,
                                                fontWeight: FontWeight.w400,
                                              ),
                                            ),
                                          ],
                                        ),
                                      )
                                    : ZoomEntradaImagemFolha(
                                        key: Key('zoom-foto-folha-$_id-$_slug'),
                                        child: ImagemConteudoRemoto(
                                          url: _asset,
                                          key: Key('personagem-folha-$_id'),
                                          fit: BoxFit.contain,
                                          cacheWidth: 960,
                                          filterQuality: FilterQuality.high,
                                          erro: const Center(
                                            child: Icon(
                                              Icons.image_outlined,
                                              size: 54,
                                              color: corMutedTexto,
                                            ),
                                          ),
                                        ),
                                      ),
                              ),
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(8, 11, 4, 3),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.image_outlined,
                                size: 17,
                                color: _vermelhoClaro,
                              ),
                              const SizedBox(width: 7),
                              const Expanded(
                                child: Text(
                                  'Cena ilustrativa do artigo',
                                  style: TextStyle(
                                    color: _textoSuave,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w400,
                                    height: 1.25,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              PulsoSuave(
                                child: Container(
                                  key: Key('selo-folha-$_id'),
                                  constraints: const BoxConstraints(
                                    minWidth: 36,
                                    minHeight: 29,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 5,
                                  ),
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: _amarelo,
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(
                                      color: _vermelhoEscuro,
                                      width: 1.6,
                                    ),
                                  ),
                                  child: Text(
                                    _selo,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      color: _vermelhoEscuro,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w400,
                                      height: 1,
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
                ),
              ],
              if (imagemCena != null) ...[
                const SizedBox(height: 18),
                imagemCena!,
              ],
              const SizedBox(height: 20),
              EntradaElegante(indice: 1, child: _resumoUmaLinha()),
              const SizedBox(height: 18),
              Stack(
                children: [
                  Positioned(
                    left: 10,
                    top: 14,
                    bottom: 14,
                    width: 2,
                    child: CustomPaint(painter: _EspinhaPontilhadaFolhaCp()),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < ramos.length; i++) ...[
                        if (i > 0) const SizedBox(height: 20),
                        Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(left: 38),
                              child: _entrada(contexto, i, _ramo(i)),
                            ),
                            Positioned(
                              left: 0,
                              top: 8,
                              child: Row(
                                children: [
                                  EntradaElegante(
                                    indice: i % 6,
                                    child: Container(
                                      width: 22,
                                      height: 22,
                                      alignment: Alignment.center,
                                      decoration: const BoxDecoration(
                                        color: _amarelo,
                                        shape: BoxShape.circle,
                                      ),
                                      child: Text(
                                        '${i + 1}',
                                        style: const TextStyle(
                                          color: _vermelhoEscuro,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w400,
                                          height: 1,
                                        ),
                                      ),
                                    ),
                                  ),
                                  CustomPaint(
                                    size: const Size(16, 10),
                                    painter: _SetaPontilhadaFolhaCp(),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ],
              ),
              if (rodape != null) ...[const SizedBox(height: 22), rodape!],
            ],
          ),
        );
      },
    );
  }

  Widget _resumoUmaLinha() {
    const estilo = TextStyle(
      color: _textoSuave,
      fontSize: 11.5,
      fontWeight: FontWeight.w400,
      height: 1,
    );
    Widget parte(IconData icone, String texto) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icone, size: 15, color: _vermelhoClaro),
        const SizedBox(width: 5),
        Text(texto, maxLines: 1, softWrap: false, style: estilo),
      ],
    );
    return Align(
      alignment: Alignment.centerLeft,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Container(
          key: Key('resumo-folha-$_id-$_slug'),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: _fundoInterno,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: _vermelhoClaro.withValues(alpha: .45)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              parte(Icons.account_tree_outlined, 'Mapa'),
              const SizedBox(width: 12),
              parte(Icons.hub_outlined, '${ramos.length} ramos'),
              const SizedBox(width: 12),
              parte(Icons.star_outline, '$_totalElementos elementos'),
            ],
          ),
        ),
      ),
    );
  }

  Widget _entrada(BuildContext context, int indice, Widget filho) {
    return EntradaElegante(indice: indice % 6, child: filho);
  }

  Widget _ramo(int i) {
    final ramo = ramos[i];
    return Column(
      key: Key('ramo-folha-$_id-$_slug-${i + 1}'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Flexible(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: _vermelhoEscuro,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  ramo.titulo,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w400,
                    height: 1.25,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Icon(
                ramo.icone ?? _icones[i % _icones.length],
                color: _vermelhoClaro,
                size: 22,
              ),
            ),
          ],
        ),
        if (ramo.palavraChave.isNotEmpty) ...[
          const SizedBox(height: 9),
          Text(
            ramo.palavraChave,
            style: TextStyle(
              color: _vermelhoClaro,
              fontSize: ramo.palavraChave.length > 42 ? _corpo + 2 : _corpo + 4,
              fontWeight: FontWeight.w400,
              height: 1.12,
            ),
          ),
        ],
        if (ramo.resumo.isNotEmpty) ...[
          const SizedBox(height: 6),
          SelectableText(
            ramo.resumo,
            // Regra 332: texto branco do corpo nunca em negrito,
            // peso normal explicito para nao herdar peso de cima.
            style: TextStyle(
              color: _texto,
              fontSize: _corpo,
              fontWeight: FontWeight.w400,
              height: 1.45,
            ),
          ),
        ],
        if (ramo.destaques.isNotEmpty) _grifos(ramo.destaques),
        if (ramo.itens.isNotEmpty) const SizedBox(height: 8),
        for (final item in ramo.itens) _item(item),
        if (ramo.fluxo.isNotEmpty) _fluxo(ramo.fluxo),
        if (ramo.tabela != null) _tabela(ramo.tabela!),
        if (ramo.nota.isNotEmpty) _atencao(ramo.nota),
      ],
    );
  }

  Widget _grifos(List<String> destaques) {
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Wrap(
        key: Key('grifos-folha-$_id-$_slug'),
        spacing: 7,
        runSpacing: 7,
        children: [
          for (final destaque in destaques)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
              decoration: BoxDecoration(
                color: _amarelo,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                destaque,
                style: TextStyle(
                  color: _vermelhoEscuro,
                  fontSize: _corpo - 2,
                  fontWeight: FontWeight.w400,
                  height: 1.3,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _fluxo(List<String> fluxo) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        key: Key('fluxo-folha-$_id-$_slug'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < fluxo.length; i++) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: _fundoInterno,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _vermelhoClaro.withValues(alpha: .5)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 22,
                    height: 22,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                      color: _amarelo,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      '${i + 1}',
                      style: const TextStyle(
                        color: _vermelhoEscuro,
                        fontSize: 12,
                        fontWeight: FontWeight.w400,
                        height: 1,
                      ),
                    ),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      fluxo[i],
                      style: TextStyle(
                        color: _texto,
                        fontSize: _corpo - 1,
                        fontWeight: FontWeight.w400,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (i < fluxo.length - 1)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 3),
                child: Icon(
                  Icons.arrow_downward,
                  size: 20,
                  color: _vermelhoClaro,
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _tabela(TabelaFolhaMapaArtigoCp tabela) {
    Widget celula(String texto, {bool cabecalho = false}) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      child: Text(
        texto,
        style: TextStyle(
          color: cabecalho ? Colors.white : _texto,
          fontSize: _corpo - 2,
          fontWeight: cabecalho ? FontWeight.w400 : FontWeight.w400,
          height: 1.4,
        ),
      ),
    );
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        key: Key('tabela-folha-$_id-$_slug'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            tabela.titulo,
            style: TextStyle(
              color: _vermelhoClaro,
              fontSize: _corpo,
              fontWeight: FontWeight.w400,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Table(
              border: TableBorder.all(
                color: _vermelhoClaro.withValues(alpha: .45),
              ),
              defaultVerticalAlignment: TableCellVerticalAlignment.middle,
              children: [
                TableRow(
                  decoration: const BoxDecoration(color: _vermelhoEscuro),
                  children: [
                    for (final coluna in tabela.colunas)
                      celula(coluna, cabecalho: true),
                  ],
                ),
                for (final linha in tabela.linhas)
                  TableRow(
                    decoration: const BoxDecoration(color: _fundoInterno),
                    children: [for (final valor in linha) celula(valor)],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _item(String item) {
    final corte = item.indexOf(':');
    final temChave = corte > 2 && corte <= 42;
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 7),
            child: Icon(Icons.circle, size: 6, color: _vermelhoClaro),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: temChave
                ? Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: '${item.substring(0, corte)}: ',
                          style: TextStyle(
                            color: _vermelhoClaro,
                            fontSize: _corpo - 1,
                            fontWeight: FontWeight.w400,
                            height: 1.45,
                          ),
                        ),
                        TextSpan(
                          text: item.substring(corte + 1).trim(),
                          style: TextStyle(
                            color: _texto,
                            fontSize: _corpo - 1,
                            fontWeight: FontWeight.w400,
                            height: 1.45,
                          ),
                        ),
                      ],
                    ),
                  )
                : SelectableText(
                    item,
                    style: TextStyle(
                      color: _texto,
                      fontSize: _corpo - 1,
                      fontWeight: FontWeight.w400,
                      height: 1.45,
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _atencao(String nota) {
    return Container(
      margin: const EdgeInsets.only(top: 14),
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
      decoration: BoxDecoration(
        color: _fundoInterno,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: _vermelhoClaro, width: 1.2),
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          SelectableText(
            nota,
            style: TextStyle(
              color: _texto,
              fontSize: _corpo - 1,
              fontWeight: FontWeight.w400,
              height: 1.45,
            ),
          ),
          Positioned(
            top: -22,
            left: 0,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: _amarelo,
                borderRadius: BorderRadius.circular(4),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.priority_high, size: 11, color: _vermelhoEscuro),
                  SizedBox(width: 2),
                  Text(
                    'Atenção!',
                    style: TextStyle(
                      color: _vermelhoEscuro,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EspinhaPontilhadaFolhaCp extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final tinta = Paint()
      ..color = const Color(0xFFFF8FA3)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    var y = 0.0;
    while (y < size.height) {
      canvas.drawLine(
        Offset(1, y),
        Offset(1, (y + 5).clamp(0, size.height)),
        tinta,
      );
      y += 10;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _SetaPontilhadaFolhaCp extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final tinta = Paint()
      ..color = const Color(0xFFFF8FA3)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    final meio = size.height / 2;
    canvas.drawLine(Offset(0, meio), Offset(4, meio), tinta);
    canvas.drawLine(Offset(7, meio), Offset(11, meio), tinta);
    canvas.drawLine(Offset(11, meio), Offset(15, 1), tinta);
    canvas.drawLine(Offset(11, meio), Offset(15, size.height - 1), tinta);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
