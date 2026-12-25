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
    // Regra 606: paleta escura da familia, titulo branco
    // com contraste de pelo menos 4,5 em toda parada,
    // incluindo o clareamento de 22 por cento do topo.
    cor: Color(0xFF1E40AF),
    icone: Icons.menu_book_outlined,
  ),
  FerramentaCatalogo(
    id: 'noticias',
    label: 'Notícias',
    labelCurto: 'Notícias',
    desc: 'Notícias jurídicas e atualizações',
    descCurta: 'Do dia',
    cor: Color(0xFF9F1239),
    corTela: Color(0xFF9D174D),
    icone: Icons.newspaper_outlined,
  ),
  FerramentaCatalogo(
    id: 'boletins',
    label: 'Boletins Jurídicos',
    labelCurto: 'Boletins',
    desc: 'Vídeo diário com as normas quentes',
    descCurta: 'Normas novas',
    cor: Color(0xFF991B1B),
    icone: Icons.movie_creation_outlined,
    iconeTela: Icons.movie_outlined,
  ),
  FerramentaCatalogo(
    id: 'radar-juridico',
    label: 'Radar Jurídico',
    labelCurto: 'Radar Jurídico',
    desc: 'Leis novas publicadas no Diário Oficial',
    descCurta: 'Leis novas',
    cor: Color(0xFF9A3412),
    icone: Icons.radar_outlined,
  ),
  FerramentaCatalogo(
    id: 'tematica',
    label: 'Temática',
    labelCurto: 'Temática',
    desc: 'Filmes e séries jurídicas, quero ver e já vi',
    descCurta: 'Filmes e séries',
    cor: Color(0xFF881337),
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
    cor: Color(0xFF9D174D),
    corTela: Color(0xFF9F1239),
    icone: Icons.description_outlined,
    iconeTela: Icons.article_outlined,
  ),
  FerramentaCatalogo(
    id: 'locais-juridicos',
    label: 'Locais Jurídicos',
    labelCurto: 'Locais Jurídicos',
    desc: 'Fóruns, bibliotecas e delegacias perto de você',
    descCurta: 'Perto de você',
    cor: Color(0xFF14532D),
    icone: Icons.place_outlined,
  ),
  FerramentaCatalogo(
    id: 'desktop',
    label: 'Versão Desktop',
    labelCurto: 'Desktop',
    desc: 'Estude no computador com tudo sincronizado',
    descCurta: 'No computador',
    cor: Color(0xFF5B21B6),
    icone: Icons.monitor_outlined,
  ),
];

/// Convite para o computador so faz sentido fora dele, ordem
/// de Mason em 2026-12-21: no desktop, a partir de 1024, o
/// card Desktop some de Ferramentas. Celular e tablet abaixo
/// de 1024 mantem as 8 ferramentas, com Desktop por ultimo.
/// Na tela larga ficam 7, sem o convite Desktop.
List<FerramentaCatalogo> ferramentasVisiveis(double largura) => [
      for (final ferramenta in catalogoFerramentas)
        if (largura < 1024 || ferramenta.id != 'desktop') ferramenta,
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
/// lugar quando entra de proposito. Desktop fora da lista a
/// partir de 1024, igual a ferramentasVisiveis, e a variante
/// larga guarda a propria ordem da sessao.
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
