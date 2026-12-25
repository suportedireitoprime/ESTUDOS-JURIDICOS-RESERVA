import 'package:material_ui/material_ui.dart';

import 'artigo_micro_animacao.dart';
import 'artigo_piloto_cp_1_20.dart';
import 'artigo_texto_vacatio.dart';
import 'tema_estudos.dart';

/// Resumos do artigo em Funcoes, ordem de Mason em 2026-12-20:
/// ao tocar em Resumo, a pessoa escolhe o tipo que combina com o
/// jeito dela de estudar. Conceitual organiza o conceito e as
/// partes, Feynman explica em linguagem simples como se fosse para
/// outra pessoa e Cornell usa a superficie padrao escura, com
/// perguntas ou pistas de um lado, anotacoes do outro e resumo no
/// fim. Cada tipo tem estilo proprio, nunca o mesmo card trocando
/// so o titulo.
enum TipoResumoArtigo { conceitual, feynman, cornell }

class BlocoResumoArtigo {
  const BlocoResumoArtigo(this.titulo, this.texto);
  final String titulo;
  final String texto;
}

class PerguntaResumoArtigo {
  const PerguntaResumoArtigo(this.pergunta, this.resposta);
  final String pergunta;
  final String resposta;
}

class ConteudoResumoArtigo {
  const ConteudoResumoArtigo({
    required this.titulo,
    required this.ideiaCentral,
    required this.complemento,
    required this.blocos,
    required this.passos,
    required this.perguntas,
    required this.termos,
    required this.pegadinhas,
    required this.exemploTitulo,
    required this.exemploTexto,
    required this.fonteConteudo,
  });

  final String titulo;
  final String ideiaCentral;
  final String complemento;
  final List<BlocoResumoArtigo> blocos;
  final List<BlocoResumoArtigo> passos;
  final List<PerguntaResumoArtigo> perguntas;
  final List<BlocoResumoArtigo> termos;
  final List<BlocoResumoArtigo> pegadinhas;
  final String exemploTitulo;
  final String exemploTexto;
  final String fonteConteudo;
}

String _limpar(String texto) => texto
    .replaceAll(RegExp(r'\s+'), ' ')
    .replaceAll(RegExp(r'\s+([,.;:])'), r'$1')
    .trim();

String _primeiraFrase(String texto) {
  final limpo = _limpar(texto);
  final fim = limpo.indexOf('. ');
  if (fim < 24) return limpo;
  return limpo.substring(0, fim + 1);
}

String _semMarcador(String texto) => _limpar(texto)
    .replaceFirst(
      RegExp(
        r'^(?:[IVXLCDM]+\s*[-–—.]|§\s*\d+[º°]?\s*[.–—-]?|Parágrafo\s+único\.?\s*[-–—]?|[a-z]\s*(?:\)|\s*[-–—.] ))\s*',
        caseSensitive: false,
      ),
      '',
    )
    .trim();

ConteudoResumoArtigo _resumoPiloto(ConteudoArtigoCp conteudo) {
  return ConteudoResumoArtigo(
    titulo: conteudo.titulo,
    ideiaCentral: conteudo.ideiaCentral,
    complemento: conteudo.complemento,
    blocos: [
      for (final parte in conteudo.partes)
        BlocoResumoArtigo(parte.rotulo, '${parte.ideia} ${parte.detalhe}'),
    ],
    passos: [
      for (final passo in conteudo.passos)
        BlocoResumoArtigo(passo.titulo, passo.texto),
    ],
    perguntas: [
      for (final linha in conteudo.raioLinhas)
        PerguntaResumoArtigo(linha.titulo, linha.texto),
      if (conteudo.raioLinhas.isEmpty)
        PerguntaResumoArtigo(
          'Qual é a ideia central?',
          conteudo.ideiaCentral,
        ),
    ],
    termos: [
      for (final termo in conteudo.termos)
        BlocoResumoArtigo(termo.titulo, termo.texto),
    ],
    pegadinhas: [
      for (final pegadinha in conteudo.pegadinhas)
        BlocoResumoArtigo(pegadinha.titulo, pegadinha.texto),
    ],
    exemploTitulo: conteudo.exemploTitulo,
    exemploTexto: conteudo.exemploTexto,
    fonteConteudo: 'Conteúdo próprio deste artigo',
  );
}

ConteudoResumoArtigo _resumoCpArt1() => const ConteudoResumoArtigo(
      titulo: 'Anterioridade da lei',
      ideiaCentral:
          'Ninguém pode ser punido por um crime que ainda não existia.',
      complemento:
          'E nenhuma pena vale se ela não estava prevista antes do fato.',
      blocos: [
        BlocoResumoArtigo(
          'Primeira trava',
          'Não há crime sem lei anterior que o defina. A conduta precisa já ser crime quando acontece.',
        ),
        BlocoResumoArtigo(
          'Segunda trava',
          'Não há pena sem prévia cominação legal. A punição também precisa estar prevista antes.',
        ),
        BlocoResumoArtigo(
          'O que o artigo impede',
          'Lei criada depois não pode transformar fato antigo em crime nem criar pena nova para ele.',
        ),
      ],
      passos: [
        BlocoResumoArtigo(
          'Olhe a data do fato',
          'Pergunte o que a pessoa fez e quando fez.',
        ),
        BlocoResumoArtigo(
          'Confira a lei daquela época',
          'Naquele dia, a conduta já era definida como crime?',
        ),
        BlocoResumoArtigo(
          'Confira a pena prevista',
          'A pena já estava escrita antes? Se faltar uma das travas, não pune.',
        ),
      ],
      perguntas: [
        PerguntaResumoArtigo(
          'Lei de hoje pune conduta de ontem?',
          'Não, se ontem aquela conduta ainda não era crime.',
        ),
        PerguntaResumoArtigo(
          'Basta o crime existir antes?',
          'Não. A pena também precisa de previsão legal anterior.',
        ),
        PerguntaResumoArtigo(
          'Qual é a palavra que guarda o artigo?',
          'Anterioridade: crime e pena precisam existir antes do fato.',
        ),
      ],
      termos: [
        BlocoResumoArtigo(
          'Anterioridade',
          'Exigência de a lei penal existir antes do fato.',
        ),
        BlocoResumoArtigo(
          'Cominação legal',
          'Previsão da pena na lei.',
        ),
        BlocoResumoArtigo(
          'Definir o crime',
          'Descrever na lei a conduta proibida.',
        ),
      ],
      pegadinhas: [
        BlocoResumoArtigo(
          'Crime e pena são duas travas',
          'Não basta uma existir antes. As duas precisam de previsão anterior.',
        ),
        BlocoResumoArtigo(
          'Lei favorável é outro artigo',
          'A volta da lei nova para beneficiar está no art. 2º, não neste.',
        ),
      ],
      exemploTitulo: 'A lei nasceu depois da conduta',
      exemploTexto:
          'Uma lei nova cria um crime hoje. Ela não pode punir quem praticou a mesma conduta ontem, quando aquilo ainda não era crime.',
      fonteConteudo: 'Conteúdo próprio deste artigo',
    );

ConteudoResumoArtigo _resumoCpArt7() => const ConteudoResumoArtigo(
      titulo: 'Extraterritorialidade',
      ideiaCentral:
          'A lei brasileira alcança certos crimes cometidos fora do Brasil.',
      complemento:
          'Em alguns casos o alcance é direto. Em outros, depende de condições previstas no próprio artigo.',
      blocos: [
        BlocoResumoArtigo(
          'Inciso I',
          'Casos de alcance direto, como crime contra a vida ou a liberdade do Presidente da República e crime contra o patrimônio ou a fé pública da União, de Estado, do Distrito Federal, de Município, de empresa pública, sociedade de economia mista, autarquia ou fundação instituída pelo Poder Público.',
        ),
        BlocoResumoArtigo(
          'Inciso II',
          'Casos que dependem das condições do parágrafo 2º, como crime que o Brasil se obrigou a reprimir por tratado ou convenção, crime praticado por brasileiro e crime praticado em aeronaves ou embarcações brasileiras nas hipóteses do texto.',
        ),
        BlocoResumoArtigo(
          'Parágrafos',
          'O parágrafo 1º mantém a aplicação da lei brasileira nos casos do inciso I mesmo com absolvição ou condenação no estrangeiro. O parágrafo 2º lista as condições do inciso II. O parágrafo 3º trata do crime cometido por estrangeiro contra brasileiro fora do Brasil.',
        ),
      ],
      passos: [
        BlocoResumoArtigo(
          'Localize o grupo',
          'Veja se a cena cai no inciso I, no inciso II ou no parágrafo 3º.',
        ),
        BlocoResumoArtigo(
          'Confira as condições',
          'No inciso II e no parágrafo 3º, não basta o local do crime. As condições do texto precisam estar completas.',
        ),
        BlocoResumoArtigo(
          'Só então conclua',
          'Com grupo e condições conferidos, diga se a lei brasileira alcança o fato.',
        ),
      ],
      perguntas: [
        PerguntaResumoArtigo(
          'Todo crime fora do Brasil cai aqui?',
          'Não. Só os casos listados no artigo, com as condições de cada grupo.',
        ),
        PerguntaResumoArtigo(
          'Inciso I e inciso II são iguais?',
          'Não. O inciso I alcança direto. O inciso II depende das condições do parágrafo 2º.',
        ),
        PerguntaResumoArtigo(
          'Estrangeiro contra brasileiro entra?',
          'Pode entrar pelo parágrafo 3º, se todas as condições dele estiverem presentes.',
        ),
      ],
      termos: [
        BlocoResumoArtigo(
          'Extraterritorialidade',
          'Aplicação da lei brasileira a fato ocorrido fora do território nacional.',
        ),
        BlocoResumoArtigo(
          'Punível no lugar do fato',
          'A conduta também precisa ser crime no país onde aconteceu, quando o artigo exige essa condição.',
        ),
        BlocoResumoArtigo(
          'Requisição do Ministro da Justiça',
          'Pedido formal exigido no caso do parágrafo 3º.',
        ),
      ],
      pegadinhas: [
        BlocoResumoArtigo(
          'Não pule as condições',
          'No inciso II, identificar o grupo não basta. O parágrafo 2º decide junto.',
        ),
        BlocoResumoArtigo(
          'Absolvição lá fora nem sempre barra',
          'Nos casos do inciso I, o parágrafo 1º mantém a lei brasileira mesmo com absolvição ou condenação no estrangeiro.',
        ),
      ],
      exemploTitulo: 'Brasileiro comete crime no exterior',
      exemploTexto:
          'Se a cena cai no inciso II, confira também se o fato é punível no lugar onde ocorreu, se é extraditável, se não houve absolvição nem cumprimento de pena lá e se a punibilidade não está extinta.',
      fonteConteudo: 'Conteúdo próprio deste artigo',
    );

/// Monta o conteúdo dos três resumos sem inventar regra fora do
/// artigo. Nos arts. 1 a 20 do Código Penal usa o conteúdo próprio
/// já conferido. Nos demais, desmonta caput, incisos, alíneas e
/// parágrafos do próprio texto e transforma cada parte em bloco,
/// passo e pergunta de revisão.
ConteudoResumoArtigo montarResumoArtigo({
  required String leiNome,
  required String siglaLei,
  required String numeroArtigo,
  required String tituloArtigo,
  required String capitulo,
  required String textoArtigo,
}) {
  if (ehPilotoCp1a20(siglaLei, numeroArtigo)) {
    final numero = numeroArtigoCp(numeroArtigo);
    if (numero == 1) return _resumoCpArt1();
    if (numero == 7) return _resumoCpArt7();
    final piloto = conteudoArtigoCp(numero);
    if (piloto != null) return _resumoPiloto(piloto);
  }

  final linhas = linhasArtigoVacatio(textoArtigo);
  final partes = partesArtigoVacatio(textoArtigo);
  final rotulos = <int, String>{
    for (final parte in partes) parte.linha: parte.rotulo,
  };
  final blocos = <BlocoResumoArtigo>[];
  for (var i = 0; i < linhas.length; i++) {
    final texto = _semMarcador(linhas[i].texto);
    if (texto.isEmpty) continue;
    blocos.add(
      BlocoResumoArtigo(
        rotulos[i] ??
            switch (linhas[i].tipo) {
              TipoLinhaArtigoVacatio.caput => 'Caput',
              TipoLinhaArtigoVacatio.inciso => 'Inciso',
              TipoLinhaArtigoVacatio.alinea => 'Alínea',
              TipoLinhaArtigoVacatio.paragrafo => 'Parágrafo',
              TipoLinhaArtigoVacatio.texto => 'Parte do artigo',
            },
        texto,
      ),
    );
  }
  if (blocos.isEmpty) {
    blocos.add(
      BlocoResumoArtigo(
        'Texto do artigo',
        _limpar(textoArtigo).isEmpty
            ? 'Este artigo não tem texto vigente para resumir.'
            : _limpar(textoArtigo),
      ),
    );
  }

  final titulo = tituloArtigo.trim().isNotEmpty
      ? tituloArtigo.trim()
      : capitulo.trim().isNotEmpty
          ? capitulo.trim()
          : 'Regra do artigo';
  final caput = blocos.first.texto;
  final ideia = _primeiraFrase(caput);
  final complemento = blocos.length > 1
      ? 'Depois do caput, confira ${blocos.skip(1).map((b) => b.titulo).take(4).join(', ')} sem trocar a ordem do texto.'
      : 'A regra está concentrada no caput. Leia a frase inteira antes de concluir.';

  return ConteudoResumoArtigo(
    titulo: titulo,
    ideiaCentral: ideia,
    complemento: complemento,
    blocos: blocos,
    passos: [
      const BlocoResumoArtigo(
        'Comece pelo caput',
        'Diga com suas palavras qual é a regra principal, sem acrescentar condição que o texto não traz.',
      ),
      if (blocos.length > 1)
        BlocoResumoArtigo(
          'Confira cada parte',
          'Passe por ${blocos.skip(1).map((b) => b.titulo).join(', ')} e diga o que cada parte acrescenta, limita ou detalha.',
        )
      else
        const BlocoResumoArtigo(
          'Confira as condições da frase',
          'Marque quem faz, o que acontece e qual condição o caput exige.',
        ),
      const BlocoResumoArtigo(
        'Feche sem inventar',
        'Se uma condição não está no artigo, não coloque ela na explicação.',
      ),
    ],
    perguntas: [
      for (final bloco in blocos.take(8))
        PerguntaResumoArtigo(
          'O que diz ${bloco.titulo}?',
          bloco.texto,
        ),
      PerguntaResumoArtigo(
        'Qual é a ideia central?',
        ideia,
      ),
    ],
    termos: [
      BlocoResumoArtigo(
        titulo,
        'Tema central deste artigo em $leiNome.',
      ),
      if (capitulo.trim().isNotEmpty && capitulo.trim() != titulo)
        BlocoResumoArtigo(
          'Onde ele mora',
          capitulo.trim(),
        ),
      const BlocoResumoArtigo(
        'Caput',
        'Parte inicial do artigo, onde a regra principal costuma nascer.',
      ),
    ],
    pegadinhas: [
      const BlocoResumoArtigo(
        'Não troque a ordem das partes',
        'Inciso, alínea e parágrafo completam o caput. Ler um pedaço sozinho pode mudar a conclusão.',
      ),
      const BlocoResumoArtigo(
        'Não acrescente condição de fora',
        'O resumo precisa ficar dentro do texto deste artigo.',
      ),
    ],
    exemploTitulo: 'Teste a regra numa situação',
    exemploTexto:
        'Imagine uma situação ligada a $titulo. Primeiro confira o caput. Depois passe pelas demais partes na ordem e só conclua quando cada condição escrita no artigo tiver sido conferida.',
    fonteConteudo: 'Montado do texto deste artigo',
  );
}

class TelaResumosArtigo extends StatefulWidget {
  const TelaResumosArtigo({
    super.key,
    required this.leiNome,
    required this.siglaLei,
    required this.numeroArtigo,
    required this.tituloArtigo,
    required this.capitulo,
    required this.textoArtigo,
  });

  final String leiNome;
  final String siglaLei;
  final String numeroArtigo;
  final String tituloArtigo;
  final String capitulo;
  final String textoArtigo;

  @override
  State<TelaResumosArtigo> createState() => _TelaResumosArtigoState();
}

class _TelaResumosArtigoState extends State<TelaResumosArtigo> {
  TipoResumoArtigo _tipo = TipoResumoArtigo.conceitual;

  late final ConteudoResumoArtigo _conteudo = montarResumoArtigo(
        leiNome: widget.leiNome,
        siglaLei: widget.siglaLei,
        numeroArtigo: widget.numeroArtigo,
        tituloArtigo: widget.tituloArtigo,
        capitulo: widget.capitulo,
        textoArtigo: widget.textoArtigo,
      );

  String get _rotuloArtigo {
    final limpo = widget.numeroArtigo.replaceAll('Art.', '').trim();
    return limpo.toLowerCase().startsWith('art')
        ? widget.numeroArtigo
        : 'Art. $limpo';
  }

  @override
  Widget build(BuildContext context) {
    final conteudo = _conteudo;
    return Scaffold(
      backgroundColor: corFundo,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 16, 4),
              child: Row(
                children: [
                  BotaoVoltarEstudos(onPressed: () => Navigator.of(context).maybePop()),
                  Expanded(
                    flex: 2,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Resumo',
                          style: TextStyle(
                            fontSize: 26,
                            height: 1.05,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${widget.leiNome} · $_rotuloArtigo',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            color: corMutedTexto,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Flexible(
                    child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: .06),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: .12),
                      ),
                    ),
                    child: Text(
                      conteudo.fonteConteudo,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w400,
                        color: corMutedTexto,
                      ),
                    ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _chipTipo(
                      TipoResumoArtigo.conceitual,
                      Icons.account_tree_outlined,
                      'Conceitual',
                      'Conceito e partes',
                      const Color(0xFF8B5CF6),
                    ),
                    const SizedBox(width: 8),
                    _chipTipo(
                      TipoResumoArtigo.feynman,
                      Icons.record_voice_over_outlined,
                      'Feynman',
                      'Explique simples',
                      const Color(0xFFF59E0B),
                    ),
                    const SizedBox(width: 8),
                    _chipTipo(
                      TipoResumoArtigo.cornell,
                      Icons.view_column_outlined,
                      'Cornell',
                      'Perguntas e notas',
                      const Color(0xFF2563EB),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: AnimatedSwitcher(
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 280),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                transitionBuilder: (child, animation) => FadeTransition(
                  opacity: animation,
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(0, .025),
                      end: Offset.zero,
                    ).animate(animation),
                    child: child,
                  ),
                ),
                child: KeyedSubtree(
                  key: ValueKey(_tipo),
                  child: switch (_tipo) {
                    TipoResumoArtigo.conceitual => _ResumoConceitual(
                        conteudo: conteudo,
                        rotuloArtigo: _rotuloArtigo,
                      ),
                    TipoResumoArtigo.feynman => _ResumoFeynman(
                        conteudo: conteudo,
                        rotuloArtigo: _rotuloArtigo,
                      ),
                    TipoResumoArtigo.cornell => _ResumoCornell(
                        conteudo: conteudo,
                        leiNome: widget.leiNome,
                        rotuloArtigo: _rotuloArtigo,
                      ),
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _chipTipo(
    TipoResumoArtigo tipo,
    IconData icone,
    String rotulo,
    String descricao,
    Color cor,
  ) {
    final escolhido = _tipo == tipo;
    return Semantics(
      button: true,
      selected: escolhido,
      label: 'Resumo $rotulo, $descricao',
      child: InkWell(
        key: Key('resumo-artigo-tipo-${tipo.name}'),
        borderRadius: BorderRadius.circular(18),
        onTap: () => setState(() => _tipo = tipo),
        child: AnimatedContainer(
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.fromLTRB(12, 10, 14, 10),
          decoration: BoxDecoration(
            color: escolhido ? cor : const Color(0xFF202127),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: escolhido ? cor : Colors.white.withValues(alpha: .10),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icone, size: 20, color: Colors.white),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    rotulo,
                    style: const TextStyle(
                      fontSize: 14,
                      height: 1.05,
                      fontWeight: FontWeight.w400,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    descricao,
                    style: TextStyle(
                      fontSize: 11,
                      height: 1.05,
                      color: Colors.white.withValues(alpha: .78),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ResumoConceitual extends StatelessWidget {
  const _ResumoConceitual({
    required this.conteudo,
    required this.rotuloArtigo,
  });

  final ConteudoResumoArtigo conteudo;
  final String rotuloArtigo;

  @override
  Widget build(BuildContext context) {
    const roxo = Color(0xFF8B5CF6);
    return ListView(
      key: const Key('resumo-artigo-conceitual'),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 36),
      children: [
        EntradaElegante(
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF4C1D95), Color(0xFF202127)],
              ),
              borderRadius: BorderRadius.circular(26),
              border: Border.all(color: roxo.withValues(alpha: .55)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'RESUMO CONCEITUAL',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1.4,
                    color: Color(0xFFC4B5FD),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  conteudo.titulo,
                  style: const TextStyle(
                    fontSize: 28,
                    height: 1.08,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  rotuloArtigo,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w400,
                    color: Color(0xFFC4B5FD),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  conteudo.ideiaCentral,
                  style: const TextStyle(
                    fontSize: 19,
                    height: 1.38,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  conteudo.complemento,
                  style: TextStyle(
                    fontSize: 15,
                    height: 1.5,
                    color: Colors.white.withValues(alpha: .78),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 22),
        const _TituloSecaoResumo(
          icone: Icons.account_tree_outlined,
          titulo: 'O conceito, parte por parte',
          cor: roxo,
        ),
        const SizedBox(height: 12),
        for (var i = 0; i < conteudo.blocos.length; i++) ...[
          EntradaElegante(
            indice: i,
            child: _BlocoNumeradoResumo(
              numero: i + 1,
              bloco: conteudo.blocos[i],
              cor: roxo,
            ),
          ),
          const SizedBox(height: 10),
        ],
        if (conteudo.termos.isNotEmpty) ...[
          const SizedBox(height: 12),
          const _TituloSecaoResumo(
            icone: Icons.translate_outlined,
            titulo: 'Palavras que sustentam o conceito',
            cor: roxo,
          ),
          const SizedBox(height: 12),
          for (final termo in conteudo.termos) ...[
            _CardTextoResumo(
              titulo: termo.titulo,
              texto: termo.texto,
              cor: roxo,
            ),
            const SizedBox(height: 10),
          ],
        ],
        if (conteudo.pegadinhas.isNotEmpty) ...[
          const SizedBox(height: 12),
          const _TituloSecaoResumo(
            icone: Icons.warning_amber_outlined,
            titulo: 'Não confunda',
            cor: Color(0xFFF59E0B),
          ),
          const SizedBox(height: 12),
          for (final pegadinha in conteudo.pegadinhas) ...[
            _CardTextoResumo(
              titulo: pegadinha.titulo,
              texto: pegadinha.texto,
              cor: const Color(0xFFF59E0B),
            ),
            const SizedBox(height: 10),
          ],
        ],
      ],
    );
  }
}

class _ResumoFeynman extends StatelessWidget {
  const _ResumoFeynman({
    required this.conteudo,
    required this.rotuloArtigo,
  });

  final ConteudoResumoArtigo conteudo;
  final String rotuloArtigo;

  @override
  Widget build(BuildContext context) {
    const papel = corSuperficieLista;
    const tinta = corTexto;
    const laranja = Color(0xFFFBBF24);
    return ListView(
      key: const Key('resumo-artigo-feynman'),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 36),
      children: [
        EntradaElegante(
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: papel,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: corBordaLista),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x33000000),
                  blurRadius: 24,
                  offset: Offset(0, 12),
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
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: laranja,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: const Text(
                        'MÉTODO FEYNMAN',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 1.1,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const Spacer(),
                    Text(
                      rotuloArtigo,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w400,
                        color: laranja,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Text(
                  'Explique ${conteudo.titulo.toLowerCase()} como se fosse para uma criança',
                  style: const TextStyle(
                    fontSize: 27,
                    height: 1.12,
                    fontWeight: FontWeight.w600,
                    color: tinta,
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFF22242A),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: corBordaLista),
                  ),
                  child: Text(
                    '“${conteudo.ideiaCentral}”',
                    style: const TextStyle(
                      fontSize: 19,
                      height: 1.42,
                      fontWeight: FontWeight.w700,
                      color: tinta,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  conteudo.complemento,
                  style: const TextStyle(
                    fontSize: 16,
                    height: 1.52,
                    color: corMutedTexto,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 22),
        const _TituloSecaoResumo(
          icone: Icons.record_voice_over_outlined,
          titulo: 'Agora conte em passos simples',
          cor: Color(0xFFF59E0B),
        ),
        const SizedBox(height: 12),
        for (var i = 0; i < conteudo.passos.length; i++) ...[
          EntradaElegante(
            indice: i,
            child: _BlocoNumeradoResumo(
              numero: i + 1,
              bloco: conteudo.passos[i],
              cor: const Color(0xFFF59E0B),
            ),
          ),
          const SizedBox(height: 10),
        ],
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: const Color(0xFF292524),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: const Color(0xFFF59E0B).withValues(alpha: .45)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(
                    Icons.lightbulb_outline,
                    color: Color(0xFFFBBF24),
                    size: 22,
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Um exemplo para testar se entendeu',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                conteudo.exemploTitulo,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w400,
                  color: Color(0xFFFDE68A),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                conteudo.exemploTexto,
                style: TextStyle(
                  fontSize: 15,
                  height: 1.52,
                  color: Colors.white.withValues(alpha: .82),
                ),
              ),
            ],
          ),
        ),
        if (conteudo.pegadinhas.isNotEmpty) ...[
          const SizedBox(height: 22),
          const _TituloSecaoResumo(
            icone: Icons.psychology_alt_outlined,
            titulo: 'Onde a explicação costuma travar',
            cor: Color(0xFFF59E0B),
          ),
          const SizedBox(height: 12),
          for (final pegadinha in conteudo.pegadinhas) ...[
            _CardTextoResumo(
              titulo: pegadinha.titulo,
              texto: pegadinha.texto,
              cor: const Color(0xFFF59E0B),
            ),
            const SizedBox(height: 10),
          ],
        ],
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF3B2F13),
            borderRadius: BorderRadius.circular(18),
          ),
          child: const Text(
            'Feche a tela e explique em voz alta, sem ler. Se travar numa parte, volte só nela. É ali que o estudo precisa continuar.',
            style: TextStyle(
              fontSize: 15,
              height: 1.5,
              fontWeight: FontWeight.w400,
              color: Color(0xFFFDE68A),
            ),
          ),
        ),
      ],
    );
  }
}

class _ResumoCornell extends StatelessWidget {
  const _ResumoCornell({
    required this.conteudo,
    required this.leiNome,
    required this.rotuloArtigo,
  });

  final ConteudoResumoArtigo conteudo;
  final String leiNome;
  final String rotuloArtigo;

  @override
  Widget build(BuildContext context) {
    const azul = Color(0xFF60A5FA);
    const azulMarinho = Color(0xFF1D4ED8);
    const tinta = corTexto;
    return ListView(
      key: const Key('resumo-artigo-cornell'),
      padding: const EdgeInsets.fromLTRB(0, 4, 0, 36),
      children: [
        EntradaElegante(
          child: Container(
            key: const Key('resumo-artigo-cornell-folha-escura'),
            width: double.infinity,
            decoration: const BoxDecoration(
              color: corSuperficieLista,
              border: Border.symmetric(
                horizontal: BorderSide(color: corBordaLista),
              ),
            ),
            child: Stack(
              children: [
                Positioned(
                  left: 34,
                  top: 0,
                  bottom: 0,
                  child: Container(
                    width: 1,
                    color: const Color(0xFFFCA5A5).withValues(alpha: .65),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(46, 20, 18, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: azulMarinho,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text(
                            'MÉTODO CORNELL',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 1.2,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 9,
                                  ),
                                  decoration: BoxDecoration(
                                    color: azul,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    conteudo.titulo,
                                    style: const TextStyle(
                                      fontSize: 19,
                                      height: 1.15,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  conteudo.ideiaCentral,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    height: 1.45,
                                    fontWeight: FontWeight.w400,
                                    color: tinta,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  '$leiNome · $rotuloArtigo',
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w400,
                                    color: azul,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Container(
                            width: 44,
                            height: 36,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFD400),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: azulMarinho),
                            ),
                            child: Text(
                              rotuloArtigo.replaceAll('Art.', '').trim(),
                              maxLines: 1,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w400,
                                color: azulMarinho,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 22),
                      const Divider(color: corBordaLista, height: 1),
                      const SizedBox(height: 14),
                      LayoutBuilder(
                        builder: (context, restricoes) {
                          final ladoALado = restricoes.maxWidth >= 560;
                          return Column(
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    flex: ladoALado ? 4 : 1,
                                    child: const Text(
                                      'PERGUNTAS E PISTAS',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        letterSpacing: 1,
                                        color: azul,
                                      ),
                                    ),
                                  ),
                                  if (ladoALado) ...[
                                    const SizedBox(width: 18),
                                    const Expanded(
                                      flex: 8,
                                      child: Text(
                                        'ANOTAÇÕES',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          letterSpacing: 1,
                                          color: azul,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 10),
                              for (var i = 0;
                                  i < conteudo.perguntas.length;
                                  i++) ...[
                                _LinhaCornell(
                                  numero: i + 1,
                                  pergunta: conteudo.perguntas[i],
                                  ladoALado: ladoALado,
                                ),
                                const SizedBox(height: 12),
                              ],
                            ],
                          );
                        },
                      ),
                      const Divider(color: corBordaLista, height: 1),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: const Color(0xFF22242A),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: corBordaLista),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'RESUMO DO RODAPÉ',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 1.1,
                                color: azul,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '${conteudo.ideiaCentral} ${conteudo.complemento}',
                              style: const TextStyle(
                                fontSize: 15.5,
                                height: 1.5,
                                color: tinta,
                              ),
                            ),
                          ],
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
    );
  }
}

class _LinhaCornell extends StatelessWidget {
  const _LinhaCornell({
    required this.numero,
    required this.pergunta,
    required this.ladoALado,
  });

  final int numero;
  final PerguntaResumoArtigo pergunta;
  final bool ladoALado;

  @override
  Widget build(BuildContext context) {
    const azul = Color(0xFF93C5FD);
    const tinta = corTexto;
    final pista = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 24,
          height: 24,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            color: Color(0xFFFFD400),
            shape: BoxShape.circle,
          ),
          child: Text(
            '$numero',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w400,
              color: Color(0xFF172554),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            pergunta.pergunta,
            style: const TextStyle(
              fontSize: 14.5,
              height: 1.35,
              fontWeight: FontWeight.w400,
              color: azul,
            ),
          ),
        ),
      ],
    );
    final nota = Text(
      pergunta.resposta,
      style: const TextStyle(
        fontSize: 14.5,
        height: 1.48,
        color: tinta,
      ),
    );
    return Container(
      padding: const EdgeInsets.only(bottom: 12),
      decoration: const BoxDecoration(
        border: Border(
          bottom: BorderSide(color: corBordaLista),
        ),
      ),
      child: ladoALado
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 4, child: pista),
                const SizedBox(width: 18),
                Expanded(flex: 8, child: nota),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                pista,
                const SizedBox(height: 7),
                Padding(
                  padding: const EdgeInsets.only(left: 32),
                  child: nota,
                ),
              ],
            ),
    );
  }
}

class _TituloSecaoResumo extends StatelessWidget {
  const _TituloSecaoResumo({
    required this.icone,
    required this.titulo,
    required this.cor,
  });

  final IconData icone;
  final String titulo;
  final Color cor;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icone, size: 21, color: cor),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            titulo,
            style: const TextStyle(
              fontSize: 18,
              height: 1.2,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        ),
      ],
    );
  }
}

class _BlocoNumeradoResumo extends StatelessWidget {
  const _BlocoNumeradoResumo({
    required this.numero,
    required this.bloco,
    required this.cor,
  });

  final int numero;
  final BlocoResumoArtigo bloco;
  final Color cor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF2E3036),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: .08)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: cor,
              shape: BoxShape.circle,
            ),
            child: Text(
              '$numero',
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w400,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  bloco.titulo,
                  style: const TextStyle(
                    fontSize: 16,
                    height: 1.25,
                    fontWeight: FontWeight.w400,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  bloco.texto,
                  style: TextStyle(
                    fontSize: 14.5,
                    height: 1.5,
                    color: Colors.white.withValues(alpha: .78),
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

class _CardTextoResumo extends StatelessWidget {
  const _CardTextoResumo({
    required this.titulo,
    required this.texto,
    required this.cor,
  });

  final String titulo;
  final String texto;
  final Color cor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cor.withValues(alpha: .10),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: cor.withValues(alpha: .32)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            titulo,
            style: TextStyle(
              fontSize: 15.5,
              height: 1.25,
              fontWeight: FontWeight.w400,
              color: cor,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            texto,
            style: TextStyle(
              fontSize: 14.5,
              height: 1.5,
              color: Colors.white.withValues(alpha: .82),
            ),
          ),
        ],
      ),
    );
  }
}
