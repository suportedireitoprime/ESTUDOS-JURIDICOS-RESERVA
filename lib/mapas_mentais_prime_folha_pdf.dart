// Parte de mapas_mentais_prime.dart, regra 598: arquivo gigante quebrado por
// tela, lista, player e dados, mesma biblioteca, sem mudar
// comportamento. Nao importar direto, importar mapas_mentais_prime.dart.

part of 'mapas_mentais_prime.dart';

/// Folha versao 2 de todos os formatos, ordem de Mason em
/// 2026-12-19: papel branco em largura toda, selo do formato,
/// titulo central em pilula azul vivo, personagem desenhado
/// representando o capitulo e, embaixo, a mecanica propria de
/// cada tipo, ramos do mapa, cartoes do infografico, decisoes
/// do fluxograma e arvore do diagrama. A versao 1 saiu. Altura
/// natural sempre, sem corte e sem pegada.
class _MapaMentalPdfV2Folha extends StatelessWidget {
  const _MapaMentalPdfV2Folha({
    required this.titulo,
    required this.central,
    required this.ramos,
    required this.personagem,
    this.selo = '',
    required this.aoTocarRamo,
    this.caminho = '',
    this.rotuloFormato = 'MAPA MENTAL',
    this.corpo,
    this.blocoNarradoAtual,
    this.chavesRamosNarracao = const [],
  });

  final String titulo;

  /// Area e materia, tema e capitulo com setinha, para saber
  /// qual mapa e dentro da folha e no PDF exportado.
  final String caminho;
  final String central;
  final List<Map<String, dynamic>> ramos;
  final String personagem;

  /// Selo amarelo do artigo. No lote do Codigo Penal a imagem
  /// tematica e reaproveitada por faixa, mas o selo e sempre o
  /// numero exato do artigo aberto.
  final String selo;
  final void Function(BuildContext, Map<String, dynamic>) aoTocarRamo;
  final String rotuloFormato;

  /// Mecanica propria de infografico, fluxograma e diagrama.
  /// No mapa mental fica vazia e a folha desenha os ramos.
  final Widget? corpo;

  /// Narracao guiada: -1 abertura, 0..ultimo ramo falando,
  /// total de ramos no fechamento. Nulo fora da narracao.
  final int? blocoNarradoAtual;
  final List<GlobalKey> chavesRamosNarracao;

  static const _azul = Color(0xFF005BFF);
  static const _marinho = Color(0xFF062A5E);
  static const _amarelo = Color(0xFFFFD400);
  static const _texto = Color(0xFF1A1A1A);
  static const _icones = <IconData>[
    Icons.balance_outlined,
    Icons.gavel_outlined,
    Icons.menu_book_outlined,
    Icons.account_tree_outlined,
    Icons.warning_amber_outlined,
    Icons.school_outlined,
  ];

  String _txt(Object? valor) => valor?.toString().trim() ?? '';

  List<String> _itens(Map<String, dynamic> ramo) {
    final bruto = ramo['itens'];
    if (bruto is! List) return const [];
    return bruto.map(_txt).where((e) => e.isNotEmpty).toList();
  }

  /// Palavra-chave antes dos dois pontos em azul, igual a folha
  /// original destaca o termo e deixa a explicacao em preto.
  Widget _itemTexto(String item) {
    final corte = item.indexOf(':');
    final temChave = corte > 2 && corte <= 34;
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 2),
            child: Icon(Icons.circle, size: 6, color: _azul),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: temChave
                ? Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: '${item.substring(0, corte)}: ',
                          style: const TextStyle(
                            color: _azul,
                            fontSize: 13,
                            fontWeight: FontWeight.w400,
                            height: 1.4,
                          ),
                        ),
                        TextSpan(
                          text: item.substring(corte + 1).trim(),
                          style: const TextStyle(
                            color: _texto,
                            fontSize: 13,
                            fontWeight: FontWeight.w400,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  )
                : Text(
                    item,
                    style: const TextStyle(
                      color: _texto,
                      fontSize: 13,
                      fontWeight: FontWeight.w400,
                      height: 1.4,
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _atencao(String nota) {
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: _azul, width: 1.2),
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Text(
            nota,
            style: const TextStyle(
              color: _texto,
              fontSize: 12.5,
              fontWeight: FontWeight.w400,
              height: 1.4,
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
                  Icon(Icons.priority_high, size: 11, color: _marinho),
                  SizedBox(width: 2),
                  Text(
                    'Atenção!',
                    style: TextStyle(
                      color: _marinho,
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

  /// Resumo do mapa em uma linha so, correcao de Mason em
  /// 2026-12-19 a partir do print do Art. 4 do Estatuto da
  /// Pessoa Idosa: os tres chips em Wrap quebravam para a
  /// segunda linha e o primeiro dizia Mapa principal
  /// completo, redundante com o selo do formato no topo.
  /// Agora e uma pilula unica, Mapa, ramos e elementos na
  /// mesma linha, com os icones de cada parte. O FittedBox
  /// so encolhe o conjunto em tela muito estreita ou fonte
  /// muito ampliada, nunca quebra nem estoura a folha.
  Widget _resumoMapaUmaLinha(int totalRamos, int totalElementos) {
    const estilo = TextStyle(
      color: _marinho,
      fontSize: 11.5,
      fontWeight: FontWeight.w400,
      height: 1,
    );
    Widget parte(IconData icone, String texto) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icone, size: 15, color: _azul),
          const SizedBox(width: 5),
          Text(texto, maxLines: 1, softWrap: false, style: estilo),
        ],
      );
    }

    return Align(
      alignment: Alignment.centerLeft,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Container(
          key: const Key('resumo-mapa-uma-linha'),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: const Color(0xFFEAF1FF),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: _azul.withValues(alpha: 0.35)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              parte(Icons.account_tree_outlined, 'Mapa'),
              const SizedBox(width: 12),
              parte(Icons.hub_outlined, '$totalRamos ramos'),
              const SizedBox(width: 12),
              parte(Icons.star_outline, '$totalElementos elementos'),
            ],
          ),
        ),
      ),
    );
  }

  IconData _iconeRamo(Map<String, dynamic> ramo, int i) {
    if (ramo['aprofundamento'] != true) {
      return _icones[i % _icones.length];
    }
    final titulo = _txt(ramo['titulo']).toLowerCase();
    if (titulo.contains('destaques')) return Icons.star_outline;
    if (titulo.contains('rota')) return Icons.route_outlined;
    if (titulo.contains('palavras')) return Icons.key_outlined;
    if (titulo.contains('revisão') || titulo.contains('revisao')) {
      return Icons.school_outlined;
    }
    return Icons.hub_outlined;
  }

  Widget _ramo(BuildContext context, int i) {
    final ramo = ramos[i];
    final titulo = _txt(ramo['titulo']);
    final palavra = palavraChaveRamoMapaPrime(ramo);
    final resumo = resumoRamoMapaPrime(ramo);
    final itens = _itens(ramo);
    final nota = _txt(ramo['nota']);
    final aprofundamento = ramo['aprofundamento'] == true;
    // Na narracao o ramo falado abre inteiro na folha, para a
    // pessoa acompanhar o audio sem precisar tocar. Fora da
    // narracao vale o desenho compacto: palavra-chave grande,
    // resumo curto e detalhe completo ao tocar.
    final narrandoEste = blocoNarradoAtual == i;
    return Semantics(
      button: true,
      label: palavra.isEmpty
          ? '$titulo. $resumo'
          : '$titulo. $palavra. $resumo',
      hint: 'Toque para abrir o detalhe completo',
      onTap: () => aoTocarRamo(context, ramo),
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => aoTocarRamo(context, ramo),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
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
                            color: _marinho,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            titulo,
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
                          _iconeRamo(ramo, i),
                          color: aprofundamento ? _azul : _marinho,
                          size: 22,
                        ),
                      ),
                    ],
                  ),
                  // Sem selo amarelo repetido em cada ramo de
                  // aprofundamento, correcao de Mason em
                  // 2026-12-19: o resumo no topo ja diz uma vez
                  // que o mapa principal e completo e o icone azul
                  // do ramo ja diferencia sem poluir a folha.
                  if (palavra.isNotEmpty) ...[
                    const SizedBox(height: 9),
                    Text(
                      palavra,
                      key: Key('palavra-chave-ramo-$i'),
                      style: TextStyle(
                        color: _azul,
                        fontSize: palavra.length > 24 ? 20 : 24,
                        fontWeight: FontWeight.w400,
                        height: 1.12,
                      ),
                    ),
                  ],
                  const SizedBox(height: 6),
                  Text(
                    resumo,
                    style: const TextStyle(
                      color: _texto,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w400,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (narrandoEste) ...[
                    for (final item in itens) _itemTexto(item),
                    if (nota.isNotEmpty) _atencao(nota),
                  ] else
                    Row(
                      children: [
                        ToqueDetalheAnimadoMapaPrime(ordem: i, cor: _azul),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            'Toque para o detalhe · ${itens.length} '
                            '${itens.length == 1 ? 'item' : 'itens'}',
                            style: const TextStyle(
                              color: _marinho,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                        ),
                        const Icon(Icons.chevron_right, size: 18, color: _azul),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _entradaRamo(BuildContext context, int indice, Widget filho) {
    if (MediaQuery.disableAnimationsOf(context)) return filho;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 380 + (indice % 6) * 70),
      curve: Curves.easeOutCubic,
      builder: (contexto, valor, crianca) => Opacity(
        opacity: valor,
        child: Transform.translate(
          offset: Offset(0, 16 * (1 - valor)),
          child: crianca,
        ),
      ),
      child: filho,
    );
  }

  @override
  Widget build(BuildContext context) {
    final linhasCentral = central.split('\n');
    return LayoutBuilder(
      builder: (contexto, restricoes) {
        final largo = restricoes.maxWidth >= 720;
        // Largura travada na tela, erro do Art. 7 do CP em
        // 2026-12-19: titulo central de palavra longa,
        // Extraterritorialidade, empurrava a largura
        // intrinseca da folha para alem do celular, a folha
        // centralizava cortando o selo a esquerda e sobrava
        // faixa de overflow lateral a direita. Folha com
        // largura infinita ocupa exatamente a restricao do
        // pai e o cabecalho se acomoda dentro dela.
        final larguraFolha = restricoes.maxWidth.isFinite
            ? restricoes.maxWidth
            : 720.0;
        final tituloCentral = linhasCentral.first;
        final tituloCentralLongo = tituloCentral.length > 42;
        return Container(
          key: const Key('folha-mapa-pdf-v2'),
          width: double.infinity,
          // Sem margem lateral externa e sem canto arredondado:
          // a folha ocupa a largura toda, respiro so por dentro.
          padding: EdgeInsets.fromLTRB(
            largo ? 30 : 18,
            20,
            largo ? 30 : 18,
            24,
          ),
          decoration: const BoxDecoration(color: Colors.white),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Sem rotulo de versao no topo, correcao de Mason
              // em 2026-12-19: a folha mostra so o formato.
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
                      color: _marinho,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      rotuloFormato,
                      maxLines: 1,
                      softWrap: false,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              // Cabecalho apresentavel, autocorrecao da regra
              // 298: titulo respirando em largura toda e foto
              // grande emoldurada abaixo, nunca apertada ao
              // lado do titulo.
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    constraints: BoxConstraints(
                      maxWidth: (larguraFolha - (largo ? 60 : 36))
                          .clamp(120, 10000)
                          .toDouble(),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: _azul,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    // Titulo curto de palavra longa encolhe
                    // inteiro, sem corte nem overflow
                    // lateral. Titulo longo de verdade
                    // quebra em linhas dentro da pilula,
                    // nunca encolhe ate ficar ilegivel.
                    child: tituloCentralLongo
                        ? Text(
                            tituloCentral,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: largo ? 26 : 18,
                              fontWeight: FontWeight.w400,
                              height: 1.2,
                            ),
                          )
                        : FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              tituloCentral,
                              maxLines: 1,
                              softWrap: false,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: largo ? 26 : 21,
                                fontWeight: FontWeight.w400,
                                height: 1.2,
                              ),
                            ),
                          ),
                  ),
                  if (linhasCentral.length > 1) ...[
                    const SizedBox(height: 7),
                    Padding(
                      padding: const EdgeInsets.only(left: 4),
                      child: Text(
                        linhasCentral.skip(1).join(' · '),
                        style: const TextStyle(
                          color: _marinho,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  // Caminho com setinha: materia, tema e
                  // capitulo, para saber qual mapa e.
                  // Marinho nos trechos, azul vivo na
                  // setinha e no trecho atual, combinando
                  // com a pilula central e o selo amarelo.
                  Padding(
                    padding: const EdgeInsets.only(left: 4),
                    child: Semantics(
                      label: caminho.isEmpty ? titulo : caminho,
                      child: Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 2,
                        runSpacing: 2,
                        children: [
                          for (
                            var i = 0;
                            i <
                                (caminho.isEmpty ? titulo : caminho)
                                    .split(' › ')
                                    .length;
                            i++
                          ) ...[
                            if (i > 0)
                              const Icon(
                                Icons.chevron_right,
                                size: 15,
                                color: _azul,
                              ),
                            Text(
                              (caminho.isEmpty ? titulo : caminho).split(
                                ' › ',
                              )[i],
                              style: TextStyle(
                                color:
                                    i ==
                                        (caminho.isEmpty ? titulo : caminho)
                                                .split(' › ')
                                                .length -
                                            1
                                    ? _azul
                                    : _marinho,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w400,
                                height: 1.3,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  if (personagem.isNotEmpty) ...[
                    const SizedBox(height: 18),
                    Align(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: largo ? 560 : double.infinity,
                        ),
                        child: Container(
                          key: const Key('moldura-foto-mapa'),
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(
                              color: _azul.withValues(alpha: .34),
                              width: 1.2,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: _marinho.withValues(alpha: .16),
                                blurRadius: 26,
                                offset: const Offset(0, 12),
                              ),
                            ],
                          ),
                          child: Semantics(
                            label: personagem.startsWith('cp_art_')
                                ? 'Personagem do mapa: cena propria e exclusiva do artigo $selo do Codigo Penal'
                                : personagem.startsWith('eoab_art_')
                                ? 'Personagem do mapa: cena propria e exclusiva do artigo $selo do Estatuto da OAB'
                                : personagem.startsWith('ei_art_')
                                ? 'Personagem do mapa: cena propria e exclusiva do artigo $selo do Estatuto da Pessoa Idosa'
                                : personagem.startsWith('cc_art_')
                                ? 'Personagem do mapa: cena propria e exclusiva do artigo $selo do Codigo Civil'
                                : personagem.startsWith('cpc_art_')
                                ? 'Personagem do mapa: cena propria e exclusiva do artigo $selo do Codigo de Processo Civil'
                                : switch (personagem) {
                                    'pluralidade' => 'Personagem do mapa: pessoa diante da balanca com crimes 1 e 2, artigos 69 a 71',
                                    'duas_condutas' => 'Personagem do mapa: uma pessoa com duas condutas, crimes 1 e 2',
                                    'uma_conduta' => 'Personagem do mapa: uma conduta com dois resultados, crimes 1 e 2',
                                    'continuacao' => 'Personagem do mapa: conduta repetida nos crimes 1, 2 e 3',
                                    'vida_fundamental' => 'Personagem do mapa: pessoa protegida por escudo e coracao, artigo quinto da Constituicao',
                                    'homicidio' => 'Personagem do mapa: pessoa apontando arma e outra pessoa deitada no chao, artigo 121',
                                    'privilegiado' => 'Personagem do mapa: pessoa com coracao partido, arma abaixada e outra pessoa deitada no chao, paragrafo primeiro',
                                    'qualificadoras' => 'Personagem do mapa: pessoa mascarada apontando arma, sinal de alerta e outra pessoa deitada no chao, paragrafo segundo',
                                    'culposo' => 'Personagem do mapa: carro, sinal de alerta e pessoa deitada no chao, paragrafo terceiro',
                                    'inducao' => 'Personagem do mapa: uma pessoa falando e outra sentada triste, artigo 122',
                                    'infanticidio' => 'Personagem do mapa: mae sentada segurando o bebe, artigo 123',
                                    'aborto' => 'Personagem do mapa: gestante com a mao na barriga e calendario, artigos 124 a 128',
                                    'fe_moeda_falsa' => 'Personagem do mapa: pessoa conferindo cedula com lupa e moedas na bandeja, artigo 289',
                                    'fe_doc_publico' => 'Personagem do mapa: pessoa com documento publico, selo e carimbo no cartorio, artigo 297',
                                    'fe_doc_particular' => 'Personagem do mapa: contrato particular, cartao generico e prancheta medica, artigos 298 e 302',
                                    'fe_ideologica' => 'Personagem do mapa: certidao verdadeira com campo destacado sendo preenchido, artigo 299',
                                    'fe_certidao' => 'Personagem do mapa: funcionario entregando certidao com selo e livro de registro, artigo 301',
                                    'fe_uso_identidade' => 'Personagem do mapa: pessoa apresentando habilitacao conferida com lupa, artigos 304, 307 e 308',
                                    'fe_veiculo' => 'Personagem do mapa: carro com fita cobrindo parte da placa, artigo 311',
                                    'fe_certame' => 'Personagem do mapa: envelope lacrado de provas com cadeado em sala de concurso, artigo 311-A',
                                    'honra_introducao' => 'Personagem do mapa: pessoa protegida por escudo, coracao e balanca, artigo quinto, inciso dez',
                                    'honra_calunia_tipo' => 'Personagem do mapa: pessoa acusando outra de furto falso, artigo 138',
                                    'honra_calunia_formas' => 'Personagem do mapa: pessoa compartilhando fake news no celular, artigo 138',
                                    'honra_excecao_verdade' => 'Personagem do mapa: pessoa apresentando prova ao juiz com lupa, artigo 138',
                                    'honra_difamacao' => 'Personagem do mapa: boato de divida espalhado para grupo, artigo 139',
                                    'honra_injuria_1' => 'Personagem do mapa: pessoa xingando outra cara a cara, artigo 140',
                                    'honra_injuria_2' => 'Personagem do mapa: tapa humilhante estilizado e escudo de protecao, artigo 140',
                                    'honra_sujeitos' => 'Personagem do mapa: advogado em juizo, empresa e crianca, artigo 142',
                                    'honra_aumento' => 'Personagem do mapa: ofensa divulgada em redes sociais para multidao, artigo 141',
                                    'honra_excludentes' => 'Personagem do mapa: pessoa se retratando com microfone, artigos 142 e 143',
                                    'honra_acao_penal' => 'Personagem do mapa: pessoa pedindo explicacoes ao juiz, artigo 144',
                                    'cp_art1_legalidade' => 'Personagem do mapa: pessoa protegida por escudo ao lado de livro da lei, calendario e balanca, artigo primeiro do Codigo Penal',
                                    'cp_art2_tempo' => 'Personagem do mapa: pessoa caminhando na linha do tempo com calendarios, corrente aberta e porta de luz, artigo segundo do Codigo Penal',
                                    _ => 'Personagem do mapa: dois ou mais crimes na balanca',
                                  },
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(17),
                                  child: AspectRatio(
                                    aspectRatio: 4 / 3,
                                    child: ColoredBox(
                                      color: Colors.white,
                                      child:
                                          urlImagemPersonagemMapa(
                                                personagem,
                                              ) !=
                                              null
                                          ? ImagemConteudoRemoto(
                                              url: urlImagemPersonagemMapa(
                                                personagem,
                                              )!,
                                              key: const Key(
                                                'imagem-personagem-mapa',
                                              ),
                                              fit: BoxFit.contain,
                                              cacheWidth: 960,
                                              filterQuality: FilterQuality.high,
                                              erro: Container(
                                                key: const Key(
                                                  'personagem-mapa-sem-imagem',
                                                ),
                                                alignment: Alignment.center,
                                                child: const Icon(
                                                  Icons.image_outlined,
                                                  size: 44,
                                                  color: Color(0xFF697386),
                                                ),
                                              ),
                                            )
                                          : Container(
                                              key: const Key(
                                                'personagem-mapa-sem-imagem',
                                              ),
                                              alignment: Alignment.center,
                                              child: const Icon(
                                                Icons.image_outlined,
                                                size: 44,
                                                color: Color(0xFF697386),
                                              ),
                                            ),
                                    ),
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    8,
                                    11,
                                    4,
                                    3,
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(
                                        Icons.image_outlined,
                                        size: 17,
                                        color: _azul,
                                      ),
                                      const SizedBox(width: 7),
                                      const Expanded(
                                        child: Text(
                                          'Cena ilustrativa do mapa',
                                          style: TextStyle(
                                            color: _marinho,
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w400,
                                            height: 1.25,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Container(
                                        key: const Key('selo-personagem-mapa'),
                                        constraints: const BoxConstraints(
                                          minWidth: 30,
                                          minHeight: 30,
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 7,
                                          vertical: 5,
                                        ),
                                        alignment: Alignment.center,
                                        decoration: BoxDecoration(
                                          color: _amarelo,
                                          borderRadius: BorderRadius.circular(
                                            999,
                                          ),
                                          border: Border.all(
                                            color: _marinho,
                                            width: 1.6,
                                          ),
                                        ),
                                        child: Text(
                                          selo.isNotEmpty
                                              ? selo
                                              : selosPersonagemMapa[personagem] ??
                                                    '',
                                          style: const TextStyle(
                                            color: _marinho,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w400,
                                            height: 1,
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
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 22),
              if (corpo == null || corpo is SizedBox) ...[
                _resumoMapaUmaLinha(
                  ramos.length,
                  totalElementosMapaMental({'ramos': ramos}),
                ),
                const SizedBox(height: 18),
              ],
              if (corpo != null && corpo is! SizedBox)
                corpo!
              else
                Stack(
                  children: [
                    Positioned(
                      left: 10,
                      top: 14,
                      bottom: 14,
                      width: 2,
                      child: CustomPaint(painter: _EspinhaPontilhadaMapaV2()),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (var i = 0; i < ramos.length; i++) ...[
                          if (i > 0) const SizedBox(height: 20),
                          _focoNarracaoRamo(
                            context,
                            i,
                            Stack(
                              clipBehavior: Clip.none,
                              children: [
                                Padding(
                                  padding: const EdgeInsets.only(left: 38),
                                  child: _entradaRamo(
                                    context,
                                    i,
                                    _ramo(context, i),
                                  ),
                                ),
                                Positioned(
                                  left: 0,
                                  top: 8,
                                  child: Row(
                                    children: [
                                      // No amarelo numerado do ramo, ordem
                                      // de Mason em 2026-12-19: nada de
                                      // pegada, que nao representava nada.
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
                                            color: _marinho,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w400,
                                            height: 1,
                                          ),
                                        ),
                                      ),
                                      CustomPaint(
                                        size: const Size(16, 10),
                                        painter: _SetaPontilhadaMapaV2(),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
            ],
          ),
        );
      },
    );
  }

  /// Zoom dinamico da narracao: bloco falado claro, maior e
  /// com contorno; os outros escuros e borrados. Na abertura
  /// e no fechamento todos os ramos esmaecem e o centro da
  /// folha fica como referencia visual.
  Widget _focoNarracaoRamo(BuildContext context, int indice, Widget filho) {
    final atual = blocoNarradoAtual;
    final narrando = atual != null;
    final emFoco = narrando && atual == indice;
    final esmaecido = narrando && !emFoco;
    final reduzir = MediaQuery.disableAnimationsOf(context);
    Widget conteudo = filho;
    if (esmaecido) {
      conteudo = ImageFiltered(
        imageFilter: ui.ImageFilter.blur(sigmaX: 2.4, sigmaY: 2.4),
        child: conteudo,
      );
    }
    return KeyedSubtree(
      key: indice < chavesRamosNarracao.length
          ? chavesRamosNarracao[indice]
          : null,
      child: AnimatedScale(
        scale: emFoco && !reduzir ? 1.035 : 1,
        alignment: Alignment.centerLeft,
        duration: reduzir ? Duration.zero : const Duration(milliseconds: 520),
        curve: Curves.easeOutCubic,
        child: AnimatedOpacity(
          opacity: esmaecido ? 0.34 : 1,
          duration: reduzir ? Duration.zero : const Duration(milliseconds: 420),
          curve: Curves.easeOutCubic,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              conteudo,
              if (narrando)
                Positioned.fill(
                  child: IgnorePointer(
                    child: AnimatedContainer(
                      key: Key(
                        emFoco
                            ? 'bloco-mapa-narrado-atual'
                            : 'bloco-mapa-narrado-esmaecido',
                      ),
                      duration: reduzir
                          ? Duration.zero
                          : const Duration(milliseconds: 420),
                      decoration: BoxDecoration(
                        color: esmaecido
                            ? const Color(0x66000000)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(16),
                        // Bloco ativo em azul-marinho escuro
                        // elegante, ordem de Mason em 2026-12-19,
                        // contorno firme e sombra escura suave,
                        // conteudo claro e legivel por dentro.
                        border: emFoco
                            ? Border.all(
                                color: const Color(0xFF0B1F3A),
                                width: 3,
                              )
                            : null,
                        boxShadow: emFoco
                            ? const [
                                BoxShadow(
                                  color: Color(0x400B1F3A),
                                  blurRadius: 20,
                                  offset: Offset(0, 8),
                                ),
                              ]
                            : null,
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

