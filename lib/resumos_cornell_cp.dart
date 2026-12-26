// Resumos Cornell do Codigo Penal, artigos 1 a 5, direto no
// aplicativo, ordem de Mason em 2026-12-23 depois de aprovar o
// piloto dos artigos 1 e 2: mesmo estilo, folha escura padrao
// na tela, faixa azul do artigo, lei em caixa escura,
// perguntas em azul, sintese em caixa ambar, pegadinhas em caixa
// vermelha e botao Exportar PDF gerando a folha branca para
// compartilhar e imprimir, sem pacote novo, no mesmo padrao do
// exportador dos Mapas Mentais.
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

const _azulCornell = Color(0xFF2563EB);
const _azulEscuroCornell = Color(0xFF1D4ED8);
const _azulClaroCornell = Color(0xFF93C5FD);
const _fundoFolha = corSuperficieLista;
const _textoFolha = corTexto;
const _mutedFolha = corMutedTexto;

class ArtigoCornellCp {
  const ArtigoCornellCp({
    required this.numero,
    required this.titulo,
    required this.textoLei,
    required this.perguntas,
    required this.anotacoes,
    required this.pegadinhas,
    required this.sintese,
    required this.fraseGuardar,
    this.rotuloArtigo,
  });
  final int numero;
  final String titulo;
  final String textoLei;
  final List<String> perguntas;
  final List<String> anotacoes;
  final List<String> pegadinhas;
  final String sintese;
  final String fraseGuardar;

  /// Rotulo publicado da Lei Seca, por exemplo Art. 121-A.
  /// Sem ele, o piloto CP continua Art. numero com ordinal.
  final String? rotuloArtigo;

  String get rotulo => rotuloArtigo ?? 'Art. $numeroº';
}

const artigosCornellCodigoPenal = <ArtigoCornellCp>[
  ArtigoCornellCp(
    numero: 1,
    titulo: 'Anterioridade da lei penal (legalidade)',
    textoLei:
        'Não há crime sem lei anterior que o defina. Não há pena sem prévia cominação legal.',
    perguntas: [
      'O que precisa existir antes do fato?',
      'Crime e pena são a mesma exigência?',
      'Juiz pode criar crime por analogia?',
      'Medida provisória pode criar crime?',
      'Qual é a pegadinha clássica?',
    ],
    anotacoes: [
      'Dois princípios em um artigo: legalidade (só lei define crime) e anterioridade (a lei precisa ser anterior ao fato).',
      'Primeira frase protege a conduta: sem lei anterior definindo, não há crime.',
      'Segunda frase protege a pena: sem cominação legal prévia, não há pena. Não basta o crime existir, a pena também precisa estar prevista antes.',
      'Lei aqui é lei em sentido estrito, aprovada pelo Congresso. Decreto, portaria e medida provisória não criam crime nem pena.',
      'Analogia em prejuízo do réu é proibida. Analogia em favor do réu é admitida.',
      'A lei precisa ser certa e clara: tipo penal vago demais fere a legalidade.',
      'Base constitucional: Constituição Federal, art. 5º, XXXIX, com a mesma redação.',
      'Exemplo: conduta praticada hoje só é crime se já havia lei definindo esse crime antes de hoje. Lei criada amanhã não volta para punir o fato de hoje, salvo se favorecer, que é o artigo 2.',
    ],
    pegadinhas: [
      'Confundir anterioridade com irretroatividade absoluta: lei posterior benéfica retroage, artigo 2.',
      'Achar que basta existir lei: ela precisa ser anterior e prever a pena.',
      'Trocar crime por pena na segunda frase.',
    ],
    sintese:
        'Sem lei anterior definindo o crime e cominando a pena, ninguém pode ser punido. É a trava de segurança do Direito Penal contra punição surpresa.',
    fraseGuardar: 'Primeiro a lei, depois o fato, só então a punição.',
  ),
  ArtigoCornellCp(
    numero: 2,
    titulo: 'Lei penal no tempo',
    textoLei:
        'Ninguém pode ser punido por fato que lei posterior deixa de considerar crime, cessando em virtude dela a execução e os efeitos penais da sentença condenatória. Parágrafo único: a lei posterior, que de qualquer modo favorecer o agente, aplica-se aos fatos anteriores, ainda que decididos por sentença condenatória transitada em julgado.',
    perguntas: [
      'O que é abolitio criminis?',
      'Lei nova mais benéfica volta no tempo?',
      'E se já houve trânsito em julgado?',
      'Lei nova mais severa pode retroagir?',
      'Efeitos civis também cessam?',
    ],
    anotacoes: [
      'Caput trata da abolitio criminis: lei posterior deixa de considerar o fato crime. Cessa a execução da pena e os efeitos penais da condenação.',
      'Parágrafo único trata da lei posterior mais benéfica, novatio legis in mellius: aplica-se aos fatos anteriores, mesmo com sentença transitada em julgado.',
      'Lei posterior mais severa, novatio legis in pejus, nunca retroage. Vale a lei do tempo do fato, tempus regit actum.',
      'A retroatividade benéfica alcança qualquer favor: pena menor, novo benefício, causa de extinção, mudança de regime.',
      'Cessam os efeitos penais, não os civis: a obrigação de indenizar a vítima permanece.',
      'Quem aplica a lei nova benéfica depois do trânsito em julgado é o juízo da execução, Súmula 611 do STF.',
      'Exemplo: fato era crime com pena de 4 anos. Lei nova reduz para 2 anos ou descriminaliza. A pessoa condenada, mesmo com sentença definitiva, recebe o benefício.',
    ],
    pegadinhas: [
      'Dizer que trânsito em julgado impede a lei benéfica: não impede, o parágrafo único diz o contrário.',
      'Confundir abolitio criminis (deixa de ser crime) com lei mais benéfica (continua crime, só melhora).',
      'Achar que cessam todos os efeitos: só os penais, os civis ficam.',
    ],
    sintese:
        'Lei penal nova só volta no tempo para ajudar. Se descriminaliza, apaga os efeitos penais. Se apenas favorece, aplica-se mesmo após o trânsito em julgado. Se piora, não retroage nunca.',
    fraseGuardar:
        'Lei nova severa olha para frente, lei nova benéfica volta para ajudar.',
  ),
  ArtigoCornellCp(
    numero: 3,
    titulo: 'Lei excepcional ou temporária',
    textoLei:
        'A lei excepcional ou temporária, embora decorrido o período de sua duração ou cessadas as circunstâncias que a determinaram, aplica-se ao fato praticado durante sua vigência.',
    perguntas: [
      'Lei temporária tem prazo marcado?',
      'E a lei excepcional, depende de quê?',
      'Acabou a vigência, o fato antigo escapa?',
      'Isso fere a retroatividade benéfica?',
      'Qual exemplo clássico cai em prova?',
    ],
    anotacoes: [
      'Lei temporária nasce com data para acabar, escrita na própria lei. Lei excepcional nasce para uma situação anormal, como guerra, calamidade ou epidemia, e dura enquanto durar a circunstância.',
      'Regra do artigo: o fato praticado durante a vigência continua punido mesmo depois que a lei acaba. É a ultratividade da lei excepcional ou temporária.',
      'Sem essa regra, bastaria esperar a lei caducar para escapar da punição, e a lei perderia a força justamente no período em que mais precisava valer.',
      'Não é exceção à proibição de retroagir para prejudicar: aplica-se a lei do tempo do fato, que é exatamente a lei excepcional ou temporária vigente na época.',
      'Também não é abolitio criminis do artigo 2: o fim do prazo não significa que o Estado deixou de considerar o fato crime, só que o período especial terminou.',
      'Exemplo: lei temporária pune com mais rigor furtos durante um grande evento. Quem furtou no evento responde por ela mesmo se o julgamento acontecer depois do evento.',
    ],
    pegadinhas: [
      'Achar que, revogada ou expirada a lei temporária, vale a abolitio criminis: não vale, o artigo 3 manda aplicar a lei da época do fato.',
      'Confundir lei excepcional com lei especial: especial é a que trata de matéria específica, excepcional é a feita para situação anormal.',
      'Dizer que a ultratividade só vale para lei temporária: vale para as duas, excepcional e temporária.',
    ],
    sintese:
        'Lei feita para um período ou para uma emergência continua valendo para os fatos daquele período, mesmo depois de acabar. Quem praticou o fato durante a vigência não escapa esperando o prazo passar.',
    fraseGuardar:
        'Lei de emergência acaba, mas o fato do tempo dela continua punido.',
  ),
  ArtigoCornellCp(
    numero: 4,
    titulo: 'Tempo do crime',
    textoLei:
        'Considera-se praticado o crime no momento da ação ou omissão, ainda que outro seja o momento do resultado.',
    perguntas: [
      'Crime se conta pela ação ou pelo resultado?',
      'E se a vítima morre dias depois?',
      'Para que serve saber o tempo do crime?',
      'Qual teoria o Código adotou?',
      'E no crime permanente, muda?',
    ],
    anotacoes: [
      'O Código adotou a teoria da atividade: o crime se considera praticado no momento da ação ou da omissão, não no momento do resultado.',
      'Exemplo: disparo feito em dezembro, vítima morre em janeiro. O tempo do crime é dezembro, quando houve a ação.',
      'Saber o tempo do crime define qual lei se aplica, se o agente já era maior de idade, se havia lei anterior e a contagem de prazos como a prescrição em alguns casos.',
      'Se entre a ação e o resultado entrar lei nova mais severa, vale a lei do tempo da ação, porque é esse o tempo do crime. Lei nova benéfica continua retroagindo pelo artigo 2.',
      'Na omissão, o tempo é o momento em que a pessoa devia agir e não agiu.',
      'Crime permanente, como sequestro, se prolonga no tempo: enquanto durar a permanência, o crime está sendo praticado, e lei nova pode alcançar o período de vigência dela.',
    ],
    pegadinhas: [
      'Usar o momento do resultado, teoria do resultado: o Código não adotou essa teoria para o tempo do crime.',
      'Confundir tempo do crime, artigo 4, com lugar do crime, artigo 6, que usa outra teoria, a da ubiquidade.',
      'Achar que maioridade se conta na morte da vítima: conta no momento da ação.',
    ],
    sintese:
        'O relógio do crime marca a ação ou a omissão, não o resultado. É esse momento que decide a lei aplicável e a idade penal do agente.',
    fraseGuardar: 'Tempo do crime é o tempo da conduta, não o do resultado.',
  ),
  ArtigoCornellCp(
    numero: 5,
    titulo: 'Territorialidade',
    textoLei:
        'Aplica-se a lei brasileira, sem prejuízo de convenções, tratados e regras de direito internacional, ao crime cometido no território nacional. § 1º: para os efeitos penais, consideram-se como extensão do território nacional as embarcações e aeronaves brasileiras, de natureza pública, ou a serviço do governo brasileiro onde quer que se encontrem, bem como as aeronaves e as embarcações brasileiras, mercantes ou de propriedade privada, que se achem, respectivamente, no espaço aéreo correspondente ou em alto-mar. § 2º: é também aplicável a lei brasileira aos crimes praticados a bordo de aeronaves ou embarcações estrangeiras de propriedade privada, achando-se aquelas em pouso no território nacional ou em voo no espaço aéreo correspondente, e estas em porto ou mar territorial do Brasil.',
    perguntas: [
      'Crime no Brasil, lei de quem?',
      'Navio brasileiro em alto-mar é território?',
      'E navio estrangeiro em porto brasileiro?',
      'Embaixada é território do outro país?',
      'Tratado internacional pode afastar a lei brasileira?',
    ],
    anotacoes: [
      'Regra geral, territorialidade: crime cometido no território nacional se julga pela lei brasileira, respeitados tratados e regras de direito internacional.',
      'Território nacional é solo, subsolo, mar territorial de 12 milhas e espaço aéreo acima deles. Zona econômica exclusiva, além das 12 milhas, não é território para esse fim.',
      'Parágrafo 1º, extensão do território: embarcação e aeronave brasileiras públicas ou a serviço do governo são território brasileiro onde quer que estejam.',
      'Parágrafo 1º, segunda parte: embarcação e aeronave brasileiras mercantes ou privadas também são extensão, mas só em alto-mar ou no espaço aéreo correspondente. Em porto estrangeiro, vale em regra a lei daquele país.',
      'Parágrafo 2º, o caminho inverso: crime a bordo de aeronave estrangeira privada em pouso ou voo no Brasil, ou de embarcação estrangeira privada em porto ou mar territorial brasileiro, também cai na lei brasileira.',
      'Embaixada não é território estrangeiro: é território brasileiro com inviolabilidade. O que protege o diplomata é a imunidade da pessoa, não o chão da embaixada.',
      'Exemplo: furto dentro de navio mercante brasileiro em alto-mar, lei brasileira. O mesmo furto com o navio atracado em porto estrangeiro, em regra lei do porto.',
    ],
    pegadinhas: [
      'Dizer que embaixada estrangeira é território do país dela: não é, é inviolável, mas continua território brasileiro.',
      'Achar que navio privado brasileiro é território em qualquer lugar: só em alto-mar, diferente do navio público, que é extensão onde estiver.',
      'Confundir mar territorial, 12 milhas, com zona econômica exclusiva, que não entra como território penal.',
    ],
    sintese:
        'Crime em território brasileiro, lei brasileira. Navios e aeronaves do governo levam o território junto para qualquer lugar, os privados brasileiros só em alto-mar ou espaço aéreo correspondente, e os estrangeiros privados caem na lei brasileira quando estão aqui.',
    fraseGuardar:
        'Território manda, bandeira pública acompanha, bandeira privada só em alto-mar.',
  ),
];

/// Secao na tela Cornell: os 5 artigos em cards na superficie padrao escura, toque
/// abre a folha Cornell do artigo, com Exportar PDF do artigo e
/// dos 5 juntos.
class SecaoCornellCodigoPenal extends StatelessWidget {
  const SecaoCornellCodigoPenal({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      key: const Key('cornell-codigo-penal-secao'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [
          Container(
            width: 3,
            height: 18,
            decoration: BoxDecoration(
              color: _azulCornell,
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
            key: const Key('cornell-cp-exportar-pdf-todos'),
            style: FilledButton.styleFrom(
              backgroundColor: _azulCornell,
              foregroundColor: Colors.white,
              minimumSize: const Size(48, 44),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(999)),
              textStyle:
                  const TextStyle(fontSize: 11, fontWeight: FontWeight.w400),
            ),
            onPressed: () => exportarPdfCornellCp(
                context, artigosCornellCodigoPenal,
                nomeArquivo: 'Resumos Cornell - Codigo Penal - Artigos 1 a 5.pdf'),
            icon: const Icon(Icons.picture_as_pdf_outlined, size: 16),
            label: const Text('Exportar PDF'),
          ),
        ]),
        const SizedBox(height: 12),
        for (final artigo in artigosCornellCodigoPenal) ...[
          Material(
            color: _fundoFolha,
            borderRadius: BorderRadius.circular(16),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              key: Key('cornell-cp-artigo-${artigo.numero}'),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => FolhaCornellArtigoCp(artigo: artigo),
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
                      color: _azulCornell,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(artigo.rotulo,
                        style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w400,
                            color: Colors.white)),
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
                            '${artigo.perguntas.length} perguntas, anotações, pegadinhas e síntese',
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

/// Folha Cornell escura do artigo, igual ao piloto aprovado,
/// com modo revisao que esconde as anotacoes ate tocar.
class FolhaCornellArtigoCp extends StatefulWidget {
  const FolhaCornellArtigoCp(
      {super.key, required this.artigo, this.leiNome = 'Código Penal'});
  final ArtigoCornellCp artigo;

  /// Lei da folha, regra 656: o piloto CP e o padrao e a Lei
  /// Seca de qualquer lei reaproveita a mesma folha.
  final String leiNome;

  @override
  State<FolhaCornellArtigoCp> createState() => _FolhaCornellArtigoCpState();
}

class _FolhaCornellArtigoCpState extends State<FolhaCornellArtigoCp> {
  bool _revisao = false;
  final Set<int> _reveladas = {};

  @override
  Widget build(BuildContext context) {
    final artigo = widget.artigo;
    final desktop = MediaQuery.sizeOf(context).width >= 768;
    return Scaffold(
      backgroundColor: corFundo,
      appBar: AppBar(
        leadingWidth: Navigator.canPop(context) ? larguraLeadingBotaoVoltarEstudos : null,
        leading: Navigator.canPop(context)
            ? leadingBotaoVoltarEstudos(
                onPressed: () => Navigator.maybePop(context))
            : null,
        backgroundColor: _azulEscuroCornell,
        foregroundColor: Colors.white,
        title: Text('Cornell, ${widget.leiNome} ${artigo.rotulo}',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w400)),
        actions: [
          IconButton(
            key: const Key('cornell-cp-modo-revisao'),
            tooltip: _revisao ? 'Mostrar anotações' : 'Modo revisão',
            onPressed: () => setState(() {
              _revisao = !_revisao;
              _reveladas.clear();
            }),
            icon: Icon(
                _revisao ? Icons.visibility_outlined : Icons.visibility_off_outlined),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FilledButton.icon(
              key: Key('cornell-cp-exportar-pdf-${artigo.numero}'),
              style: FilledButton.styleFrom(
                backgroundColor: corSuperficieLista,
                foregroundColor: _azulClaroCornell,
                minimumSize: const Size(48, 44),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999)),
                textStyle:
                    const TextStyle(fontSize: 12, fontWeight: FontWeight.w400),
              ),
              onPressed: () => exportarPdfCornellCp(context, [artigo],
                  nomeArquivo:
                      'Resumo Cornell - ${widget.leiNome} - ${artigo.rotulo}.pdf',
                  leiNome: widget.leiNome),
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
              key: Key('cornell-cp-folha-${artigo.numero}'),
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
                    color: _azulCornell,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${widget.leiNome.toUpperCase()}, ${artigo.rotulo.toUpperCase()}',
                            style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 1.2,
                                color: Color(0xFFBFDBFE))),
                        const SizedBox(height: 6),
                        Text(artigo.titulo,
                            style: const TextStyle(
                                fontSize: 26,
                                height: 1.15,
                                fontWeight: FontWeight.w900,
                                color: Colors.white)),
                        const SizedBox(height: 4),
                        const Text('Método Cornell, perguntas, anotações e síntese',
                            style: TextStyle(
                                fontSize: 13, color: Color(0xFFDBEAFE))),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _caixa(
                          corFundo: const Color(0xFF22242A),
                          corBorda: corBordaLista,
                          titulo: 'Texto da lei',
                          corTitulo: _azulClaroCornell,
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
                        if (desktop)
                          IntrinsicHeight(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Expanded(flex: 36, child: _perguntas(artigo)),
                                const VerticalDivider(
                                    width: 32, color: corBordaLista),
                                Expanded(flex: 64, child: _anotacoes(artigo)),
                              ],
                            ),
                          )
                        else ...[
                          _perguntas(artigo),
                          const Divider(height: 36, color: corBordaLista),
                          _anotacoes(artigo),
                        ],
                        const SizedBox(height: 18),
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
                          titulo: 'Síntese Cornell',
                          corTitulo: const Color(0xFFFBBF24),
                          filhos: [
                            Text(artigo.sintese,
                                style: const TextStyle(
                                    fontSize: 15,
                                    height: 1.55,
                                    color: _textoFolha)),
                            const SizedBox(height: 10),
                            Text('Frase para guardar: ${artigo.fraseGuardar}',
                                style: const TextStyle(
                                    fontSize: 15,
                                    height: 1.5,
                                    fontWeight: FontWeight.w400,
                                    color: Color(0xFFFBBF24))),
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

  Widget _perguntas(ArtigoCornellCp artigo) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('Perguntas',
          style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              letterSpacing: 1,
              color: _azulCornell)),
      const SizedBox(height: 10),
      for (var i = 0; i < artigo.perguntas.length; i++) ...[
        Text('${i + 1}. ${artigo.perguntas[i]}',
            style: const TextStyle(
                fontSize: 15,
                height: 1.45,
                fontWeight: FontWeight.w400,
                color: _azulClaroCornell)),
        const SizedBox(height: 12),
      ],
    ]);
  }

  Widget _anotacoes(ArtigoCornellCp artigo) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('Anotações',
          style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              letterSpacing: 1,
              color: _azulCornell)),
      const SizedBox(height: 10),
      for (var i = 0; i < artigo.anotacoes.length; i++)
        GestureDetector(
          onTap: _revisao
              ? () => setState(() {
                    if (!_reveladas.remove(i)) _reveladas.add(i);
                  })
              : null,
          child: Opacity(
            opacity: _revisao && !_reveladas.contains(i) ? 0.12 : 1,
            child: _linhaMarcador(artigo.anotacoes[i],
                corMarcador: _azulCornell),
          ),
        ),
      if (_revisao)
        const Padding(
          padding: EdgeInsets.only(top: 4),
          child: Text('Modo revisão: responda de cabeça e toque para conferir.',
              style: TextStyle(fontSize: 12, color: _mutedFolha)),
        ),
    ]);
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
/// padrao dos Mapas Mentais, com nome de verdade do arquivo.
Future<void> exportarPdfCornellCp(
  BuildContext context,
  List<ArtigoCornellCp> artigos, {
  required String nomeArquivo,
  String leiNome = 'Código Penal',
}) async {
  try {
    final bytes = gerarPdfCornellCp(artigos, leiNome: leiNome);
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
    registrarErroEstudos(erro, stack, 'resumos_cornell_cp_pdf');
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

/// PDF A4 branco estiloso: faixa azul do artigo, lei em caixa
/// azul clara, perguntas em azul, anotacoes, pegadinhas em caixa
/// vermelha e sintese em caixa ambar, uma folha por artigo,
/// quebrando de pagina sem cortar caixa no meio da linha.
Uint8List gerarPdfCornellCp(List<ArtigoCornellCp> artigos,
    {String leiNome = 'Código Penal'}) {
  // Linha: texto, tamanho, negrito, cor rgb, fundo rgb ou null,
  // espaco antes.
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

    const azul = '0.15 0.39 0.92';
    const azulEscuro = '0.12 0.23 0.54';
    const textoCor = '0.12 0.16 0.22';
    const fundoLei = '0.94 0.96 1.00';
    const fundoPegadinha = '1.00 0.95 0.95';
    const fundoSintese = '1.00 0.98 0.92';

    add('METODO CORNELL, ${leiNome.toUpperCase()}, ${artigo.rotulo.toUpperCase()}',
        10, true, azul, null, 0, 92);
    add(artigo.titulo, 20, true, azulEscuro, null, 6, 46);
    add('Texto da lei', 11, true, azulEscuro, fundoLei, 14, 88);
    add(artigo.textoLei, 11, false, textoCor, fundoLei, 4, 88);
    add('Perguntas', 12, true, azul, null, 16, 88);
    for (var i = 0; i < artigo.perguntas.length; i++) {
      add('${i + 1}. ${artigo.perguntas[i]}', 11, true, azulEscuro, null, 5, 88);
    }
    add('Anotacoes', 12, true, azul, null, 16, 88);
    for (final anotacao in artigo.anotacoes) {
      add('- $anotacao', 11, false, textoCor, null, 5, 88);
    }
    add('Pegadinhas de prova', 11, true, '0.60 0.11 0.11', fundoPegadinha, 16, 88);
    for (final pegadinha in artigo.pegadinhas) {
      add('- $pegadinha', 11, false, textoCor, fundoPegadinha, 4, 88);
    }
    add('Sintese Cornell', 11, true, '0.57 0.25 0.05', fundoSintese, 16, 88);
    add(artigo.sintese, 11, false, textoCor, fundoSintese, 4, 88);
    add('Frase para guardar: ${artigo.fraseGuardar}', 11, true,
        '0.57 0.25 0.05', fundoSintese, 6, 88);
    add('Estudos Juridicos, Resumos Cornell', 9, false, '0.42 0.45 0.50',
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
      ..writeln('0.15 0.39 0.92 rg 0 800 595 42 re f')
      ..writeln('0.12 0.23 0.54 rg 0 796 595 4 re f');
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
