// Resumos Feynman do Codigo Penal, artigos 1 a 5, direto no
// aplicativo, ordem de Mason em 2026-12-23 pelo print da tela
// do Metodo Feynman: mesmo padrao do Cornell ja aprovado,
// folha escura padrao na tela, faixa ambar do painel
// Feynman F59E0B, lei em caixa escura, explique simples,
// analogia, exemplo, lacunas onde trava, ensine de volta,
// pegadinhas em caixa vermelha e botao Exportar PDF gerando a
// folha branca para compartilhar e imprimir, sem pacote novo,
// no mesmo padrao do exportador do Cornell e dos Mapas Mentais.
// Conteudo local escrito, sem gerar por IA e sem gastar cota.
import 'dart:convert';
import 'tema_estudos.dart'
    show
        corBordaLista,
        corFundo,
        corMutedTexto,
        corSuperficieLista,
        corTexto,
        leadingBotaoVoltarEstudos,
        larguraLeadingBotaoVoltarEstudos;
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import 'registro_erros.dart';

const _ambarFeynman = Color(0xFFF59E0B);
const _ambarEscuroFeynman = Color(0xFF92400E);
const _ambarClaroFeynman = Color(0xFFFBBF24);
const _fundoFolha = corSuperficieLista;
const _textoFolha = corTexto;
const _mutedFolha = corMutedTexto;

class ArtigoFeynmanCp {
  const ArtigoFeynmanCp({
    required this.numero,
    required this.titulo,
    required this.textoLei,
    required this.expliqueSimples,
    required this.analogia,
    required this.exemplo,
    required this.lacunas,
    required this.ensineDeVolta,
    required this.pegadinhas,
    required this.fraseGuardar,
    this.rotuloArtigo,
  });
  final int numero;
  final String titulo;
  final String textoLei;

  /// Passo 1 do Feynman: a ideia em linguagem de crianca.
  final String expliqueSimples;

  /// Passo 2: comparacao com algo do dia a dia.
  final String analogia;

  /// Passo 3: caso concreto resolvido com o artigo.
  final String exemplo;

  /// Passo 4: onde a explicacao costuma travar, com o conserto.
  final List<String> lacunas;

  /// Passo 5: perguntas para ensinar de volta sem olhar.
  final List<String> ensineDeVolta;
  final List<String> pegadinhas;
  final String fraseGuardar;

  /// Rotulo publicado da Lei Seca, por exemplo Art. 121-A.
  final String? rotuloArtigo;

  String get rotulo => rotuloArtigo ?? 'Art. $numeroº';
}

const artigosFeynmanCodigoPenal = <ArtigoFeynmanCp>[
  ArtigoFeynmanCp(
    numero: 1,
    titulo: 'Anterioridade da lei penal (legalidade)',
    textoLei:
        'Não há crime sem lei anterior que o defina. Não há pena sem prévia cominação legal.',
    expliqueSimples:
        'Ninguém pode ser punido por uma regra que ainda não existia. Antes de a pessoa fazer qualquer coisa, já precisa existir uma lei dizendo duas coisas: aquilo é crime e a pena é esta. Sem aviso anterior, não há punição.',
    analogia:
        'É como o jogo que só pode punir a falta que já estava na regra antes da partida começar. O juiz não pode inventar uma falta nova no meio do jogo e expulsar o jogador por ela.',
    exemplo:
        'Hoje uma conduta não é crime. Amanhã o Congresso cria uma lei tornando essa conduta crime. Quem fez a conduta hoje não responde por ela, porque quando fez não havia lei. A lei nova só vale para fatos de amanhã em diante, salvo se favorecer, que é o artigo 2.',
    lacunas: [
      'Trava comum: achar que basta existir lei. Não basta, a lei precisa ser anterior ao fato e já trazer a pena prevista.',
      'Trava comum: confundir crime com pena. São duas exigências separadas, uma em cada frase do artigo.',
      'Trava comum: pensar que decreto, portaria ou medida provisória criam crime. Não criam, lei aqui é lei aprovada pelo Congresso.',
      'Trava comum: analogia. Usar lei parecida para punir é proibido. Analogia só vale para favorecer a pessoa.',
    ],
    ensineDeVolta: [
      'Explique, sem olhar, por que a lei precisa vir antes do fato.',
      'Qual é a diferença entre a primeira e a segunda frase do artigo?',
      'Por que medida provisória não pode criar crime?',
      'Quando a analogia é permitida no Direito Penal?',
    ],
    pegadinhas: [
      'Dizer que a lei posterior nunca alcança fato antigo: alcança se favorecer, artigo 2.',
      'Trocar crime por pena na segunda frase.',
      'Achar que lei vaga e confusa serve: a lei precisa ser certa e clara.',
    ],
    fraseGuardar: 'Primeiro a lei, depois o fato, só então a punição.',
  ),
  ArtigoFeynmanCp(
    numero: 2,
    titulo: 'Lei penal no tempo',
    textoLei:
        'Ninguém pode ser punido por fato que lei posterior deixa de considerar crime, cessando em virtude dela a execução e os efeitos penais da sentença condenatória. Parágrafo único: a lei posterior, que de qualquer modo favorecer o agente, aplica-se aos fatos anteriores, ainda que decididos por sentença condenatória transitada em julgado.',
    expliqueSimples:
        'Se a lei nova ajuda a pessoa, ela volta no tempo e ajuda quem já fez o fato, mesmo quem já foi condenado de forma definitiva. Se a lei nova piora, ela só vale para o futuro. E se a lei nova diz que aquilo nem crime é mais, a punição acaba.',
    analogia:
        'É como a promoção da loja que vale também para quem comprou ontem, mas o aumento de preço de hoje não pode ser cobrado de quem comprou ontem. Benefício volta, prejuízo não.',
    exemplo:
        'Uma pessoa foi condenada a 4 anos e a sentença já transitou em julgado. Depois, uma lei nova reduz a pena desse crime para 2 anos. Ela recebe o benefício mesmo assim. Se a lei nova descriminalizar a conduta, a execução da pena e os efeitos penais cessam.',
    lacunas: [
      'Trava comum: confundir abolitio criminis com lei mais benéfica. Na abolitio, deixa de ser crime. Na lei benéfica, continua crime, só melhora a situação.',
      'Trava comum: achar que trânsito em julgado trava tudo. Não trava, o parágrafo único manda aplicar a lei benéfica mesmo assim.',
      'Trava comum: pensar que cessam todos os efeitos. Cessam os penais, a obrigação de indenizar a vítima continua.',
      'Quem aplica a lei nova benéfica depois do trânsito em julgado é o juízo da execução, Súmula 611 do STF.',
    ],
    ensineDeVolta: [
      'Explique a diferença entre abolitio criminis e lei mais benéfica.',
      'Por que a lei severa nova não volta no tempo?',
      'O que acontece com a indenização à vítima quando o crime é abolido?',
      'Quem aplica o benefício depois do trânsito em julgado?',
    ],
    pegadinhas: [
      'Dizer que sentença definitiva impede a lei benéfica: não impede.',
      'Achar que cessam os efeitos civis junto com os penais: só os penais cessam.',
      'Confundir lei benéfica com abolitio criminis.',
    ],
    fraseGuardar:
        'Lei nova severa olha para frente, lei nova benéfica volta para ajudar.',
  ),
  ArtigoFeynmanCp(
    numero: 3,
    titulo: 'Lei excepcional ou temporária',
    textoLei:
        'A lei excepcional ou temporária, embora decorrido o período de sua duração ou cessadas as circunstâncias que a determinaram, aplica-se ao fato praticado durante sua vigência.',
    expliqueSimples:
        'Lei feita para um período curto ou para uma emergência continua valendo para quem praticou o fato naquele período, mesmo depois que ela acaba. Ninguém escapa só esperando o prazo passar.',
    analogia:
        'É como a regra especial do campeonato: quem fez a falta durante o torneio responde pela regra do torneio, mesmo se o julgamento acontecer depois que o campeonato terminou.',
    exemplo:
        'Uma lei temporária pune com mais rigor furtos durante um grande evento. Quem furtou no evento responde por essa lei, ainda que o processo só termine meses depois do evento. O mesmo vale para lei excepcional de guerra, calamidade ou epidemia.',
    lacunas: [
      'Trava comum: lei temporária tem prazo marcado na própria lei. Lei excepcional dura enquanto durar a situação anormal.',
      'Trava comum: achar que o fim da lei é abolitio criminis. Não é, o Estado não deixou de considerar o fato crime, só o período especial terminou.',
      'Trava comum: pensar que isso fere a proibição de retroagir para prejudicar. Não fere, aplica-se a lei do tempo do fato.',
      'O nome técnico é ultratividade: a lei continua produzindo efeito depois de acabar, para os fatos do tempo dela.',
    ],
    ensineDeVolta: [
      'Qual é a diferença entre lei temporária e lei excepcional?',
      'Por que o fim do prazo não apaga a punição?',
      'Isso é exceção ao artigo 2? Explique.',
      'Dê um exemplo seu de lei temporária.',
    ],
    pegadinhas: [
      'Aplicar abolitio criminis quando a lei temporária expira: o artigo 3 manda o contrário.',
      'Confundir lei excepcional com lei especial: especial trata de matéria específica, excepcional nasce de situação anormal.',
      'Dizer que a ultratividade só vale para lei temporária: vale para as duas.',
    ],
    fraseGuardar:
        'Lei de emergência acaba, mas o fato do tempo dela continua punido.',
  ),
  ArtigoFeynmanCp(
    numero: 4,
    titulo: 'Tempo do crime',
    textoLei:
        'Considera-se praticado o crime no momento da ação ou omissão, ainda que outro seja o momento do resultado.',
    expliqueSimples:
        'O relógio do crime marca a hora em que a pessoa agiu, ou deixou de agir quando devia, e não a hora em que o resultado aconteceu. É a ação que conta para saber quando o crime foi praticado.',
    analogia:
        'É como a foto do momento em que a pedra é atirada. O vidro pode quebrar um segundo depois, mas o ato aconteceu no arremesso, e é esse instante que a lei olha.',
    exemplo:
        'Disparo feito em dezembro, vítima morre em janeiro. O tempo do crime é dezembro. Se entre dezembro e janeiro entrar lei nova mais severa, vale a lei de dezembro. A maioridade do agente também se conta em dezembro, na ação.',
    lacunas: [
      'Trava comum: usar o momento do resultado. O Código adotou a teoria da atividade, ação ou omissão.',
      'Trava comum: confundir tempo do crime, artigo 4, com lugar do crime, artigo 6, que usa a teoria da ubiquidade.',
      'Na omissão, o tempo é o momento em que a pessoa devia agir e não agiu.',
      'Crime permanente, como sequestro, se prolonga: enquanto durar a permanência, o crime está sendo praticado.',
    ],
    ensineDeVolta: [
      'Explique a teoria da atividade com um exemplo seu.',
      'Se a vítima morre dias depois, qual lei se aplica?',
      'A idade penal se conta na ação ou no resultado?',
      'O que muda no crime permanente?',
    ],
    pegadinhas: [
      'Usar a teoria do resultado para o tempo do crime: não foi a adotada.',
      'Confundir artigo 4, tempo, com artigo 6, lugar do crime.',
      'Contar a maioridade na morte da vítima: conta na ação.',
    ],
    fraseGuardar: 'Tempo do crime é o tempo da conduta, não o do resultado.',
  ),
  ArtigoFeynmanCp(
    numero: 5,
    titulo: 'Territorialidade',
    textoLei:
        'Aplica-se a lei brasileira, sem prejuízo de convenções, tratados e regras de direito internacional, ao crime cometido no território nacional. § 1º: para os efeitos penais, consideram-se como extensão do território nacional as embarcações e aeronaves brasileiras, de natureza pública, ou a serviço do governo brasileiro onde quer que se encontrem, bem como as aeronaves e as embarcações brasileiras, mercantes ou de propriedade privada, que se achem, respectivamente, no espaço aéreo correspondente ou em alto-mar. § 2º: é também aplicável a lei brasileira aos crimes praticados a bordo de aeronaves ou embarcações estrangeiras de propriedade privada, achando-se aquelas em pouso no território nacional ou em voo no espaço aéreo correspondente, e estas em porto ou mar territorial do Brasil.',
    expliqueSimples:
        'Crime cometido no Brasil se julga pela lei brasileira. Navio e avião do governo brasileiro carregam um pedaço do Brasil junto, onde estiverem. Navio e avião privados brasileiros só são pedaço do Brasil em alto-mar ou no espaço aéreo correspondente. E crime em navio ou avião estrangeiro privado que está aqui também cai na lei brasileira.',
    analogia:
        'Pense no território como a casa. Quem comete crime dentro da casa responde pela regra da casa. O carro oficial da casa leva a regra junto para qualquer lugar. O carro particular só leva a regra quando está na estrada de ninguém, o alto-mar. E o carro do vizinho estacionado na sua garagem fica sujeito à regra da sua casa.',
    exemplo:
        'Furto dentro de navio mercante brasileiro em alto-mar: lei brasileira. O mesmo furto com o navio atracado em porto estrangeiro: em regra, lei do porto. Furto em navio estrangeiro privado em porto brasileiro: lei brasileira, parágrafo 2º.',
    lacunas: [
      'Trava comum: embaixada estrangeira não é território do outro país. É território brasileiro inviolável, e quem protege o diplomata é a imunidade da pessoa.',
      'Trava comum: território é solo, subsolo, mar territorial de 12 milhas e espaço aéreo. Zona econômica exclusiva não é território penal.',
      'Trava comum: navio privado brasileiro não é território em qualquer lugar, só em alto-mar. O público é extensão onde estiver.',
      'Tratados e regras de direito internacional podem afastar a lei brasileira em casos previstos.',
    ],
    ensineDeVolta: [
      'Explique a diferença entre o parágrafo 1º e o parágrafo 2º.',
      'Por que embaixada não é território estrangeiro?',
      'Navio privado brasileiro em porto estrangeiro, lei de quem?',
      'O que entra no território nacional para o Direito Penal?',
    ],
    pegadinhas: [
      'Dizer que embaixada é território do país dela: é inviolável, mas continua brasileira.',
      'Achar que navio privado brasileiro é território em qualquer lugar: só em alto-mar.',
      'Confundir mar territorial, 12 milhas, com zona econômica exclusiva.',
    ],
    fraseGuardar:
        'Território manda, bandeira pública acompanha, bandeira privada só em alto-mar.',
  ),
];

/// Secao na tela Feynman: os 5 artigos em cards na superficie padrao escura, toque
/// abre a folha Feynman do artigo, com Exportar PDF do artigo e
/// dos 5 juntos.
class SecaoFeynmanCodigoPenal extends StatelessWidget {
  const SecaoFeynmanCodigoPenal({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      key: const Key('feynman-codigo-penal-secao'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [
          Container(
            width: 3,
            height: 18,
            decoration: BoxDecoration(
              color: _ambarFeynman,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 8),
          const Expanded(
            child: Text('Código Penal, artigos 1 a 5',
                style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Colors.white)),
          ),
          FilledButton.icon(
            key: const Key('feynman-cp-exportar-pdf-todos'),
            style: FilledButton.styleFrom(
              backgroundColor: _ambarFeynman,
              foregroundColor: const Color(0xFF181819),
              minimumSize: const Size(48, 44),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(999)),
              textStyle:
                  const TextStyle(fontSize: 11, fontWeight: FontWeight.w400),
            ),
            onPressed: () => exportarPdfFeynmanCp(
                context, artigosFeynmanCodigoPenal,
                nomeArquivo:
                    'Resumos Feynman - Codigo Penal - Artigos 1 a 5.pdf'),
            icon: const Icon(Icons.picture_as_pdf_outlined, size: 16),
            label: const Text('Exportar PDF'),
          ),
        ]),
        const SizedBox(height: 12),
        for (final artigo in artigosFeynmanCodigoPenal) ...[
          Material(
            color: _fundoFolha,
            borderRadius: BorderRadius.circular(16),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              key: Key('feynman-cp-artigo-${artigo.numero}'),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => FolhaFeynmanArtigoCp(artigo: artigo),
                ),
              ),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: corBordaLista),
                ),
                child: Row(children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: _ambarFeynman,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(artigo.rotulo,
                        style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w400,
                            color: Color(0xFF181819))),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(artigo.titulo,
                            style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w400,
                                color: _textoFolha)),
                        const SizedBox(height: 2),
                        Text(
                            'Explique simples, analogia, lacunas e ensine de volta',
                            style: const TextStyle(
                                fontSize: 12, color: _mutedFolha)),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right,
                      size: 20, color: _mutedFolha),
                ]),
              ),
            ),
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}

/// Folha Feynman escura do artigo, nos 5 passos do metodo, com
/// modo revisao que esconde a explicacao ate tocar, deixando so
/// as perguntas do ensine de volta para responder de cabeca.
class FolhaFeynmanArtigoCp extends StatefulWidget {
  const FolhaFeynmanArtigoCp(
      {super.key, required this.artigo, this.leiNome = 'Código Penal'});
  final ArtigoFeynmanCp artigo;

  /// Lei da folha, regra 656, piloto CP como padrao.
  final String leiNome;

  @override
  State<FolhaFeynmanArtigoCp> createState() => _FolhaFeynmanArtigoCpState();
}

class _FolhaFeynmanArtigoCpState extends State<FolhaFeynmanArtigoCp> {
  bool _revisao = false;
  final Set<int> _revelados = {};

  @override
  Widget build(BuildContext context) {
    final artigo = widget.artigo;
    return Scaffold(
      backgroundColor: corFundo,
      appBar: AppBar(
        leadingWidth: Navigator.canPop(context) ? larguraLeadingBotaoVoltarEstudos : null,
        leading: Navigator.canPop(context)
            ? leadingBotaoVoltarEstudos(
                onPressed: () => Navigator.maybePop(context))
            : null,
        backgroundColor: _ambarEscuroFeynman,
        foregroundColor: Colors.white,
        title: Text('Feynman, ${widget.leiNome} ${artigo.rotulo}',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w400)),
        actions: [
          IconButton(
            key: const Key('feynman-cp-modo-revisao'),
            tooltip: _revisao ? 'Mostrar explicação' : 'Modo revisão',
            onPressed: () => setState(() {
              _revisao = !_revisao;
              _revelados.clear();
            }),
            icon: Icon(_revisao
                ? Icons.visibility_outlined
                : Icons.visibility_off_outlined),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FilledButton.icon(
              key: Key('feynman-cp-exportar-pdf-${artigo.numero}'),
              style: FilledButton.styleFrom(
                backgroundColor: corSuperficieLista,
                foregroundColor: _ambarClaroFeynman,
                minimumSize: const Size(48, 44),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999)),
                textStyle:
                    const TextStyle(fontSize: 12, fontWeight: FontWeight.w400),
              ),
              onPressed: () => exportarPdfFeynmanCp(context, [artigo],
                  nomeArquivo:
                      'Resumo Feynman - ${widget.leiNome} - ${artigo.rotulo}.pdf', leiNome: widget.leiNome),
              icon: const Icon(Icons.picture_as_pdf_outlined, size: 16),
              label: const Text('Exportar PDF'),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 860),
            child: Container(
              key: Key('feynman-cp-folha-${artigo.numero}'),
              decoration: BoxDecoration(
                color: _fundoFolha,
                borderRadius: BorderRadius.circular(18),
                boxShadow: const [
                  BoxShadow(
                      color: Color(0x1A000000),
                      blurRadius: 18,
                      offset: Offset(0, 6)),
                ],
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    color: _ambarFeynman,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${widget.leiNome.toUpperCase()}, ${artigo.rotulo.toUpperCase()}',
                            style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 1.2,
                                color: Color(0xFF78350F))),
                        const SizedBox(height: 6),
                        Text(artigo.titulo,
                            style: const TextStyle(
                                fontSize: 26,
                                height: 1.15,
                                fontWeight: FontWeight.w900,
                                color: Color(0xFF181819))),
                        const SizedBox(height: 4),
                        const Text(
                            'Método Feynman, explique simples e descubra as lacunas',
                            style: TextStyle(
                                fontSize: 13, color: Color(0xFF451A03))),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _caixa(
                          corFundo: const Color(0xFF3B2F13),
                          corBorda: const Color(0xFF92400E),
                          titulo: 'Texto da lei',
                          corTitulo: _ambarClaroFeynman,
                          filhos: [
                            Text(artigo.textoLei,
                                style: const TextStyle(
                                    fontSize: 15,
                                    height: 1.55,
                                    fontStyle: FontStyle.italic,
                                    color: _textoFolha)),
                          ],
                        ),
                        const SizedBox(height: 18),
                        _passo(0, '1. Explique simples',
                            artigo.expliqueSimples),
                        _passo(1, '2. Analogia do dia a dia', artigo.analogia),
                        _passo(2, '3. Exemplo resolvido', artigo.exemplo),
                        _passoLista(3, '4. Lacunas, onde trava',
                            artigo.lacunas),
                        if (_revisao)
                          const Padding(
                            padding: EdgeInsets.only(bottom: 12),
                            child: Text(
                                'Modo revisão: responda de cabeça e toque no passo para conferir.',
                                style: TextStyle(
                                    fontSize: 12, color: _mutedFolha)),
                          ),
                        _caixa(
                          corFundo: const Color(0xFF22242A),
                          corBorda: corBordaLista,
                          titulo: '5. Ensine de volta, sem olhar',
                          corTitulo: const Color(0xFFFDBA74),
                          filhos: [
                            for (var i = 0;
                                i < artigo.ensineDeVolta.length;
                                i++)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: Text(
                                    '${i + 1}. ${artigo.ensineDeVolta[i]}',
                                    style: const TextStyle(
                                        fontSize: 15,
                                        height: 1.5,
                                        fontWeight: FontWeight.w400,
                                        color: _textoFolha)),
                              ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        _caixa(
                          corFundo: const Color(0xFF3A2228),
                          corBorda: const Color(0xFF7F1D1D),
                          titulo: 'Pegadinhas de prova',
                          corTitulo: const Color(0xFFF87171),
                          filhos: [
                            for (final pegadinha in artigo.pegadinhas)
                              _linhaMarcador(pegadinha,
                                  corMarcador: const Color(0xFFF87171)),
                          ],
                        ),
                        const SizedBox(height: 14),
                        _caixa(
                          corFundo: const Color(0xFF3B2F13),
                          corBorda: const Color(0xFF92400E),
                          titulo: 'Frase para guardar',
                          corTitulo: _ambarClaroFeynman,
                          filhos: [
                            Text(artigo.fraseGuardar,
                                style: const TextStyle(
                                    fontSize: 16,
                                    height: 1.5,
                                    fontWeight: FontWeight.w400,
                                    color: _ambarClaroFeynman)),
                          ],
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
    );
  }

  Widget _passo(int indice, String titulo, String texto) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: GestureDetector(
        onTap: _revisao
            ? () => setState(() {
                  if (!_revelados.remove(indice)) _revelados.add(indice);
                })
            : null,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(titulo.toUpperCase(),
              style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1,
                  color: _ambarClaroFeynman)),
          const SizedBox(height: 8),
          Text(texto,
              style: TextStyle(
                  fontSize: 15,
                  height: 1.55,
                  color: _textoFolha.withValues(
                      alpha:
                          _revisao && !_revelados.contains(indice) ? 0.12 : 1))),
        ]),
      ),
    );
  }

  Widget _passoLista(int indice, String titulo, List<String> itens) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: GestureDetector(
        onTap: _revisao
            ? () => setState(() {
                  if (!_revelados.remove(indice)) _revelados.add(indice);
                })
            : null,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(titulo.toUpperCase(),
              style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1,
                  color: _ambarClaroFeynman)),
          const SizedBox(height: 8),
          Opacity(
            opacity: _revisao && !_revelados.contains(indice) ? 0.12 : 1,
            child: Column(children: [
              for (final item in itens)
                _linhaMarcador(item, corMarcador: _ambarFeynman),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _linhaMarcador(String texto, {required Color corMarcador}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          margin: const EdgeInsets.only(top: 7),
          width: 7,
          height: 7,
          decoration:
              BoxDecoration(color: corMarcador, shape: BoxShape.circle),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(texto,
              style: const TextStyle(
                  fontSize: 15, height: 1.55, color: _textoFolha)),
        ),
      ]),
    );
  }

  Widget _caixa({
    required Color corFundo,
    required Color corBorda,
    required String titulo,
    required Color corTitulo,
    required List<Widget> filhos,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: corFundo,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: corBorda),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(titulo.toUpperCase(),
            style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                letterSpacing: 1,
                color: corTitulo)),
        const SizedBox(height: 8),
        ...filhos,
      ]),
    );
  }
}

/// Exporta a folha branca em PDF e abre o compartilhar, mesmo
/// padrao do Cornell, com nome de verdade do arquivo.
Future<void> exportarPdfFeynmanCp(
  BuildContext context,
  List<ArtigoFeynmanCp> artigos, {
  required String nomeArquivo,
  String leiNome = 'Código Penal',
}) async {
  try {
    final bytes = gerarPdfFeynmanCp(artigos, leiNome: leiNome);
    await SharePlus.instance.share(
      ShareParams(
        files: [
          XFile.fromData(bytes, name: nomeArquivo, mimeType: 'application/pdf'),
        ],
        fileNameOverrides: [nomeArquivo],
        subject: nomeArquivo.substring(0, nomeArquivo.length - 4),
        text: nomeArquivo.substring(0, nomeArquivo.length - 4),
      ),
    );
  } catch (erro, stack) {
    registrarErroEstudos(erro, stack, 'resumos_feynman_cp_pdf');
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Não foi possível exportar o PDF agora.'),
        ),
      );
    }
  }
}

String _limparPdf(String texto) => texto
    .replaceAll('—', ',')
    .replaceAll('–', '-')
    .replaceAll('“', '"')
    .replaceAll('”', '"')
    .replaceAll('‘', "'")
    .replaceAll('’', "'")
    .replaceAll(RegExp(r'[^\x00-\xFF]'), '');

List<String> _quebrarPdf(String texto, int largura) {
  final linhas = <String>[];
  for (final paragrafo in _limparPdf(texto).split('\n')) {
    var atual = '';
    for (final palavra in paragrafo.trim().split(RegExp(r'\s+'))) {
      if (palavra.isEmpty) continue;
      if (atual.isEmpty) {
        atual = palavra;
      } else if (atual.length + 1 + palavra.length <= largura) {
        atual = '$atual $palavra';
      } else {
        linhas.add(atual);
        atual = palavra;
      }
    }
    linhas.add(atual);
  }
  return linhas;
}

String _escaparPdf(String texto) => _limparPdf(texto)
    .replaceAll('\\', r'\\')
    .replaceAll('(', r'\(')
    .replaceAll(')', r'\)');

/// PDF A4 branco estiloso: faixa ambar do artigo, lei em caixa
/// ambar clara, passos do Feynman, ensine de volta em caixa
/// laranja clara, pegadinhas em caixa vermelha e frase para
/// guardar, uma folha por artigo, quebrando de pagina sem
/// cortar caixa no meio da linha.
Uint8List gerarPdfFeynmanCp(List<ArtigoFeynmanCp> artigos,
    {String leiNome = 'Código Penal'}) {
  final paginas = <List<(String, int, bool, String, String?, double)>>[];

  for (final artigo in artigos) {
    final linhas = <(String, int, bool, String, String?, double)>[];
    void add(String texto, int tamanho, bool negrito, String cor,
        String? fundo, double espaco, int largura) {
      var primeiro = true;
      for (final linha in _quebrarPdf(texto, largura)) {
        linhas.add(
            (linha, tamanho, negrito, cor, fundo, primeiro ? espaco : 0));
        primeiro = false;
      }
    }

    const ambar = '0.96 0.62 0.04';
    const ambarEscuro = '0.57 0.25 0.05';
    const textoCor = '0.12 0.16 0.22';
    const fundoLei = '1.00 0.98 0.92';
    const fundoEnsine = '1.00 0.97 0.93';
    const fundoPegadinha = '1.00 0.95 0.95';

    add('METODO FEYNMAN, ${leiNome.toUpperCase()}, ${artigo.rotulo.toUpperCase()}', 10, true,
        ambarEscuro, null, 0, 92);
    add(artigo.titulo, 20, true, ambarEscuro, null, 6, 46);
    add('Texto da lei', 11, true, ambarEscuro, fundoLei, 14, 88);
    add(artigo.textoLei, 11, false, textoCor, fundoLei, 4, 88);
    add('1. Explique simples', 12, true, ambarEscuro, null, 16, 88);
    add(artigo.expliqueSimples, 11, false, textoCor, null, 4, 88);
    add('2. Analogia do dia a dia', 12, true, ambarEscuro, null, 14, 88);
    add(artigo.analogia, 11, false, textoCor, null, 4, 88);
    add('3. Exemplo resolvido', 12, true, ambarEscuro, null, 14, 88);
    add(artigo.exemplo, 11, false, textoCor, null, 4, 88);
    add('4. Lacunas, onde trava', 12, true, ambarEscuro, null, 14, 88);
    for (final lacuna in artigo.lacunas) {
      add('- $lacuna', 11, false, textoCor, null, 5, 88);
    }
    add('5. Ensine de volta, sem olhar', 11, true, '0.60 0.20 0.07',
        fundoEnsine, 16, 88);
    for (var i = 0; i < artigo.ensineDeVolta.length; i++) {
      add('${i + 1}. ${artigo.ensineDeVolta[i]}', 11, true, textoCor,
          fundoEnsine, 5, 88);
    }
    add('Pegadinhas de prova', 11, true, '0.60 0.11 0.11', fundoPegadinha,
        16, 88);
    for (final pegadinha in artigo.pegadinhas) {
      add('- $pegadinha', 11, false, textoCor, fundoPegadinha, 4, 88);
    }
    add('Frase para guardar: ${artigo.fraseGuardar}', 11, true, ambarEscuro,
        fundoLei, 14, 88);
    add('Estudos Juridicos, Resumos Feynman', 9, false, '0.42 0.45 0.50',
        null, 18, 100);

    const topo = 792.0;
    const rodape = 52.0;
    var pagina = <(String, int, bool, String, String?, double)>[];
    var y = topo - 48;
    for (final linha in linhas) {
      final altura = linha.$2 * 1.45 + linha.$6;
      if (y - altura < rodape && pagina.isNotEmpty) {
        paginas.add(pagina);
        pagina = [];
        y = topo - 48;
      }
      y -= linha.$6 + linha.$2;
      pagina.add((linha.$1, linha.$2, linha.$3, linha.$4, linha.$5, y));
      y -= linha.$2 * 0.45;
    }
    if (pagina.isNotEmpty) paginas.add(pagina);
  }
  if (paginas.isEmpty) paginas.add([]);

  final objetos = <String>[];
  final idsPaginas = [for (var i = 0; i < paginas.length; i++) 5 + i * 2];
  objetos.add('<< /Type /Catalog /Pages 2 0 R >>');
  objetos.add(
    '<< /Type /Pages /Kids [${idsPaginas.map((id) => '$id 0 R').join(' ')}] '
    '/Count ${paginas.length} >>',
  );
  objetos.add(
    '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica '
    '/Encoding /WinAnsiEncoding >>',
  );
  objetos.add(
    '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica-Bold '
    '/Encoding /WinAnsiEncoding >>',
  );
  const margem = 48.0;
  for (var i = 0; i < paginas.length; i++) {
    final idPagina = idsPaginas[i];
    objetos.add(
      '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595 842] '
      '/Resources << /Font << /F1 3 0 R /F2 4 0 R >> >> '
      '/Contents ${idPagina + 1} 0 R >>',
    );
    final fluxo = StringBuffer()
      ..writeln('1 1 1 rg 0 0 595 842 re f')
      ..writeln('0.96 0.62 0.04 rg 0 800 595 42 re f')
      ..writeln('0.57 0.25 0.05 rg 0 796 595 4 re f');
    for (final (texto, tamanho, negrito, cor, fundo, posY) in paginas[i]) {
      if (texto.isEmpty) continue;
      if (fundo != null) {
        fluxo.writeln(
            '$fundo rg ${margem - 8} ${(posY - 4).toStringAsFixed(1)} '
            '${595 - margem * 2 + 16} ${(tamanho * 1.45).toStringAsFixed(1)} re f');
      }
      fluxo.writeln(
        'BT /${negrito ? 'F2' : 'F1'} $tamanho Tf $cor rg '
        '$margem ${posY.toStringAsFixed(1)} Td (${_escaparPdf(texto)}) Tj ET',
      );
    }
    fluxo.writeln(
      'BT /F1 8 Tf 0.42 0.45 0.50 rg $margem 34 Td '
      '(Pagina ${i + 1} de ${paginas.length}) Tj ET',
    );
    final bytesFluxo = latin1.encode(fluxo.toString());
    objetos.add(
      '<< /Length ${bytesFluxo.length} >>\nstream\n${fluxo}endstream',
    );
  }

  final saida = BytesBuilder();
  void escrever(String texto) => saida.add(latin1.encode(texto));
  escrever('%PDF-1.4\n');
  final deslocamentos = <int>[];
  for (var i = 0; i < objetos.length; i++) {
    deslocamentos.add(saida.length);
    escrever('${i + 1} 0 obj\n${objetos[i]}\nendobj\n');
  }
  final inicioXref = saida.length;
  escrever('xref\n0 ${objetos.length + 1}\n');
  escrever('0000000000 65535 f \n');
  for (final deslocamento in deslocamentos) {
    escrever('${deslocamento.toString().padLeft(10, '0')} 00000 n \n');
  }
  escrever(
    'trailer\n<< /Size ${objetos.length + 1} /Root 1 0 R >>\n'
    'startxref\n$inicioXref\n%%EOF\n',
  );
  return saida.toBytes();
}
