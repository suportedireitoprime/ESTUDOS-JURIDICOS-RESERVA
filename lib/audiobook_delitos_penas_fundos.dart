// Fundos de capitulo de Dos Delitos e das Penas, ordem de Mason
// em 2026-12-20: cada capitulo tem imagens proprias representando
// o fundo e o momento, um monte por capitulo sem problema, e as
// imagens sobem para o R2, nao embutidas na build. Sao 42
// capitulos e 3 momentos por capitulo, abertura, virada e
// fechamento, total 126 imagens 900 por 1200 em WebP com degrade
// preto gravado em cima e embaixo, no bucket aplicativo-midias em
// audiobooks/dos-delitos-e-das-penas/fundos. A tela imersiva troca
// o fundo pelo capitulo aberto e pelo terco do audio, com a capa
// real da obra como reserva honesta enquanto uma imagem nao
// responder, nunca buraco vazio nem imagem de outro capitulo.
import 'r2_compartilhado.dart';

/// Capitulos da obra na ordem do audiobook, Introducao, os 40
/// capitulos e a Conclusao, total 42.
const capitulosDelitosPenas = <String>[
  'Introdução',
  'Origens das penas. Direito de punir',
  'Consequências',
  'Interpretação das leis',
  'Obscuridade das leis',
  'Da captura',
  'Indícios e formas de julgamento',
  'Dos testemunhos',
  'Acusações secretas',
  'Interrogatórios sugestivos, depoimentos',
  'Dos juramentos',
  'Da tortura',
  'Processos e prescrição',
  'Tentativas, cúmplices, impunidade',
  'A suavidade das penas',
  'Da pena de morte',
  'Banimentos e confiscos',
  'Infâmia',
  'Rapidez da pena',
  'Certeza e infalibilidade das penas. Indultos',
  'Asilos',
  'Das cabeças postas a prêmio',
  'Proporcionalidade entre delitos e penas',
  'Medida das penas',
  'Divisões dos delitos',
  'Delitos de lesa-majestade',
  'Delitos contra a segurança de particulares. Violência',
  'Injúria',
  'Dos duelos',
  'Furtos',
  'Contrabando',
  'Os endividados',
  'Da tranquilidade pública',
  'Sobre o ócio político',
  'Suicídio e os foragidos',
  'Delitos de difícil comprovação',
  'Sobre um gênero particular de delito',
  'Fontes de enganos e injustiças na legislação',
  'Do espírito de família',
  'Do fisco',
  'Como se previnem os delitos',
  'Conclusão',
];

const momentosFundoDelitosPenas = 3;

/// URL do fundo de um momento do capitulo no R2. Capitulo de 1 a
/// 42 e momento de 1 a 3, abertura, virada e fechamento.
String urlFundoDelitosPenas(int capitulo, int momento) {
  final c = capitulo.clamp(1, capitulosDelitosPenas.length);
  final m = momento.clamp(1, momentosFundoDelitosPenas);
  final cc = c.toString().padLeft(2, '0');
  return '$r2BaseCompartilhado/audiobooks/dos-delitos-e-das-penas/'
      'fundos/capitulo-$cc-momento-$m.webp';
}

/// Todas as URLs de fundo da obra, 126, para precache e trava.
List<String> urlsFundosDelitosPenas() => [
  for (var c = 1; c <= capitulosDelitosPenas.length; c++)
    for (var m = 1; m <= momentosFundoDelitosPenas; m++)
      urlFundoDelitosPenas(c, m),
];

/// Partes da obra fora dos 42 capitulos, cada uma com cena
/// propria de 3 momentos, piloto aprovado por Wesley em
/// 2026-12-23: apresentacao, as 3 frentes e o apendice tem 15
/// cenas premium em fundos/cenas-piloto no R2. O sumario saiu da
/// rotacao na mesma data, regra 459 de Wesley em 2026-12-23 (pedida como 452, numero ja ocupado no AGENTS.md): indice, sumario e paginas de referencia nunca sao narrados em audiobook nenhum; narra so capa, esta edicao, apresentacao, prefacio, conteudo, apendice e notas;
/// as imagens dele ficam no R2 ate a conferencia no preview.
const partesFundoDelitosPenas = <String>[
  'apresentacao-do-livro',
  'frente-apresentacao',
  'frente-biografia',
  'frente-prefacio',
  'apendice',
];

/// URL do fundo de uma parte fora dos capitulos, pelo id do
/// catalogo. Id desconhecido volta vazio e quem chama usa o
/// fundo do capitulo, nunca imagem inventada.
String urlFundoParteDelitosPenas(String itemId, int momento) {
  if (!partesFundoDelitosPenas.contains(itemId)) return '';
  final m = momento.clamp(1, momentosFundoDelitosPenas);
  return '$r2BaseCompartilhado/audiobooks/dos-delitos-e-das-penas/'
      'fundos/cenas-piloto/$itemId-momento-$m.webp';
}

/// Todas as URLs das partes, 15, para precache e trava.
List<String> urlsFundosPartesDelitosPenas() => [
  for (final parte in partesFundoDelitosPenas)
    for (var m = 1; m <= momentosFundoDelitosPenas; m++)
      urlFundoParteDelitosPenas(parte, m),
];
