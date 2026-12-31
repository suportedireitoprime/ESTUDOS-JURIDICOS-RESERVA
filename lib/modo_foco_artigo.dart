// Sem entrada de proposito: a abertura por dois toques foi
// retirada e teste trava o main sem abrirModoFocoArtigo.
// Fica nomeado como reserva, nao apagar sem ordem de Wesley.
import 'package:material_ui/material_ui.dart';

import 'tema_estudos.dart';

/// Mapa do trecho do Vade Mecum.
///
/// Dois toques numa linha lógica do artigo, caput, parágrafo, inciso
/// ou alínea, fora do modo grifo, abrem uma caixa flutuante em mapa
/// mental só daquele trecho: nó central, ramos que desmontam o texto,
/// tabela comparativa, exemplo, pegadinha e ligações. Nunca é o menu
/// de grifar. O piloto caprichado é o Código Penal, arts. 1º a 5º,
/// com conteúdo na tabela public.vade_mecum_modo_foco, migration 022,
/// e reserva embutida idêntica para abrir sem rede. Fora do piloto, a
/// caixa desmonta a estrutura do próprio trecho, condição, exceção,
/// proibição, dever, prazo e efeito, sem inventar regra de fora do
/// texto, até cada trecho ganhar conteúdo gravado no mesmo formato.

/// Um ramo do mapa: uma parte do trecho desmontada e explicada.
class RamoFocoArtigo {
  const RamoFocoArtigo({required this.rotulo, required this.texto});

  final String rotulo;
  final String texto;

  factory RamoFocoArtigo.deJson(Map<String, dynamic> json) => RamoFocoArtigo(
    rotulo: '${json['rotulo'] ?? ''}',
    texto: '${json['texto'] ?? ''}',
  );
}

/// Uma linha da tabela comparativa do mapa.
class LinhaComparativaFoco {
  const LinhaComparativaFoco({
    required this.criterio,
    required this.nesteTrecho,
    required this.diferente,
  });

  final String criterio;
  final String nesteTrecho;
  final String diferente;

  factory LinhaComparativaFoco.deJson(Map<String, dynamic> json) =>
      LinhaComparativaFoco(
        criterio: '${json['criterio'] ?? ''}',
        nesteTrecho: '${json['neste_trecho'] ?? json['nesteTrecho'] ?? ''}',
        diferente: '${json['diferente'] ?? ''}',
      );
}

class FocoTrechoArtigo {
  const FocoTrechoArtigo({
    required this.leiTabela,
    required this.artigoNumero,
    required this.linha,
    required this.tipo,
    required this.marcador,
    required this.trecho,
    required this.titulo,
    required this.explicacao,
    required this.exemplo,
    required this.pegadinha,
    required this.ligacoes,
    required this.ordem,
    this.ramos = const [],
    this.comparativo = const [],
  });

  final String leiTabela;
  final String artigoNumero;
  final int linha;
  final String tipo;
  final String marcador;
  final String trecho;
  final String titulo;
  final String explicacao;
  final String exemplo;
  final String pegadinha;
  final List<String> ligacoes;
  final int ordem;

  /// Ramos e comparativo gravados. Vazio no piloto embutido, que usa
  /// os mapas caprichados abaixo, e na linha antiga da tabela.
  final List<RamoFocoArtigo> ramos;
  final List<LinhaComparativaFoco> comparativo;

  List<RamoFocoArtigo> get ramosEfetivos => ramos.isNotEmpty
      ? ramos
      : _ramosPiloto['$artigoNumero:$linha'] ??
            [RamoFocoArtigo(rotulo: 'O que significa', texto: explicacao)];

  List<LinhaComparativaFoco> get comparativoEfetivo => comparativo.isNotEmpty
      ? comparativo
      : _comparativoPiloto['$artigoNumero:$linha'] ?? const [];

  factory FocoTrechoArtigo.deJson(Map<String, dynamic> json) {
    final ligacoesBrutas = json['ligacoes'];
    final ramosBrutos = json['ramos'];
    final comparativoBruto = json['comparativo'];
    return FocoTrechoArtigo(
      leiTabela: '${json['lei_tabela'] ?? ''}',
      artigoNumero: '${json['artigo_numero'] ?? ''}',
      linha: (json['linha'] as num?)?.toInt() ?? 0,
      tipo: '${json['tipo'] ?? 'caput'}',
      marcador: '${json['marcador'] ?? ''}',
      trecho: '${json['trecho'] ?? ''}',
      titulo: '${json['titulo'] ?? ''}',
      explicacao: '${json['explicacao'] ?? ''}',
      exemplo: '${json['exemplo'] ?? ''}',
      pegadinha: '${json['pegadinha'] ?? ''}',
      ligacoes: ligacoesBrutas is List
          ? [for (final item in ligacoesBrutas) '$item']
          : const [],
      ordem: (json['ordem'] as num?)?.toInt() ?? 0,
      ramos: ramosBrutos is List
          ? [
              for (final item in ramosBrutos)
                if (item is Map)
                  RamoFocoArtigo.deJson(Map<String, dynamic>.from(item)),
            ]
          : const [],
      comparativo: comparativoBruto is List
          ? [
              for (final item in comparativoBruto)
                if (item is Map)
                  LinhaComparativaFoco.deJson(Map<String, dynamic>.from(item)),
            ]
          : const [],
    );
  }
}

/// Reserva embutida do piloto: 5 artigos e 8 linhas lógicas.
const focoPilotoCodigoPenal = <FocoTrechoArtigo>[
  FocoTrechoArtigo(
    leiTabela: 'CP_CODIGO_PENAL',
    artigoNumero: '1',
    linha: 0,
    tipo: 'caput',
    marcador: 'Art. 1º',
    trecho: 'Não há crime sem lei anterior que o defina. Não há pena sem prévia cominação legal.',
    titulo: 'Legalidade: primeiro a lei, depois o crime e a pena',
    explicacao: 'Ninguém pode ser punido por uma conduta que ainda não era crime quando foi praticada. Também não existe pena inventada pelo juiz: a punição precisa estar prevista em lei antes do fato.',
    exemplo: 'Se uma conduta é praticada hoje e só vira crime por uma lei publicada amanhã, essa lei nova não alcança o fato de hoje.',
    pegadinha: 'Não confunda lei anterior com lei mais favorável. A regra aqui impede punir sem lei prévia; a lei posterior que ajuda a pessoa aparece no art. 2º.',
    ligacoes: ['CP, art. 2º', 'Constituição, art. 5º, XXXIX'],
    ordem: 1,
  ),
  FocoTrechoArtigo(
    leiTabela: 'CP_CODIGO_PENAL',
    artigoNumero: '2',
    linha: 0,
    tipo: 'caput',
    marcador: 'Art. 2º',
    trecho: 'Ninguém pode ser punido por fato que lei posterior deixa de considerar crime, cessando em virtude dela a execução e os efeitos penais da sentença condenatória.',
    titulo: 'Abolitio criminis: deixou de ser crime, acaba a punição',
    explicacao: 'Quando uma lei nova descriminaliza a conduta, a pessoa não continua sendo punida por ela. A execução da pena e os efeitos penais da condenação cessam.',
    exemplo: 'Se alguém cumpre pena por uma conduta que a lei nova deixou de considerar crime, a punição penal deve parar.',
    pegadinha: 'O texto fala em efeitos penais. Isso não significa apagar automaticamente toda consequência civil, como uma indenização discutida em outro processo.',
    ligacoes: ['CP, art. 2º, parágrafo único', 'CP, art. 1º'],
    ordem: 2,
  ),
  FocoTrechoArtigo(
    leiTabela: 'CP_CODIGO_PENAL',
    artigoNumero: '2',
    linha: 1,
    tipo: 'paragrafo',
    marcador: 'Parágrafo único',
    trecho: 'Parágrafo único. A lei posterior, que de qualquer modo favorecer o agente, aplica-se aos fatos anteriores, ainda que decididos por sentença condenatória transitada em julgado.',
    titulo: 'Lei mais favorável volta no tempo',
    explicacao: 'Se a lei nova melhora a situação da pessoa, por exemplo reduzindo a pena, ela alcança fatos anteriores. Isso vale mesmo quando a condenação já transitou em julgado, ou seja, mesmo sem recurso pendente.',
    exemplo: 'Uma pessoa condenada a uma pena maior pode pedir a aplicação da lei nova se ela reduziu a punição daquele crime.',
    pegadinha: 'Só retroage a lei posterior favorável. Lei nova mais grave não pode voltar para prejudicar quem praticou o fato antes dela.',
    ligacoes: ['CP, art. 2º, caput', 'Constituição, art. 5º, XL'],
    ordem: 3,
  ),
  FocoTrechoArtigo(
    leiTabela: 'CP_CODIGO_PENAL',
    artigoNumero: '3',
    linha: 0,
    tipo: 'caput',
    marcador: 'Art. 3º',
    trecho: 'A lei excepcional ou temporária, embora decorrido o período de sua duração ou cessadas as circunstâncias que a determinaram, aplica-se ao fato praticado durante sua vigência.',
    titulo: 'Lei temporária continua valendo para o fato da época',
    explicacao: 'Algumas leis nascem para um período ou situação especial. Quando esse período termina, elas continuam alcançando os fatos praticados enquanto estavam vigentes.',
    exemplo: 'Se uma lei temporária criou uma punição durante um evento determinado, quem praticou o fato naquele período continua respondendo por ela depois do evento.',
    pegadinha: 'Aqui não há benefício automático pelo fim da lei temporária. É diferente da descriminalização do art. 2º, caput.',
    ligacoes: ['CP, art. 2º', 'CP, art. 1º'],
    ordem: 4,
  ),
  FocoTrechoArtigo(
    leiTabela: 'CP_CODIGO_PENAL',
    artigoNumero: '4',
    linha: 0,
    tipo: 'caput',
    marcador: 'Art. 4º',
    trecho: 'Considera-se praticado o crime no momento da ação ou omissão, ainda que outro seja o momento do resultado.',
    titulo: 'Tempo do crime é o momento da conduta',
    explicacao: 'Para saber quando o crime foi praticado, olha-se para a ação ou para a omissão da pessoa, não para o dia em que o resultado apareceu.',
    exemplo: 'Se a conduta acontece em dezembro e o resultado só ocorre em janeiro, o tempo do crime continua sendo dezembro.',
    pegadinha: 'O resultado pode importar para consumação e prova do crime, mas não muda a regra do tempo do crime adotada neste artigo.',
    ligacoes: ['CP, art. 2º', 'CP, art. 6º'],
    ordem: 5,
  ),
  FocoTrechoArtigo(
    leiTabela: 'CP_CODIGO_PENAL',
    artigoNumero: '5',
    linha: 0,
    tipo: 'caput',
    marcador: 'Art. 5º',
    trecho: 'Aplica-se a lei brasileira, sem prejuízo de convenções, tratados e regras de direito internacional, ao crime cometido no território nacional.',
    titulo: 'Territorialidade: crime no Brasil, lei brasileira',
    explicacao: 'A regra geral é aplicar a lei penal brasileira ao crime cometido no território nacional. Convenções, tratados e regras internacionais podem trazer ajustes em situações específicas.',
    exemplo: 'Um crime cometido em São Paulo por uma pessoa estrangeira, em regra, é julgado pela lei brasileira.',
    pegadinha: 'Territorialidade é a regra geral, não uma regra sem exceções. Os parágrafos deste artigo e o art. 7º tratam de situações fora do território comum.',
    ligacoes: ['CP, art. 5º, §§ 1º e 2º', 'CP, arts. 6º e 7º'],
    ordem: 6,
  ),
  FocoTrechoArtigo(
    leiTabela: 'CP_CODIGO_PENAL',
    artigoNumero: '5',
    linha: 1,
    tipo: 'paragrafo',
    marcador: '§ 1º',
    trecho: '§ 1º Para os efeitos penais, consideram-se como extensão do território nacional as embarcações e aeronaves brasileiras, de natureza pública ou a serviço do governo brasileiro onde quer que se encontrem, bem como as aeronaves e as embarcações brasileiras, mercantes ou de propriedade privada, que se achem, respectivamente, no espaço aéreo correspondente ou em alto-mar.',
    titulo: 'Navio e aeronave brasileiros podem ser extensão do Brasil',
    explicacao: 'Embarcação e aeronave públicas brasileiras, ou a serviço do governo, são tratadas como território nacional onde estiverem. As mercantes ou privadas brasileiras também são extensão quando estão, respectivamente, em alto-mar ou no espaço aéreo correspondente.',
    exemplo: 'Um crime dentro de um navio público brasileiro em outro país pode ser alcançado pela lei penal brasileira por esta regra.',
    pegadinha: 'Não é qualquer embarcação privada brasileira em qualquer lugar. Para a privada, o texto exige alto-mar; para a aeronave privada, o espaço aéreo correspondente.',
    ligacoes: ['CP, art. 5º, caput', 'CP, art. 5º, § 2º'],
    ordem: 7,
  ),
  FocoTrechoArtigo(
    leiTabela: 'CP_CODIGO_PENAL',
    artigoNumero: '5',
    linha: 2,
    tipo: 'paragrafo',
    marcador: '§ 2º',
    trecho: '§ 2º É também aplicável a lei brasileira aos crimes praticados a bordo de aeronaves ou embarcações estrangeiras de propriedade privada, achando-se aquelas em pouso no território nacional ou em vôo no espaço aéreo correspondente, e estas em porto ou mar territorial do Brasil.',
    titulo: 'Veículo estrangeiro privado dentro do Brasil',
    explicacao: 'A lei brasileira também alcança crime a bordo de aeronave estrangeira privada pousada no Brasil ou voando no espaço aéreo brasileiro, e de embarcação estrangeira privada em porto ou mar territorial brasileiro.',
    exemplo: 'Um furto dentro de um avião estrangeiro privado pousado em um aeroporto brasileiro pode ser tratado pela lei penal brasileira.',
    pegadinha: 'O ponto decisivo é onde o veículo estrangeiro privado está. Fora das situações escritas neste parágrafo, outra regra pode definir a lei aplicável.',
    ligacoes: ['CP, art. 5º, caput', 'CP, art. 5º, § 1º'],
    ordem: 8,
  ),
];

bool ehPilotoFocoCodigoPenal(String siglaLei, String artigoNumero) =>
    siglaLei.toUpperCase() == 'CP' &&
    const {'1', '2', '3', '4', '5'}.contains(artigoNumero.trim());

FocoTrechoArtigo? focoPilotoPorLinha(String artigoNumero, int linha) {
  for (final foco in focoPilotoCodigoPenal) {
    if (foco.artigoNumero == artigoNumero.trim() && foco.linha == linha) {
      return foco;
    }
  }
  return null;
}

/// Ramos caprichados do piloto, chave artigo e linha lógica.
const _ramosPiloto = <String, List<RamoFocoArtigo>>{
  '1:0': [
    RamoFocoArtigo(
      rotulo: 'Sem lei anterior',
      texto: 'A conduta precisa já ser crime quando é praticada. Lei criada depois não transforma fato antigo em crime.',
    ),
    RamoFocoArtigo(
      rotulo: 'Sem pena prevista',
      texto: 'A punição também precisa existir antes. O juiz não inventa pena nem aumenta a que a lei previu.',
    ),
    RamoFocoArtigo(
      rotulo: 'Proteção da pessoa',
      texto: 'Cada pessoa sabe antes o que é proibido e qual é a consequência. É previsibilidade contra o poder do Estado.',
    ),
    RamoFocoArtigo(
      rotulo: 'Fórmula para guardar',
      texto: 'Lei anterior, crime definido e pena prevista. Faltou um dos três, não há punição por este artigo.',
    ),
  ],
  '2:0': [
    RamoFocoArtigo(
      rotulo: 'Lei nova descriminaliza',
      texto: 'A conduta deixa de ser crime por lei posterior. É a abolitio criminis.',
    ),
    RamoFocoArtigo(
      rotulo: 'Execução cessa',
      texto:
          'Quem cumpre pena por aquela conduta não continua cumprindo por ela.',
    ),
    RamoFocoArtigo(
      rotulo: 'Efeitos penais cessam',
      texto: 'Os efeitos penais da condenação acabam junto. Efeito civil é outra discussão, fora deste trecho.',
    ),
  ],
  '2:1': [
    RamoFocoArtigo(
      rotulo: 'Lei posterior favorável',
      texto: 'Se a lei nova melhora a situação da pessoa, ela volta e alcança o fato anterior.',
    ),
    RamoFocoArtigo(
      rotulo: 'Mesmo com trânsito em julgado',
      texto: 'Vale ainda que a condenação já seja definitiva, sem recurso pendente.',
    ),
    RamoFocoArtigo(
      rotulo: 'Só para favorecer',
      texto: 'Lei nova mais grave não retroage para prejudicar. A volta no tempo é só a favor da pessoa.',
    ),
  ],
  '3:0': [
    RamoFocoArtigo(
      rotulo: 'Lei com prazo ou situação',
      texto: 'Lei temporária vale por um período. Lei excepcional vale para uma circunstância especial.',
    ),
    RamoFocoArtigo(
      rotulo: 'Fato durante a vigência',
      texto: 'Quem praticou o fato enquanto a lei valia continua alcançado por ela.',
    ),
    RamoFocoArtigo(
      rotulo: 'Fim do período não apaga',
      texto: 'Acabou o prazo ou a circunstância, a lei continua valendo para o fato da época.',
    ),
  ],
  '4:0': [
    RamoFocoArtigo(
      rotulo: 'Momento da conduta',
      texto: 'O tempo do crime é quando a pessoa age ou deixa de agir.',
    ),
    RamoFocoArtigo(
      rotulo: 'Resultado pode vir depois',
      texto: 'O resultado em outro dia não muda o momento em que o crime se considera praticado.',
    ),
    RamoFocoArtigo(
      rotulo: 'Para que serve',
      texto: 'Define qual lei olhar no tempo e ajuda a situar o fato, mesmo com resultado tardio.',
    ),
  ],
  '5:0': [
    RamoFocoArtigo(
      rotulo: 'Regra geral',
      texto: 'Crime cometido no território nacional é julgado pela lei brasileira.',
    ),
    RamoFocoArtigo(
      rotulo: 'Quem cometeu não muda a regra',
      texto:
          'Vale também para pessoa estrangeira que comete o crime no Brasil.',
    ),
    RamoFocoArtigo(
      rotulo: 'Ressalva internacional',
      texto: 'Convenções, tratados e regras de direito internacional podem ajustar situações específicas.',
    ),
  ],
  '5:1': [
    RamoFocoArtigo(
      rotulo: 'Público ou a serviço do governo',
      texto: 'Embarcação e aeronave brasileiras públicas são extensão do território onde estiverem.',
    ),
    RamoFocoArtigo(
      rotulo: 'Mercante ou privada',
      texto: 'A brasileira privada também é extensão, mas nas situações escritas: embarcação em alto-mar e aeronave no espaço aéreo correspondente.',
    ),
    RamoFocoArtigo(
      rotulo: 'O lugar decide',
      texto: 'Para a privada, não basta ser brasileira. É preciso conferir onde ela está.',
    ),
  ],
  '5:2': [
    RamoFocoArtigo(
      rotulo: 'Aeronave estrangeira privada',
      texto: 'Lei brasileira alcança o crime a bordo se ela está pousada no Brasil ou voando no espaço aéreo brasileiro.',
    ),
    RamoFocoArtigo(
      rotulo: 'Embarcação estrangeira privada',
      texto: 'Lei brasileira alcança o crime a bordo se ela está em porto ou mar territorial do Brasil.',
    ),
    RamoFocoArtigo(
      rotulo: 'Ponto decisivo',
      texto: 'É a posição do veículo estrangeiro privado. Fora dessas situações, outra regra pode definir a lei.',
    ),
  ],
};

/// Tabela comparativa caprichada do piloto, chave artigo e linha.
const _comparativoPiloto = <String, List<LinhaComparativaFoco>>{
  '1:0': [
    LinhaComparativaFoco(
      criterio: 'Lei criada depois do fato',
      nesteTrecho: 'Não pune o fato antigo.',
      diferente: 'Lei posterior favorável é o art. 2º, parágrafo único.',
    ),
    LinhaComparativaFoco(
      criterio: 'Pena',
      nesteTrecho: 'Só a prevista em lei antes.',
      diferente: 'Pena inventada ou aumentada pelo juiz, nunca.',
    ),
  ],
  '2:0': [
    LinhaComparativaFoco(
      criterio: 'Conduta',
      nesteTrecho: 'Deixou de ser crime.',
      diferente: 'Continuar crime com pena menor é o parágrafo único.',
    ),
    LinhaComparativaFoco(
      criterio: 'Condenação',
      nesteTrecho: 'Execução e efeitos penais cessam.',
      diferente: 'Efeito civil não some automaticamente por este texto.',
    ),
  ],
  '2:1': [
    LinhaComparativaFoco(
      criterio: 'Lei nova melhor',
      nesteTrecho: 'Retroage e alcança o fato anterior.',
      diferente: 'Lei nova pior não retroage.',
    ),
    LinhaComparativaFoco(
      criterio: 'Sentença definitiva',
      nesteTrecho: 'Ainda assim a lei favorável se aplica.',
      diferente: 'Não precisa esperar recurso pendente.',
    ),
  ],
  '3:0': [
    LinhaComparativaFoco(
      criterio: 'Lei acabou',
      nesteTrecho: 'Continua valendo para o fato da vigência.',
      diferente: 'Descriminalizar a conduta é o art. 2º, caput.',
    ),
    LinhaComparativaFoco(
      criterio: 'Fato depois do fim',
      nesteTrecho: 'Não é alcançado por esta lei temporária.',
      diferente: 'Fato durante a vigência continua alcançado.',
    ),
  ],
  '4:0': [
    LinhaComparativaFoco(
      criterio: 'Conduta em dezembro',
      nesteTrecho: 'Tempo do crime em dezembro.',
      diferente: 'Resultado em janeiro não muda o tempo.',
    ),
    LinhaComparativaFoco(
      criterio: 'Resultado',
      nesteTrecho: 'Importa para consumação e prova.',
      diferente: 'Não define o tempo do crime neste artigo.',
    ),
  ],
  '5:0': [
    LinhaComparativaFoco(
      criterio: 'Crime no Brasil',
      nesteTrecho: 'Lei brasileira, em regra.',
      diferente: 'Crime fora do território entra nos parágrafos e no art. 7º.',
    ),
    LinhaComparativaFoco(
      criterio: 'Pessoa estrangeira',
      nesteTrecho: 'Também responde pela lei brasileira.',
      diferente: 'Nacionalidade de quem cometeu não troca a regra geral.',
    ),
  ],
  '5:1': [
    LinhaComparativaFoco(
      criterio: 'Brasileira pública',
      nesteTrecho: 'Extensão do território onde estiver.',
      diferente: 'Privada depende do lugar escrito no texto.',
    ),
    LinhaComparativaFoco(
      criterio: 'Brasileira privada',
      nesteTrecho: 'Alto-mar ou espaço aéreo correspondente.',
      diferente: 'Em porto estrangeiro, outra regra pode valer.',
    ),
  ],
  '5:2': [
    LinhaComparativaFoco(
      criterio: 'Estrangeira privada no Brasil',
      nesteTrecho: 'Lei brasileira se aplica a bordo.',
      diferente: 'Fora do Brasil, confira a regra do lugar.',
    ),
    LinhaComparativaFoco(
      criterio: 'Brasileira fora do Brasil',
      nesteTrecho: 'É o parágrafo anterior, o § 1º.',
      diferente: 'Este § 2º é o veículo estrangeiro aqui dentro.',
    ),
  ],
};

/// Desmonta qualquer trecho ainda sem conteúdo gravado, só com o que
/// está escrito nele. Nada de regra inventada: cada ramo cita a parte
/// do próprio texto e o comparativo separa o que dá e o que não dá
/// para concluir deste trecho sozinho.
FocoTrechoArtigo focoGenericoDoTrecho({
  required String leiTabela,
  required String artigoNumero,
  required int linha,
  required String tipo,
  required String marcador,
  required String trecho,
}) {
  final limpo = trecho.replaceAll(RegExp(r'\s+'), ' ').trim();
  final marcadorDoTexto = RegExp(
    r'^(Art\.\s*\d+[ºo]?|§\s*\d+[ºo]?|Parágrafo único|[IVXLCDM]+\s*[-–]|[a-z]\))',
    caseSensitive: false,
  ).firstMatch(limpo)?.group(1);
  final marcadorEfetivo =
      marcadorDoTexto?.replaceAll(RegExp(r'\s*[-–]$'), '').trim() ?? marcador;
  final partes = _partesDoTrecho(limpo);
  final temCondicao = partes.any((p) => p.rotulo == 'Condição');
  final temExcecao = partes.any((p) => p.rotulo == 'Exceção ou ressalva');
  return FocoTrechoArtigo(
    leiTabela: leiTabela,
    artigoNumero: artigoNumero,
    linha: linha,
    tipo: tipo,
    marcador: marcadorEfetivo,
    trecho: limpo,
    titulo: 'Desmontando só este trecho',
    explicacao: 'Leia em camadas: primeiro o que a norma manda, depois a condição ou a exceção, e por fim o efeito. Os ramos abaixo separam só o que está escrito neste trecho.',
    exemplo: 'Teste rápido de leitura: volte ao trecho e aponte onde está a condição, onde está a exceção e onde está o efeito. Se uma dessas partes não aparece, ela não está neste trecho.',
    pegadinha: 'Não estenda este trecho para além das palavras dele. O que ele não diz pode estar em outro parágrafo, inciso ou artigo.',
    ligacoes: const [],
    ordem: linha,
    ramos: partes,
    comparativo: [
      const LinhaComparativaFoco(
        criterio: 'O que está escrito',
        nesteTrecho: 'Vale exatamente a parte citada nos ramos.',
        diferente: 'O que não está escrito não entra por este trecho.',
      ),
      LinhaComparativaFoco(
        criterio: 'Condição',
        nesteTrecho: temCondicao
            ? 'Há condição escrita, confira o ramo Condição.'
            : 'Nenhuma condição aparece neste trecho.',
        diferente: temCondicao
            ? 'Sem cumprir a condição, o efeito não se completa por este texto.'
            : 'Condição de outro trecho não vale automaticamente aqui.',
      ),
      LinhaComparativaFoco(
        criterio: 'Exceção',
        nesteTrecho: temExcecao
            ? 'Há exceção ou ressalva escrita, confira o ramo dela.'
            : 'Nenhuma exceção aparece neste trecho.',
        diferente: temExcecao
            ? 'A regra geral cede onde a exceção alcança.'
            : 'Exceção de outro trecho precisa ser conferida no lugar dela.',
      ),
    ],
  );
}

List<RamoFocoArtigo> _partesDoTrecho(String trecho) {
  final pedacos = <String>[];
  for (final frase in trecho.split(RegExp(r'(?<=[.;])\s+'))) {
    final texto = frase.trim();
    if (texto.length < 12) continue;
    // Frase longa com vírgula de condição ou exceção vira duas partes,
    // para o mapa mostrar a virada do texto em vez de um blocão.
    final virada = RegExp(
      r',\s+(?=(salvo|exceto|ressalvad|sem prejuízo|desde que|quando|se)\b)',
      caseSensitive: false,
    ).firstMatch(texto);
    if (virada != null && texto.length > 110) {
      pedacos.add(texto.substring(0, virada.start).trim());
      pedacos.add(texto.substring(virada.start + 2).trim());
    } else {
      pedacos.add(texto);
    }
    if (pedacos.length >= 4) break;
  }
  if (pedacos.isEmpty && trecho.isNotEmpty) pedacos.add(trecho);
  return [
    for (var i = 0; i < pedacos.length; i++)
      RamoFocoArtigo(rotulo: _rotuloDaParte(pedacos[i], i), texto: pedacos[i]),
  ];
}

String _rotuloDaParte(String texto, int indice) {
  final minusculo = texto.toLowerCase();
  bool tem(List<String> termos) => termos.any(minusculo.contains);
  if (tem(['salvo', 'exceto', 'ressalvad', 'sem prejuízo', 'não se aplica'])) {
    return 'Exceção ou ressalva';
  }
  if (RegExp(r'^(se|quando|desde que|caso)\b').hasMatch(minusculo) ||
      tem([' desde que ', ' quando ', ' se '])) {
    return 'Condição';
  }
  if (tem(['é vedado', 'fica proibido', 'não poderá', 'não pode', 'não há'])) {
    return 'Proibição ou limite';
  }
  if (tem(['deverá', 'deve ', 'é obrigado', 'fica obrigado', 'compete'])) {
    return 'Dever ou competência';
  }
  if (RegExp(r'\d').hasMatch(texto) &&
      tem(['dia', ' meses', 'mês', 'ano', 'hora', 'prazo', 'reais', '%'])) {
    return 'Prazo ou número';
  }
  if (tem([
    'aplica-se',
    'considera-se',
    'cessa',
    'perde',
    'será',
    'fica ',
    'passa a',
  ])) {
    return 'Efeito';
  }
  return indice == 0 ? 'O que a norma diz' : 'Continuação do trecho';
}

/// Caixa flutuante em mapa mental do trecho. Flutua sobre a leitura
/// com margem em volta, resto da tela escurecido, e fechar volta para
/// a mesma posição do artigo. Não é folha colada embaixo nem menu de
/// grifar.
Future<void> abrirModoFocoArtigo(
  BuildContext context, {
  required String nomeLei,
  required FocoTrechoArtigo foco,
}) {
  final reduzirMovimento = MediaQuery.disableAnimationsOf(context);
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Fechar mapa do trecho',
    barrierColor: Colors.black.withValues(alpha: .72),
    transitionDuration: reduzirMovimento
        ? Duration.zero
        : const Duration(milliseconds: 280),
    transitionBuilder: (context, animacao, _, filho) {
      if (reduzirMovimento) return filho;
      final curva = CurvedAnimation(
        parent: animacao,
        curve: Curves.easeOutCubic,
      );
      return FadeTransition(
        opacity: curva,
        child: ScaleTransition(
          scale: Tween<double>(begin: .96, end: 1).animate(curva),
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, .04),
              end: Offset.zero,
            ).animate(curva),
            child: filho,
          ),
        ),
      );
    },
    pageBuilder: (context, _, __) =>
        _CaixaMapaTrecho(nomeLei: nomeLei, foco: foco),
  );
}

class _CaixaMapaTrecho extends StatefulWidget {
  const _CaixaMapaTrecho({required this.nomeLei, required this.foco});

  final String nomeLei;
  final FocoTrechoArtigo foco;

  @override
  State<_CaixaMapaTrecho> createState() => _CaixaMapaTrechoState();
}

class _CaixaMapaTrechoState extends State<_CaixaMapaTrecho> {
  int? _ramoEmFoco;

  static const _coresRamos = <Color>[
    corPrincipalClara,
    Color(0xFF38BDF8),
    Color(0xFF34D399),
    Color(0xFFFBBF24),
    Color(0xFFA78BFA),
    Color(0xFFF472B6),
  ];

  @override
  Widget build(BuildContext context) {
    final foco = widget.foco;
    final tamanho = MediaQuery.sizeOf(context);
    final margem = tamanho.width < 420 ? 12.0 : 20.0;
    final reduzirMovimento = MediaQuery.disableAnimationsOf(context);
    return SafeArea(
      child: Align(
        alignment: tamanho.height < 640
            ? Alignment.center
            : Alignment.bottomCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 760,
            maxHeight: tamanho.height * .9,
          ),
          child: Container(
            key: const Key('modo-foco-artigo'),
            margin: EdgeInsets.fromLTRB(margem, margem, margem, margem),
            decoration: BoxDecoration(
              color: corFundo,
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: Colors.white.withValues(alpha: .16)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: .55),
                  blurRadius: 36,
                  offset: const Offset(0, 18),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(28),
              child: Material(
                color: corFundo,
                child: ScrollConfiguration(
                  behavior: ScrollConfiguration.of(context)
                      .copyWith(scrollbars: false),
                  // SingleChildScrollView constroi a folha inteira de
                  // uma vez; ListView preguicoso deixava ramos abaixo
                  // da dobra fora da arvore (correcao da build 162).
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _cabecalho(context, foco),
                        const SizedBox(height: 14),
                        _trechoOriginal(foco),
                        const SizedBox(height: 20),
                        _noCentral(foco),
                        _ramos(foco, reduzirMovimento),
                        if (foco.comparativoEfetivo.isNotEmpty) ...[
                          const SizedBox(height: 22),
                          _tituloSecao(
                            Icons.table_chart_outlined,
                            'Comparando para não confundir',
                          ),
                          const SizedBox(height: 10),
                          _TabelaComparativaFoco(
                            linhas: foco.comparativoEfetivo,
                          ),
                        ],
                        const SizedBox(height: 22),
                        _exemploEPegadinha(foco),
                        if (foco.ligacoes.isNotEmpty) ...[
                          const SizedBox(height: 20),
                          _tituloSecao(Icons.link, 'Ligações'),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final ligacao in foco.ligacoes)
                                Chip(
                                  avatar: const Icon(
                                    Icons.link,
                                    size: 16,
                                    color: corPrincipalClara,
                                  ),
                                  label: Text(ligacao),
                                  backgroundColor: corDock,
                                  side: BorderSide(
                                    color: Colors.white.withValues(alpha: .14),
                                  ),
                                  labelStyle: const TextStyle(
                                    color: Colors.white,
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _cabecalho(BuildContext context, FocoTrechoArtigo foco) {
    return Row(
      children: [
        Flexible(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
            decoration: BoxDecoration(
              color: corPrincipal.withValues(alpha: .18),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: corPrincipal.withValues(alpha: .55)),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.account_tree_outlined,
                  size: 16,
                  color: corPrincipalClara,
                ),
                SizedBox(width: 6),
                Flexible(
                  child: Text(
                    'Mapa do trecho',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            '${widget.nomeLei} · ${foco.marcador}',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: Colors.white.withValues(alpha: .68)),
          ),
        ),
        IconButton(
          key: const Key('fechar-modo-foco'),
          tooltip: 'Fechar mapa do trecho',
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.close, color: Colors.white),
        ),
      ],
    );
  }

  Widget _trechoOriginal(FocoTrechoArtigo foco) {
    return Container(
      key: const Key('trecho-modo-foco'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: .05),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: .12)),
      ),
      child: Text(
        foco.trecho,
        style: const TextStyle(
          fontFamily: 'Barlow',
          color: Colors.white,
          fontSize: 17,
          height: 1.55,
        ),
      ),
    );
  }

  Widget _noCentral(FocoTrechoArtigo foco) {
    return Column(
      children: [
        Semantics(
          button: true,
          label: 'Nó central do mapa. Toque para limpar o foco dos ramos.',
          child: GestureDetector(
            key: const Key('no-central-mapa-trecho'),
            onTap: () => setState(() => _ramoEmFoco = null),
            child: Container(
              constraints: const BoxConstraints(maxWidth: 520),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    corPrincipal.withValues(alpha: .38),
                    corPrincipal.withValues(alpha: .16),
                  ],
                ),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: corPrincipalClara.withValues(alpha: .75),
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    foco.marcador,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: corPrincipalClara,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    foco.titulo,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 19,
                      height: 1.3,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        Container(
          width: 2,
          height: 22,
          color: corPrincipalClara.withValues(alpha: .65),
        ),
      ],
    );
  }

  Widget _ramos(FocoTrechoArtigo foco, bool reduzirMovimento) {
    final ramos = foco.ramosEfetivos;
    return Column(
      children: [
        for (var i = 0; i < ramos.length; i++)
          _ramo(
            indice: i,
            ramo: ramos[i],
            ultimo: i == ramos.length - 1,
            reduzirMovimento: reduzirMovimento,
          ),
      ],
    );
  }

  Widget _ramo({
    required int indice,
    required RamoFocoArtigo ramo,
    required bool ultimo,
    required bool reduzirMovimento,
  }) {
    final cor = _coresRamos[indice % _coresRamos.length];
    final emFoco = _ramoEmFoco == indice;
    final esmaecido = _ramoEmFoco != null && !emFoco;
    final cartao = Semantics(
      button: true,
      selected: emFoco,
      label: 'Ramo ${ramo.rotulo}. Toque para focar neste ramo.',
      child: GestureDetector(
        key: Key('ramo-mapa-trecho-$indice'),
        onTap: () => setState(() => _ramoEmFoco = emFoco ? null : indice),
        child: AnimatedOpacity(
          duration: reduzirMovimento
              ? Duration.zero
              : const Duration(milliseconds: 220),
          opacity: esmaecido ? .45 : 1,
          child: AnimatedContainer(
            duration: reduzirMovimento
                ? Duration.zero
                : const Duration(milliseconds: 220),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: cor.withValues(alpha: emFoco ? .18 : .09),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: cor.withValues(alpha: emFoco ? .9 : .45),
                width: emFoco ? 1.6 : 1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 26,
                      height: 26,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: cor.withValues(alpha: .22),
                        shape: BoxShape.circle,
                        border: Border.all(color: cor.withValues(alpha: .7)),
                      ),
                      child: Text(
                        '${indice + 1}',
                        style: TextStyle(color: cor, fontSize: 13),
                      ),
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Text(
                        ramo.rotulo,
                        style: TextStyle(
                          color: cor,
                          fontSize: 15.5,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 7),
                Text(
                  ramo.texto,
                  style: TextStyle(
                    fontFamily: 'Barlow',
                    color: Colors.white.withValues(alpha: .88),
                    fontSize: 15.5,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    final linha = IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 34,
            child: Stack(
              children: [
                Positioned(
                  left: 16,
                  top: 0,
                  bottom: ultimo ? null : 0,
                  height: ultimo ? 26 : null,
                  child: Container(
                    width: 2,
                    color: corPrincipalClara.withValues(alpha: .5),
                  ),
                ),
                Positioned(
                  left: 11,
                  top: 20,
                  child: Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: cor,
                      shape: BoxShape.circle,
                      border: Border.all(color: corFundo, width: 2),
                    ),
                  ),
                ),
                Positioned(
                  left: 23,
                  right: 0,
                  top: 25,
                  child: Container(
                    height: 2,
                    color: cor.withValues(alpha: .65),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: ultimo ? 0 : 12),
              child: cartao,
            ),
          ),
        ],
      ),
    );
    if (reduzirMovimento) return linha;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: Duration(milliseconds: 320 + indice * 70),
      curve: Curves.easeOutCubic,
      builder: (context, valor, filho) => Opacity(
        opacity: valor.clamp(0, 1),
        child: Transform.translate(
          offset: Offset(14 * (1 - valor), 0),
          child: filho,
        ),
      ),
      child: linha,
    );
  }

  Widget _tituloSecao(IconData icone, String titulo) {
    return Row(
      children: [
        Icon(icone, size: 19, color: corPrincipalClara),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            titulo,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16.5,
              fontWeight: FontWeight.w400,
            ),
          ),
        ),
      ],
    );
  }

  Widget _exemploEPegadinha(FocoTrechoArtigo foco) {
    return LayoutBuilder(
      builder: (context, restricoes) {
        final ladoALado =
            restricoes.maxWidth >= 560 &&
            MediaQuery.textScalerOf(context).scale(1) <= 1.2;
        final exemplo = _cartaoSecao(
          icone: Icons.play_circle_outline,
          titulo: 'Exemplo',
          texto: foco.exemplo,
          cor: const Color(0xFF34D399),
        );
        final pegadinha = _cartaoSecao(
          icone: Icons.warning_amber_outlined,
          titulo: 'Pegadinha',
          texto: foco.pegadinha,
          cor: const Color(0xFFFBBF24),
        );
        if (!ladoALado) {
          return Column(
            children: [exemplo, const SizedBox(height: 12), pegadinha],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: exemplo),
            const SizedBox(width: 12),
            Expanded(child: pegadinha),
          ],
        );
      },
    );
  }

  Widget _cartaoSecao({
    required IconData icone,
    required String titulo,
    required String texto,
    required Color cor,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cor.withValues(alpha: .08),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: cor.withValues(alpha: .4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icone, size: 19, color: cor),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  titulo,
                  style: TextStyle(
                    color: cor,
                    fontSize: 15.5,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          Text(
            texto,
            style: TextStyle(
              fontFamily: 'Barlow',
              color: Colors.white.withValues(alpha: .88),
              fontSize: 15.5,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}

/// Tabela comparativa elegante e responsiva: três colunas quando
/// cabe, empilhada com rótulo em cada célula em tela estreita ou
/// fonte ampliada, nunca texto espremido nem cortado.
class _TabelaComparativaFoco extends StatelessWidget {
  const _TabelaComparativaFoco({required this.linhas});

  final List<LinhaComparativaFoco> linhas;

  static const _estiloCabecalho = TextStyle(
    color: corPrincipalClara,
    fontSize: 13.5,
    fontWeight: FontWeight.w400,
  );

  TextStyle get _estiloCelula => TextStyle(
    fontFamily: 'Barlow',
    color: Colors.white.withValues(alpha: .9),
    fontSize: 14.5,
    height: 1.45,
  );

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, restricoes) {
        final tresColunas =
            restricoes.maxWidth >= 560 &&
            MediaQuery.textScalerOf(context).scale(1) <= 1.2;
        return Container(
          key: const Key('tabela-comparativa-mapa-trecho'),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: .04),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.white.withValues(alpha: .13)),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: tresColunas ? _tabela() : _empilhada(),
          ),
        );
      },
    );
  }

  Widget _celula(String texto, {bool cabecalho = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Text(texto, style: cabecalho ? _estiloCabecalho : _estiloCelula),
    );
  }

  Widget _tabela() {
    return Table(
      columnWidths: const {
        0: FlexColumnWidth(1),
        1: FlexColumnWidth(1.35),
        2: FlexColumnWidth(1.35),
      },
      border: TableBorder(
        horizontalInside: BorderSide(color: Colors.white.withValues(alpha: .1)),
        verticalInside: BorderSide(color: Colors.white.withValues(alpha: .1)),
      ),
      children: [
        TableRow(
          decoration: BoxDecoration(color: corPrincipal.withValues(alpha: .14)),
          children: [
            _celula('Critério', cabecalho: true),
            _celula('Neste trecho', cabecalho: true),
            _celula('Não confunda', cabecalho: true),
          ],
        ),
        for (final linha in linhas)
          TableRow(
            children: [
              _celula(linha.criterio),
              _celula(linha.nesteTrecho),
              _celula(linha.diferente),
            ],
          ),
      ],
    );
  }

  Widget _empilhada() {
    return Column(
      children: [
        for (var i = 0; i < linhas.length; i++) ...[
          if (i > 0)
            Divider(height: 1, color: Colors.white.withValues(alpha: .1)),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(linhas[i].criterio, style: _estiloCabecalho),
                const SizedBox(height: 8),
                _linhaEmpilhada('Neste trecho', linhas[i].nesteTrecho),
                const SizedBox(height: 6),
                _linhaEmpilhada('Não confunda', linhas[i].diferente),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _linhaEmpilhada(String rotulo, String texto) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 104,
          child: Text(
            rotulo,
            style: TextStyle(
              color: Colors.white.withValues(alpha: .6),
              fontSize: 13,
            ),
          ),
        ),
        Expanded(child: Text(texto, style: _estiloCelula)),
      ],
    );
  }
}
