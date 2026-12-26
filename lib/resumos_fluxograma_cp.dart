// Resumos Fluxograma do Codigo Penal, artigos 1 a 5, direto no
// aplicativo. Ordens de Wesley em 2026-12-23: folha escura na
// paleta padrao do aplicativo para ver como fica, sem texto da
// lei repetido e sem caixa de inicio repetida, comecando direto
// na decisao SIM e NAO acendendo o caminho ate a resposta, mapa
// completo do fluxo, pegadinhas e frase para guardar. Ao rolar
// para baixo aparecem os botoes flutuantes voltar e, abaixo
// dele, pesquisar, padrao das listas. Exportar PDF continua
// branco A4 para leitura e impressao, sem pacote novo. Conteudo
// local escrito, sem gerar por IA e sem gastar cota.
import 'dart:convert';
import 'tema_estudos.dart' show leadingBotaoVoltarEstudos, larguraLeadingBotaoVoltarEstudos;
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import 'registro_erros.dart';
import 'rolagem_fluida.dart'
    show BotoesFlutuantesVoltarPesquisarColunaEstudos;

const _verdeFluxo = Color(0xFF65A30D);
const _verdeEscuroFluxo = Color(0xFF3F6212);
const _verdeClaroFluxo = Color(0xFFA3E635);
const _fundoPaginaFluxo = Color(0xFF181819);
const _fundoFolha = Color(0xFF22242A);
const _superficieFluxo = Color(0xFF2E3036);
const _bordaFluxo = Color(0xFF444852);
const _textoFolha = Color(0xFFFFFFFF);
const _mutedFolha = Color(0xFFB8BCC6);

/// Um passo de decisao do fluxograma: a pergunta, para onde o
/// SIM leva e para onde o NAO leva. Resultado preenchido encerra
/// o caminho naquela resposta.
class PassoFluxoCp {
  const PassoFluxoCp({
    required this.pergunta,
    required this.sim,
    required this.nao,
    this.resultadoSim,
    this.resultadoNao,
  });
  final String pergunta;

  /// Rotulo curto do caminho do SIM.
  final String sim;

  /// Rotulo curto do caminho do NAO.
  final String nao;

  /// Se preenchido, responder SIM encerra com este resultado.
  final String? resultadoSim;

  /// Se preenchido, responder NAO encerra com este resultado.
  final String? resultadoNao;
}

class ArtigoFluxogramaCp {
  const ArtigoFluxogramaCp({
    required this.numero,
    required this.titulo,
    required this.textoLei,
    required this.inicio,
    required this.passos,
    required this.exemplo,
    required this.pegadinhas,
    required this.fraseGuardar,
    this.rotuloArtigo,
  });
  final int numero;
  final String titulo;
  final String textoLei;

  /// Caixa de inicio do fluxo, o fato que entra na decisao.
  final String inicio;
  final List<PassoFluxoCp> passos;
  final String exemplo;
  final List<String> pegadinhas;
  final String fraseGuardar;

  /// Rotulo publicado da Lei Seca, por exemplo Art. 121-A.
  final String? rotuloArtigo;

  String get rotulo => rotuloArtigo ?? 'Art. $numeroº';
}

const artigosFluxogramaCodigoPenal = <ArtigoFluxogramaCp>[
  ArtigoFluxogramaCp(
    numero: 1,
    titulo: 'Anterioridade da lei penal (legalidade)',
    textoLei:
        'Não há crime sem lei anterior que o defina. Não há pena sem prévia cominação legal.',
    inicio: 'INÍCIO: aconteceu um fato que querem punir',
    passos: [
      PassoFluxoCp(
        pergunta: 'Já existia lei definindo esse fato como crime antes dele acontecer?',
        sim: 'Segue para a pena',
        nao: 'Para aqui',
        resultadoNao:
            'NÃO HÁ CRIME. Sem lei anterior definindo, ninguém pode ser punido por esse fato. É a primeira frase do artigo 1º.',
      ),
      PassoFluxoCp(
        pergunta: 'Essa lei anterior já previa a pena para esse crime?',
        sim: 'Pode punir',
        nao: 'Para aqui',
        resultadoSim:
            'PODE PUNIR. Lei anterior definiu o crime e já cominou a pena. Legalidade cumprida, respeitados os demais requisitos do caso.',
        resultadoNao:
            'NÃO HÁ PENA. Crime definido sem pena previamente cominada não pode ser punido. É a segunda frase do artigo 1º.',
      ),
    ],
    exemplo:
        'Conduta praticada hoje só vira crime por lei de amanhã: na primeira pergunta a resposta é NÃO, o fluxo para e não há crime para quem agiu hoje. A lei nova só alcança fatos de amanhã em diante, salvo se favorecer, que é o artigo 2º.',
    pegadinhas: [
      'Achar que basta existir lei: ela precisa ser anterior ao fato e já trazer a pena.',
      'Decreto, portaria e medida provisória não criam crime: lei aqui é lei do Congresso.',
      'Analogia para punir é proibida: só vale para favorecer a pessoa.',
    ],
    fraseGuardar: 'Primeiro a lei, depois o fato, só então a punição.',
  ),
  ArtigoFluxogramaCp(
    numero: 2,
    titulo: 'Lei penal no tempo',
    textoLei:
        'Ninguém pode ser punido por fato que lei posterior deixa de considerar crime, cessando em virtude dela a execução e os efeitos penais da sentença condenatória. Parágrafo único: a lei posterior, que de qualquer modo favorecer o agente, aplica-se aos fatos anteriores, ainda que decididos por sentença condenatória transitada em julgado.',
    inicio: 'INÍCIO: saiu lei nova depois do fato',
    passos: [
      PassoFluxoCp(
        pergunta: 'A lei nova deixou de considerar o fato crime?',
        sim: 'Abolitio criminis',
        nao: 'Segue',
        resultadoSim:
            'ABOLITIO CRIMINIS. Ninguém pode ser punido, cessam a execução e os efeitos penais da condenação. Os efeitos civis, como indenizar a vítima, continuam.',
      ),
      PassoFluxoCp(
        pergunta: 'A lei nova, de qualquer modo, favorece o agente?',
        sim: 'Retroage',
        nao: 'Não retroage',
        resultadoSim:
            'LEI BENÉFICA RETROAGE. Aplica-se aos fatos anteriores, ainda que já decididos por sentença transitada em julgado. Quem aplica depois do trânsito é o juízo da execução, Súmula 611 do STF.',
        resultadoNao:
            'LEI SEVERA NÃO RETROAGE. Vale a lei do tempo do fato. A lei nova mais dura só alcança fatos praticados depois dela.',
      ),
    ],
    exemplo:
        'Condenado a 4 anos com sentença definitiva, lei nova reduz a pena para 2 anos: primeira pergunta NÃO, segunda SIM, o benefício volta e alcança o condenado. Se a lei nova descriminalizasse, parava já na primeira pergunta.',
    pegadinhas: [
      'Sentença definitiva não impede a lei benéfica: o parágrafo único manda aplicar.',
      'Na abolitio cessam só os efeitos penais, os civis permanecem.',
      'Não confundir abolitio criminis, deixa de ser crime, com lei benéfica, continua crime só melhora.',
    ],
    fraseGuardar:
        'Lei nova severa olha para frente, lei nova benéfica volta para ajudar.',
  ),
  ArtigoFluxogramaCp(
    numero: 3,
    titulo: 'Lei excepcional ou temporária',
    textoLei:
        'A lei excepcional ou temporária, embora decorrido o período de sua duração ou cessadas as circunstâncias que a determinaram, aplica-se ao fato praticado durante sua vigência.',
    inicio: 'INÍCIO: existiu lei temporária ou excepcional',
    passos: [
      PassoFluxoCp(
        pergunta: 'O fato foi praticado durante a vigência dessa lei?',
        sim: 'Segue',
        nao: 'Regra geral',
        resultadoNao:
            'FORA DO ARTIGO 3º. Fato fora do período especial segue a regra geral dos artigos 1º e 2º, lei do tempo do fato e benefício retroagindo.',
      ),
      PassoFluxoCp(
        pergunta: 'O período acabou ou a circunstância excepcional cessou?',
        sim: 'Ultratividade',
        nao: 'Vigência normal',
        resultadoSim:
            'ULTRATIVIDADE. Mesmo com o período decorrido ou a circunstância cessada, a lei excepcional ou temporária continua se aplicando ao fato do tempo dela. Esperar o prazo passar não apaga a punição.',
        resultadoNao:
            'APLICAÇÃO NORMAL. A lei especial ainda está vigente, então ela se aplica ao fato como qualquer lei em vigor.',
      ),
    ],
    exemplo:
        'Lei temporária pune com mais rigor furtos durante um grande evento. Furto no evento, processo terminando meses depois: primeira SIM, segunda SIM, vale a lei do evento pela ultratividade.',
    pegadinhas: [
      'Fim da lei temporária não é abolitio criminis: o artigo 3º manda o contrário.',
      'Lei temporária tem prazo na própria lei, excepcional dura enquanto durar a situação anormal.',
      'Não confundir lei excepcional, situação anormal, com lei especial, matéria específica.',
    ],
    fraseGuardar:
        'Lei de emergência acaba, mas o fato do tempo dela continua punido.',
  ),
  ArtigoFluxogramaCp(
    numero: 4,
    titulo: 'Tempo do crime',
    textoLei:
        'Considera-se praticado o crime no momento da ação ou omissão, ainda que outro seja o momento do resultado.',
    inicio: 'INÍCIO: quando o crime foi praticado?',
    passos: [
      PassoFluxoCp(
        pergunta: 'O resultado aconteceu em momento diferente da ação ou omissão?',
        sim: 'Vale a conduta',
        nao: 'Mesmo momento',
        resultadoNao:
            'TEMPO ÚNICO. Ação e resultado no mesmo momento, esse é o tempo do crime, sem conflito para resolver.',
      ),
      PassoFluxoCp(
        pergunta: 'É crime permanente, que se prolonga no tempo, como sequestro?',
        sim: 'Enquanto durar',
        nao: 'Momento da conduta',
        resultadoSim:
            'ENQUANTO DURAR A PERMANÊNCIA o crime está sendo praticado. Lei nova durante a permanência pode se aplicar, porque a conduta continua.',
        resultadoNao:
            'TEMPO DA AÇÃO OU OMISSÃO. Teoria da atividade: vale o momento da conduta, ainda que o resultado venha depois. Lei aplicável e maioridade se contam na conduta.',
      ),
    ],
    exemplo:
        'Disparo em dezembro, morte em janeiro: resultado em momento diferente, não é permanente, tempo do crime é dezembro. Lei nova mais severa de janeiro não alcança o disparo, e a idade penal se conta em dezembro.',
    pegadinhas: [
      'Teoria do resultado não foi a adotada para o tempo do crime.',
      'Artigo 4º é tempo, teoria da atividade. Artigo 6º é lugar, teoria da ubiquidade.',
      'Na omissão, o tempo é quando a pessoa devia agir e não agiu.',
    ],
    fraseGuardar: 'Tempo do crime é o tempo da conduta, não o do resultado.',
  ),
  ArtigoFluxogramaCp(
    numero: 5,
    titulo: 'Territorialidade',
    textoLei:
        'Aplica-se a lei brasileira, sem prejuízo de convenções, tratados e regras de direito internacional, ao crime cometido no território nacional. § 1º: para os efeitos penais, consideram-se como extensão do território nacional as embarcações e aeronaves brasileiras, de natureza pública, ou a serviço do governo brasileiro onde quer que se encontrem, bem como as aeronaves e as embarcações brasileiras, mercantes ou de propriedade privada, que se achem, respectivamente, no espaço aéreo correspondente ou em alto-mar. § 2º: é também aplicável a lei brasileira aos crimes praticados a bordo de aeronaves ou embarcações estrangeiras de propriedade privada, achando-se aquelas em pouso no território nacional ou em voo no espaço aéreo correspondente, e estas em porto ou mar territorial do Brasil.',
    inicio: 'INÍCIO: onde o crime foi cometido?',
    passos: [
      PassoFluxoCp(
        pergunta: 'Foi no território nacional, solo, subsolo, mar territorial de 12 milhas ou espaço aéreo?',
        sim: 'Lei brasileira',
        nao: 'Segue',
        resultadoSim:
            'LEI BRASILEIRA, caput do artigo 5º, sem prejuízo de convenções, tratados e regras de direito internacional.',
      ),
      PassoFluxoCp(
        pergunta: 'Foi a bordo de embarcação ou aeronave brasileira pública ou a serviço do governo?',
        sim: 'Extensão do território',
        nao: 'Segue',
        resultadoSim:
            'LEI BRASILEIRA, § 1º. Embarcação e aeronave públicas ou a serviço do governo são extensão do território nacional onde quer que se encontrem.',
      ),
      PassoFluxoCp(
        pergunta: 'Foi a bordo de embarcação ou aeronave brasileira mercante ou privada em alto-mar ou no espaço aéreo correspondente?',
        sim: 'Extensão do território',
        nao: 'Segue',
        resultadoSim:
            'LEI BRASILEIRA, § 1º. A privada brasileira só é extensão do território em alto-mar ou no espaço aéreo correspondente.',
      ),
      PassoFluxoCp(
        pergunta: 'Foi a bordo de aeronave ou embarcação estrangeira privada em pouso, voo, porto ou mar territorial do Brasil?',
        sim: 'Lei brasileira',
        nao: 'Fora do artigo 5º',
        resultadoSim:
            'LEI BRASILEIRA, § 2º. Estrangeira privada que está aqui dentro fica sujeita à lei brasileira.',
        resultadoNao:
            'FORA DO ARTIGO 5º. Em regra vale a lei do lugar do crime, e a lei brasileira só entra se for caso de extraterritorialidade do artigo 7º.',
      ),
    ],
    exemplo:
        'Furto em navio mercante brasileiro em alto-mar: NÃO, NÃO, SIM, lei brasileira pelo § 1º. O mesmo furto com o navio atracado em porto estrangeiro: NÃO em tudo, fora do artigo 5º. Furto em navio estrangeiro privado em porto brasileiro: SIM na última, § 2º.',
    pegadinhas: [
      'Embaixada estrangeira não é território do outro país: é brasileiro inviolável, quem protege é a imunidade da pessoa.',
      'Navio privado brasileiro não é território em qualquer lugar: só em alto-mar. O público é onde estiver.',
      'Mar territorial é 12 milhas: zona econômica exclusiva não é território penal.',
    ],
    fraseGuardar:
        'Território manda, bandeira pública acompanha, bandeira privada só em alto-mar.',
  ),
];

/// Secao na tela Fluxogramas: os 5 artigos em cards escuros,
/// toque abre a folha do fluxograma, com Exportar PDF do artigo
/// e dos 5 juntos.
class SecaoFluxogramaCodigoPenal extends StatelessWidget {
  const SecaoFluxogramaCodigoPenal({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      key: const Key('fluxograma-codigo-penal-secao'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [
          Container(
            width: 3,
            height: 18,
            decoration: BoxDecoration(
              color: _verdeFluxo,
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
            key: const Key('fluxograma-cp-exportar-pdf-todos'),
            style: FilledButton.styleFrom(
              backgroundColor: _verdeFluxo,
              foregroundColor: Colors.white,
              minimumSize: const Size(48, 44),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(999)),
              textStyle:
                  const TextStyle(fontSize: 11, fontWeight: FontWeight.w400),
            ),
            onPressed: () => exportarPdfFluxogramaCp(
                context, artigosFluxogramaCodigoPenal,
                nomeArquivo:
                    'Resumos Fluxograma - Codigo Penal - Artigos 1 a 5.pdf'),
            icon: const Icon(Icons.picture_as_pdf_outlined, size: 16),
            label: const Text('Exportar PDF'),
          ),
        ]),
        const SizedBox(height: 12),
        for (final artigo in artigosFluxogramaCodigoPenal) ...[
          Material(
            color: _superficieFluxo,
            borderRadius: BorderRadius.circular(16),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              key: Key('fluxograma-cp-artigo-${artigo.numero}'),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => FolhaFluxogramaArtigoCp(artigo: artigo),
                ),
              ),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: _bordaFluxo),
                ),
                child: Row(children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: _verdeFluxo,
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
                            'Decisão SIM e NÃO, caminho acendendo até a resposta',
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

/// Folha escura do fluxograma: percorrer a decisao tocando SIM
/// ou NAO, com o caminho acendendo, e embaixo o mapa completo
/// do fluxo com todas as caixas e setas.
class FolhaFluxogramaArtigoCp extends StatefulWidget {
  const FolhaFluxogramaArtigoCp(
      {super.key, required this.artigo, this.leiNome = 'Código Penal'});
  final ArtigoFluxogramaCp artigo;

  /// Lei da folha, regra 656, piloto CP como padrao.
  final String leiNome;

  @override
  State<FolhaFluxogramaArtigoCp> createState() =>
      _FolhaFluxogramaArtigoCpState();
}

class _FolhaFluxogramaArtigoCpState extends State<FolhaFluxogramaArtigoCp> {
  int _passo = 0;
  String? _resultado;
  final List<bool> _respostas = [];

  // Campo novo em tela que pode ja estar aberta no preview:
  // nasce preguiçoso no getter, nunca no inicializador, regra
  // do hot reload. O mesmo vale para os campos de Resumos.
  ScrollController? _rolagemCache;
  ScrollController get _rolagem => _rolagemCache ??= ScrollController();

  @override
  void dispose() {
    _rolagemCache?.dispose();
    super.dispose();
  }

  /// Pesquisar flutuante da folha: busca nos fluxogramas do
  /// Codigo Penal por numero ou titulo e abre o escolhido.
  Future<void> _pesquisarFluxograma() async {
    final escolhido = await showDialog<ArtigoFluxogramaCp>(
      context: context,
      builder: (contexto) {
        var filtro = '';
        return StatefulBuilder(
          builder: (contexto, setEstado) {
            final termo = filtro.trim().toLowerCase();
            final itens = artigosFluxogramaCodigoPenal
                .where((a) =>
                    termo.isEmpty ||
                    a.titulo.toLowerCase().contains(termo) ||
                    '${a.numero}'.contains(termo) ||
                    a.rotulo.toLowerCase().contains(termo))
                .toList();
            return AlertDialog(
              backgroundColor: _superficieFluxo,
              title: const Text('Pesquisar fluxograma',
                  style: TextStyle(color: _textoFolha)),
              content: SizedBox(
                width: 420,
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  TextField(
                    key: const Key('fluxograma-cp-busca-campo'),
                    autofocus: true,
                    style: const TextStyle(color: _textoFolha),
                    decoration: const InputDecoration(
                      hintText: 'Artigo ou tema, por exemplo 5 ou tempo',
                      hintStyle: TextStyle(color: _mutedFolha),
                      prefixIcon:
                          Icon(Icons.search, color: _verdeClaroFluxo),
                    ),
                    onChanged: (valor) => setEstado(() => filtro = valor),
                  ),
                  const SizedBox(height: 12),
                  Flexible(
                    child: ListView(
                      shrinkWrap: true,
                      children: [
                        for (final item in itens)
                          ListTile(
                            key: Key(
                                'fluxograma-cp-busca-artigo-${item.numero}'),
                            leading: CircleAvatar(
                              backgroundColor: _verdeFluxo,
                              child: Text('${item.numero}',
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w400)),
                            ),
                            title: Text(item.titulo,
                                style:
                                    const TextStyle(color: _textoFolha)),
                            subtitle: Text('Codigo Penal, ${item.rotulo}',
                                style:
                                    const TextStyle(color: _mutedFolha)),
                            onTap: () => Navigator.of(contexto).pop(item),
                          ),
                        if (itens.isEmpty)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 16),
                            child: Text('Nenhum fluxograma encontrado.',
                                style: TextStyle(color: _mutedFolha)),
                          ),
                      ],
                    ),
                  ),
                ]),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(contexto).pop(),
                  child: const Text('Fechar',
                      style: TextStyle(color: _verdeClaroFluxo)),
                ),
              ],
            );
          },
        );
      },
    );
    if (!mounted || escolhido == null) return;
    if (escolhido.numero == widget.artigo.numero) {
      _rolagem.animateTo(0,
          duration: const Duration(milliseconds: 450),
          curve: Curves.easeOutCubic);
      return;
    }
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => FolhaFluxogramaArtigoCp(artigo: escolhido),
      ),
    );
  }

  void _responder(bool sim) {
    final passo = widget.artigo.passos[_passo];
    setState(() {
      _respostas.add(sim);
      final resultado = sim ? passo.resultadoSim : passo.resultadoNao;
      if (resultado != null) {
        _resultado = resultado;
      } else if (_passo < widget.artigo.passos.length - 1) {
        _passo++;
      }
    });
  }

  void _recomecar() => setState(() {
        _passo = 0;
        _resultado = null;
        _respostas.clear();
      });

  @override
  Widget build(BuildContext context) {
    final artigo = widget.artigo;
    return Scaffold(
      backgroundColor: _fundoPaginaFluxo,
      appBar: AppBar(
        leadingWidth: Navigator.canPop(context) ? larguraLeadingBotaoVoltarEstudos : null,
        leading: Navigator.canPop(context)
            ? leadingBotaoVoltarEstudos(
                onPressed: () => Navigator.maybePop(context))
            : null,
        backgroundColor: _verdeEscuroFluxo,
        foregroundColor: Colors.white,
        title: Text('Fluxograma, ${widget.leiNome} ${artigo.rotulo}',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FilledButton.icon(
              key: Key('fluxograma-cp-exportar-pdf-${artigo.numero}'),
              style: FilledButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: _verdeEscuroFluxo,
                minimumSize: const Size(48, 44),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999)),
                textStyle:
                    const TextStyle(fontSize: 12, fontWeight: FontWeight.w400),
              ),
              onPressed: () => exportarPdfFluxogramaCp(context, [artigo],
                  nomeArquivo:
                      'Resumo Fluxograma - ${widget.leiNome} - ${artigo.rotulo}.pdf',
                  leiNome: widget.leiNome),
              icon: const Icon(Icons.picture_as_pdf_outlined, size: 16),
              label: const Text('Exportar PDF'),
            ),
          ),
        ],
      ),
      body: Stack(children: [
        SingleChildScrollView(
        controller: _rolagem,
        padding: const EdgeInsets.all(16),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 860),
            child: Container(
              key: Key('fluxograma-cp-folha-${artigo.numero}'),
              decoration: BoxDecoration(
                color: _fundoFolha,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: _bordaFluxo),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    color: _verdeFluxo,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${widget.leiNome.toUpperCase()}, ${artigo.rotulo.toUpperCase()}',
                            style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 1.2,
                                color: Color(0xFFECFCCB))),
                        const SizedBox(height: 6),
                        Text(artigo.titulo,
                            style: const TextStyle(
                                fontSize: 26,
                                height: 1.15,
                                fontWeight: FontWeight.w900,
                                color: Colors.white)),
                        const SizedBox(height: 4),
                        const Text(
                            'Fluxograma, responda SIM ou NÃO e siga o caminho',
                            style: TextStyle(
                                fontSize: 13, color: Color(0xFFECFCCB))),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _tituloSecao('Percorra a decisão'),
                        const SizedBox(height: 10),
                        for (var i = 0; i < _respostas.length; i++) ...[
                          if (i > 0) _seta(),
                          _caixaFluxo(
                            '${artigo.passos[i].pergunta}\nResposta: ${_respostas[i] ? 'SIM, ${artigo.passos[i].sim}' : 'NÃO, ${artigo.passos[i].nao}'}',
                            aceso: true,
                          ),
                        ],
                        if (_resultado == null) ...[
                          if (_respostas.isNotEmpty) _seta(),
                          _caixaFluxo(artigo.passos[_passo].pergunta,
                              decisao: true),
                          const SizedBox(height: 14),
                          Row(children: [
                            Expanded(
                              child: FilledButton(
                                key: const Key('fluxograma-cp-sim'),
                                style: FilledButton.styleFrom(
                                  backgroundColor: _verdeFluxo,
                                  foregroundColor: Colors.white,
                                  minimumSize: const Size(48, 52),
                                  textStyle: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w400),
                                ),
                                onPressed: () => _responder(true),
                                child: Text('SIM, ${artigo.passos[_passo].sim}'),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: FilledButton(
                                key: const Key('fluxograma-cp-nao'),
                                style: FilledButton.styleFrom(
                                  backgroundColor: const Color(0xFFDC2626),
                                  foregroundColor: Colors.white,
                                  minimumSize: const Size(48, 52),
                                  textStyle: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w400),
                                ),
                                onPressed: () => _responder(false),
                                child: Text('NÃO, ${artigo.passos[_passo].nao}'),
                              ),
                            ),
                          ]),
                        ] else ...[
                          _seta(),
                          Container(
                            key: const Key('fluxograma-cp-resultado'),
                            width: double.infinity,
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: const Color(0xFF365314),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Text(_resultado!,
                                style: const TextStyle(
                                    fontSize: 16,
                                    height: 1.55,
                                    fontWeight: FontWeight.w400,
                                    color: Colors.white)),
                          ),
                          const SizedBox(height: 14),
                          OutlinedButton.icon(
                            key: const Key('fluxograma-cp-recomecar'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: _verdeClaroFluxo,
                              minimumSize: const Size(48, 48),
                            ),
                            onPressed: _recomecar,
                            icon: const Icon(Icons.restart_alt, size: 18),
                            label: const Text('Percorrer de novo'),
                          ),
                        ],
                        const SizedBox(height: 24),
                        _tituloSecao('Mapa completo do fluxo'),
                        const SizedBox(height: 10),
                        for (var i = 0; i < artigo.passos.length; i++) ...[
                          if (i > 0) _seta(),
                          () {
                            final passo = artigo.passos[i];
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                          _caixaFluxo(passo.pergunta, decisao: true),
                          const SizedBox(height: 8),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: _ramo('SIM', passo.sim,
                                    passo.resultadoSim, _verdeFluxo),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _ramo('NÃO', passo.nao,
                                    passo.resultadoNao,
                                    const Color(0xFFDC2626)),
                              ),
                            ],
                          ),
                              ],
                            );
                          }(),
                        ],
                        const SizedBox(height: 20),
                        _caixa(
                          corFundo: const Color(0xFF243012),
                          corBorda: const Color(0xFF4D7C0F),
                          titulo: 'Exemplo percorrendo o fluxo',
                          corTitulo: _verdeClaroFluxo,
                          filhos: [
                            Text(artigo.exemplo,
                                style: const TextStyle(
                                    fontSize: 15,
                                    height: 1.55,
                                    color: _textoFolha)),
                          ],
                        ),
                        const SizedBox(height: 14),
                        _caixa(
                          corFundo: const Color(0xFF3A1D1D),
                          corBorda: const Color(0xFF7F1D1D),
                          titulo: 'Pegadinhas de prova',
                          corTitulo: const Color(0xFFFCA5A5),
                          filhos: [
                            for (final pegadinha in artigo.pegadinhas)
                              _linhaMarcador(pegadinha,
                                  corMarcador: const Color(0xFFF87171)),
                          ],
                        ),
                        const SizedBox(height: 14),
                        _caixa(
                          corFundo: const Color(0xFF243012),
                          corBorda: const Color(0xFF4D7C0F),
                          titulo: 'Frase para guardar',
                          corTitulo: _verdeClaroFluxo,
                          filhos: [
                            Text(artigo.fraseGuardar,
                                style: const TextStyle(
                                    fontSize: 16,
                                    height: 1.5,
                                    fontWeight: FontWeight.w400,
                                    color: _verdeClaroFluxo)),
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
        BotoesFlutuantesVoltarPesquisarColunaEstudos(
          rolagem: _rolagem,
          cor: _verdeFluxo,
          chavePrefixo: 'fluxograma-cp',
          onPesquisar: _pesquisarFluxograma,
        ),
      ]),
    );
  }

  Widget _tituloSecao(String titulo) => Text(titulo.toUpperCase(),
      style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          letterSpacing: 1,
          color: _verdeClaroFluxo));

  Widget _seta() => const Center(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 4),
          child: Icon(Icons.arrow_downward, size: 22, color: _verdeClaroFluxo),
        ),
      );

  Widget _caixaFluxo(String texto,
      {bool decisao = false, bool aceso = false}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: aceso
            ? const Color(0xFF2A3A12)
            : decisao
                ? const Color(0xFF332A12)
                : _superficieFluxo,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
            color: decisao ? const Color(0xFFF59E0B) : _verdeFluxo,
            width: decisao || aceso ? 2 : 1),
      ),
      child: Text(texto,
          style: const TextStyle(
              fontSize: 15,
              height: 1.5,
              fontWeight: FontWeight.w400,
              color: _textoFolha)),
    );
  }

  Widget _ramo(String rotulo, String caminho, String? resultado, Color cor) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cor.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: cor.withValues(alpha: 0.45)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('$rotulo, $caminho',
            style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w400,
                color: cor == _verdeFluxo
                    ? _verdeClaroFluxo
                    : const Color(0xFFFCA5A5))),
        const SizedBox(height: 6),
        Text(
            resultado ??
                'Segue para a próxima pergunta do fluxo, logo abaixo.',
            style: const TextStyle(
                fontSize: 13, height: 1.5, color: _textoFolha)),
      ]),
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
/// padrao do Cornell e do Feynman, com nome de verdade.
Future<void> exportarPdfFluxogramaCp(
  BuildContext context,
  List<ArtigoFluxogramaCp> artigos, {
  required String nomeArquivo,
  String leiNome = 'Código Penal',
}) async {
  try {
    final bytes = gerarPdfFluxogramaCp(artigos, leiNome: leiNome);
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
    registrarErroEstudos(erro, stack, 'resumos_fluxograma_cp_pdf');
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

/// PDF A4 branco para leitura e impressao, mesmo com a folha
/// do aplicativo escura: faixa verde do artigo, fluxo caixa a
/// caixa com seta comecando direto na decisao, SIM e NAO com o
/// resultado de cada caminho, exemplo, pegadinhas em caixa
/// vermelha e frase para guardar.
Uint8List gerarPdfFluxogramaCp(List<ArtigoFluxogramaCp> artigos,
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

    const verdeEscuro = '0.25 0.38 0.07';
    const textoCor = '0.12 0.16 0.22';
    const fundoLei = '0.97 1.00 0.93';
    const fundoDecisao = '1.00 0.98 0.92';
    const fundoSim = '0.95 0.99 0.88';
    const fundoNao = '1.00 0.95 0.95';
    const fundoPegadinha = '1.00 0.95 0.95';

    add('FLUXOGRAMA, ${leiNome.toUpperCase()}, ${artigo.rotulo.toUpperCase()}', 10, true,
        verdeEscuro, null, 0, 92);
    add(artigo.titulo, 20, true, verdeEscuro, null, 6, 46);
    add('Fluxo de decisao', 12, true, verdeEscuro, null, 16, 88);
    for (var i = 0; i < artigo.passos.length; i++) {
      final passo = artigo.passos[i];
      add('v', 11, true, verdeEscuro, null, 2, 88);
      add('${i + 1}. ${passo.pergunta}', 11, true, textoCor, fundoDecisao,
          4, 88);
      add('SIM, ${passo.sim}: ${passo.resultadoSim ?? 'segue para a proxima pergunta.'}',
          11, false, textoCor, fundoSim, 5, 88);
      add('NAO, ${passo.nao}: ${passo.resultadoNao ?? 'segue para a proxima pergunta.'}',
          11, false, textoCor, fundoNao, 5, 88);
    }
    add('Exemplo percorrendo o fluxo', 12, true, verdeEscuro, null, 16, 88);
    add(artigo.exemplo, 11, false, textoCor, null, 4, 88);
    add('Pegadinhas de prova', 11, true, '0.60 0.11 0.11', fundoPegadinha,
        16, 88);
    for (final pegadinha in artigo.pegadinhas) {
      add('- $pegadinha', 11, false, textoCor, fundoPegadinha, 4, 88);
    }
    add('Frase para guardar: ${artigo.fraseGuardar}', 11, true, verdeEscuro,
        fundoLei, 14, 88);
    add('Estudos Juridicos, Resumos Fluxograma', 9, false,
        '0.42 0.45 0.50', null, 18, 100);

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
      ..writeln('0.40 0.64 0.05 rg 0 800 595 42 re f')
      ..writeln('0.25 0.38 0.07 rg 0 796 595 4 re f');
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
