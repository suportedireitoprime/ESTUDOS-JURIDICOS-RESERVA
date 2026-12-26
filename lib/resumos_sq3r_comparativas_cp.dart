// Resumos SQ3R e Tabelas Comparativas do Codigo Penal,
// artigos 1 a 5, direto no aplicativo, ordem de Wesley em
// 2026-12-23. Mesmo padrao aprovado do Cornell, do Feynman e
// do Fluxograma: folha escura padrao na tela, PDF branco, cor do metodo
// no painel, texto integral da lei, linguagem de leigo,
// pegadinhas e Exportar PDF do artigo e dos 5 juntos, sem
// pacote novo e sem gerar por IA externa.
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

const _cianoSq3r = Color(0xFF0891B2);
const _cianoEscuroSq3r = Color(0xFF155E75);
const _cianoClaroSq3r = Color(0xFF67E8F9);
const _rosaComparativas = Color(0xFFDB2777);
const _rosaEscuroComparativas = Color(0xFF9D174D);
const _rosaClaroComparativas = Color(0xFFF9A8D4);
const _fundoFolha = corSuperficieLista;
const _textoFolha = corTexto;
const _mutedFolha = corMutedTexto;

const _lei1 =
    'Não há crime sem lei anterior que o defina. Não há pena sem prévia cominação legal.';
const _lei2 =
    'Ninguém pode ser punido por fato que lei posterior deixa de considerar crime, cessando em virtude dela a execução e os efeitos penais da sentença condenatória. Parágrafo único: a lei posterior, que de qualquer modo favorecer o agente, aplica-se aos fatos anteriores, ainda que decididos por sentença condenatória transitada em julgado.';
const _lei3 =
    'A lei excepcional ou temporária, embora decorrido o período de sua duração ou cessadas as circunstâncias que a determinaram, aplica-se ao fato praticado durante sua vigência.';
const _lei4 =
    'Considera-se praticado o crime no momento da ação ou omissão, ainda que outro seja o momento do resultado.';
const _lei5 =
    'Aplica-se a lei brasileira, sem prejuízo de convenções, tratados e regras de direito internacional, ao crime cometido no território nacional. § 1º: para os efeitos penais, consideram-se como extensão do território nacional as embarcações e aeronaves brasileiras, de natureza pública, ou a serviço do governo brasileiro onde quer que se encontrem, bem como as aeronaves e as embarcações brasileiras, mercantes ou de propriedade privada, que se achem, respectivamente, no espaço aéreo correspondente ou em alto-mar. § 2º: é também aplicável a lei brasileira aos crimes praticados a bordo de aeronaves ou embarcações estrangeiras de propriedade privada, achando-se aquelas em pouso no território nacional ou em voo no espaço aéreo correspondente, e estas em porto ou mar territorial do Brasil.';

/// Um artigo no metodo SQ3R: Explorar, Perguntar, Ler,
/// Recitar e Revisar, nesta ordem.
class ArtigoSq3rCp {
  const ArtigoSq3rCp({
    required this.numero,
    required this.titulo,
    required this.textoLei,
    required this.explorar,
    required this.perguntas,
    required this.leitura,
    required this.recitar,
    required this.revisar,
    required this.pegadinhas,
    required this.fraseGuardar,
    this.rotuloArtigo,
  });
  final int numero;
  final String titulo;
  final String textoLei;
  final String explorar;
  final List<String> perguntas;
  final List<String> leitura;
  final List<String> recitar;
  final List<String> revisar;
  final List<String> pegadinhas;
  final String fraseGuardar;

  /// Rotulo publicado da Lei Seca, por exemplo Art. 121-A.
  final String? rotuloArtigo;
  String get rotulo => rotuloArtigo ?? 'Art. $numeroº';
}

const artigosSq3rCodigoPenal = <ArtigoSq3rCp>[
  ArtigoSq3rCp(
    numero: 1,
    titulo: 'Anterioridade da lei penal (legalidade)',
    textoLei: _lei1,
    explorar:
        'Olhe as duas frases antes de decorar: a primeira fala de crime, a segunda fala de pena. A palavra que manda nas duas é anterior, ou prévia. O artigo inteiro é uma trava contra punição surpresa.',
    perguntas: [
      'O que precisa existir antes do fato?',
      'Crime e pena são exigências separadas?',
      'Decreto ou medida provisória pode criar crime?',
      'Juiz pode punir por analogia?',
    ],
    leitura: [
      'Legalidade: só lei em sentido estrito, aprovada pelo Congresso, define crime e comina pena. Decreto, portaria e medida provisória não criam crime.',
      'Anterioridade: essa lei precisa existir antes do fato. Lei criada depois não volta para punir fato antigo, salvo se favorecer, que é o artigo 2.',
      'São duas proteções: sem lei anterior definindo, não há crime. Sem pena previamente cominada, não há pena.',
      'Analogia em prejuízo da pessoa é proibida. Analogia em favor dela é admitida. A lei também precisa ser clara, tipo penal vago demais fere a legalidade.',
      'A Constituição repete a regra no art. 5º, XXXIX.',
    ],
    recitar: [
      'Explique sem olhar por que crime e pena aparecem em frases separadas.',
      'Diga um exemplo de conduta de hoje e lei criada amanhã.',
      'Responda de cabeça: medida provisória cria crime? Por quê?',
    ],
    revisar: [
      'Primeiro a lei, depois o fato, só então a punição.',
      'Anterior vale para o crime e prévia vale para a pena.',
      'Analogia só para favorecer, nunca para punir.',
    ],
    pegadinhas: [
      'Achar que basta existir lei: ela precisa ser anterior e já trazer a pena.',
      'Confundir anterioridade com proibição absoluta de retroagir: lei benéfica retroage pelo artigo 2.',
      'Trocar crime por pena na segunda frase.',
    ],
    fraseGuardar: 'Primeiro a lei, depois o fato, só então a punição.',
  ),
  ArtigoSq3rCp(
    numero: 2,
    titulo: 'Lei penal no tempo',
    textoLei: _lei2,
    explorar:
        'Separe caput e parágrafo único. O caput apaga o crime, o parágrafo único melhora a situação de quem já praticou o fato. Nos dois casos a lei nova volta no tempo para ajudar.',
    perguntas: [
      'O que acontece quando a lei nova deixa de considerar o fato crime?',
      'Lei nova mais benéfica alcança fato antigo?',
      'Sentença definitiva impede o benefício?',
      'Lei nova mais severa pode retroagir?',
    ],
    leitura: [
      'Caput, abolitio criminis: a lei posterior deixa de considerar o fato crime. Cessa a execução da pena e os efeitos penais da condenação.',
      'Os efeitos civis continuam: a obrigação de indenizar a vítima não some com a descriminalização.',
      'Parágrafo único, lei benéfica: qualquer favor da lei posterior se aplica aos fatos anteriores, mesmo com sentença transitada em julgado.',
      'Quem aplica o benefício depois do trânsito em julgado é o juízo da execução, Súmula 611 do STF.',
      'Lei posterior mais severa nunca retroage. Para ela vale a lei do tempo do fato.',
    ],
    recitar: [
      'Diferencie abolitio criminis de lei apenas mais benéfica.',
      'Explique por que a sentença definitiva não trava o benefício.',
      'Diga o que cessa e o que continua na descriminalização.',
    ],
    revisar: [
      'Descriminalizou, efeitos penais cessam.',
      'Favoreceu, retroage mesmo após o trânsito em julgado.',
      'Piorou, não retroage nunca.',
    ],
    pegadinhas: [
      'Dizer que o trânsito em julgado impede a lei benéfica: o parágrafo único diz o contrário.',
      'Achar que cessam todos os efeitos: só os penais, os civis ficam.',
      'Confundir abolitio com lei benéfica: numa deixa de ser crime, na outra continua crime e só melhora.',
    ],
    fraseGuardar:
        'Lei nova severa olha para frente, lei nova benéfica volta para ajudar.',
  ),
  ArtigoSq3rCp(
    numero: 3,
    titulo: 'Lei excepcional ou temporária',
    textoLei: _lei3,
    explorar:
        'Repare no embora do texto: mesmo depois de acabar, a lei especial continua valendo para o fato do tempo dela. Temporária tem prazo, excepcional depende da circunstância anormal.',
    perguntas: [
      'Lei temporária nasce com prazo marcado?',
      'Lei excepcional dura enquanto durar o quê?',
      'Acabou a vigência, quem praticou o fato escapa?',
      'O fim do prazo é abolitio criminis?',
    ],
    leitura: [
      'Lei temporária nasce com data para acabar escrita nela. Lei excepcional nasce para situação anormal, como guerra, calamidade ou epidemia.',
      'Ultratividade: o fato praticado durante a vigência continua punido mesmo depois que o período acaba ou a circunstância cessa.',
      'Sem isso, bastaria esperar a lei caducar para escapar, e ela perderia a força justamente quando mais precisava valer.',
      'Não fere a regra do artigo 2: aplica-se a lei do tempo do fato, e o fim do prazo não significa que o Estado deixou de considerar o fato crime.',
    ],
    recitar: [
      'Explique a diferença entre lei temporária e lei excepcional com um exemplo de cada.',
      'Diga por que esperar o prazo passar não apaga a punição.',
      'Responda de cabeça: fim da lei temporária é abolitio? Por quê?',
    ],
    revisar: [
      'Temporária, prazo na lei. Excepcional, circunstância anormal.',
      'Fato durante a vigência continua punido depois do fim.',
      'Ultratividade vale para as duas.',
    ],
    pegadinhas: [
      'Achar que expirada a lei temporária vale a abolitio criminis: o artigo 3 manda o contrário.',
      'Confundir lei excepcional, situação anormal, com lei especial, matéria específica.',
      'Dizer que a ultratividade só vale para a temporária: vale para as duas.',
    ],
    fraseGuardar:
        'Lei de emergência acaba, mas o fato do tempo dela continua punido.',
  ),
  ArtigoSq3rCp(
    numero: 4,
    titulo: 'Tempo do crime',
    textoLei: _lei4,
    explorar:
        'O artigo escolhe um relógio só: o momento da ação ou da omissão. O resultado pode vir depois e não muda esse relógio. Guarde o nome da teoria, atividade.',
    perguntas: [
      'O crime se conta pela conduta ou pelo resultado?',
      'E se a vítima morre dias depois do disparo?',
      'Para que serve saber o tempo do crime?',
      'Crime permanente muda a resposta?',
    ],
    leitura: [
      'Teoria da atividade: considera-se praticado o crime no momento da ação ou da omissão, ainda que outro seja o momento do resultado.',
      'Exemplo: disparo em dezembro e morte em janeiro. O tempo do crime é dezembro.',
      'Esse momento decide a lei aplicável e a maioridade penal. Lei nova mais severa entre a ação e o resultado não alcança a conduta.',
      'Na omissão, o tempo é o momento em que a pessoa devia agir e não agiu.',
      'Crime permanente, como sequestro, se prolonga: enquanto durar a permanência, o crime está sendo praticado.',
    ],
    recitar: [
      'Explique o exemplo do disparo e da morte em meses diferentes.',
      'Diga duas coisas que o tempo do crime decide.',
      'Diferencie tempo do crime, artigo 4, de lugar do crime, artigo 6.',
    ],
    revisar: [
      'Conduta manda no relógio, resultado não.',
      'Maioridade e lei aplicável se contam na ação ou omissão.',
      'Permanente dura enquanto durar a permanência.',
    ],
    pegadinhas: [
      'Usar o momento do resultado: essa teoria não foi a adotada para o tempo do crime.',
      'Confundir artigo 4, tempo e atividade, com artigo 6, lugar e ubiquidade.',
      'Contar a maioridade na morte da vítima: conta na conduta.',
    ],
    fraseGuardar: 'Tempo do crime é o tempo da conduta, não o do resultado.',
  ),
  ArtigoSq3rCp(
    numero: 5,
    titulo: 'Territorialidade',
    textoLei: _lei5,
    explorar:
        'Leia em três blocos: caput, crime no território nacional. Parágrafo 1º, navio e aeronave brasileiros como extensão. Parágrafo 2º, estrangeiro privado que está aqui dentro.',
    perguntas: [
      'Crime no Brasil se julga pela lei de quem?',
      'Navio brasileiro público é território onde estiver?',
      'E o navio brasileiro privado em porto estrangeiro?',
      'Navio estrangeiro privado em porto brasileiro cai em qual lei?',
    ],
    leitura: [
      'Regra geral, territorialidade: crime no território nacional, solo, subsolo, mar territorial de 12 milhas e espaço aéreo, se julga pela lei brasileira, respeitados tratados internacionais.',
      'Parágrafo 1º: embarcação e aeronave brasileiras públicas ou a serviço do governo são extensão do território onde quer que estejam.',
      'Parágrafo 1º, segunda parte: as brasileiras mercantes ou privadas só são extensão em alto-mar ou no espaço aéreo correspondente. Em porto estrangeiro vale, em regra, a lei daquele país.',
      'Parágrafo 2º: crime a bordo de aeronave estrangeira privada em pouso ou voo no Brasil, ou de embarcação estrangeira privada em porto ou mar territorial brasileiro, também cai na lei brasileira.',
      'Embaixada não é território estrangeiro: é território brasileiro inviolável, e quem protege o diplomata é a imunidade da pessoa.',
    ],
    recitar: [
      'Explique os três blocos do artigo sem olhar.',
      'Compare navio público brasileiro e navio privado brasileiro em alto-mar e em porto estrangeiro.',
      'Diga por que embaixada não é território do outro país.',
    ],
    revisar: [
      'Território nacional, lei brasileira.',
      'Bandeira pública acompanha sempre, privada só em alto-mar.',
      'Estrangeiro privado aqui dentro, lei brasileira.',
    ],
    pegadinhas: [
      'Dizer que embaixada estrangeira é território do país dela: é brasileiro inviolável.',
      'Achar que navio privado brasileiro é território em qualquer lugar: só em alto-mar.',
      'Confundir mar territorial de 12 milhas com zona econômica exclusiva, que não é território penal.',
    ],
    fraseGuardar:
        'Território manda, bandeira pública acompanha, bandeira privada só em alto-mar.',
  ),
];

/// Uma linha da tabela comparativa.
class LinhaComparativaCp {
  const LinhaComparativaCp(this.criterio, this.primeira, this.segunda);
  final String criterio;
  final String primeira;
  final String segunda;
}

class ArtigoComparativasCp {
  const ArtigoComparativasCp({
    required this.numero,
    required this.titulo,
    required this.textoLei,
    required this.primeiraColuna,
    required this.segundaColuna,
    required this.linhas,
    required this.conclusao,
    required this.pegadinhas,
    required this.fraseGuardar,
    this.rotuloArtigo,
  });
  final int numero;
  final String titulo;
  final String textoLei;
  final String primeiraColuna;
  final String segundaColuna;
  final List<LinhaComparativaCp> linhas;
  final String conclusao;
  final List<String> pegadinhas;
  final String fraseGuardar;

  /// Rotulo publicado da Lei Seca, por exemplo Art. 121-A.
  final String? rotuloArtigo;
  String get rotulo => rotuloArtigo ?? 'Art. $numeroº';
}

const artigosComparativasCodigoPenal = <ArtigoComparativasCp>[
  ArtigoComparativasCp(
    numero: 1,
    titulo: 'Anterioridade da lei penal (legalidade)',
    textoLei: _lei1,
    primeiraColuna: 'Crime',
    segundaColuna: 'Pena',
    linhas: [
      LinhaComparativaCp('Frase do artigo', 'Não há crime sem lei anterior que o defina.',
          'Não há pena sem prévia cominação legal.'),
      LinhaComparativaCp('O que a lei precisa fazer antes',
          'Definir a conduta como crime.', 'Prever a pena daquele crime.'),
      LinhaComparativaCp('Se faltar', 'Não há crime para punir.',
          'Não há pena para aplicar.'),
      LinhaComparativaCp('Nome da proteção',
          'Legalidade e anterioridade da conduta.',
          'Legalidade e anterioridade da sanção.'),
      LinhaComparativaCp('Quem pode criar',
          'Só lei do Congresso, nunca decreto, portaria ou medida provisória.',
          'Só lei do Congresso, com a pena cominada antes do fato.'),
    ],
    conclusao:
        'As duas frases são duas travas: a primeira impede inventar crime depois do fato, a segunda impede inventar ou agravar pena sem previsão anterior. Analogia só vale para favorecer.',
    pegadinhas: [
      'Achar que basta existir lei: precisa ser anterior e trazer a pena.',
      'Trocar crime por pena na segunda frase.',
      'Esquecer que lei benéfica posterior retroage pelo artigo 2.',
    ],
    fraseGuardar: 'Primeiro a lei, depois o fato, só então a punição.',
  ),
  ArtigoComparativasCp(
    numero: 2,
    titulo: 'Lei penal no tempo',
    textoLei: _lei2,
    primeiraColuna: 'Abolitio criminis',
    segundaColuna: 'Lei benéfica',
    linhas: [
      LinhaComparativaCp('O que a lei nova faz',
          'Deixa de considerar o fato crime.',
          'Mantém o crime, mas favorece de qualquer modo.'),
      LinhaComparativaCp('Efeito na pena',
          'Cessa a execução da pena.', 'Melhora a situação, como pena menor ou novo benefício.'),
      LinhaComparativaCp('Efeitos da condenação',
          'Cessam os efeitos penais, os civis continuam.',
          'Aplica-se ao fato anterior, mesmo após o trânsito em julgado.'),
      LinhaComparativaCp('Onde está no artigo', 'Caput.', 'Parágrafo único.'),
      LinhaComparativaCp('E a lei severa',
          'Não é abolitio, porque não descriminaliza.',
          'Não retroage nunca, vale a lei do tempo do fato.'),
    ],
    conclusao:
        'Descriminalizar apaga os efeitos penais. Favorecer volta no tempo e alcança até sentença definitiva. Piorar não volta nunca.',
    pegadinhas: [
      'Sentença definitiva não impede a lei benéfica.',
      'Na abolitio só cessam os efeitos penais, os civis ficam.',
      'Não confundir deixar de ser crime com continuar crime e só melhorar.',
    ],
    fraseGuardar:
        'Lei nova severa olha para frente, lei nova benéfica volta para ajudar.',
  ),
  ArtigoComparativasCp(
    numero: 3,
    titulo: 'Lei excepcional ou temporária',
    textoLei: _lei3,
    primeiraColuna: 'Lei temporária',
    segundaColuna: 'Lei excepcional',
    linhas: [
      LinhaComparativaCp('Como nasce', 'Com prazo de duração marcado na própria lei.',
          'Para uma situação anormal, como guerra, calamidade ou epidemia.'),
      LinhaComparativaCp('Quando acaba', 'Na data prevista.',
          'Quando cessam as circunstâncias que a determinaram.'),
      LinhaComparativaCp('Fato durante a vigência',
          'Continua punido depois do prazo, pela ultratividade.',
          'Continua punido depois da emergência, pela ultratividade.'),
      LinhaComparativaCp('Fim da lei é abolitio',
          'Não, o artigo 3 manda aplicar a lei do tempo do fato.',
          'Não, pelo mesmo motivo.'),
      LinhaComparativaCp('Não confundir com',
          'Lei comum sem prazo.', 'Lei especial, que trata de matéria específica.'),
    ],
    conclusao:
        'Muda o motivo de nascer e de acabar, mas o efeito é igual: quem praticou o fato durante a vigência responde por aquela lei mesmo depois do fim.',
    pegadinhas: [
      'Fim da lei temporária não é abolitio criminis.',
      'Excepcional é situação anormal, especial é matéria específica.',
      'Ultratividade vale para as duas, não só para a temporária.',
    ],
    fraseGuardar:
        'Lei de emergência acaba, mas o fato do tempo dela continua punido.',
  ),
  ArtigoComparativasCp(
    numero: 4,
    titulo: 'Tempo do crime',
    textoLei: _lei4,
    primeiraColuna: 'Ação ou omissão',
    segundaColuna: 'Resultado',
    linhas: [
      LinhaComparativaCp('É o tempo do crime', 'Sim, teoria da atividade.',
          'Não, ainda que aconteça em outro momento.'),
      LinhaComparativaCp('Exemplo do disparo',
          'Disparo em dezembro marca o tempo do crime.',
          'Morte em janeiro não muda o tempo do crime.'),
      LinhaComparativaCp('Lei aplicável',
          'A do momento da conduta, se a nova for mais severa.',
          'Lei nova severa do resultado não alcança a conduta.'),
      LinhaComparativaCp('Maioridade penal', 'Conta no momento da conduta.',
          'Não conta no momento do resultado.'),
      LinhaComparativaCp('Crime permanente',
          'A conduta se prolonga enquanto durar a permanência.',
          'O resultado acompanha a permanência, sem virar o relógio da regra geral.'),
    ],
    conclusao:
        'O relógio do artigo 4 marca a conduta. Resultado posterior importa para consumação e prova, mas não desloca o tempo do crime. Lugar do crime é outro artigo, o 6, com a teoria da ubiquidade.',
    pegadinhas: [
      'Teoria do resultado não foi a adotada para o tempo do crime.',
      'Artigo 4 é tempo e atividade, artigo 6 é lugar e ubiquidade.',
      'Na omissão, o tempo é quando devia agir e não agiu.',
    ],
    fraseGuardar: 'Tempo do crime é o tempo da conduta, não o do resultado.',
  ),
  ArtigoComparativasCp(
    numero: 5,
    titulo: 'Territorialidade',
    textoLei: _lei5,
    primeiraColuna: 'Brasileira pública',
    segundaColuna: 'Brasileira privada',
    linhas: [
      LinhaComparativaCp('É extensão do território',
          'Onde quer que se encontre.', 'Só em alto-mar ou no espaço aéreo correspondente.'),
      LinhaComparativaCp('Em porto estrangeiro',
          'Continua extensão do território brasileiro.',
          'Em regra vale a lei daquele país.'),
      LinhaComparativaCp('Em alto-mar', 'Lei brasileira.', 'Lei brasileira.'),
      LinhaComparativaCp('A serviço do governo',
          'Entra na regra da pública, extensão onde estiver.',
          'Se for mercante ou privada sem serviço do governo, vale a regra limitada.'),
      LinhaComparativaCp('E a estrangeira privada aqui',
          'Não é este lado da tabela: pelo § 2º, em pouso, voo, porto ou mar territorial do Brasil, cai na lei brasileira.',
          'Mesma regra do § 2º para a estrangeira privada que está aqui dentro.'),
    ],
    conclusao:
        'Território nacional manda pela lei brasileira. A bandeira pública leva o território junto para qualquer lugar, a privada brasileira só em alto-mar, e a estrangeira privada que está aqui dentro também cai na lei brasileira pelo parágrafo 2º.',
    pegadinhas: [
      'Embaixada estrangeira é território brasileiro inviolável, não território do outro país.',
      'Navio privado brasileiro não é território em qualquer lugar, só em alto-mar.',
      'Mar territorial de 12 milhas não se confunde com zona econômica exclusiva.',
    ],
    fraseGuardar:
        'Território manda, bandeira pública acompanha, bandeira privada só em alto-mar.',
  ),
];

class SecaoSq3rCodigoPenal extends StatelessWidget {
  const SecaoSq3rCodigoPenal({super.key});
  @override
  Widget build(BuildContext context) => _SecaoMetodoCp(
        chave: 'sq3r-codigo-penal-secao',
        cor: _cianoSq3r,
        descricaoCard: 'Explorar, Perguntar, Ler, Recitar e Revisar',
        rotulos: [
          for (final a in artigosSq3rCodigoPenal) (a.numero, a.rotulo, a.titulo)
        ],
        onExportarTodos: () => exportarPdfSq3rCp(
            context, artigosSq3rCodigoPenal,
            nomeArquivo: 'Resumos SQ3R - Codigo Penal - Artigos 1 a 5.pdf'),
        chaveExportarTodos: 'sq3r-cp-exportar-pdf-todos',
        prefixoCard: 'sq3r-cp-artigo',
        onAbrir: (numero) => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => FolhaSq3rArtigoCp(
                artigo: artigosSq3rCodigoPenal[numero - 1]),
          ),
        ),
      );
}

class SecaoComparativasCodigoPenal extends StatelessWidget {
  const SecaoComparativasCodigoPenal({super.key});
  @override
  Widget build(BuildContext context) => _SecaoMetodoCp(
        chave: 'comparativas-codigo-penal-secao',
        cor: _rosaComparativas,
        descricaoCard: 'Tabela lado a lado para não confundir',
        rotulos: [
          for (final a in artigosComparativasCodigoPenal)
            (a.numero, a.rotulo, a.titulo)
        ],
        onExportarTodos: () => exportarPdfComparativasCp(
            context, artigosComparativasCodigoPenal,
            nomeArquivo:
                'Resumos Tabelas Comparativas - Codigo Penal - Artigos 1 a 5.pdf'),
        chaveExportarTodos: 'comparativas-cp-exportar-pdf-todos',
        prefixoCard: 'comparativas-cp-artigo',
        onAbrir: (numero) => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => FolhaComparativasArtigoCp(
                artigo: artigosComparativasCodigoPenal[numero - 1]),
          ),
        ),
      );
}

class _SecaoMetodoCp extends StatelessWidget {
  const _SecaoMetodoCp({
    required this.chave,
    required this.cor,
    required this.descricaoCard,
    required this.rotulos,
    required this.onExportarTodos,
    required this.chaveExportarTodos,
    required this.prefixoCard,
    required this.onAbrir,
  });
  final String chave;
  final Color cor;
  final String descricaoCard;
  final List<(int, String, String)> rotulos;
  final VoidCallback onExportarTodos;
  final String chaveExportarTodos;
  final String prefixoCard;
  final ValueChanged<int> onAbrir;

  @override
  Widget build(BuildContext context) {
    return Column(
      key: Key(chave),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [
          Container(
            width: 3,
            height: 18,
            decoration: BoxDecoration(
                color: cor, borderRadius: BorderRadius.circular(2)),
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
            key: Key(chaveExportarTodos),
            style: FilledButton.styleFrom(
              backgroundColor: cor,
              foregroundColor: Colors.white,
              minimumSize: const Size(48, 44),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(999)),
              textStyle:
                  const TextStyle(fontSize: 11, fontWeight: FontWeight.w400),
            ),
            onPressed: onExportarTodos,
            icon: const Icon(Icons.picture_as_pdf_outlined, size: 16),
            label: const Text('Exportar PDF'),
          ),
        ]),
        const SizedBox(height: 12),
        for (final (numero, rotulo, titulo) in rotulos) ...[
          Material(
            color: _fundoFolha,
            borderRadius: BorderRadius.circular(16),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              key: Key('$prefixoCard-$numero'),
              onTap: () => onAbrir(numero),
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
                        color: cor, borderRadius: BorderRadius.circular(999)),
                    child: Text(rotulo,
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
                        Text(titulo,
                            style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w400,
                                color: _textoFolha)),
                        const SizedBox(height: 2),
                        Text(descricaoCard,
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

class FolhaSq3rArtigoCp extends StatelessWidget {
  const FolhaSq3rArtigoCp(
      {super.key, required this.artigo, this.leiNome = 'Código Penal'});
  final ArtigoSq3rCp artigo;

  /// Lei da folha, regra 656, piloto CP como padrao.
  final String leiNome;

  @override
  Widget build(BuildContext context) {
    return _FolhaBaseCp(
      chaveFolha: 'sq3r-cp-folha-${artigo.numero}',
      cor: _cianoSq3r,
      corEscura: _cianoEscuroSq3r,
      corTitulo: _cianoClaroSq3r,
      tituloAppBar: 'SQ3R, $leiNome ${artigo.rotulo}',
      leiNome: leiNome,
      chaveExportar: 'sq3r-cp-exportar-pdf-${artigo.numero}',
      onExportar: () => exportarPdfSq3rCp(context, [artigo],
          nomeArquivo:
              'Resumo SQ3R - $leiNome - ${artigo.rotulo}.pdf',
          leiNome: leiNome),
      rotulo: artigo.rotulo,
      titulo: artigo.titulo,
      subtitulo: 'SQ3R, Explorar, Perguntar, Ler, Recitar e Revisar',
      textoLei: artigo.textoLei,
      filhos: [
        _passoSq3r(1, 'Explorar', [artigo.explorar]),
        _passoSq3r(2, 'Perguntar', artigo.perguntas, numerado: true),
        _passoSq3r(3, 'Ler', artigo.leitura),
        _passoSq3r(4, 'Recitar sem olhar', artigo.recitar, numerado: true),
        _passoSq3r(5, 'Revisar', artigo.revisar),
        _caixaPegadinhas(artigo.pegadinhas),
        const SizedBox(height: 14),
        _caixaFrase(artigo.fraseGuardar, _cianoClaroSq3r,
            const Color(0xFF22242A), corBordaLista),
      ],
    );
  }

  Widget _passoSq3r(int numero, String titulo, List<String> itens,
      {bool numerado = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: _caixa(
        corFundo: const Color(0xFF22242A),
        corBorda: corBordaLista,
        titulo: '$numero. $titulo',
        corTitulo: _cianoClaroSq3r,
        filhos: [
          for (var i = 0; i < itens.length; i++)
            _linhaMarcador(numerado ? '${i + 1}. ${itens[i]}' : itens[i],
                corMarcador: _cianoSq3r),
        ],
      ),
    );
  }
}

class FolhaComparativasArtigoCp extends StatelessWidget {
  const FolhaComparativasArtigoCp(
      {super.key, required this.artigo, this.leiNome = 'Código Penal'});
  final ArtigoComparativasCp artigo;

  /// Lei da folha, regra 656, piloto CP como padrao.
  final String leiNome;

  @override
  Widget build(BuildContext context) {
    return _FolhaBaseCp(
      chaveFolha: 'comparativas-cp-folha-${artigo.numero}',
      cor: _rosaComparativas,
      corEscura: _rosaEscuroComparativas,
      corTitulo: _rosaClaroComparativas,
      tituloAppBar: 'Comparativas, $leiNome ${artigo.rotulo}',
      leiNome: leiNome,
      chaveExportar: 'comparativas-cp-exportar-pdf-${artigo.numero}',
      onExportar: () => exportarPdfComparativasCp(context, [artigo],
          nomeArquivo:
              'Resumo Tabelas Comparativas - $leiNome - ${artigo.rotulo}.pdf',
          leiNome: leiNome),
      rotulo: artigo.rotulo,
      titulo: artigo.titulo,
      subtitulo: 'Tabela comparativa, lado a lado para não confundir',
      textoLei: artigo.textoLei,
      filhos: [
        _tabela(),
        const SizedBox(height: 14),
        _caixa(
          corFundo: const Color(0xFF22242A),
          corBorda: corBordaLista,
          titulo: 'Conclusão da comparação',
          corTitulo: _rosaClaroComparativas,
          filhos: [
            Text(artigo.conclusao,
                style: const TextStyle(
                    fontSize: 15, height: 1.55, color: _textoFolha)),
          ],
        ),
        const SizedBox(height: 14),
        _caixaPegadinhas(artigo.pegadinhas),
        const SizedBox(height: 14),
        _caixaFrase(artigo.fraseGuardar, _rosaClaroComparativas,
            const Color(0xFF22242A), corBordaLista),
      ],
    );
  }

  Widget _tabela() {
    Widget celula(String texto,
        {bool cabecalho = false, Color? fundo, Color? corTexto}) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        color: fundo,
        child: Text(texto,
            style: TextStyle(
                fontSize: cabecalho ? 14 : 13.5,
                height: 1.5,
                fontWeight: cabecalho ? FontWeight.w400 : FontWeight.w400,
                color: corTexto ?? _textoFolha)),
      );
    }

    return Container(
      key: Key('comparativas-cp-tabela-${artigo.numero}'),
      decoration: BoxDecoration(
        border: Border.all(color: corBordaLista),
        borderRadius: BorderRadius.circular(14),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
              child: celula(artigo.primeiraColuna,
                  cabecalho: true,
                  fundo: _rosaComparativas,
                  corTexto: Colors.white)),
          Expanded(
              child: celula(artigo.segundaColuna,
                  cabecalho: true,
                  fundo: _rosaEscuroComparativas,
                  corTexto: Colors.white)),
        ]),
        for (final linha in artigo.linhas) ...[
          celula(linha.criterio.toUpperCase(),
              cabecalho: true, fundo: const Color(0xFF22242A)),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: celula(linha.primeira)),
            Expanded(
                child: celula(linha.segunda,
                    fundo: const Color(0xFF3B2F13))),
          ]),
        ],
      ]),
    );
  }
}

class _FolhaBaseCp extends StatelessWidget {
  const _FolhaBaseCp({
    required this.chaveFolha,
    required this.cor,
    required this.corEscura,
    required this.corTitulo,
    required this.tituloAppBar,
    required this.chaveExportar,
    required this.onExportar,
    required this.rotulo,
    required this.titulo,
    required this.subtitulo,
    required this.textoLei,
    required this.filhos,
    this.leiNome = 'Código Penal',
  });
  final String chaveFolha;
  final Color cor;
  final Color corEscura;
  final Color corTitulo;
  final String tituloAppBar;
  final String chaveExportar;
  final VoidCallback onExportar;
  final String rotulo;
  final String titulo;
  final String subtitulo;
  final String textoLei;
  final List<Widget> filhos;
  final String leiNome;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: corFundo,
      appBar: AppBar(
        leadingWidth: Navigator.canPop(context) ? larguraLeadingBotaoVoltarEstudos : null,
        leading: Navigator.canPop(context)
            ? leadingBotaoVoltarEstudos(
                onPressed: () => Navigator.maybePop(context))
            : null,
        backgroundColor: corEscura,
        foregroundColor: Colors.white,
        title: Text(tituloAppBar,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FilledButton.icon(
              key: Key(chaveExportar),
              style: FilledButton.styleFrom(
                backgroundColor: corSuperficieLista,
                foregroundColor: corTitulo,
                minimumSize: const Size(48, 44),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999)),
                textStyle:
                    const TextStyle(fontSize: 12, fontWeight: FontWeight.w400),
              ),
              onPressed: onExportar,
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
              key: Key(chaveFolha),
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
                    color: cor,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${leiNome.toUpperCase()}, ${rotulo.toUpperCase()}',
                            style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 1.2,
                                color: Colors.white)),
                        const SizedBox(height: 6),
                        Text(titulo,
                            style: const TextStyle(
                                fontSize: 26,
                                height: 1.15,
                                fontWeight: FontWeight.w900,
                                color: Colors.white)),
                        const SizedBox(height: 4),
                        Text(subtitulo,
                            style: const TextStyle(
                                fontSize: 13, color: Colors.white)),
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
                          corTitulo: corTitulo,
                          filhos: [
                            Text(textoLei,
                                style: const TextStyle(
                                    fontSize: 15,
                                    height: 1.55,
                                    fontStyle: FontStyle.italic,
                                    color: _textoFolha)),
                          ],
                        ),
                        const SizedBox(height: 14),
                        ...filhos,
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

Widget _linhaMarcador(String texto, {required Color corMarcador}) {
  return Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Container(
        margin: const EdgeInsets.only(top: 7),
        width: 7,
        height: 7,
        decoration: BoxDecoration(color: corMarcador, shape: BoxShape.circle),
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

Widget _caixaPegadinhas(List<String> pegadinhas) => _caixa(
      corFundo: const Color(0xFF3A2228),
      corBorda: const Color(0xFF7F1D1D),
      titulo: 'Pegadinhas de prova',
      corTitulo: const Color(0xFFF87171),
      filhos: [
        for (final pegadinha in pegadinhas)
          _linhaMarcador(pegadinha, corMarcador: const Color(0xFFF87171)),
      ],
    );

Widget _caixaFrase(
        String frase, Color corTitulo, Color corFundo, Color corBorda) =>
    _caixa(
      corFundo: corFundo,
      corBorda: corBorda,
      titulo: 'Frase para guardar',
      corTitulo: corTitulo,
      filhos: [
        Text(frase,
            style: TextStyle(
                fontSize: 16,
                height: 1.5,
                fontWeight: FontWeight.w400,
                color: corTitulo)),
      ],
    );

Future<void> exportarPdfSq3rCp(
  BuildContext context,
  List<ArtigoSq3rCp> artigos, {
  required String nomeArquivo,
  String leiNome = 'Código Penal',
}) =>
    _exportarPdf(context, gerarPdfSq3rCp(artigos, leiNome: leiNome),
        nomeArquivo: nomeArquivo, registro: 'resumos_sq3r_cp_pdf');

Future<void> exportarPdfComparativasCp(
  BuildContext context,
  List<ArtigoComparativasCp> artigos, {
  required String nomeArquivo,
  String leiNome = 'Código Penal',
}) =>
    _exportarPdf(context, gerarPdfComparativasCp(artigos, leiNome: leiNome),
        nomeArquivo: nomeArquivo, registro: 'resumos_comparativas_cp_pdf');

Future<void> _exportarPdf(
  BuildContext context,
  Uint8List bytes, {
  required String nomeArquivo,
  required String registro,
}) async {
  try {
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
    registrarErroEstudos(erro, stack, registro);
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

typedef _LinhaPdf = (String, int, bool, String, String?, double);

class _FolhaPdf {
  _FolhaPdf(this.faixa, this.faixaEscura);
  final String faixa;
  final String faixaEscura;
  final List<_LinhaPdf> linhas = [];

  void add(String texto, int tamanho, bool negrito, String cor,
      String? fundo, double espaco,
      [int largura = 88]) {
    var primeiro = true;
    for (final linha in _quebrarPdf(texto, largura)) {
      linhas.add((linha, tamanho, negrito, cor, fundo, primeiro ? espaco : 0));
      primeiro = false;
    }
  }
}

Uint8List gerarPdfSq3rCp(List<ArtigoSq3rCp> artigos,
    {String leiNome = 'Código Penal'}) {
  final folhas = <_FolhaPdf>[];
  for (final artigo in artigos) {
    final f = _FolhaPdf('0.03 0.57 0.70', '0.08 0.37 0.45');
    const escura = '0.08 0.37 0.45';
    const texto = '0.12 0.16 0.22';
    const fundo = '0.93 0.99 1.00';
    const fundoLei = '0.98 0.98 0.98';
    const fundoPegadinha = '1.00 0.95 0.95';
    f.add('SQ3R, ${leiNome.toUpperCase()}, ${artigo.rotulo.toUpperCase()}', 10, true, escura, null,
        0, 92);
    f.add(artigo.titulo, 20, true, escura, null, 6, 46);
    f.add('Texto da lei', 11, true, escura, fundoLei, 14);
    f.add(artigo.textoLei, 11, false, texto, fundoLei, 4);
    void passo(int numero, String titulo, List<String> itens,
        {bool numerado = false}) {
      f.add('$numero. $titulo', 12, true, escura, fundo, 16);
      for (var i = 0; i < itens.length; i++) {
        f.add(numerado ? '${i + 1}. ${itens[i]}' : '- ${itens[i]}', 11, false,
            texto, fundo, 5);
      }
    }

    passo(1, 'Explorar', [artigo.explorar]);
    passo(2, 'Perguntar', artigo.perguntas, numerado: true);
    passo(3, 'Ler', artigo.leitura);
    passo(4, 'Recitar sem olhar', artigo.recitar, numerado: true);
    passo(5, 'Revisar', artigo.revisar);
    f.add('Pegadinhas de prova', 11, true, '0.60 0.11 0.11', fundoPegadinha,
        16);
    for (final pegadinha in artigo.pegadinhas) {
      f.add('- $pegadinha', 11, false, texto, fundoPegadinha, 4);
    }
    f.add('Frase para guardar: ${artigo.fraseGuardar}', 11, true, escura,
        fundo, 14);
    f.add('Estudos Juridicos, Resumos SQ3R', 9, false, '0.42 0.45 0.50', null,
        18, 100);
    folhas.add(f);
  }
  return _montarPdf(folhas);
}

Uint8List gerarPdfComparativasCp(List<ArtigoComparativasCp> artigos,
    {String leiNome = 'Código Penal'}) {
  final folhas = <_FolhaPdf>[];
  for (final artigo in artigos) {
    final f = _FolhaPdf('0.86 0.15 0.47', '0.62 0.09 0.30');
    const escura = '0.62 0.09 0.30';
    const texto = '0.12 0.16 0.22';
    const fundo = '0.99 0.95 0.97';
    const fundoLei = '0.98 0.98 0.98';
    const fundoPegadinha = '1.00 0.95 0.95';
    f.add('TABELAS COMPARATIVAS, ${leiNome.toUpperCase()}, ${artigo.rotulo.toUpperCase()}', 10,
        true, escura, null, 0, 92);
    f.add(artigo.titulo, 20, true, escura, null, 6, 46);
    f.add('Texto da lei', 11, true, escura, fundoLei, 14);
    f.add(artigo.textoLei, 11, false, texto, fundoLei, 4);
    f.add('${artigo.primeiraColuna}  x  ${artigo.segundaColuna}', 12, true,
        escura, fundo, 16);
    for (final linha in artigo.linhas) {
      f.add(linha.criterio.toUpperCase(), 11, true, escura, fundo, 12);
      f.add('${artigo.primeiraColuna}: ${linha.primeira}', 11, false, texto,
          null, 4);
      f.add('${artigo.segundaColuna}: ${linha.segunda}', 11, false, texto,
          '1.00 0.98 0.92', 4);
    }
    f.add('Conclusao da comparacao', 12, true, escura, fundo, 16);
    f.add(artigo.conclusao, 11, false, texto, fundo, 4);
    f.add('Pegadinhas de prova', 11, true, '0.60 0.11 0.11', fundoPegadinha,
        16);
    for (final pegadinha in artigo.pegadinhas) {
      f.add('- $pegadinha', 11, false, texto, fundoPegadinha, 4);
    }
    f.add('Frase para guardar: ${artigo.fraseGuardar}', 11, true, escura,
        fundo, 14);
    f.add('Estudos Juridicos, Resumos Tabelas Comparativas', 9, false,
        '0.42 0.45 0.50', null, 18, 100);
    folhas.add(f);
  }
  return _montarPdf(folhas);
}

Uint8List _montarPdf(List<_FolhaPdf> folhas) {
  final paginas = <(List<_LinhaPdf>, String, String)>[];
  for (final folha in folhas) {
    const topo = 792.0;
    const rodape = 52.0;
    var pagina = <_LinhaPdf>[];
    var y = topo - 48;
    for (final linha in folha.linhas) {
      final altura = linha.$2 * 1.45 + linha.$6;
      if (y - altura < rodape && pagina.isNotEmpty) {
        paginas.add((pagina, folha.faixa, folha.faixaEscura));
        pagina = [];
        y = topo - 48;
      }
      y -= linha.$6 + linha.$2;
      pagina.add((linha.$1, linha.$2, linha.$3, linha.$4, linha.$5, y));
      y -= linha.$2 * 0.45;
    }
    if (pagina.isNotEmpty) {
      paginas.add((pagina, folha.faixa, folha.faixaEscura));
    }
  }
  if (paginas.isEmpty) paginas.add(([], '0.03 0.57 0.70', '0.08 0.37 0.45'));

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
    final (linhas, faixa, faixaEscura) = paginas[i];
    objetos.add(
      '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595 842] '
      '/Resources << /Font << /F1 3 0 R /F2 4 0 R >> >> '
      '/Contents ${idPagina + 1} 0 R >>',
    );
    final fluxo = StringBuffer()
      ..writeln('1 1 1 rg 0 0 595 842 re f')
      ..writeln('$faixa rg 0 800 595 42 re f')
      ..writeln('$faixaEscura rg 0 796 595 4 re f');
    for (final (texto, tamanho, negrito, cor, fundo, posY) in linhas) {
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
