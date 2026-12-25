import 'package:material_ui/material_ui.dart';

import 'r2_compartilhado.dart';

/// Tipos editoriais do Blog Juridico, ordem de Mason em
/// 2026-12-21: nada de um carrossel unico para tudo. Cada tipo
/// tem carrossel, capa, cor e identidade proprios, e o mesmo
/// componente desenha todos, para nenhum tipo ficar atrasado.
class TipoBlog {
  const TipoBlog({
    required this.id,
    required this.titulo,
    required this.subtitulo,
    required this.icone,
    required this.cor,
    required this.corClara,
    required this.categorias,
  });

  final String id;
  final String titulo;
  final String subtitulo;
  final IconData icone;
  final Color cor;
  final Color corClara;
  final List<String> categorias;

  bool contem(String categoria) {
    final c = categoria.trim().toLowerCase();
    return categorias.any((item) => c.contains(item.toLowerCase()));
  }
}

const tiposBlog = <TipoBlog>[
  TipoBlog(
    id: 'casos-juridicos',
    titulo: 'Casos Jurídicos',
    subtitulo: 'Histórias reais, processo e julgamento, sem sensacionalismo',
    icone: Icons.folder_special_outlined,
    cor: Color(0xFFB91C1C),
    corClara: Color(0xFFFCA5A5),
    categorias: ['Casos Jurídicos', 'Caso Jurídico'],
  ),
  TipoBlog(
    id: 'tutoriais-juridicos',
    titulo: 'Tutoriais Jurídicos',
    subtitulo: 'Aprenda o passo a passo, do zero ao uso na prática',
    icone: Icons.school_outlined,
    cor: Color(0xFF0F766E),
    corClara: Color(0xFF5EEAD4),
    categorias: [
      'Como ler uma lei',
      'Tutorial',
      'Tutoriais',
      'O que é lei',
    ],
  ),
  TipoBlog(
    id: 'filosofos-do-direito',
    titulo: 'Filósofos do Direito',
    subtitulo: 'As ideias que moldaram a Justiça, pessoa por pessoa',
    icone: Icons.psychology_outlined,
    cor: Color(0xFF7C3AED),
    corClara: Color(0xFFC4B5FD),
    categorias: ['Filósofos do Direito', 'Filósofos'],
  ),
  TipoBlog(
    id: 'instituicoes-e-poderes',
    titulo: 'Instituições e Poderes',
    subtitulo: 'Quem faz a lei, quem julga e quem fiscaliza',
    icone: Icons.account_balance_outlined,
    cor: Color(0xFF1D4ED8),
    corClara: Color(0xFF93C5FD),
    categorias: [
      'Quem faz as leis',
      'Poderes e instituições',
      'Senado Federal',
      'Instituições',
    ],
  ),
  TipoBlog(
    id: 'direitos-e-justica',
    titulo: 'Direitos e Justiça',
    subtitulo: 'Seus direitos explicados com exemplos da vida real',
    icone: Icons.gavel_outlined,
    cor: Color(0xFFB45309),
    corClara: Color(0xFFFCD34D),
    categorias: ['Seus direitos', 'Direitos e Justiça'],
  ),
];


/// Os 50 artigos antigos de iniciante, 5 categorias de 10,
/// foram apagados por ordem de Mason em 2026-12-21. Ficam so
/// os novos: Platao, Senado Federal e os Casos Juridicos.
/// O filtro aqui impede o cache antigo do aparelho de trazer
/// os 50 de volta mesmo depois da exclusao no banco.
const categoriasBlogAntigasApagadas = <String>{
  'Como ler uma lei sem se perder',
  'O que é lei e como ela surgiu',
  'Poderes e instituições do Brasil',
  'Quem faz as leis: Câmara, Senado e Congresso',
  'Seus direitos e como a Justiça funciona',
};

bool ehCategoriaBlogAntigaApagada(String categoria) =>
    categoriasBlogAntigasApagadas.contains(categoria.trim());

TipoBlog tipoBlogDaCategoria(String categoria) {
  for (final tipo in tiposBlog) {
    if (tipo.contem(categoria)) return tipo;
  }
  return tiposBlog[2];
}

/// Piloto dos Casos Juridicos, com imagens reais pesquisadas
/// na internet e fonte registrada abaixo. Audio no R2 com
/// cache local, arquitetura de Mason em 2026-12-21.
const idCasoSuzaneBlog = 'blog-casos-01-suzane-von-richthofen';
const audioNarracaoSuzaneBlog =
    '$r2BaseCompartilhado/audio/blog/suzane-narracao.mp3';
const capaSuzaneBlog =
    '$r2BaseCompartilhado/images/blog/suzane-capa-real.jpg';
const tituloCasoSuzaneBlog =
    'Caso Richthofen: a filha, o plano e o júri que parou o Brasil';
const resumoCasoSuzaneBlog =
    'Manfred e Marísia von Richthofen foram mortos na madrugada de '
    '31 de outubro de 2002. A investigação desmontou a encenação de '
    'um assalto, chegou à filha do casal e terminou num dos júris '
    'mais acompanhados da história do país.';

const fontesImagensCasoSuzaneBlog = <String>[
  'Suzane escoltada: foto real publicada em Murderpedia, página '
      'https://mail.murderpedia.org/female.V/v/von-richthofen-suzane-photos.htm',
  'Campo Belo: foto real do Wikimedia Commons, arquivo '
      'Sao Paulo - Campo Belo.jpg',
  'Fórum Criminal da Barra Funda: foto real publicada em Giro Marília, '
      'https://www.giromarilia.com.br/policia/juri-em-sao-paulo-condena-marido-por-morte-de-esposa-em-briga-por-futebol/',
  'Penitenciária Feminina II de Tremembé: foto real publicada em '
      'Engetal, https://engetal.com.br/projetos/penit-fem-tremembe/',
  'Suzane escoltada no júri de 2006: foto real publicada no UOL, '
      'conteudo.imguol.com.br, segundo dia de julgamento na Barra Funda',
  'Irmãos Cravinhos na delegacia: foto real publicada em Best of Web, '
      'bestofweb.com.br, Departamento de Homicídios',
  'Suzane escoltada chegando ao julgamento: foto real publicada em RD1, '
      'rd1.com.br',
  'Suzane em Tremembé: foto real publicada em Observatório do Cinema, '
      'observatoriodocinema.com.br',
  'Manfred e Marísia: recorte da foto de família do Wikimedia Commons',
  'Estrutura documentário, sem copiar texto nem imagem: Wikipédia Caso '
      'Richthofen, Maratonável documentário Netflix, Thiago Nunes '
      'Advocacia pena e regime aberto, Chronos Investiga capítulos',
];

const conteudoCasoSuzaneBlog = r'''## Antes da madrugada

Manfred Albert von Richthofen era engenheiro. Marísia von Richthofen era psiquiatra. O casal morava com os filhos numa casa do Brooklin, na zona sul de São Paulo, perto do Campo Belo.

:::quadros Quem era a família
**Manfred**, engenheiro, diretor de engenharia
**Marísia**, psiquiatra, consultório próprio
**Suzane**, filha mais velha, estudante de Direito
**Andreas**, filho caçula, quinze anos em 2002
:::

![Família Richthofen reunida antes do crime](assets/images/blog/familia-richthofen-real.jpg)
Foto: Suzane, Andreas, Marísia e Manfred. Fonte: Wikimedia Commons.

![Vista real do Campo Belo, na zona sul de São Paulo](assets/images/blog/suzane-campo-belo-real.jpg)
Foto: Campo Belo, São Paulo. Fonte: Wikimedia Commons.

Suzane, a filha mais velha, tinha dezoito anos e estudava Direito. Ela namorava Daniel Cravinhos, de vinte e um anos. Os pais não aprovavam o namoro e tentaram afastar os dois.

:::destaque Capítulo um, a família
Antes do crime, uma casa, dois filhos e um namoro que os pais tentaram interromper. O documentário começa pelas vítimas, não pela manchete.
:::

:::personagens Personagens principais do caso
assets/images/blog/personagem-manfred-real.jpg|Manfred von Richthofen|A vítima, engenheiro|Fonte: Wikimedia Commons
assets/images/blog/personagem-marisia-real.jpg|Marísia von Richthofen|A vítima, psiquiatra|Fonte: Wikimedia Commons
assets/images/blog/personagem-suzane-real.jpg|Suzane von Richthofen|A filha, dezoito anos na época|Fonte: Wikimedia Commons
assets/images/blog/personagem-daniel-real.jpg|Daniel Cravinhos|O namorado, vinte e um anos|Fonte: Wikimedia Commons
assets/images/blog/personagem-cristian-real.jpg|Cristian Cravinhos|Irmão de Daniel, chamado para o plano|Fonte: Wikimedia Commons
:::

## O plano por trás da encenação

Segundo a investigação e a sentença do júri, Suzane e Daniel planejaram matar Manfred e Marísia. Cristian Cravinhos, irmão de Daniel, entrou no plano.

A ideia era fazer a cena parecer um latrocínio, o roubo seguido de morte. Com os pais mortos, Suzane herdaria o patrimônio da família e ficaria livre para viver com Daniel.

:::quadros Três papéis no plano
**Suzane**, abriu a porta e sustentou a versão
**Daniel**, namorado, entrou na casa naquela noite
**Cristian**, irmão de Daniel, chamado para participar
**Encenação**, fazer parecer latrocínio, roubo seguido de morte
:::

:::destaque O fio da investigação
Porta aberta por dentro, cena mexida e herança no centro. Três pontos que a polícia ligou um ao outro.
:::

:::fluxo Como a encenação foi montada
O plano é combinado entre Suzane, Daniel e Cristian
A porta da casa é aberta por dentro, sem arrombamento
Objetos são mexidos para parecer um assalto
A versão do latrocínio é contada à polícia
A investigação encontra contradições e a encenação cai
:::

## A madrugada de 31 de outubro de 2002

Na madrugada de 31 de outubro de 2002, Suzane abriu a porta da casa para Daniel e Cristian entrarem. Manfred e Marísia foram mortos enquanto dormiam.

Depois, objetos foram mexidos para sustentar a história de um assalto. Suzane saiu com os irmãos e, ao voltar, apresentou a versão de que tinha encontrado os pais mortos.

:::fluxo A noite em ordem, sem detalhe de violência
A porta é aberta por dentro
A casa é mexida para parecer assalto
Os três saem e voltam com a versão pronta
A polícia é chamada e a cena começa a ser lida
:::

:::destaque 31 de outubro de 2002
A madrugada em que a versão do assalto nasceu e começou a cair.
:::

Este caso é contado aqui pelo processo e pela memória das vítimas. O detalhe da violência não ensina Direito e não precisa ser repetido.

:::destaque Capítulo do mistério
O assalto parecia simples demais. Porta sem arrombamento, cena arrumada e versão com contradições. É aqui que a investigação vira a chave do caso.
:::

## A investigação desmonta o assalto

:::quadros Quadro de provas da investigação
**Porta**, sem arrombamento convincente
**Cena**, objetos mexidos para parecer assalto
**Versão**, contradições nos depoimentos
**Compra**, movimento de Cristian chamou atenção
:::


A polícia estranhou a cena desde o começo. Não havia sinais convincentes de entrada forçada, e a versão apresentada tinha contradições.

Uma compra feita por Cristian poucos dias depois chamou a atenção dos investigadores. Os depoimentos apertaram o cerco sobre os três.

:::destaque Oito dias
De 31 de outubro a 8 de novembro de 2002. Em oito dias, a versão do assalto caiu e os três confessaram.
:::

![Daniel e Cristian Cravinhos apresentados no Departamento de Homicídios](assets/images/blog/cravinhos-delegacia-real.jpg)
Foto: irmãos Cravinhos no Departamento de Homicídios. Fonte: Best of Web.

Em 8 de novembro de 2002, oito dias depois das mortes, Suzane, Daniel e Cristian confessaram a participação no crime e foram presos.

:::cenas Cenas reais da investigação e do júri
assets/images/blog/cravinhos-delegacia-real.jpg|Os irmãos Cravinhos apresentados à imprensa|Fonte: Best of Web
assets/images/blog/suzane-escolta-juri-real.jpg|Suzane escoltada chegando ao julgamento|Fonte: RD1
assets/images/blog/suzane-juri-2006-real.jpg|Suzane deixando a delegacia para o segundo dia do júri, em 2006|Fonte: UOL
assets/images/blog/suzane-forum-barra-funda-real.jpg|Fórum Criminal da Barra Funda, onde o júri aconteceu|Fonte: Giro Marília
assets/images/blog/suzane-tremembe-cela-real.jpg|Suzane anos depois, na penitenciária de Tremembé|Fonte: Observatório do Cinema
assets/images/blog/suzane-tremembe-real.jpg|Portão da Penitenciária Feminina II de Tremembé|Fonte: Engetal
:::

:::fluxo A reconstituição, 13 de novembro de 2002
Os três voltam à casa com a polícia
Cada um mostra o que fez naquela noite
A dinâmica é registrada para a investigação
O irmão Andreas reencontra Suzane nesse dia
:::

## Linha do tempo do caso

Quatro anos separaram o crime do julgamento. Depois da condenação, foram mais de dezesseis anos até o regime aberto. Veja a sequência completa no quadro abaixo.

:::quadros Datas que importam
**2002**, crime, confissão e prisão
**2006**, júri e condenação
**2015**, progressão ao semiaberto
**2023**, regime aberto em 11 de janeiro
:::

:::fluxo Linha do tempo, de 2002 ao regime aberto
31 de outubro de 2002, Manfred e Marísia são mortos
8 de novembro de 2002, os três confessam e são presos
Julho de 2006, Tribunal do Júri na Barra Funda
22 de julho de 2006, condenação dos três
2014 em diante, saídas temporárias e progressões avaliadas pela Justiça
11 de janeiro de 2023, Suzane progride ao regime aberto
:::

:::destaque Capítulo da revelação
Quatro anos depois, as provas chegam diante de sete jurados. O que a investigação ligou pelo fio, o júri decide em público.
:::

:::destaque O país na fila do júri
Cinco mil pessoas se inscreveram para oitenta lugares na plateia. A TV Justiça cogitou transmitir, e a autorização final foi negada.
:::

## O júri de 2006

:::quadros O júri em números
**7 jurados**, pessoas comuns decidindo o fato
**4 anos**, do crime ao julgamento
**3 réus**, Suzane, Daniel e Cristian
**2 vítimas**, Manfred e Marísia, cada pena contada
:::


O julgamento aconteceu em julho de 2006, no Fórum Criminal da Barra Funda, em São Paulo. Foram dias de debates, com o país inteiro acompanhando.

![Entrada real do Fórum Criminal da Barra Funda, em São Paulo](assets/images/blog/suzane-forum-barra-funda-real.jpg)
Foto: Fórum Criminal da Barra Funda. Fonte: Giro Marília.

![Suzane escoltada a caminho do segundo dia do júri, em 2006](assets/images/blog/suzane-juri-2006-real.jpg)
Foto: Suzane escoltada no julgamento de 2006. Fonte: UOL.

No Tribunal do Júri, quem decide se houve crime e quem é o autor são sete jurados, pessoas comuns sorteadas. O juiz presidente conduz o julgamento e aplica a pena conforme a decisão dos jurados.

:::quadros Quem decide no Tribunal do Júri
**Sete jurados**, decidem o fato e a autoria
**Juiz presidente**, conduz e aplica a pena
**Promotor**, sustenta a acusação
**Defesa**, sustenta a versão dos réus
:::

Na madrugada de 22 de julho de 2006, o Tribunal do Júri condenou os três. Suzane e Daniel receberam trinta e nove anos e seis meses de prisão. Cristian recebeu trinta e oito anos e seis meses.

| Condenado | Pena total | O que pesou |
| --- | --- | --- |
| Suzane von Richthofen | 39 anos e 6 meses | Dois homicídios qualificados e fraude processual |
| Daniel Cravinhos | 39 anos e 6 meses | Dois homicídios qualificados e fraude processual |
| Cristian Cravinhos | 38 anos e 6 meses | Dois homicídios qualificados e fraude processual |

:::destaque 39 anos e 6 meses
A pena de Suzane e Daniel, somando dois homicídios qualificados e a fraude processual.
:::

## Por que a pena foi tão alta

O júri reconheceu dois homicídios qualificados. Pesaram o motivo torpe, o meio cruel e o recurso que dificultou a defesa das vítimas, que dormiam.

Também entrou a fraude processual, pela encenação do assalto. As penas dos dois homicídios foram somadas, porque eram dois crimes contra duas pessoas.

:::fluxo A conta da pena, passo a passo
Primeiro homicídio qualificado, dezenove anos e seis meses
Segundo homicídio qualificado, mais dezenove anos e seis meses
Fraude processual, mais seis meses
Total de Suzane e Daniel, trinta e nove anos e seis meses
:::

:::quadros As qualificadoras reconhecidas pelo júri
**Motivo torpe**, matar para herdar e viver o namoro
**Meio cruel**, sofrimento desnecessário das vítimas
**Defesa dificultada**, vítimas dormindo, sem chance de reagir
**Fraude processual**, a encenação do assalto para enganar a polícia
:::

## Indignidade, ninguém herda de quem matou

A Justiça ainda declarou Suzane indigna de receber a herança dos pais. Quem mata para herdar não pode lucrar com a morte que provocou.

:::quadros Andreas, o irmão que ficou
**Quinze anos**, idade dele em 2002
**Herança**, ficou com ele, Suzane foi excluída
**Silêncio**, escolheu não virar personagem público
**Memória**, é por ele também que o caso pede respeito
:::

:::destaque A regra da indignidade sucessória
Quem pratica homicídio doloso contra o autor da herança é excluído da sucessão, como se nunca tivesse sido herdeiro.
A regra está no artigo 1.814 do Código Civil e protege a família e a memória da vítima.
:::

## Da prisão ao regime aberto

:::fluxo A pena andando, etapa por etapa
Regime fechado, penitenciária
Semiaberto, trabalho e saídas avaliadas
Aberto, recolhimento e condições do juiz
Condenação continua, sem perdão
:::


Suzane cumpriu anos em regime fechado e depois progrediu para o semiaberto. Em 11 de janeiro de 2023, a Justiça concedeu o regime aberto e ela deixou a penitenciária de Tremembé.

![Suzane na penitenciária de Tremembé, anos depois da condenação](assets/images/blog/suzane-tremembe-cela-real.jpg)
Foto: Suzane em Tremembé. Fonte: Observatório do Cinema.

![Portão real da Penitenciária Feminina II de Tremembé](assets/images/blog/suzane-tremembe-real.jpg)
Foto: Penitenciária Feminina II de Tremembé. Fonte: Engetal.

| Regime | Como a pena é cumprida | O que a Justiça avalia |
| --- | --- | --- |
| Fechado | Penitenciária, sem sair | Início da pena longa |
| Semiaberto | Colônia ou trabalho externo de dia | Bom comportamento e tempo cumprido |
| Aberto | Recolhimento à noite e nos dias de folga | Confiança e cumprimento das condições |

Regime aberto não é perdão nem fim da pena. É a etapa final da execução, com condições impostas pelo juiz e recolhimento nos horários determinados. A condenação continua existindo.

## O que este caso ensina

O caso Richthofen ensina quatro lições de Direito. Primeira, a encenação de um crime também é crime, a fraude processual. Segunda, cada vítima conta, e as penas podem ser somadas. Terceira, ninguém pode herdar da pessoa que matou. Quarta, progredir de regime não apaga a condenação, porque a pena continua sendo cumprida.

:::quadros Curiosidades jurídicas do caso
**Lei nova**, em 2023 a exclusão do herdeiro indigno ficou automática após condenação definitiva, artigo 1.815-A do Código Civil
**Remição**, trabalho e estudo reduzem dias da pena
**Regime aberto**, não é liberdade condicional nem perdão
**Descumprir condição**, pode regredir de regime
:::

:::quadros As quatro lições jurídicas do caso
**Fraude processual**, encenar crime também é crime
**Soma de penas**, cada vítima conta separadamente
**Indignidade**, quem mata não herda da vítima
**Progressão**, mudar de regime não apaga a condenação
:::

No centro de tudo, ficam Manfred e Marísia. Antes de virar processo, manchete e filme, eles eram duas pessoas, um casal e pais de dois filhos. É por eles que este caso precisa ser contado com respeito.

![Manfred e Marísia von Richthofen, recorte da foto de família](assets/images/blog/casal-richthofen-real.jpg)
Foto: Manfred e Marísia, recorte da foto de família. Fonte: Wikimedia Commons.

:::fluxo Capítulos deste documentário
A família e o namoro proibido
O plano e a encenação do assalto
A investigação e a reconstituição
O júri de 2006 e a conta da pena
Indignidade, regimes e lições
:::

:::destaque O que o tempo não apaga
Em 2026 o caso voltou ao debate com um documentário de entrevistas. Versão em câmera não muda sentença, pena nem o que o júri decidiu em 2006.
:::

Foto: blocos visuais novos desta expansão ficam fora da narração, para a voz e o grifo continuarem sincronizados.

Personagens e família, Wikimedia Commons. Fontes das imagens reais desta tela: Suzane escoltada, Murderpedia e UOL. Campo Belo, Wikimedia Commons. Irmãos Cravinhos, Best of Web. Escolta do júri, RD1. Fórum Criminal da Barra Funda, Giro Marília. Tremembé, Engetal e Observatório do Cinema.
''';
