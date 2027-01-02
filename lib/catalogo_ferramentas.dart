import 'package:material_ui/material_ui.dart';

import 'ordem_aleatoria_abertura.dart';

/// Catalogo unico de Ferramentas: id estavel, rotulo, descricao,
/// cor e icone num lugar so. Tela de Ferramentas e carrossel do
/// Inicio consomem esta lista, entao nao divergem mais em silencio.
///
/// Rotulo e descricao tem forma curta, do carrossel, e longa, da
/// tela. Cor e icone da tela so entram quando hoje sao diferentes
/// dos do carrossel, para esta fatia nao mudar o visual aprovado.
/// Unificar cor e icone numa forma so e decisao visual de Mason.
/// Regra 665, ordem de Wesley em 2026-12-29: Ferramentas
/// escondida do menu desktop, das buscas, de Todas as funcoes
/// e dos tutoriais ate ele editar e melhorar a area.
/// Regra 677, ordem de Wesley em 2026-12-30: so o carrossel
/// de Ferramentas do Inicio voltou, como era antes da 665,
/// no celular e no desktop. Esta chave segue falsa porque
/// menu, busca e tutorial continuam escondidos. Funcao, tela,
/// rota /ferramentas e catalogo de 8 itens vivos por dentro.
/// Regra 678, ordem de Wesley em 2026-12-30 pelos prints da
/// build 185: Desktop escondido da interface, card fora do
/// carrossel e da tela de Ferramentas em qualquer largura,
/// 7 visiveis no celular e no desktop. Catalogo, tela, cena,
/// destino e rota /desktop vivos por dentro para voltar.
const ferramentasVisivelEstudos = false;

class FerramentaCatalogo {
  const FerramentaCatalogo({
    required this.id,
    required this.label,
    required this.labelCurto,
    required this.desc,
    required this.descCurta,
    required this.cor,
    required this.icone,
    this.corTela,
    this.iconeTela,
  });

  final String id;
  final String label;
  final String labelCurto;
  final String desc;
  final String descCurta;
  final Color cor;
  final IconData icone;
  final Color? corTela;
  final IconData? iconeTela;

  Color get corNaTela => corTela ?? cor;
  IconData get iconeNaTela => iconeTela ?? icone;
}

/// Ordem atual, 8 funcoes: Dicionario, Noticias, Boletins,
/// Radar Juridico, Tematica, Blog, Locais Juridicos e Desktop,
/// sem repetir rodape nem Aprenda do seu jeito. Desktop entrou
/// por ultimo em 2026-12-19, para a pessoa saber que tambem
/// pode estudar no computador, tudo sincronizado. Chat Juridico
/// saiu de Ferramentas em 2026-12-19, ele ja mora ao lado do
/// Professor no Inicio. Radar Juridico entrou em 2026-12-23,
/// ordem de Wesley, depois de Boletins porque e a mesma fonte
/// do boletim de leis, resenha diaria oficial. Horus e Offline
/// sairam de Ferramentas em 2026-12-23, ordem de Wesley pelo
/// print: Horus continua na fileira do Inicio, na busca, na
/// rota e nas Funcoes Admin, e Offline mora no menu lateral
/// esquerdo, regra 534.
const catalogoFerramentas = <FerramentaCatalogo>[
  FerramentaCatalogo(
    id: 'dicionario',
    label: 'Dicionário Jurídico',
    labelCurto: 'Dicionário',
    desc: 'Termos e conceitos do Direito',
    descCurta: 'Termos',
    cor: Color(0xFF2196FF),
    icone: Icons.menu_book_outlined,
  ),
  FerramentaCatalogo(
    id: 'documentos',
    label: 'Documentos Prontos',
    labelCurto: 'Documentos',
    desc: 'Petições, Contratos e mais',
    descCurta: 'Petições',
    cor: Color(0xFFF59E0B),
    icone: Icons.folder_open_outlined,
  ),
  FerramentaCatalogo(
    id: 'noticias',
    label: 'Notícias',
    labelCurto: 'Notícias',
    desc: 'Notícias jurídicas e atualizações',
    descCurta: 'Do dia',
    cor: Color(0xFFFF2E63),
    corTela: Color(0xFFFF4081),
    icone: Icons.newspaper_outlined,
  ),
  FerramentaCatalogo(
    id: 'boletins',
    label: 'Boletins Jurídicos',
    labelCurto: 'Boletins',
    desc: 'Vídeo diário com as normas quentes',
    descCurta: 'Normas novas',
    cor: Color(0xFFFF3B30),
    icone: Icons.movie_creation_outlined,
    iconeTela: Icons.movie_outlined,
  ),
  FerramentaCatalogo(
    id: 'radar-juridico',
    label: 'Radar Jurídico',
    labelCurto: 'Radar Jurídico',
    desc: 'Leis novas publicadas no Diário Oficial',
    descCurta: 'Leis novas',
    cor: Color(0xFFFF9100),
    icone: Icons.radar_outlined,
  ),
  FerramentaCatalogo(
    id: 'tematica',
    label: 'Temática',
    labelCurto: 'Temática',
    desc: 'Filmes e séries jurídicas, quero ver e já vi',
    descCurta: 'Filmes e séries',
    cor: Color(0xFFFF1744),
    // Cinema, nao filme generico: Boletins ja usa claquete e a
    // cena da Tematica e pipoca de cinema, sem repetir.
    icone: Icons.theaters_outlined,
    iconeTela: Icons.local_movies_outlined,
  ),
  FerramentaCatalogo(
    id: 'blog',
    label: 'Blog Jurídico',
    labelCurto: 'Blog',
    desc: 'Artigos e análises completas sobre o Direito',
    descCurta: 'Artigos',
    cor: Color(0xFFFF4081),
    corTela: Color(0xFFFF2E63),
    icone: Icons.description_outlined,
    iconeTela: Icons.article_outlined,
  ),
  FerramentaCatalogo(
    id: 'locais-juridicos',
    label: 'Locais Jurídicos',
    labelCurto: 'Locais Jurídicos',
    desc: 'Fóruns, bibliotecas e delegacias perto de você',
    descCurta: 'Perto de você',
    cor: Color(0xFF00E676),
    icone: Icons.place_outlined,
  ),
  FerramentaCatalogo(
    id: 'desktop',
    label: 'Versão Desktop',
    labelCurto: 'Desktop',
    desc: 'Estude no computador com tudo sincronizado',
    descCurta: 'No computador',
    cor: Color(0xFF651FFF),
    icone: Icons.monitor_outlined,
  ),
];

/// Regra 678: Desktop fora da interface em qualquer largura,
/// ordem de Wesley em 2026-12-30. Antes, ordem de 2026-12-21,
/// ele so sumia a partir de 1024 e o celular mantinha os 8.
/// Agora ficam 7 visiveis no celular e no desktop, e o item
/// segue no catalogo para voltar sem recriar nada.
List<FerramentaCatalogo> ferramentasVisiveis(double largura) => [
      for (final ferramenta in catalogoFerramentas)
        if (ferramenta.id != 'desktop') ferramenta,
    ];

/// Ordem do carrossel de Ferramentas do Inicio nesta abertura,
/// ordem de Mason em 2026-12-21: aleatoria a cada abertura do
/// aplicativo, com uma funcao aleatoria centralizada, que e o
/// card do meio com zoom, indice 0, porque o PageView com
/// padEnds centraliza a pagina inicial, correcao de Mason em
/// 2026-12-23. Embaralha uma vez por abertura e guarda:
/// rebuild, troca de aba e voltar ao Inicio nao mudam a ordem
/// durante o uso. A tela de Ferramentas continua na ordem do
/// catalogo, para a pessoa achar a funcao sempre no mesmo
/// lugar quando entra de proposito. Desktop fora da lista em
/// qualquer largura, regra 678, igual a ferramentasVisiveis,
/// e a variante larga guarda a propria ordem da sessao.
final _ferramentasCarrosselSessao = <bool, List<FerramentaCatalogo>>{};

List<FerramentaCatalogo> ferramentasCarrosselAbertura(
  double largura, {
  int? semente,
}) {
  final larga = largura >= 1024;
  if (semente != null) {
    return embaralharComCentroNaAbertura(
      ferramentasVisiveis(largura),
      semente: semente,
      indiceCentro: 0,
    );
  }
  return _ferramentasCarrosselSessao.putIfAbsent(
    larga,
    () => embaralharComCentroNaAbertura(
      ferramentasVisiveis(largura),
      indiceCentro: 0,
    ),
  );
}
