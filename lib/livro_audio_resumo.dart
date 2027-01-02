// Catalogo real conferido no R2 aplicativo-midias em 2026-12-20:
// 42 resumos em audiobooks/resumos/<slug>/audiobook-completo.mp3 e
// 25 obras de audiobook do APP.PRIME, com 584 audios catalogados
// capitulo a capitulo e 580 respondendo 200 ou 206. Faltam so 4:
// apresentacao e sumario antigos de O Caso dos Exploradores de
// Cavernas e as secoes 6 e 7 de O que e Direito, todos 404.
// Exploradores entra honesto com a apresentacao narrada embutida
// integral de 10 trechos e 1h 54min na ordem completa do livro,
// sem narrar indice, nunca com o MP3 antigo quebrado nem
// com o resumo de 35 min fingindo ser o audiobook completo.
import 'r2_compartilhado.dart';

/// Capa mini embutida do audiobook, regra 489 de Wesley em
/// 2026-12-23: 25 capas 220px em assets/capas-audiobooks-mini
/// abrem na hora sem rede. Id antigo livro-classico-NNN e
/// slug da obra apontam para o mesmo arquivo.
String capaMiniAssetAudiobook(String idOuSlug) {
  const apelidos = {
    'livro-classico-139': 'a-republica',
    'livro-classico-130': 'o-espirito-das-leis',
    'livro-classico-127': 'o-que-e-direito',
    'livro-classico-128': 'acesso-a-justica',
  };
  final slug = apelidos[idOuSlug] ?? idOuSlug;
  return 'assets/capas-audiobooks-mini/$slug.webp';
}

class ResumoLivroClassico {
  const ResumoLivroClassico(
      this.slug, this.titulo, this.duracao, this.descricao);
  final String slug;
  final String titulo;
  final String duracao;
  final String descricao;
  String get audioUrl =>
      '$r2BaseCompartilhado/audiobooks/resumos/$slug/audiobook-completo.mp3';
}

class AudiobookLivroClassico {
  const AudiobookLivroClassico(this.slug, this.titulo, this.duracao,
      this.capitulos, this.capituloInicial, this.caminhoAudio,
      {this.autor = '', this.descricao = '', this.capaUrl = ''});
  final String slug;
  final String titulo;
  final String duracao;
  final int capitulos;
  final String capituloInicial;

  /// Caminho do primeiro audio no R2. Vazio so em Exploradores,
  /// cujo audio real e o embutido da tela imersiva propria.
  final String caminhoAudio;

  /// Autor, descricao e capa de reserva para obra sem livro
  /// correspondente na Biblioteca nao nascer vazia na tela.
  final String autor;
  final String descricao;
  final String capaUrl;
  String get audioUrl =>
      caminhoAudio.isEmpty ? '' : '$r2BaseCompartilhado$caminhoAudio';
}

const resumosLivrosClassicos = <ResumoLivroClassico>[
  ResumoLivroClassico('1984', '1984', '45 min', 'Resumo completo e aprofundado dos dilemas do totalitarismo, duplipensar e controle estatal.'),
  ResumoLivroClassico('a-arte-da-guerra', 'A Arte da Guerra', '35 min', 'Estratégia militar aplicada ao raciocínio lógico, táticas jurídicas e liderança.'),
  ResumoLivroClassico('a-era-dos-direitos', 'A Era dos Direitos', '30 min', 'A evolução histórica, filosófica e institucional dos Direitos Humanos fundamentais.'),
  ResumoLivroClassico('a-estrada-para-o-carater', 'A Estrada para o Caráter', '32 min', 'Valores morais internos versus virtudes exteriores na construção ética do indivíduo.'),
  ResumoLivroClassico('a-luta-pelo-direito', 'A Luta pelo Direito', '25 min', 'O dever ético e prático de todo cidadão de lutar e defender ativamente seus direitos.'),
  ResumoLivroClassico('a-meta', 'A Meta', '45 min', 'A Teoria das Restrições e processos de melhoria contínua aplicados à resolução de problemas complexos.'),
  ResumoLivroClassico('a-republica', 'A República', '40 min', 'A justiça individual e coletiva, a Cidade Ideal e a célebre alegoria da caverna.'),
  ResumoLivroClassico('a-riqueza-das-nacoes', 'A Riqueza das Nações', '45 min', 'Divisão do trabalho, mercado livre, incentivos econômicos e o papel das leis na prosperidade.'),
  ResumoLivroClassico('a-teoria-das-formas-de-governo', 'A Teoria das Formas de Governo', '35 min', 'Análise comparativa das formas de governo desde os gregos até o constitucionalismo moderno.'),
  ResumoLivroClassico('acesso-a-justica', 'Acesso à Justiça', '25 min', 'As três ondas renovatórias do acesso à ordem jurídica justa e democratização do Judiciário.'),
  ResumoLivroClassico('admiravel-mundo-novo', 'Admirável Mundo Novo', '40 min', 'Distopia sobre controle social tecnológico, perda da individualidade e bioética.'),
  ResumoLivroClassico('as-21-irrefutaveis-leis-da-lideranca', 'As 21 Irrefutáveis Leis da Liderança', '40 min', 'Princípios atemporais de influência, integridade e tomada de decisão estratégica.'),
  ResumoLivroClassico('blink', 'Blink: A Decisão num Piscar de Olhos', '30 min', 'A psicologia da intuição rápida, vieses cognitivos e julgamento sob pressão.'),
  ResumoLivroClassico('comece-pelo-porque', 'Comece pelo Porquê', '35 min', 'O Círculo Dourado: propósito, clareza institucional e capacidade de inspirar pessoas.'),
  ResumoLivroClassico('como-as-democracias-morrem', 'Como as Democracias Morrem', '35 min', 'Erosão democrática por vias legais, limites institucionais e tolerância mútua.'),
  ResumoLivroClassico('comunicacao-nao-violenta', 'Comunicação Não-Violenta', '35 min', 'Resolução consensual de conflitos, mediação, empatia ativa e linguagem assertiva.'),
  ResumoLivroClassico('dos-delitos-e-das-penas', 'Dos Delitos e das Penas', '40 min', 'Marco iluminista que fundou o Direito Penal humanitário e a proporcionalidade das sanções.'),
  ResumoLivroClassico('eles-os-juizes-vistos-por-nos-os-advogados', 'Eles, os Juízes, Vistos por Nós, os Advogados', '35 min', 'A relação ética entre a advocacia e a magistratura com elegância e sabedoria forense.'),
  ResumoLivroClassico('etica-a-nicomaco', 'Ética a Nicômaco', '35 min', 'Virtude moral, justa medida, prudência (phronesis) e busca da felicidade autêntica.'),
  ResumoLivroClassico('filosofia-do-direito', 'Filosofia do Direito', '35 min', 'Conceitos fundamentais da essência do Direito, moralidade, eticidade e Estado.'),
  ResumoLivroClassico('introducao-ao-estudo-do-direito', 'Introdução ao Estudo do Direito', '30 min', 'Zetética e dogmática jurídica, teoria da norma e fontes de validade do ordenamento.'),
  ResumoLivroClassico('justica', 'Justiça: O que é fazer a coisa certa', '35 min', 'Dilemas morais fundamentais: utilitarismo, libertarianismo, imperativo categórico e bem comum.'),
  ResumoLivroClassico('licoes-preliminares-de-direito', 'Lições Preliminares de Direito', '45 min', 'A Teoria Tridimensional do Direito (Fato, Valor e Norma) e metodologia jurídica.'),
  ResumoLivroClassico('o-advogado-do-diabo', 'O Advogado do Diabo', '35 min', 'Investigação forense rigorosa, dilemas de consciência, verdade material e santidade.'),
  ResumoLivroClassico('o-caso-dos-exploradores-de-cavernas', 'O Caso dos Exploradores de Cavernas', '35 min', 'Julgamento simulado de Harvard confrontando Direito Natural, Positivismo e Realismo Jurídico.'),
  ResumoLivroClassico('o-caso-dos-irmaos-naves', 'O Caso dos Irmãos Naves', '40 min', 'O maior erro judiciário da história brasileira e o papel inegociável do devido processo legal.'),
  ResumoLivroClassico('o-contrato-social', 'O Contrato Social', '45 min', 'Vontade geral, soberania popular, liberdade civil e a legitimidade do pacto político.'),
  ResumoLivroClassico('o-espirito-das-leis', 'O Espírito das Leis', '45 min', 'A teoria da separação dos poderes (Executivo, Legislativo e Judiciário) e freios e contrapesos.'),
  ResumoLivroClassico('o-futuro-da-democracia', 'O Futuro da Democracia', '30 min', 'As promessas não cumpridas da democracia e os desafios da representação política.'),
  ResumoLivroClassico('o-leviata', 'O Leviatã', '45 min', 'Estado de natureza, contrato de submissão, segurança jurídica e a soberania do poder público.'),
  ResumoLivroClassico('o-monge-e-o-executivo', 'O Monge e o Executivo', '35 min', 'Liderança servidora, inteligência emocional e construção de confiança e autoridade legítima.'),
  ResumoLivroClassico('o-mundo-assombrado-pelos-demonios', 'O Mundo Assombrado pelos Demônios', '45 min', 'O método científico como vela no escuro, combate a pseudociências e pensamento crítico.'),
  ResumoLivroClassico('o-mundo-de-sofia', 'O Mundo de Sofia', '50 min', 'Viagem panorâmica pelos 3.000 anos da história do pensamento filosófico ocidental.'),
  ResumoLivroClassico('o-principe', 'O Príncipe', '45 min', 'Realismo político puro: virtù, fortuna e a conservação do poder no Estado moderno.'),
  ResumoLivroClassico('o-processo', 'O Processo', '35 min', 'O pesadelo burocrático, a alienação do réu e a crítica contundente ao formalismo opressor.'),
  ResumoLivroClassico('o-que-e-direito', 'O que é Direito', '25 min', 'Dialética jurídica, crítica sociológica e a libertação do Direito das amarras meramente estatais.'),
  ResumoLivroClassico('o-ultimo-dia-de-um-condenado', 'O Último Dia de um Condenado', '45 min', 'Manifesto visceral contra a pena de morte e a desumanização institucional no sistema carcerário.'),
  ResumoLivroClassico('os-7-habitos-das-pessoas-altamente-eficazes', 'Os 7 Hábitos das Pessoas Altamente Eficazes', '35 min', 'Proatividade, foco no que importa, sinergia e liderança pessoal fundamentada em princípios.'),
  ResumoLivroClassico('sobre-a-liberdade', 'Sobre a Liberdade', '30 min', 'O princípio do dano, liberdade de expressão irrestrita e os limites do poder sobre o indivíduo.'),
  ResumoLivroClassico('teoria-pura-do-direito', 'Teoria Pura do Direito', '35 min', 'Pirâmide de Kelsen, norma fundamental hipotética e a depuração científica do positivismo.'),
  ResumoLivroClassico('vigiar-e-punir', 'Vigiar e Punir', '35 min', 'O Panóptico, a disciplina dos corpos, microfísica do poder e o surgimento da prisão moderna.'),
  ResumoLivroClassico('virando-a-propria-mesa', 'Virando a Própria Mesa', '35 min', 'Gestão revolucionária, autonomia corporativa, transparência radical e quebra de dogmas empresariais.'),
];

const audiobooksLivrosClassicos = <AudiobookLivroClassico>[
  AudiobookLivroClassico('dos-delitos-e-das-penas', 'Dos Delitos e das Penas', '4h 37min', 42, 'Apresentação da Obra', '/audiobooks/dos-delitos-e-das-penas/apresentacao.mp3'),
  AudiobookLivroClassico('o-caso-dos-exploradores-de-cavernas', 'O Caso dos Exploradores de Cavernas', '1h 54min', 10, 'Trecho 1 · Capa', '', autor: 'Lon L. Fuller', descricao: 'Obra integral narrada em 10 trechos na ordem completa do livro: capa, esta edição, apresentação de Célio Egídio, os cinco votos, pós-escrito e notas, sem narrar índice nem páginas de referência.', capaUrl: '$r2BaseCompartilhado/audiobooks/o-caso-dos-exploradores-de-cavernas/capa-do-livro.jpg'),
  AudiobookLivroClassico('etica-a-nicomaco', 'Ética a Nicômaco', '9h 27min', 12, 'Apresentação da Obra', '/audiobooks/etica-a-nicomaco/intro.mp3'),
  AudiobookLivroClassico('o-contrato-social', 'O Contrato Social', '4h 10min', 48, 'Capítulo 01 — Livro 1 - Capitulo I: Assunto deste primeiro livro', '/audiobooks/o-contrato-social/capitulo-01/audiobook-capitulo-01.mp3'),
  AudiobookLivroClassico('o-leviata', 'O Leviatã', '23h 38min', 49, 'Capítulo 01 — Introdução', '/audiobooks/o-leviata/capitulo-01/audiobook-capitulo-01.mp3'),
  AudiobookLivroClassico('a-republica', 'A República', '13h 37min', 10, 'Apresentação da Obra', '/audiobooks/a-republica/intro.mp3'),
  AudiobookLivroClassico('o-espirito-das-leis', 'O Espírito das Leis', '23h 48min', 33, 'Apresentação da Obra', '/audiobooks/o-espirito-das-leis/intro.mp3'),
  AudiobookLivroClassico('o-que-e-direito', 'O que é Direito (Primeiros Passos)', '3h 08min', 9, 'Apresentação da Obra', '/audiobooks/o-que-e-direito/intro.mp3'),
  AudiobookLivroClassico('acesso-a-justica', 'Acesso à Justiça', '3h 32min', 8, 'Apresentação da Obra', '/audiobooks/acesso-a-justica/intro.mp3'),
  AudiobookLivroClassico('justica-o-que-e-fazer-a-coisa-certa', 'Justiça: O que é fazer a coisa certa', '10h 55min', 12, 'Apresentação da Obra', '/audiobooks/justica-o-que-e-fazer-a-coisa-certa/intro.mp3'),
  AudiobookLivroClassico('introducao-ao-estudo-do-direito', 'Introdução ao Estudo do Direito', '22h 52min', 10, 'Apresentação da Obra', '/audiobooks/introducao-ao-estudo-do-direito/intro.mp3'),
  AudiobookLivroClassico('vigiar-e-punir', 'Vigiar e Punir', '17h 26min', 13, 'Apresentação da Obra', '/audiobooks/vigiar-e-punir/intro.mp3'),
  AudiobookLivroClassico('sobre-a-liberdade', 'Sobre a Liberdade', '5h 58min', 8, 'Apresentação da Obra', '/audiobooks/sobre-a-liberdade/intro.mp3'),
  AudiobookLivroClassico('o-processo', 'O Processo', '8h 22min', 12, 'Apresentação da Obra', '/audiobooks/o-processo/intro.mp3'),
  AudiobookLivroClassico('crime-e-castigo', 'Crime e Castigo', '27h 18min', 42, 'Apresentação da Obra', '/audiobooks/crime-e-castigo/intro.mp3', autor: 'Fiódor Dostoiévski', capaUrl: '$r2BaseCompartilhado/capas/audiobooks/crime-e-castigo-editora34.webp'),
  AudiobookLivroClassico('direito-penal-do-equilibrio', 'Direito Penal do Equilíbrio', '7h 49min', 11, 'Apresentação da Obra', '/audiobooks/direito-penal-do-equilibrio/intro.mp3'),
  AudiobookLivroClassico('eles-os-juizes-vistos-por-nos-os-advogados', 'Eles, os Juízes, Vistos por Nós, os Advogados', '2h 53min', 17, 'Apresentação da Obra', '/audiobooks/eles-os-juizes-vistos-por-nos-os-advogados/intro.mp3'),
  AudiobookLivroClassico('1984', '1984', '12h 10min', 26, 'Apresentação da Obra', '/audiobooks/1984/intro.mp3', autor: 'George Orwell', descricao: 'Winston Smith vive sob a vigilância constante do Grande Irmão num regime totalitário onde pensar por conta própria é o pior dos crimes.'),
  AudiobookLivroClassico('50-discursos-que-marcaram-o-mundo-moderno', '50 Discursos que Marcaram o Mundo Moderno', '10h 22min', 53, 'Apresentação da Obra', '/audiobooks/50-discursos-que-marcaram-o-mundo-moderno/intro.mp3', autor: 'Andrew Burnet', descricao: 'Coletânea dos discursos mais impactantes do século XX e do início do século XXI, com o contexto histórico de cada um.', capaUrl: '$r2BaseCompartilhado/capas/audiobooks/50-discursos-lpm.webp'),
  AudiobookLivroClassico('como-as-democracias-morrem', 'Como as Democracias Morrem', '8h 59min', 13, 'Apresentação da Obra', '/audiobooks/como-as-democracias-morrem/intro.mp3', autor: 'Steven Levitsky e Daniel Ziblatt', descricao: 'Dois professores de Harvard mostram como as democracias de hoje são corroídas por dentro, pela eleição de líderes autoritários.'),
  AudiobookLivroClassico('a-revolucao-dos-bichos', 'A Revolução dos Bichos', '3h 12min', 12, 'Apresentação da Obra', '/audiobooks/a-revolucao-dos-bichos/intro.mp3', autor: 'George Orwell', descricao: 'A célebre sátira de Orwell sobre os riscos da tirania, a manipulação das leis e o fim das garantias sob regimes autoritários.', capaUrl: '$r2BaseCompartilhado/audiobooks/a-revolucao-dos-bichos/imagens-de-cena/capitulo-01.png'),
  AudiobookLivroClassico('o-monge-e-o-executivo', 'O Monge e o Executivo', '4h 34min', 11, 'Apresentação da Obra', '/audiobooks/o-monge-e-o-executivo/intro.mp3', autor: 'James C. Hunter', descricao: 'Clássico sobre liderança servidora e autoridade fundada no respeito, ambientado num mosteiro beneditino.'),
  AudiobookLivroClassico('o-mundo-assombrado-pelos-demonios', 'O Mundo Assombrado pelos Demônios', '17h 35min', 28, 'Apresentação da Obra', '/audiobooks/o-mundo-assombrado-pelos-demonios/intro.mp3', autor: 'Carl Sagan', descricao: 'Manifesto pelo pensamento crítico e pelo ceticismo, com ferramentas para separar prova de superstição.'),
  AudiobookLivroClassico('o-mundo-de-sofia', 'O Mundo de Sofia', '19h 03min', 37, 'Apresentação da Obra', '/audiobooks/o-mundo-de-sofia/intro.mp3', autor: 'Jostein Gaarder', descricao: 'Às vésperas dos 15 anos, Sofia recebe cartas misteriosas e entra num curso fascinante sobre a história do pensamento ocidental.', capaUrl: '$r2BaseCompartilhado/audiobooks/o-mundo-de-sofia/capa-do-livro.jpg'),
  AudiobookLivroClassico('o-ultimo-dia-de-um-condenado', 'O Último Dia de um Condenado', '2h 35min', 50, 'Capítulo 01', '/audiobooks/o-ultimo-dia-de-um-condenado/capitulo-01/audiobook-capitulo-01.mp3', autor: 'Victor Hugo', descricao: 'O diário de um homem que aguarda a hora da execução, manifesto de Victor Hugo contra a pena de morte.'),
];

const _aliasesSlugLivro = <String, String>{
  'justica-o-que-e-fazer-a-coisa-certa': 'justica',
  'o-que-e-direito-primeiros-passos': 'o-que-e-direito',
  'manual-definitivo-para-entender-a-filosofia-do-direito':
      'filosofia-do-direito',
  'o-manual-definitivo-para-entender-a-filosofia-do-direito':
      'filosofia-do-direito',
};

// Expressoes regulares uma vez so, regra 704: recriar por
// livro e por parte do caminho pesava na montagem do indice
// e em qualquer varredura do catalogo.
final _reNaoSlug = RegExp(r'[^a-z0-9]+');
final _rePontasSlug = RegExp(r'^-+|-+$');
final _reExtensaoArquivo = RegExp(r'\.(pdf|webp|jpg|jpeg|png)$');
final _reReservaClassico = RegExp(r'^reserva-classico-');
final _reJaSlug = RegExp(r'^[a-z0-9]+(-[a-z0-9]+)*$');
final _slugsConhecidos = <String>{
  for (final r in resumosLivrosClassicos) r.slug,
  for (final a in audiobooksLivrosClassicos) a.slug,
};

String slugLivroClassico(String valor) {
  var texto = valor.toLowerCase();
  const acentos = {
    'á': 'a', 'à': 'a', 'â': 'a', 'ã': 'a', 'ä': 'a',
    'é': 'e', 'è': 'e', 'ê': 'e', 'ë': 'e',
    'í': 'i', 'ì': 'i', 'î': 'i', 'ï': 'i',
    'ó': 'o', 'ò': 'o', 'ô': 'o', 'õ': 'o', 'ö': 'o',
    'ú': 'u', 'ù': 'u', 'û': 'u', 'ü': 'u',
    'ç': 'c', 'ñ': 'n',
  };
  acentos.forEach((k, v) => texto = texto.replaceAll(k, v));
  texto = texto
      .replaceAll(_reNaoSlug, '-')
      .replaceAll(_rePontasSlug, '');
  return _aliasesSlugLivro[texto] ?? texto;
}

/// Slug vindo do PDF, da capa ou do id da reserva. Titulo so entra
/// como reserva, porque titulo de banco pode vir com subtitulo.
String slugDoLivroBiblioteca({
  required String titulo,
  String id = '',
  String pdf = '',
  String capa = '',
}) {
  for (final fonte in [pdf, capa, id]) {
    final limpa = fonte.split('?').first;
    final partes = limpa.split('/').where((p) => p.isNotEmpty).toList();
    for (var i = partes.length - 1; i >= 0; i--) {
      var parte = partes[i]
          .replaceAll(_reExtensaoArquivo, '')
          .replaceFirst(_reReservaClassico, '');
      if (parte == 'claro' || parte == 'escuro' || parte == 'classicos') {
        continue;
      }
      // Caminho rapido regra 704: parte do caminho ja em
      // formato slug nao precisa slugificar de novo, so
      // conferir conhecido e apelido. Mesmo resultado.
      final baixa = parte.toLowerCase();
      final apelido = _aliasesSlugLivro[baixa];
      if (apelido != null && _slugsConhecidos.contains(apelido)) {
        return apelido;
      }
      if (_slugsConhecidos.contains(baixa)) return baixa;
      if (_reJaSlug.hasMatch(baixa)) continue;
      final slug = slugLivroClassico(parte);
      if (_slugsConhecidos.contains(slug)) {
        return slug;
      }
    }
  }
  return slugLivroClassico(titulo);
}

ResumoLivroClassico? resumoDoLivroClassico(String slug) {
  final alvo = _aliasesSlugLivro[slug] ?? slug;
  return resumosLivrosClassicos.where((r) => r.slug == alvo).firstOrNull;
}

AudiobookLivroClassico? audiobookDoLivroClassico(String slug) {
  final direto =
      audiobooksLivrosClassicos.where((a) => a.slug == slug).firstOrNull;
  if (direto != null) return direto;
  // Justica e O que e Direito tem slug curto no resumo e slug
  // longo no audiobook. O alias resolve os dois sentidos.
  for (final alias in _aliasesSlugLivro.entries) {
    if (alias.value == slug) {
      final achado = audiobooksLivrosClassicos
          .where((a) => a.slug == alias.key)
          .firstOrNull;
      if (achado != null) return achado;
    }
  }
  return null;
}

/// Progresso guardado dos Exploradores mapeado para a ordem sem
/// o trecho Indice, regra 459 de Wesley em 2026-12-23 (pedida como 452, numero ja ocupado no AGENTS.md): indice, sumario e paginas de referencia nunca sao narrados em audiobook nenhum; narra so capa, esta edicao, apresentacao, prefacio, conteudo, apendice e notas.
/// Ordem 1 era a lista antiga de 7 trechos e somava 4; ordem 2
/// era a de 11 trechos com Indice no indice 2; ordem 3 e a atual
/// de 10 trechos. Quem parou no Indice cai na Apresentacao do
/// inicio, com posicao zerada, e quem estava depois desce um.
({int capitulo, bool zerarPosicao}) mapearProgressoExploradoresSemIndice(
  int salvo,
  int ordemVersao,
) {
  var indice = salvo;
  if (ordemVersao < 2 && indice > 0) indice += 4;
  if (ordemVersao < 3) {
    if (indice == 2) return (capitulo: 2, zerarPosicao: true);
    if (indice > 2) indice -= 1;
  }
  return (capitulo: indice, zerarPosicao: false);
}
