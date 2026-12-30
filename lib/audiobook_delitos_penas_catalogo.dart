// Catalogo de audios de Dos Delitos e das Penas, catalogacao de
// 2026-12-20 a partir do catalogo do APP.PRIME, conferido arquivo
// a arquivo no R2 novo aplicativo-midias: 48 de 48 responderam
// 200 na catalogacao. O Sumario Narrado saiu da lista em
// 2026-12-23, regra 459 de Wesley em 2026-12-23 (pedida como 452, numero ja ocupado no AGENTS.md): indice, sumario e paginas de referencia nunca sao narrados em audiobook nenhum; narra so capa, esta edicao, apresentacao, prefacio, conteudo, apendice e notas;
// o audio dele fica no R2 ate a conferencia no preview, fora da
// rotacao. Sao a apresentacao, as 3 frentes, os 42
// capitulos e o apendice, na ordem da obra, com titulo real,
// duracao e arquivo proprio de cada item. O caminho guarda so o
// arquivo, a base unica do bucket vem de r2_compartilhado.dart,
// igual ao restante do aplicativo. Fundo de capitulo e outra
// frente: produzido, subido e conferido na URL seguem contagens
// separadas e nada aqui declara fundo subido.
import 'r2_compartilhado.dart';

/// Item tocavel do audiobook, capitulo ou parte da obra.
class ItemAudiobookDelitosPenas {
  const ItemAudiobookDelitosPenas({
    required this.numero,
    required this.id,
    required this.titulo,
    required this.duracaoSegundos,
    required this.duracaoFormatada,
    required this.arquivo,
  });

  /// Numero do capitulo, de 1 a 42. Apresentacao e frentes vem
  /// com 0 e o apendice com 43, igual ao catalogo
  /// de origem.
  final int numero;

  /// Identidade estavel do item no catalogo de origem.
  final String id;
  final String titulo;
  final int duracaoSegundos;
  final String duracaoFormatada;

  /// Nome do arquivo de audio dentro da pasta da obra no R2.
  final String arquivo;

  bool get ehCapitulo => numero >= 1 && numero <= 42;

  /// Capitulo cujo fundo a tela imersiva mostra ao tocar neste
  /// item: o proprio capitulo, a abertura nas partes iniciais e
  /// o fechamento no apendice.
  int get capituloFundo => numero.clamp(1, 42);

  String get audioUrl =>
      '$r2BaseCompartilhado/audiobooks/dos-delitos-e-das-penas/$arquivo';
}

/// Os 47 itens tocaveis da obra, na ordem de leitura, sem
/// sumario narrado.
const itensAudiobookDelitosPenas = <ItemAudiobookDelitosPenas>[
  ItemAudiobookDelitosPenas(
    numero: 0,
    id: 'apresentacao-do-livro',
    titulo: 'Apresentação da Obra',
    duracaoSegundos: 25,
    duracaoFormatada: '00:25',
    arquivo: 'apresentacao.mp3',
  ),
  ItemAudiobookDelitosPenas(
    numero: 0,
    id: 'frente-apresentacao',
    titulo: 'Frente: Apresentação',
    duracaoSegundos: 98,
    duracaoFormatada: '01:38',
    arquivo: 'frente-apresentacao.mp3',
  ),
  ItemAudiobookDelitosPenas(
    numero: 0,
    id: 'frente-biografia',
    titulo: 'Frente: Biografia do Autor',
    duracaoSegundos: 222,
    duracaoFormatada: '03:42',
    arquivo: 'frente-biografia.mp3',
  ),
  ItemAudiobookDelitosPenas(
    numero: 0,
    id: 'frente-prefacio',
    titulo: 'Frente: Prefácio do Autor',
    duracaoSegundos: 511,
    duracaoFormatada: '08:31',
    arquivo: 'frente-prefacio.mp3',
  ),
  ItemAudiobookDelitosPenas(
    numero: 1,
    id: 'capitulo-01',
    titulo: 'Capítulo 01: Introdução',
    duracaoSegundos: 401,
    duracaoFormatada: '06:41',
    arquivo: 'capitulo-01-introducao.mp3',
  ),
  ItemAudiobookDelitosPenas(
    numero: 2,
    id: 'capitulo-02',
    titulo: 'Capítulo 02: Origem das penas e direito de punir',
    duracaoSegundos: 280,
    duracaoFormatada: '04:40',
    arquivo: 'audiobook-capitulo-cap02-origem-das-penas-e-direito-de-punir.mp3',
  ),
  ItemAudiobookDelitosPenas(
    numero: 3,
    id: 'capitulo-03',
    titulo: 'Capítulo 03: Consequências desses princípios',
    duracaoSegundos: 123,
    duracaoFormatada: '02:03',
    arquivo: 'audiobook-capitulo-cap03-consequencias-desses-principios.mp3',
  ),
  ItemAudiobookDelitosPenas(
    numero: 4,
    id: 'capitulo-04',
    titulo: 'Capítulo 04: Da interpretação das leis',
    duracaoSegundos: 363,
    duracaoFormatada: '06:03',
    arquivo: 'audiobook-capitulo-cap04-da-interpretacao-das-leis.mp3',
  ),
  ItemAudiobookDelitosPenas(
    numero: 5,
    id: 'capitulo-05',
    titulo: 'Capítulo 05: Da obscuridade das leis',
    duracaoSegundos: 231,
    duracaoFormatada: '03:51',
    arquivo: 'audiobook-capitulo-cap05-da-obscuridade-das-leis.mp3',
  ),
  ItemAudiobookDelitosPenas(
    numero: 6,
    id: 'capitulo-06',
    titulo: 'Capítulo 06: Da prisão',
    duracaoSegundos: 234,
    duracaoFormatada: '03:54',
    arquivo: 'audiobook-capitulo-cap06-da-prisao.mp3',
  ),
  ItemAudiobookDelitosPenas(
    numero: 7,
    id: 'capitulo-07',
    titulo: 'Capítulo 07: Dos indícios do delito e da forma dos julgamentos',
    duracaoSegundos: 322,
    duracaoFormatada: '05:22',
    arquivo: 'audiobook-capitulo-cap07-dos-indicios-do-delito-e-da-forma-dos-julgamentos.mp3',
  ),
  ItemAudiobookDelitosPenas(
    numero: 8,
    id: 'capitulo-08',
    titulo: 'Capítulo 08: Das testemunhas',
    duracaoSegundos: 336,
    duracaoFormatada: '05:36',
    arquivo: 'audiobook-capitulo-cap08-das-testemunhas.mp3',
  ),
  ItemAudiobookDelitosPenas(
    numero: 9,
    id: 'capitulo-09',
    titulo: 'Capítulo 09: Das acusações secretas',
    duracaoSegundos: 264,
    duracaoFormatada: '04:24',
    arquivo: 'audiobook-capitulo-cap09-das-acusacoes-secretas.mp3',
  ),
  ItemAudiobookDelitosPenas(
    numero: 10,
    id: 'capitulo-10',
    titulo: 'Capítulo 10: Dos interrogatórios sugestivos',
    duracaoSegundos: 163,
    duracaoFormatada: '02:43',
    arquivo: 'audiobook-capitulo-cap10-dos-interrogatorios-sugestivos.mp3',
  ),
  ItemAudiobookDelitosPenas(
    numero: 11,
    id: 'capitulo-11',
    titulo: 'Capítulo 11: Dos juramentos',
    duracaoSegundos: 124,
    duracaoFormatada: '02:04',
    arquivo: 'audiobook-capitulo-cap11-dos-juramentos.mp3',
  ),
  ItemAudiobookDelitosPenas(
    numero: 12,
    id: 'capitulo-12',
    titulo: 'Capítulo 12: Da questão ou tortura',
    duracaoSegundos: 895,
    duracaoFormatada: '14:55',
    arquivo: 'audiobook-capitulo-cap12-da-questao-ou-tortura.mp3',
  ),
  ItemAudiobookDelitosPenas(
    numero: 13,
    id: 'capitulo-13',
    titulo: 'Capítulo 13: Da duração do processo e da prescrição',
    duracaoSegundos: 499,
    duracaoFormatada: '08:19',
    arquivo: 'audiobook-capitulo-13-duracao-do-processo-e-da-prescricao.mp3',
  ),
  ItemAudiobookDelitosPenas(
    numero: 14,
    id: 'capitulo-14',
    titulo: 'Capítulo 14: Dos crimes começados, dos cúmplices, da impunidade',
    duracaoSegundos: 288,
    duracaoFormatada: '04:48',
    arquivo: 'audiobook-capitulo-14-crimes-comecados-cumplices-impunidade.mp3',
  ),
  ItemAudiobookDelitosPenas(
    numero: 15,
    id: 'capitulo-15',
    titulo: 'Capítulo 15: Da moderação das penas',
    duracaoSegundos: 364,
    duracaoFormatada: '06:04',
    arquivo: 'audiobook-capitulo-15-moderacao-das-penas.mp3',
  ),
  ItemAudiobookDelitosPenas(
    numero: 16,
    id: 'capitulo-16',
    titulo: 'Capítulo 16: Da pena de morte',
    duracaoSegundos: 1062,
    duracaoFormatada: '17:42',
    arquivo: 'audiobook-capitulo-16-pena-de-morte.mp3',
  ),
  ItemAudiobookDelitosPenas(
    numero: 17,
    id: 'capitulo-17',
    titulo: 'Capítulo 17: Do banimento e das confiscações',
    duracaoSegundos: 216,
    duracaoFormatada: '03:36',
    arquivo: 'audiobook-capitulo-17-banimento-e-confiscacoes.mp3',
  ),
  ItemAudiobookDelitosPenas(
    numero: 18,
    id: 'capitulo-18',
    titulo: 'Capítulo 18: Da infâmia',
    duracaoSegundos: 158,
    duracaoFormatada: '02:38',
    arquivo: 'audiobook-capitulo-18-infamia.mp3',
  ),
  ItemAudiobookDelitosPenas(
    numero: 19,
    id: 'capitulo-19',
    titulo: 'Capítulo 19: Da publicidade e da presteza das penas',
    duracaoSegundos: 308,
    duracaoFormatada: '05:08',
    arquivo: 'audiobook-capitulo-19-publicidade-e-presteza-das-penas.mp3',
  ),
  ItemAudiobookDelitosPenas(
    numero: 20,
    id: 'capitulo-20',
    titulo: 'Capítulo 20: Que o castigo deve ser inevitável, das graças',
    duracaoSegundos: 275,
    duracaoFormatada: '04:35',
    arquivo: 'audiobook-capitulo-20-castigo-inevitavel-gracas.mp3',
  ),
  ItemAudiobookDelitosPenas(
    numero: 21,
    id: 'capitulo-21',
    titulo: 'Capítulo 21: Dos asilos',
    duracaoSegundos: 196,
    duracaoFormatada: '03:16',
    arquivo: 'audiobook-capitulo-21-asilos.mp3',
  ),
  ItemAudiobookDelitosPenas(
    numero: 22,
    id: 'capitulo-22',
    titulo: 'Capítulo 22: Do uso de pôr a cabeça a prêmio',
    duracaoSegundos: 153,
    duracaoFormatada: '02:33',
    arquivo: 'audiobook-capitulo-22-cabeca-a-premio.mp3',
  ),
  ItemAudiobookDelitosPenas(
    numero: 23,
    id: 'capitulo-23',
    titulo: 'Capítulo 23: Que as penas devem ser proporcionadas aos delitos',
    duracaoSegundos: 261,
    duracaoFormatada: '04:21',
    arquivo: 'audiobook-capitulo-23-proporcionadas.mp3',
  ),
  ItemAudiobookDelitosPenas(
    numero: 24,
    id: 'capitulo-24',
    titulo: 'Capítulo 24: Da medida dos delitos',
    duracaoSegundos: 256,
    duracaoFormatada: '04:16',
    arquivo: 'audiobook-capitulo-24-medida.mp3',
  ),
  ItemAudiobookDelitosPenas(
    numero: 25,
    id: 'capitulo-25',
    titulo: 'Capítulo 25: Divisão dos delitos',
    duracaoSegundos: 191,
    duracaoFormatada: '03:11',
    arquivo: 'audiobook-capitulo-25-divisao.mp3',
  ),
  ItemAudiobookDelitosPenas(
    numero: 26,
    id: 'capitulo-26',
    titulo: 'Capítulo 26: Dos crimes de lesa-majestade',
    duracaoSegundos: 53,
    duracaoFormatada: '00:53',
    arquivo: 'audiobook-capitulo-26-lesa-majestade.mp3',
  ),
  ItemAudiobookDelitosPenas(
    numero: 27,
    id: 'capitulo-27',
    titulo: 'Capítulo 27: Dos atentados contra a segurança dos particulares',
    duracaoSegundos: 434,
    duracaoFormatada: '07:14',
    arquivo: 'audiobook-capitulo-27-atentados.mp3',
  ),
  ItemAudiobookDelitosPenas(
    numero: 28,
    id: 'capitulo-28',
    titulo: 'Capítulo 28: Das injúrias',
    duracaoSegundos: 305,
    duracaoFormatada: '05:05',
    arquivo: 'audiobook-capitulo-28-injurias.mp3',
  ),
  ItemAudiobookDelitosPenas(
    numero: 29,
    id: 'capitulo-29',
    titulo: 'Capítulo 29: Dos duelos',
    duracaoSegundos: 122,
    duracaoFormatada: '02:02',
    arquivo: 'audiobook-capitulo-29-duelos.mp3',
  ),
  ItemAudiobookDelitosPenas(
    numero: 30,
    id: 'capitulo-30',
    titulo: 'Capítulo 30: Do roubo',
    duracaoSegundos: 119,
    duracaoFormatada: '01:59',
    arquivo: 'audiobook-capitulo-30-roubo.mp3',
  ),
  ItemAudiobookDelitosPenas(
    numero: 31,
    id: 'capitulo-31',
    titulo: 'Capítulo 31: Do contrabando',
    duracaoSegundos: 160,
    duracaoFormatada: '02:40',
    arquivo: 'audiobook-capitulo-31-contrabando.mp3',
  ),
  ItemAudiobookDelitosPenas(
    numero: 32,
    id: 'capitulo-32',
    titulo: 'Capítulo 32: Das falências',
    duracaoSegundos: 356,
    duracaoFormatada: '05:56',
    arquivo: 'audiobook-capitulo-32-falencias.mp3',
  ),
  ItemAudiobookDelitosPenas(
    numero: 33,
    id: 'capitulo-33',
    titulo: 'Capítulo 33: Dos delitos que perturbam a tranquilidade pública',
    duracaoSegundos: 153,
    duracaoFormatada: '02:33',
    arquivo: 'audiobook-capitulo-33-dos-delitos-que-perturbam-a-tranquilidade-publica.mp3',
  ),
  ItemAudiobookDelitosPenas(
    numero: 34,
    id: 'capitulo-34',
    titulo: 'Capítulo 34: Da ociosidade',
    duracaoSegundos: 105,
    duracaoFormatada: '01:45',
    arquivo: 'audiobook-capitulo-34-da-ociosidade.mp3',
  ),
  ItemAudiobookDelitosPenas(
    numero: 35,
    id: 'capitulo-35',
    titulo: 'Capítulo 35: Do suicídio',
    duracaoSegundos: 420,
    duracaoFormatada: '07:00',
    arquivo: 'audiobook-capitulo-35-do-suicidio.mp3',
  ),
  ItemAudiobookDelitosPenas(
    numero: 36,
    id: 'capitulo-36',
    titulo: 'Capítulo 36: De certos delitos difíceis de constatar',
    duracaoSegundos: 337,
    duracaoFormatada: '05:37',
    arquivo:
        'audiobook-capitulo-36-de-certos-delitos-dificeis-de-constatar.mp3',
  ),
  ItemAudiobookDelitosPenas(
    numero: 37,
    id: 'capitulo-37',
    titulo: 'Capítulo 37: De uma espécie particular de delito',
    duracaoSegundos: 170,
    duracaoFormatada: '02:50',
    arquivo: 'audiobook-capitulo-37-de-uma-especie-particular-de-delito.mp3',
  ),
  ItemAudiobookDelitosPenas(
    numero: 38,
    id: 'capitulo-38',
    titulo: 'Capítulo 38: De algumas fontes gerais de erros e de injustiças na legislação',
    duracaoSegundos: 289,
    duracaoFormatada: '04:49',
    arquivo: 'audiobook-capitulo-38-de-algumas-fontes-gerais-de-erros-e-de-injusticas-na-legislacao.mp3',
  ),
  ItemAudiobookDelitosPenas(
    numero: 39,
    id: 'capitulo-39',
    titulo: 'Capítulo 39: Do espírito de família',
    duracaoSegundos: 426,
    duracaoFormatada: '07:06',
    arquivo: 'audiobook-capitulo-39-do-espirito-de-familia.mp3',
  ),
  ItemAudiobookDelitosPenas(
    numero: 40,
    id: 'capitulo-40',
    titulo: 'Capítulo 40: Do espírito do fisco',
    duracaoSegundos: 269,
    duracaoFormatada: '04:29',
    arquivo: 'audiobook-capitulo-40-do-espirito-do-fisco.mp3',
  ),
  ItemAudiobookDelitosPenas(
    numero: 41,
    id: 'capitulo-41',
    titulo: 'Capítulo 41: Dos meios de prevenir crimes',
    duracaoSegundos: 878,
    duracaoFormatada: '14:38',
    arquivo: 'audiobook-capitulo-41-dos-meios-de-prevenir-crimes.mp3',
  ),
  ItemAudiobookDelitosPenas(
    numero: 42,
    id: 'capitulo-42',
    titulo: 'Capítulo 42: Conclusão',
    duracaoSegundos: 26,
    duracaoFormatada: '00:26',
    arquivo: 'audiobook-capitulo-42-conclusao.mp3',
  ),
  ItemAudiobookDelitosPenas(
    numero: 43,
    id: 'apendice',
    titulo: 'Apêndice',
    duracaoSegundos: 3197,
    duracaoFormatada: '53:17',
    arquivo: 'apendice.mp3',
  ),
];

/// So os 42 capitulos, do 1 ao 42, na ordem.
List<ItemAudiobookDelitosPenas> get capitulosAudiobookDelitosPenas =>
    itensAudiobookDelitosPenas.where((i) => i.ehCapitulo).toList();

/// Item pelo id do catalogo, para a tela imersiva reconhecer a
/// faixa que ja esta tocando ao reabrir pelo miniplayer.
final _itensDelitosPenasPorId = <String, ItemAudiobookDelitosPenas>{
  for (final item in itensAudiobookDelitosPenas) item.id: item,
};

ItemAudiobookDelitosPenas? itemAudiobookDelitosPenasPorId(String id) =>
    _itensDelitosPenasPorId[id];
