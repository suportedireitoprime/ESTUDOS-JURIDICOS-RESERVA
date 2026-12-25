/// Palavra-chave grande do ramo sem repetir o titulo, correcao
/// de Mason em 2026-12-19 a partir do print do Art. 5 do CP:
/// a pilula dizia Nao confunda e logo abaixo, em azul grande,
/// vinha NAO CONFUNDA de novo; o mesmo acontecia em Paragrafos,
/// incisos e desdobramentos. A causa era dupla: titulo generico
/// fora do mapa de derivacao caia no retorno titulo em caixa
/// alta, e conteudo curado antigo gravava a mesma palavra do
/// titulo. Esta funcao e a fonte unica da tela, do diagrama, do
/// aprofundamento e do PDF: titulo generico ganha chamada
/// diferente, palavra curada de verdade continua, e ramo sem
/// palavra distinta nao mostra linha repetida, so titulo e
/// resumo, sem inventar fato juridico.
library;

String _textoPalavraChave(Object? valor) => valor?.toString().trim() ?? '';

/// Chave de comparacao sem caixa, sem acento e sem pontuacao,
/// para Nao confunda e NAO CONFUNDA serem a mesma coisa.
String chaveTextoMapaPalavraChave(String texto) {
  const acentos = <String, String>{
    'à': 'a', 'á': 'a', 'â': 'a', 'ã': 'a', 'ä': 'a',
    'è': 'e', 'é': 'e', 'ê': 'e', 'ë': 'e',
    'ì': 'i', 'í': 'i', 'î': 'i', 'ï': 'i',
    'ò': 'o', 'ó': 'o', 'ô': 'o', 'õ': 'o', 'ö': 'o',
    'ù': 'u', 'ú': 'u', 'û': 'u', 'ü': 'u',
    'ç': 'c', 'ñ': 'n',
  };
  final semAcento = texto
      .toLowerCase()
      .split('')
      .map((letra) => acentos[letra] ?? letra)
      .join();
  return semAcento.replaceAll(RegExp(r'[^a-z0-9]+'), ' ').trim();
}

/// Chamada diferente para titulo generico de ramo. Nunca e o
/// proprio titulo nem pedaco dele: e o papel daquele ramo no
/// mapa, para a pessoa bater o olho e saber o que vem.
const _chamadaGenericaRamo = <String, String>{
  'regra do caput': 'IDEIA CENTRAL',
  'regra central': 'IDEIA CENTRAL',
  'a regra em duas frases': 'IDEIA CENTRAL',
  'lista do artigo': 'ELEMENTOS',
  'paragrafos incisos e desdobramentos': 'DETALHES',
  'paragrafos e desdobramentos': 'DETALHES',
  'lista e desdobramentos': 'DETALHES',
  'como ler este artigo': 'ROTA DE LEITURA',
  'nao confunda': 'ERRO COMUM',
  'pegadinhas da banca': 'ARMADILHA',
  'pegadinha da banca': 'ARMADILHA',
  'destaques para memorizar': 'MEMORIZE',
  'rota de decisao': 'SIM OU NÃO',
  'ligacoes e organizacao': 'CONEXÕES',
  'ligacao com outro artigo': 'OUTRO ARTIGO',
  'revisao ativa': 'TESTE-SE',
  'palavras chave do mapa': 'TERMOS',
  'atencao': 'CUIDADO',
  'localizacao': 'CONTEXTO',
  'pena prevista': 'SANÇÃO',
  'ajustes excecoes e efeitos': 'CONSEQUÊNCIAS',
  'exemplo pratico': 'NA PRÁTICA',
  'dispositivo revogado': 'FORA DE VIGOR',
  'dispositivo vetado': 'NÃO ENTROU',
  'o que e': 'CONCEITO',
  'consequencias juridicas': 'EFEITOS',
  'tipo penal': 'CONDUTA',
  'consumacao': 'RESULTADO',
  'tentativa': 'NÃO CONSUMOU',
};

/// A palavra gravada so repete o titulo quando toda palavra
/// dela ja esta no titulo, igual ou no singular: REGRA em
/// Regra do caput, LISTA em Lista do artigo, LIGACAO em
/// Ligacao com outro artigo, PEGADINHA em Pegadinhas da banca,
/// COMO LER em Como ler este artigo. Palavra curada de
/// verdade, como PRIVATIVO em Regra central do Art. 1 do
/// Estatuto da OAB ou SO O HABEAS CORPUS em Pegadinha da
/// banca, nao repete nada e continua sendo a chamada.
bool _palavraRepeteTitulo(String chavePronta, String chaveTitulo) {
  String singular(String palavra) =>
      palavra.length > 3 && palavra.endsWith('s')
      ? palavra.substring(0, palavra.length - 1)
      : palavra;
  final palavrasTitulo = chaveTitulo.split(' ').map(singular).toSet();
  return chavePronta
      .split(' ')
      .every((palavra) => palavrasTitulo.contains(singular(palavra)));
}

/// Palavra grande exibida no ramo, na folha de detalhe e no
/// PDF. Vazia significa nao mostrar a linha: titulo e resumo
/// ja dizem tudo e repetir o titulo em azul nao ajuda.
/// Titulo generico so ganha a chamada diferente quando nao ha
/// palavra curada ou a gravada so repete o titulo. A ordem
/// antiga punha a generica na frente sempre e escondia a
/// palavra curada dos artigos principais atras de IDEIA
/// CENTRAL, ARMADILHA e OUTRO ARTIGO, defeito da build 159.
String palavraChaveRamoMapa(Map<String, dynamic> ramo) {
  final titulo = _textoPalavraChave(ramo['titulo'])
      .replaceAll(RegExp(r', parte \d+$'), '')
      .trim();
  final chaveTitulo = chaveTextoMapaPalavraChave(titulo);
  final generica = _chamadaGenericaRamo[chaveTitulo];
  final pronta = _textoPalavraChave(ramo['palavra_chave']);
  final chavePronta = chaveTextoMapaPalavraChave(pronta);
  // Palavra curada vence, salvo repeticao do titulo. Em titulo
  // de conteudo so a repeticao inteira sai; em titulo generico
  // tambem sai a que so repete pedaco dele, como REGRA ou
  // LISTA, e entra a chamada diferente.
  if (pronta.isNotEmpty &&
      chavePronta.isNotEmpty &&
      chavePronta != chaveTitulo &&
      (generica == null || !_palavraRepeteTitulo(chavePronta, chaveTitulo))) {
    return pronta;
  }
  if (generica != null) return generica;
  return '';
}
