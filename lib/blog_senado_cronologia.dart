import 'r2_compartilhado.dart';

/// Cinco artigos de cronologia do Senado Federal, ordem de Mason em
/// 2026-12-21. Papel recortado, paragrafo e imagem, narracao na voz
/// do Senado, Reflective Boardwalk a 1,01x, titulo primeiro.
class ArtigoSenadoCronologia {
  const ArtigoSenadoCronologia({required this.id, required this.titulo, required this.resumo, required this.capa, required this.audio, required this.conteudo});
  final String id;
  final String titulo;
  final String resumo;
  final String capa;
  final String audio;
  final String conteudo;
}

const artigosSenadoCronologiaBlog = <ArtigoSenadoCronologia>[
  ArtigoSenadoCronologia(
    id: 'blog-senado-cronologia-01-nascimento',
    titulo: 'Senado Federal: do papel de 1824 à Casa da Federação',
    resumo: 'Criado pela Constituição de 1824 e instalado em 1826, o Senado mudou de sede, de regime e de função até virar a Casa dos estados e do Distrito Federal.',
    capa: '$r2BaseCompartilhado/images/blog/senado-capa.webp',
    audio: '$r2BaseCompartilhado/audio/blog/senado-cronologia-01-nascimento.mp3',
    conteudo: r'''## 1824, nasce no papel

A primeira Constituição do Brasil, outorgada em 25 de março de 1824, criou a Assembleia Geral com duas Casas, Câmara dos Deputados e Senado. O desenho era bicameral, mas ainda não era o Senado da Federação de hoje. O Brasil imperial era um Estado unitário, as províncias não tinham autonomia como os estados atuais, e os senadores tinham mandato vitalício.

![Congresso Nacional e a cúpula do Senado](assets/images/blog/senado-capa.webp)
Foto: Congresso Nacional e a cúpula do Senado. Fonte: acervo visual do Blog Estudos Jurídicos.

## 1826, abre as portas

Em 6 de maio de 1826 aconteceu a sessão de abertura da primeira legislatura, no Palácio do Conde dos Arcos, no Rio de Janeiro. Eram cinquenta senadores, escolhidos pelo imperador a partir de listas tríplices das províncias. A exigência incluía idade mínima de quarenta anos e renda alta para a época. Era uma Casa de elite, pensada para dar estabilidade ao Império.

![Plenário do Senado Federal](assets/images/blog/senado-plenario.webp)
Foto: Plenário do Senado Federal. Fonte: acervo visual do Blog Estudos Jurídicos.

:::fluxo Cronologia em ordem
1824, Constituição cria o Senado
1826, primeira sessão no Rio de Janeiro
1891, República recria a Casa federativa
1960, mudança para Brasília
1988, Senado atual, oitenta e um senadores
:::

## 1889 a 1891, muda o regime

Com a Proclamação da República, em 1889, o Senado do Império acabou. A Constituição de 1891 recriou a Casa em modelo federativo, inspirado no Senado dos Estados Unidos. A partir daí, cada estado passou a ter representação igual, porque a função central deixou de ser proteger a Coroa e passou a ser equilibrar a Federação.

![Projeto de lei em tramitação no Senado](assets/images/blog/senado-projeto-lei.webp)
Foto: Projeto de lei em tramitação no Senado. Fonte: acervo visual do Blog Estudos Jurídicos.

## 1925 a 1960, troca de endereço

O Senado funcionou no Palácio do Conde dos Arcos até o fim de 1924 e depois se mudou para o Palácio Monroe, ainda no Rio de Janeiro. Em 1960, com a inauguração de Brasília, a Casa foi para o Palácio do Congresso Nacional, projetado por Oscar Niemeyer, onde funciona até hoje ao lado da Câmara dos Deputados.

![Sabatina de autoridade no Senado](assets/images/blog/senado-sabatina.webp)
Foto: Sabatina de autoridade no Senado. Fonte: acervo visual do Blog Estudos Jurídicos.

## 1988, o Senado de hoje

A Constituição de 1988 consolidou o Senado como Casa dos estados e do Distrito Federal. São oitenta e um senadores, três por estado e três pelo Distrito Federal, com mandato de oito anos e idade mínima de trinta e cinco anos. Além de fazer leis, a Casa sabatina autoridades, fiscaliza, julga crimes de responsabilidade e controla limites da dívida pública.

![Congresso Nacional e a cúpula do Senado](assets/images/blog/senado-capa.webp)
Foto: Congresso Nacional e a cúpula do Senado. Fonte: acervo visual do Blog Estudos Jurídicos.

:::destaque Para guardar
Criado pela Constituição de 1824 e instalado em 1826, o Senado mudou de sede, de regime e de função até virar a Casa dos estados e do Distrito Federal.
:::''',
  ),
  ArtigoSenadoCronologia(
    id: 'blog-senado-cronologia-02-projeto-vira-lei',
    titulo: 'Cronologia de uma lei: o caminho até o Senado e depois dele',
    resumo: 'Um projeto pode nascer na Câmara, no Senado, no Executivo ou por iniciativa popular. Depois ele atravessa comissões, plenário, sanção ou veto, promulgação e publicação.',
    capa: '$r2BaseCompartilhado/images/blog/senado-capa.webp',
    audio: '$r2BaseCompartilhado/audio/blog/senado-cronologia-02-projeto-vira-lei.mp3',
    conteudo: r'''## Primeiro, alguém apresenta

A história começa com a apresentação do projeto. Podem propor parlamentares, comissões, o presidente da República, tribunais superiores, o procurador-geral e também os cidadãos, por iniciativa popular. A Casa onde o texto nasce é a Casa iniciadora. A outra Casa entra depois como revisora.

![Congresso Nacional e a cúpula do Senado](assets/images/blog/senado-capa.webp)
Foto: Congresso Nacional e a cúpula do Senado. Fonte: acervo visual do Blog Estudos Jurídicos.

## Depois, as comissões examinam

Antes do plenário, o projeto passa por comissões temáticas. Ali ele recebe relator, audiências públicas, emendas e parecer. A Comissão de Constituição e Justiça examina se o texto respeita a Constituição. Muitos projetos são aprovados de forma terminativa nas comissões, sem ir ao plenário, salvo recurso.

![Plenário do Senado Federal](assets/images/blog/senado-plenario.webp)
Foto: Plenário do Senado Federal. Fonte: acervo visual do Blog Estudos Jurídicos.

:::fluxo Cronologia em ordem
Apresentação do projeto
Comissões e relator
Plenário da Casa iniciadora
Revisão na outra Casa
Sanção ou veto, promulgação e publicação
:::

## No Senado, revisão de verdade

Quando o projeto vem da Câmara, o Senado pode aprovar sem mudar, rejeitar ou emendar. Se emendar, o texto volta para a Câmara decidir sobre as mudanças. Se nascer no Senado, o caminho se inverte. Esse vai e volta é o coração do bicameralismo, nenhuma Casa faz lei sozinha.

![Projeto de lei em tramitação no Senado](assets/images/blog/senado-projeto-lei.webp)
Foto: Projeto de lei em tramitação no Senado. Fonte: acervo visual do Blog Estudos Jurídicos.

## Sanção, veto e promulgação

Aprovado nas duas Casas, o projeto vai ao presidente da República, que pode sancionar ou vetar, no todo ou em parte. Se houver veto, o Congresso pode derrubá-lo em sessão conjunta. Sancionada ou promulgada, a lei é publicada no Diário Oficial e só então começa a produzir efeitos, respeitada a vacância prevista.

![Sabatina de autoridade no Senado](assets/images/blog/senado-sabatina.webp)
Foto: Sabatina de autoridade no Senado. Fonte: acervo visual do Blog Estudos Jurídicos.

## Por que a cronologia importa

Cada etapa tem prazo, quórum e regra própria. Lei complementar exige maioria absoluta. Emenda à Constituição exige três quintos em dois turnos nas duas Casas e não vai à sanção presidencial. Entender a ordem evita confundir projeto aprovado com lei vigente, que são momentos diferentes.

![Congresso Nacional e a cúpula do Senado](assets/images/blog/senado-capa.webp)
Foto: Congresso Nacional e a cúpula do Senado. Fonte: acervo visual do Blog Estudos Jurídicos.

:::destaque Para guardar
Um projeto pode nascer na Câmara, no Senado, no Executivo ou por iniciativa popular. Depois ele atravessa comissões, plenário, sanção ou veto, promulgação e publicação.
:::''',
  ),
  ArtigoSenadoCronologia(
    id: 'blog-senado-cronologia-03-sabatina',
    titulo: 'Sabatina no Senado: a cronologia de uma nomeação',
    resumo: 'Ministros do Supremo, diretores do Banco Central e outras autoridades só assumem depois de indicação, arguição pública e voto secreto no Senado.',
    capa: '$r2BaseCompartilhado/images/blog/senado-capa.webp',
    audio: '$r2BaseCompartilhado/audio/blog/senado-cronologia-03-sabatina.mp3',
    conteudo: r'''## A indicação chega

O processo começa fora do Senado, com a indicação feita pela autoridade competente, em geral o presidente da República. A mensagem chega à Casa com currículo e documentos. Sem essa etapa, não há sabatina, porque o Senado aprova previamente a escolha, mas não escolhe o nome no lugar de quem indica.

![Congresso Nacional e a cúpula do Senado](assets/images/blog/senado-capa.webp)
Foto: Congresso Nacional e a cúpula do Senado. Fonte: acervo visual do Blog Estudos Jurídicos.

## A comissão argui em público

O indicado é ouvido pela comissão competente, normalmente a Comissão de Constituição e Justiça. Senadores perguntam sobre trajetória, ideias, conflitos de interesse e compromissos. É a arguição pública prevista no artigo cinquenta e dois da Constituição. A sessão é transmitida e vira registro público da nomeação.

![Plenário do Senado Federal](assets/images/blog/senado-plenario.webp)
Foto: Plenário do Senado Federal. Fonte: acervo visual do Blog Estudos Jurídicos.

:::fluxo Cronologia em ordem
Indicação formal
Arguição pública na comissão
Parecer e voto da comissão
Voto secreto no plenário
Nomeação e posse
:::

## O relatório e o voto da comissão

Depois das perguntas, o relator apresenta parecer e a comissão vota. Se aprovar, a indicação segue para o plenário. Se rejeitar, o caminho fica muito mais difícil, porque o plenário ainda pode decidir, mas o sinal político é forte. A comissão funciona como filtro técnico e político.

![Projeto de lei em tramitação no Senado](assets/images/blog/senado-projeto-lei.webp)
Foto: Projeto de lei em tramitação no Senado. Fonte: acervo visual do Blog Estudos Jurídicos.

## Plenário decide em voto secreto

No plenário, a aprovação é por voto secreto. Para ministros do Supremo Tribunal Federal, a Constituição exige maioria absoluta do Senado. Aprovado, o nome volta para a nomeação formal e a posse. Rejeitado, a vaga continua aberta e uma nova indicação precisa ser feita.

![Sabatina de autoridade no Senado](assets/images/blog/senado-sabatina.webp)
Foto: Sabatina de autoridade no Senado. Fonte: acervo visual do Blog Estudos Jurídicos.

## Quem passa por esse caminho

Passam pela sabatina magistrados nos casos constitucionais, ministros do Tribunal de Contas indicados pelo presidente, presidente e diretores do Banco Central, procurador-geral da República e outras autoridades previstas em lei. Chefes de missão diplomática também são aprovados, mas em sessão secreta.

![Congresso Nacional e a cúpula do Senado](assets/images/blog/senado-capa.webp)
Foto: Congresso Nacional e a cúpula do Senado. Fonte: acervo visual do Blog Estudos Jurídicos.

:::destaque Para guardar
Ministros do Supremo, diretores do Banco Central e outras autoridades só assumem depois de indicação, arguição pública e voto secreto no Senado.
:::''',
  ),
  ArtigoSenadoCronologia(
    id: 'blog-senado-cronologia-04-cpi',
    titulo: 'CPI no Senado: da assinatura ao relatório final',
    resumo: 'Comissão Parlamentar de Inquérito investiga fato determinado, pode convocar, requisitar documentos e termina com relatório, sem condenar ninguém.',
    capa: '$r2BaseCompartilhado/images/blog/senado-capa.webp',
    audio: '$r2BaseCompartilhado/audio/blog/senado-cronologia-04-cpi.mp3',
    conteudo: r'''## Nasce com fato determinado

Uma CPI não investiga qualquer assunto. A Constituição exige fato determinado e prazo certo, com requerimento de um terço dos membros da Casa. No Senado, isso significa vinte e sete assinaturas. O objeto precisa estar claro desde o nascimento, porque é ele que limita o poder de investigação.

![Congresso Nacional e a cúpula do Senado](assets/images/blog/senado-capa.webp)
Foto: Congresso Nacional e a cúpula do Senado. Fonte: acervo visual do Blog Estudos Jurídicos.

## Instala, escolhe comando e planeja

Instalada a comissão, são eleitos presidente e vice-presidente, e o relator é designado. A CPI define roteiro, pede documentos, marca depoimentos e pode criar subcomissões. O trabalho é político e jurídico ao mesmo tempo, com transmissão pública na maior parte das sessões.

![Plenário do Senado Federal](assets/images/blog/senado-plenario.webp)
Foto: Plenário do Senado Federal. Fonte: acervo visual do Blog Estudos Jurídicos.

:::fluxo Cronologia em ordem
Requerimento com fato determinado
Instalação e escolha do relator
Depoimentos e documentos
Relatório e votação
Encaminhamento ao Ministério Público
:::

## Poderes de investigação

A CPI tem poderes de investigação próprios das autoridades judiciais. Pode convocar testemunhas e investigados, requisitar documentos, quebrar sigilos bancário, fiscal e telefônico nos limites da Constituição e pedir medidas ao Judiciário quando necessário. Quem é convocado tem direitos, inclusive o de não se autoincriminar.

![Projeto de lei em tramitação no Senado](assets/images/blog/senado-projeto-lei.webp)
Foto: Projeto de lei em tramitação no Senado. Fonte: acervo visual do Blog Estudos Jurídicos.

## O relatório fecha o ciclo

No fim, o relator apresenta relatório com conclusões e pedidos de indiciamento, quando entende haver indícios de crime. A comissão vota o texto. Se aprovado, ele é encaminhado ao Ministério Público e a outros órgãos, que decidem se denunciam, arquivam ou pedem novas diligências.

![Sabatina de autoridade no Senado](assets/images/blog/senado-sabatina.webp)
Foto: Sabatina de autoridade no Senado. Fonte: acervo visual do Blog Estudos Jurídicos.

## O que a CPI não faz

CPI não julga, não condena e não prende por conta própria, salvo prisão em flagrante nas hipóteses legais. A força dela está em expor fatos, produzir prova e pressionar instituições. A punição, se houver, vem depois, no processo judicial ou administrativo próprio.

![Congresso Nacional e a cúpula do Senado](assets/images/blog/senado-capa.webp)
Foto: Congresso Nacional e a cúpula do Senado. Fonte: acervo visual do Blog Estudos Jurídicos.

:::destaque Para guardar
Comissão Parlamentar de Inquérito investiga fato determinado, pode convocar, requisitar documentos e termina com relatório, sem condenar ninguém.
:::''',
  ),
  ArtigoSenadoCronologia(
    id: 'blog-senado-cronologia-05-impeachment',
    titulo: 'Impeachment no Senado: a cronologia do julgamento',
    resumo: 'A Câmara autoriza, o Senado processa e julga. A condenação exige dois terços e pode tirar o cargo e inabilitar por oito anos.',
    capa: '$r2BaseCompartilhado/images/blog/senado-capa.webp',
    audio: '$r2BaseCompartilhado/audio/blog/senado-cronologia-05-impeachment.mp3',
    conteudo: r'''## A denúncia começa na Câmara

O processo por crime de responsabilidade do presidente da República começa com denúncia apresentada à Câmara dos Deputados. Uma comissão especial analisa a admissibilidade e o plenário decide se autoriza a instauração. Sem autorização de dois terços dos deputados, o caso não chega ao Senado.

![Congresso Nacional e a cúpula do Senado](assets/images/blog/senado-capa.webp)
Foto: Congresso Nacional e a cúpula do Senado. Fonte: acervo visual do Blog Estudos Jurídicos.

## O Senado recebe e instaura

Autorizado o processo, o Senado forma comissão especial, ouve a defesa e decide sobre a instauração. Se aceitar a denúncia, o presidente é afastado do cargo por até cento e oitenta dias, e o vice-presidente assume interinamente. Se o julgamento não terminar nesse prazo, o afastamento cessa, sem prejuízo do processo.

![Plenário do Senado Federal](assets/images/blog/senado-plenario.webp)
Foto: Plenário do Senado Federal. Fonte: acervo visual do Blog Estudos Jurídicos.

:::fluxo Cronologia em ordem
Denúncia e comissão na Câmara
Autorização por dois terços dos deputados
Instauração e afastamento no Senado
Instrução e defesa
Julgamento por dois terços dos senadores
:::

## Instrução, defesa e debates

Na fase de instrução, são ouvidas testemunhas, juntadas provas e apresentadas alegações. O acusado tem direito à defesa ampla, com advogados, e pode se manifestar. O presidente do Supremo Tribunal Federal preside o julgamento no Senado, garantindo o rito previsto na Constituição e na lei.

![Projeto de lei em tramitação no Senado](assets/images/blog/senado-projeto-lei.webp)
Foto: Projeto de lei em tramitação no Senado. Fonte: acervo visual do Blog Estudos Jurídicos.

## O julgamento e os dois terços

No julgamento final, cada senador vota nominalmente. A condenação só acontece com dois terços dos votos do Senado. Se não atingir esse número, o presidente é absolvido e volta ao cargo, se ainda estiver afastado. É um julgamento político com forma jurídica, não um processo penal comum.

![Sabatina de autoridade no Senado](assets/images/blog/senado-sabatina.webp)
Foto: Sabatina de autoridade no Senado. Fonte: acervo visual do Blog Estudos Jurídicos.

## Os efeitos da condenação

Condenado, o presidente perde o cargo e fica inabilitado por oito anos para exercer função pública. A Constituição separa esse efeito das sanções judiciais cabíveis, que podem vir depois em processo próprio. O mesmo desenho vale, com adaptações, para outras autoridades julgadas pelo Senado.

![Congresso Nacional e a cúpula do Senado](assets/images/blog/senado-capa.webp)
Foto: Congresso Nacional e a cúpula do Senado. Fonte: acervo visual do Blog Estudos Jurídicos.

:::destaque Para guardar
A Câmara autoriza, o Senado processa e julga. A condenação exige dois terços e pode tirar o cargo e inabilitar por oito anos.
:::''',
  ),
];

ArtigoSenadoCronologia? artigoSenadoCronologiaPorId(Object? id) {
  for (final artigo in artigosSenadoCronologiaBlog) {
    if (artigo.id == '$id') return artigo;
  }
  return null;
}
