import 'package:material_ui/material_ui.dart';

import 'artigo_exemplo_imagem.dart';
import 'artigo_folha_mapa_cp.dart';
import 'design_vacatio.dart' show BrilhoAmbiente;
import 'tema_estudos.dart';

/// Piloto caprichado das abas Ideia, Explicação, Exemplo,
/// Termos, Diferenças e Pegadinhas do art. 1º do Código Penal.
/// Cada aba tem uma função própria e não repete o conteúdo da aba
/// vizinha: Ideia é a frase direta, Explicação é o passo a passo,
/// Explicação unifica passo a passo e desmontagem do texto que
/// era do Raio-X, Exemplo mostra o caso, Termos define
/// as palavras, Diferenças compara conceitos parecidos lado a lado
/// e Pegadinhas guarda os erros de prova.
/// O formato nasce aqui para Mason conferir antes de escalar.
String _numeroArtigoPiloto(String artigoNumero) {
  return artigoNumero
      .trim()
      .toLowerCase()
      .replaceAll('artigo', '')
      .replaceAll('art.', '')
      .replaceAll('º', '')
      .replaceAll('°', '')
      .trim();
}

bool ehPilotoArtigoCpArt1(String siglaLei, String artigoNumero) {
  return siglaLei.trim().toUpperCase() == 'CP' &&
      _numeroArtigoPiloto(artigoNumero) == '1';
}

class ConteudoPilotoArtigoCpArt1 extends StatelessWidget {
  const ConteudoPilotoArtigoCpArt1({
    super.key,
    required this.aba,
    required this.fonte,
  });

  final String aba;
  final double fonte;

  @override
  Widget build(BuildContext context) {
    final tamanhoTexto = fonte.clamp(15.0, 20.0).toDouble();
    return _EntradaPiloto(
      key: ValueKey('piloto-cp-art1-$aba'),
      child: switch (aba) {
        'Ideia' => _IdeiaPiloto(fonte: tamanhoTexto),
        'Entenda' => _ExplicacaoPiloto(fonte: tamanhoTexto),
        'Explicação' => _ExplicacaoPiloto(fonte: tamanhoTexto),
        'Exemplo' => _ExemploPiloto(fonte: tamanhoTexto),
        'Termos' => _TermosPiloto(fonte: tamanhoTexto),
        'Diferenças' => _DiferencasPiloto(fonte: tamanhoTexto),
        'Pegadinhas' => _PegadinhasPiloto(fonte: tamanhoTexto),
        _ => const SizedBox.shrink(),
      },
    );
  }
}

bool ehPilotoArtigoCpArt7(String siglaLei, String artigoNumero) {
  return siglaLei.trim().toUpperCase() == 'CP' &&
      _numeroArtigoPiloto(artigoNumero) == '7';
}

/// Piloto caprichado do art. 7º do Código Penal, Extraterritorialidade,
/// no mesmo formato aprovado do art. 1º: cada aba com a função dela,
/// sem repetir a vizinha. O artigo já tem caput, incisos I e II,
/// alíneas e parágrafos 1º a 3º, e o conteúdo segue essa estrutura.
class ConteudoPilotoArtigoCpArt7 extends StatelessWidget {
  const ConteudoPilotoArtigoCpArt7({
    super.key,
    required this.aba,
    required this.fonte,
  });

  final String aba;
  final double fonte;

  @override
  Widget build(BuildContext context) {
    final tamanhoTexto = fonte.clamp(15.0, 20.0).toDouble();
    return _EntradaPiloto(
      key: ValueKey('piloto-cp-art7-$aba'),
      child: switch (aba) {
        'Ideia' => _IdeiaPilotoArt7(fonte: tamanhoTexto),
        'Entenda' => _ExplicacaoPilotoArt7(fonte: tamanhoTexto),
        'Explicação' => _ExplicacaoPilotoArt7(fonte: tamanhoTexto),
        'Exemplo' => _ExemploPilotoArt7(fonte: tamanhoTexto),
        'Termos' => _TermosPilotoArt7(fonte: tamanhoTexto),
        'Diferenças' => _DiferencasPilotoArt7(fonte: tamanhoTexto),
        'Pegadinhas' => _PegadinhasPilotoArt7(fonte: tamanhoTexto),
        _ => const SizedBox.shrink(),
      },
    );
  }
}

/// Uma parte do art. 7o com conteudo proprio em cada aba: a ideia
/// direta dela, a explicacao com resumo e a desmontagem de so
/// aquele trecho. A ordem segue o artigo: primeiro a central, o
/// Caput, depois Inciso I e suas alineas, Inciso II e suas alineas
/// e os paragrafos com suas alineas, 20 partes no total, os mesmos
/// rotulos com nome inteiro da alternancia da aba Artigo.
class _PartePilotoArt7 {
  const _PartePilotoArt7({
    required this.rotulo,
    required this.trecho,
    required this.ideia,
    required this.complementoIdeia,
    required this.explicacao,
    required this.resumo,
    required this.raioX,
  });

  final String rotulo;
  final String trecho;
  final String ideia;
  final String complementoIdeia;
  final String explicacao;
  final String resumo;
  final String raioX;
}

const _partesArt7 = <_PartePilotoArt7>[
  _PartePilotoArt7(
    rotulo: 'Caput',
    trecho: 'Ficam sujeitos à lei brasileira, embora cometidos no estrangeiro:',
    ideia: 'Crime cometido fora do Brasil ainda pode ser punido pela lei brasileira.',
    complementoIdeia: 'É a ideia central: o lugar é fora, mas a lei que alcança pode ser a daqui.',
    explicacao: 'O caput abre a porta da extraterritorialidade. Ele não lista crime nenhum: só avisa que os casos seguintes, mesmo praticados no estrangeiro, ficam sujeitos à lei brasileira. Quem entra nessa porta é definido pelos incisos I e II e pelo parágrafo 3º.',
    resumo: 'Caput é a regra geral, os incisos dizem quais crimes entram.',
    raioX: 'Função: anunciar a exceção à territorialidade. Sem os incisos, o caput sozinho não alcança crime nenhum.',
  ),
  _PartePilotoArt7(
    rotulo: 'Inciso I',
    trecho: 'I - os crimes:',
    ideia: 'Estes crimes lá fora respondem aqui de forma direta, sem condição.',
    complementoIdeia: 'É o grupo forte do artigo: a lei brasileira alcança e pronto.',
    explicacao: 'O inciso I reúne os crimes que atingem o Brasil de forma mais grave. Para eles não se pedem as cinco condições do parágrafo 2º, e o parágrafo 1º ainda manda punir mesmo que a pessoa já tenha sido absolvida ou condenada no estrangeiro.',
    resumo: 'Inciso I é direto, sem lista de condições.',
    raioX: 'Função: separar o grupo incondicionado. As alíneas a a d dizem quais são esses crimes.',
  ),
  _PartePilotoArt7(
    rotulo: 'Inciso I, Alínea a',
    trecho: 'a) contra a vida ou a liberdade do Presidente da República;',
    ideia: 'Atentar contra o Presidente lá fora é responder pela lei brasileira.',
    complementoIdeia: 'Vale para a vida e para a liberdade do Presidente, onde quer que o fato aconteça.',
    explicacao: 'A proteção é à pessoa do Presidente da República, contra crime contra a vida ou contra a liberdade. Como está no inciso I, não depende de condição nenhuma e vale mesmo com absolvição ou condenação no estrangeiro, pelo parágrafo 1º.',
    resumo: 'Presidente atingido lá fora, lei brasileira direta.',
    raioX: 'Quem entra: quem pratica crime contra a vida ou a liberdade do Presidente. Efeito: punição pela lei brasileira sem condições.',
  ),
  _PartePilotoArt7(
    rotulo: 'Inciso I, Alínea b',
    trecho: 'b) contra o patrimônio ou a fé pública da União, do Distrito Federal, de Estado, de Território, de Município, de empresa pública, sociedade de economia mista, autarquia ou fundação instituída pelo Poder Público;',
    ideia: 'Mexeu com o dinheiro ou a fé pública do Poder Público lá fora, responde aqui.',
    complementoIdeia: 'União, Estados, Municípios e as entidades públicas entram nessa proteção.',
    explicacao: 'A alínea protege o patrimônio e a fé pública de todos os entes e entidades do Poder Público listados. Crime praticado no estrangeiro contra esse patrimônio ou essa fé pública fica sujeito à lei brasileira de forma direta, sem as condições do parágrafo 2º.',
    resumo: 'Patrimônio e fé pública protegidos em qualquer país.',
    raioX: 'Quem entra: quem atinge patrimônio ou fé pública dos entes listados. Efeito: alcance direto da lei brasileira.',
  ),
  _PartePilotoArt7(
    rotulo: 'Inciso I, Alínea c',
    trecho: 'c) contra a administração pública, por quem está a seu serviço;',
    ideia: 'Quem serve à administração e delinque contra ela lá fora responde aqui.',
    complementoIdeia: 'O detalhe é o autor: precisa estar a serviço da administração pública.',
    explicacao: 'Não é qualquer crime contra a administração pública no estrangeiro: a alínea exige que o autor esteja a serviço dela. Cumprido isso, o alcance é direto, como todo o inciso I.',
    resumo: 'Servidor a serviço da administração, crime lá fora, lei daqui.',
    raioX: 'Quem entra: a pessoa a serviço da administração pública. Sem esse vínculo, a alínea não se aplica.',
  ),
  _PartePilotoArt7(
    rotulo: 'Inciso I, Alínea d',
    trecho: 'd) de genocídio, quando o agente for brasileiro ou domiciliado no Brasil;',
    ideia: 'Genocídio por brasileiro ou domiciliado no Brasil responde pela lei brasileira.',
    complementoIdeia: 'O vínculo que importa aqui é o do agente com o Brasil.',
    explicacao: 'O genocídio entra no grupo direto quando o agente é brasileiro ou domiciliado no Brasil, mesmo com o fato praticado no estrangeiro. Não se pedem as condições do parágrafo 2º.',
    resumo: 'Genocídio com agente ligado ao Brasil, alcance direto.',
    raioX: 'Quem entra: brasileiro ou domiciliado no Brasil que pratica genocídio. Efeito: lei brasileira sem condições.',
  ),
  _PartePilotoArt7(
    rotulo: 'Inciso II',
    trecho: 'II - os crimes:',
    ideia: 'Estes crimes lá fora só respondem aqui se as condições se juntarem.',
    complementoIdeia: 'É o grupo condicionado: a porta existe, mas tem fechadura.',
    explicacao: 'O inciso II também alcança crime praticado no estrangeiro, mas a aplicação da lei brasileira depende das cinco condições cumulativas do parágrafo 2º. Faltando uma, a lei brasileira não se aplica por este caminho.',
    resumo: 'Inciso II só com as cinco condições do parágrafo 2º.',
    raioX: 'Função: separar o grupo condicionado. As alíneas a a c dizem quais crimes, o parágrafo 2º diz quando.',
  ),
  _PartePilotoArt7(
    rotulo: 'Inciso II, Alínea a',
    trecho: 'a) que, por tratado ou convenção, o Brasil se obrigou a reprimir;',
    ideia: 'Crime que o Brasil prometeu reprimir por tratado pode responder aqui.',
    complementoIdeia: 'A promessa internacional abre a porta, as condições decidem.',
    explicacao: 'Se um tratado ou convenção obriga o Brasil a reprimir aquele crime, ele entra no inciso II. Mas continua sendo grupo condicionado: a lei brasileira só se aplica com as cinco condições do parágrafo 2º.',
    resumo: 'Tratado obriga a reprimir, condições do parágrafo 2º decidem.',
    raioX: 'Quem entra: crime coberto por tratado ou convenção assumido pelo Brasil. Efeito: alcance condicionado.',
  ),
  _PartePilotoArt7(
    rotulo: 'Inciso II, Alínea b',
    trecho: 'b) praticados por brasileiro;',
    ideia: 'Brasileiro que delinque lá fora pode responder aqui, com condições.',
    complementoIdeia: 'Ser brasileiro abre a porta, mas não dispensa as cinco condições.',
    explicacao: 'O crime praticado por brasileiro no estrangeiro entra no inciso II. Para a lei brasileira se aplicar, ainda precisam se juntar as condições do parágrafo 2º, como entrar no Brasil e o fato ser punível também lá fora.',
    resumo: 'Autor brasileiro, alcance condicionado ao parágrafo 2º.',
    raioX: 'Quem entra: brasileiro que pratica crime no estrangeiro. Efeito: só responde aqui com as cinco condições.',
  ),
  _PartePilotoArt7(
    rotulo: 'Inciso II, Alínea c',
    trecho: 'c) praticados em aeronaves ou embarcações brasileiras, mercantes ou de propriedade privada, quando em território estrangeiro e aí não sejam julgados.',
    ideia: 'Crime em avião ou navio brasileiro lá fora, sem julgamento lá, pode vir para cá.',
    complementoIdeia: 'Vale para aeronave e embarcação mercante ou privada, em território estrangeiro.',
    explicacao: 'A alínea cobre crime praticado em aeronave ou embarcação brasileira mercante ou de propriedade privada, quando estiver em território estrangeiro e lá não for julgado. Mesmo assim, é inciso II: valem as condições do parágrafo 2º.',
    resumo: 'Aeronave ou embarcação brasileira sem julgamento lá, com condições.',
    raioX: 'Quem entra: crime a bordo, em território estrangeiro e sem julgamento lá. Se já houve julgamento lá, a alínea não abre.',
  ),
  _PartePilotoArt7(
    rotulo: 'Parágrafo 1º',
    trecho: '§ 1º Nos casos do inciso I, o agente é punido segundo a lei brasileira, ainda que absolvido ou condenado no estrangeiro.',
    ideia: 'No inciso I, nem absolvição lá fora impede a punição aqui.',
    complementoIdeia: 'Condenado lá também não impede: a lei brasileira pune de qualquer forma.',
    explicacao: 'O parágrafo 1º dá força total ao inciso I. Mesmo que o agente já tenha sido absolvido ou condenado no estrangeiro pelo mesmo fato, ele é punido segundo a lei brasileira. É o contrário do inciso II, onde a absolvição lá fora bloqueia.',
    resumo: 'Inciso I pune mesmo com absolvição ou condenação lá fora.',
    raioX: 'Função: reforçar o inciso I e afastar o efeito do julgamento estrangeiro nesses casos.',
  ),
  _PartePilotoArt7(
    rotulo: 'Parágrafo 2º',
    trecho: '§ 2º Nos casos do inciso II, a aplicação da lei brasileira depende do concurso das seguintes condições:',
    ideia: 'No inciso II, a lei brasileira só entra com todas as condições juntas.',
    complementoIdeia: 'São cinco condições cumulativas: faltou uma, não se aplica.',
    explicacao: 'O parágrafo 2º é a fechadura do inciso II. As alíneas a a e listam cinco condições que precisam concorrer ao mesmo tempo. É aqui que a maioria dos casos do inciso II trava.',
    resumo: 'Parágrafo 2º: cinco condições juntas ou nada.',
    raioX: 'Função: condicionar o inciso II. Cada alínea é uma condição, todas obrigatórias.',
  ),
  _PartePilotoArt7(
    rotulo: 'Parágrafo 2º, Alínea a',
    trecho: 'a) entrar o agente no território nacional;',
    ideia: 'Primeira condição: a pessoa precisa entrar no Brasil.',
    complementoIdeia: 'Sem entrar no território nacional, a lei brasileira não se aplica pelo inciso II.',
    explicacao: 'A entrada do agente no território nacional é a condição de abertura do parágrafo 2º. Enquanto ele estiver fora, o inciso II não produz efeito por este caminho.',
    resumo: 'Condição 1: entrar no Brasil.',
    raioX: 'O que pede: presença do agente no território nacional. Sem isso, as outras condições nem são examinadas.',
  ),
  _PartePilotoArt7(
    rotulo: 'Parágrafo 2º, Alínea b',
    trecho: 'b) ser o fato punível também no país em que foi praticado;',
    ideia: 'Segunda condição: o fato também precisa ser crime lá fora.',
    complementoIdeia: 'Se no país do fato aquilo é permitido, a lei brasileira não alcança pelo inciso II.',
    explicacao: 'É a dupla punibilidade: o fato precisa ser punível no Brasil e também no país onde foi praticado. Faltando a punibilidade lá fora, a condição falha e o inciso II não se aplica.',
    resumo: 'Condição 2: punível aqui e lá fora.',
    raioX: 'O que pede: crime nos dois países. Efeito de faltar: fecha a porta do inciso II.',
  ),
  _PartePilotoArt7(
    rotulo: 'Parágrafo 2º, Alínea c',
    trecho: 'c) estar o crime incluído entre aqueles pelos quais a lei brasileira autoriza a extradição;',
    ideia: 'Terceira condição: precisa ser crime que admite extradição em tese.',
    complementoIdeia: 'Crime pequeno, que não autoriza extradição, fica fora do inciso II.',
    explicacao: 'O crime precisa estar entre aqueles pelos quais a lei brasileira autoriza a extradição. É um filtro de gravidade: fato leve demais não justifica alcançar o crime praticado no estrangeiro por este caminho.',
    resumo: 'Condição 3: crime extraditável em tese.',
    raioX: 'O que pede: crime no rol que autoriza extradição. Sem isso, inciso II não se aplica.',
  ),
  _PartePilotoArt7(
    rotulo: 'Parágrafo 2º, Alínea d',
    trecho: 'd) não ter sido o agente absolvido no estrangeiro ou não ter aí cumprido a pena;',
    ideia: 'Quarta condição: nada de absolvição ou pena já cumprida lá fora.',
    complementoIdeia: 'Aqui é o contrário do inciso I: julgamento lá fora bloqueia.',
    explicacao: 'Se o agente já foi absolvido no estrangeiro ou já cumpriu a pena lá, a condição falha e a lei brasileira não se aplica pelo inciso II. Compare com o parágrafo 1º, onde isso não impede nada.',
    resumo: 'Condição 4: sem absolvição nem pena cumprida lá.',
    raioX: 'O que pede: fato ainda não resolvido lá fora. Absolvido ou pena cumprida fecha a porta.',
  ),
  _PartePilotoArt7(
    rotulo: 'Parágrafo 2º, Alínea e',
    trecho: 'e) não ter sido o agente perdoado no estrangeiro ou, por outro motivo, não estar extinta a punibilidade, segundo a lei mais favorável.',
    ideia: 'Quinta condição: punibilidade ainda viva, sem perdão lá fora.',
    complementoIdeia: 'Perdão no estrangeiro ou punibilidade extinta encerram o caminho do inciso II.',
    explicacao: 'A última condição olha se a punibilidade continua existindo: o agente não pode ter sido perdoado no estrangeiro nem estar extinta a punibilidade por outro motivo, segundo a lei mais favorável.',
    resumo: 'Condição 5: punibilidade não extinta.',
    raioX: 'O que pede: punibilidade viva pela lei mais favorável. Extinta, o inciso II não alcança.',
  ),
  _PartePilotoArt7(
    rotulo: 'Parágrafo 3º',
    trecho: '§ 3º A lei brasileira aplica-se também ao crime cometido por estrangeiro contra brasileiro fora do Brasil, se, reunidas as condições previstas no parágrafo anterior:',
    ideia: 'Estrangeiro que atinge brasileiro lá fora também pode responder aqui.',
    complementoIdeia: 'Aqui quem liga o caso ao Brasil é a vítima brasileira.',
    explicacao: 'O parágrafo 3º protege a vítima brasileira: crime de estrangeiro contra brasileiro fora do Brasil também fica sujeito à lei brasileira, desde que reunidas as condições do parágrafo 2º e mais as duas exigências das alíneas a e b.',
    resumo: 'Vítima brasileira lá fora, com condições e requisição.',
    raioX: 'Função: alcançar o autor estrangeiro pela vítima brasileira. Sem as condições, não se aplica.',
  ),
  _PartePilotoArt7(
    rotulo: 'Parágrafo 3º, Alínea a',
    trecho: 'a) não foi pedida ou foi negada a extradição;',
    ideia: 'Primeira exigência: extradição não pedida ou negada.',
    complementoIdeia: 'Se a extradição foi pedida e concedida, este caminho não é o usado.',
    explicacao: 'Para o parágrafo 3º valer, a extradição do estrangeiro não pode ter sido pedida, ou, se pedida, precisa ter sido negada. É o que justifica julgar aqui em vez de trazer a pessoa para cá por extradição.',
    resumo: 'Exigência 1: extradição não pedida ou negada.',
    raioX: 'O que pede: caminho da extradição fechado ou nem tentado. Sem isso, parágrafo 3º não abre.',
  ),
  _PartePilotoArt7(
    rotulo: 'Parágrafo 3º, Alínea b',
    trecho: 'b) houve requisição do Ministro da Justiça.',
    ideia: 'Segunda exigência: o Ministro da Justiça precisa requisitar.',
    complementoIdeia: 'Sem a requisição, o parágrafo 3º não se aplica, mesmo com vítima brasileira.',
    explicacao: 'A requisição do Ministro da Justiça é a chave final do parágrafo 3º. Somada às condições do parágrafo 2º e à extradição não pedida ou negada, ela autoriza aplicar a lei brasileira ao estrangeiro que atingiu brasileiro fora do Brasil.',
    resumo: 'Exigência 2: requisição do Ministro da Justiça.',
    raioX: 'O que pede: ato do Ministro da Justiça. É condição obrigatória, não detalhe.',
  ),
];

class _IdeiaPilotoArt7 extends StatelessWidget {
  const _IdeiaPilotoArt7({required this.fonte});

  final double fonte;

  @override
  Widget build(BuildContext context) {
    // Ideia e so a central, em card unico direto. Sem Caput, sem
    // Outras ideias e sem alternancia embaixo: Caput, Inciso,
    // Alinea e Paragrafo moram na Explicacao unificada.
    final central = _partesArt7.first;
    return _CardIdeiaPiloto(
      fonte: fonte,
      chave: const Key('ideia-card-unico-vermelho-art7'),
      chaveBrilho: const Key('ideia-brilho-painel-inicio-art7'),
      selo: 'IDEIA CENTRAL',
      frase: central.ideia,
      complemento: central.complementoIdeia,
    );
  }
}

class _ExplicacaoPilotoArt7 extends StatelessWidget {
  const _ExplicacaoPilotoArt7({required this.fonte});

  final double fonte;

  @override
  Widget build(BuildContext context) {
    // Folha unica da aba Entenda: as 20 partes visiveis de uma
    // vez, na ordem do artigo, cada ramo com resumo, explicacao,
    // trecho original e funcao da parte, e as palavras do artigo
    // no rodape, sem repetir a parte em duas folhas. Pegadinha
    // nao entra, tem aba propria.
    return FolhaMapaArtigoCp(
      numero: 7,
      formato: 'Entenda',
      tituloCentral: 'Extraterritorialidade',
      resumoCentral:
          'Parte por parte, na ordem do artigo, com o trecho original e a função de cada Inciso, Alínea e Parágrafo. Comece pela central, o Caput, e desça.',
      fonte: fonte,
      ramos: [
        for (final parte in _partesArt7)
          RamoFolhaMapaArtigoCp(
            titulo: parte.rotulo,
            palavraChave: parte.resumo,
            resumo: parte.explicacao,
            itens: ['Trecho: ${parte.trecho}', parte.raioX],
          ),
        const RamoFolhaMapaArtigoCp(
          titulo: 'Ligações diretas',
          palavraChave: 'Territorialidade, lugar do crime e pena cumprida',
          resumo:
              'O art. 5º é a regra geral da territorialidade, crime no Brasil sob lei brasileira. O art. 6º diz onde o crime se considera praticado. O art. 8º manda atenuar ou computar a pena já cumprida no estrangeiro pelo mesmo crime.',
          icone: Icons.link_outlined,
        ),
      ],
      rodape: _TermosPilotoArt7(fonte: fonte),
    );
  }
}

class _ExemploPilotoArt7 extends StatelessWidget {
  const _ExemploPilotoArt7({required this.fonte});

  final double fonte;

  @override
  Widget build(BuildContext context) {
    return FolhaMapaArtigoCp(
      numero: 7,
      formato: 'Exemplo',
      tituloCentral: 'Extraterritorialidade',
      resumoCentral:
          'Três cenas, três respostas. Mesmo cenário, crime fora do Brasil. O que muda a resposta é em qual inciso a cena cai e se as condições se juntam.',
      fonte: fonte,
      mostrarPersonagem: false,
      imagemCena: const ImagemExemploArtigoCp(
        numero: 7,
        titulo: 'Crime fora do Brasil, lei brasileira alcançando',
      ),
      ramos: const [
        RamoFolhaMapaArtigoCp(
          titulo: 'Cena 1',
          palavraChave: 'Brasileiro furta no exterior e volta',
          resumo:
              'Cai no inciso II, alínea b. Se o furto também é punível lá, o crime é extraditável em tese, ele não foi absolvido nem cumpriu pena lá e a punibilidade não está extinta, a lei brasileira alcança o fato.',
          icone: Icons.flight_takeoff_outlined,
        ),
        RamoFolhaMapaArtigoCp(
          titulo: 'Cena 2',
          palavraChave: 'Atentado contra o Presidente, lá fora',
          resumo:
              'Cai no inciso I, alínea a. A lei brasileira alcança direto, e pelo parágrafo 1º mesmo que haja absolvição ou condenação no estrangeiro.',
          icone: Icons.shield_outlined,
        ),
        RamoFolhaMapaArtigoCp(
          titulo: 'Cena 3',
          palavraChave: 'Estrangeiro atinge brasileiro, lá fora',
          resumo:
              'Cai no parágrafo 3º. Precisa das condições do parágrafo 2º, de a extradição não ter sido pedida ou ter sido negada e da requisição do Ministro da Justiça.',
          icone: Icons.person_search_outlined,
        ),
        RamoFolhaMapaArtigoCp(
          titulo: 'Cena 4',
          palavraChave: 'Crime em navio brasileiro privado',
          resumo:
              'Embarcação brasileira mercante ou privada, em território estrangeiro e sem julgamento lá: inciso II, alínea c, ainda dependendo das condições do parágrafo 2º.',
          icone: Icons.directions_boat_outlined,
        ),
        RamoFolhaMapaArtigoCp(
          titulo: 'A pergunta que decide',
          palavraChave: 'Localize a cena antes de responder',
          resumo:
              'É inciso I, inciso II ou parágrafo 3º? Só depois confira se as condições daquele grupo estão completas.',
          icone: Icons.alt_route_outlined,
        ),
      ],
    );
  }
}

class _TermosPilotoArt7 extends StatelessWidget {
  const _TermosPilotoArt7({required this.fonte});

  final double fonte;

  @override
  Widget build(BuildContext context) {
    // Termos define as palavras do artigo. A comparacao entre
    // conceitos parecidos mora em Diferencas, e o erro de prova
    // mora em Pegadinhas.
    return Column(
      key: const Key('termos-piloto-cp-art7'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _CabecalhoPiloto(
          icone: Icons.translate_outlined,
          selo: 'TERMOS DO ARTIGO',
          titulo: 'As palavras, sem juridiquês',
          subtitulo:
              'Cada termo abaixo aparece no art. 7º ou é necessário para entender quando a lei brasileira alcança o crime cometido lá fora.',
        ),
        const SizedBox(height: 16),
        _GradePiloto(
          filhos: [
            _CardPiloto(
              fonte: fonte,
              icone: Icons.public_outlined,
              cor: corPrincipalClara,
              titulo: 'Extraterritorialidade',
              texto:
                  'Aplicação da lei brasileira a crime cometido fora do território nacional, nas hipóteses que o artigo lista.',
            ),
            _CardPiloto(
              fonte: fonte,
              icone: Icons.person_outline,
              cor: const Color(0xFFFACC15),
              titulo: 'Agente',
              texto:
                  'A pessoa que praticou o crime. É dela que o artigo fala ao exigir entrada no Brasil ou ao tratar de absolvição lá fora.',
            ),
            _CardPiloto(
              fonte: fonte,
              icone: Icons.verified_outlined,
              cor: const Color(0xFF38BDF8),
              titulo: 'Fé pública',
              texto:
                  'A confiança que a sociedade deposita em documentos, moedas, selos e atos oficiais. Crime contra ela atinge essa confiança.',
            ),
            _CardPiloto(
              fonte: fonte,
              icone: Icons.groups_outlined,
              cor: const Color(0xFFFB923C),
              titulo: 'Genocídio',
              texto:
                  'Crime de destruir, no todo ou em parte, grupo nacional, étnico, racial ou religioso. No inciso I, só entra quando o agente é brasileiro ou domiciliado no Brasil.',
            ),
            _CardPiloto(
              fonte: fonte,
              icone: Icons.handshake_outlined,
              cor: const Color(0xFF34D399),
              titulo: 'Tratado ou convenção',
              texto:
                  'Acordo internacional pelo qual o Brasil se obrigou a reprimir determinado crime, como prevê o inciso II, alínea a.',
            ),
            _CardPiloto(
              fonte: fonte,
              icone: Icons.swap_horiz_outlined,
              cor: const Color(0xFFA78BFA),
              titulo: 'Extradição',
              texto:
                  'Entrega de uma pessoa por um país a outro para responder a processo ou cumprir pena. O artigo usa a ideia duas vezes: crime extraditável em tese e extradição não pedida ou negada.',
            ),
            _CardPiloto(
              fonte: fonte,
              icone: Icons.hourglass_empty_outlined,
              cor: corPrincipalClara,
              titulo: 'Punibilidade',
              texto:
                  'A possibilidade jurídica de punir. Se ela já se extinguiu, por perdão lá fora ou outro motivo, a condição do parágrafo 2º falha.',
            ),
            _CardPiloto(
              fonte: fonte,
              icone: Icons.mark_email_read_outlined,
              cor: const Color(0xFFFACC15),
              titulo: 'Requisição do Ministro da Justiça',
              texto:
                  'Pedido formal do Ministro da Justiça exigido no parágrafo 3º para a lei brasileira alcançar o estrangeiro que atingiu brasileiro lá fora.',
            ),
          ],
        ),
      ],
    );
  }
}

class _DiferencasPilotoArt7 extends StatelessWidget {
  const _DiferencasPilotoArt7({required this.fonte});

  final double fonte;

  @override
  Widget build(BuildContext context) {
    // Diferencas compara conceitos parecidos pelo criterio que os
    // separa. Nao repete o passo a passo da Explicacao, a anatomia
    // da Explicacao nem os erros de prova de Pegadinhas.
    return Column(
      key: const Key('diferencas-piloto-cp-art7'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _CabecalhoPiloto(
          icone: Icons.compare_arrows_outlined,
          selo: 'DIFERENÇAS DO ARTIGO',
          titulo: 'Parecidos, mas não iguais',
          subtitulo:
              'Compare pelo critério que separa cada par. É essa fronteira que a questão costuma trocar.',
        ),
        const SizedBox(height: 16),
        _ComparativoPiloto(
          fonte: fonte,
          pergunta: 'Qual é a força de cada grupo?',
          tituloEsquerda: 'Inciso I',
          textoEsquerda:
              'Alcança direto. Pelo parágrafo 1º, mesmo com absolvição ou condenação no estrangeiro.',
          corEsquerda: corPrincipalClara,
          tituloDireita: 'Inciso II',
          textoDireita:
              'Só alcança com as cinco condições do parágrafo 2º reunidas ao mesmo tempo.',
          corDireita: const Color(0xFFFACC15),
          conclusao:
              'Inciso I é extraterritorialidade incondicionada. Inciso II é condicionada.',
        ),
        const SizedBox(height: 12),
        _ComparativoPiloto(
          fonte: fonte,
          pergunta: 'Onde o crime foi cometido?',
          tituloEsquerda: 'Territorialidade, art. 5º',
          textoEsquerda:
              'Crime praticado no território nacional fica sob a lei brasileira, como regra geral.',
          corEsquerda: const Color(0xFF38BDF8),
          tituloDireita: 'Extraterritorialidade, art. 7º',
          textoDireita:
              'Crime praticado no estrangeiro só fica sob a lei brasileira nas hipóteses listadas.',
          corDireita: const Color(0xFF34D399),
          conclusao:
              'Dentro do Brasil, a regra é a lei brasileira. Fora, ela é exceção listada.',
        ),
        const SizedBox(height: 12),
        _ComparativoPiloto(
          fonte: fonte,
          pergunta: 'A pessoa já foi absolvida lá fora. E agora?',
          tituloEsquerda: 'Caso do inciso I',
          textoEsquerda:
              'A absolvição no estrangeiro não impede a punição pela lei brasileira, parágrafo 1º.',
          corEsquerda: corPrincipalClara,
          tituloDireita: 'Caso do inciso II',
          textoDireita:
              'A absolvição lá fora quebra uma condição do parágrafo 2º e impede a aplicação.',
          corDireita: const Color(0xFFFB923C),
          conclusao:
              'A mesma absolvição tem efeito oposto conforme o inciso da cena.',
        ),
        const SizedBox(height: 12),
        _ComparativoPiloto(
          fonte: fonte,
          pergunta: 'Quem é a vítima e quem praticou?',
          tituloEsquerda: 'Inciso II, alínea b',
          textoEsquerda:
              'Crime praticado por brasileiro no estrangeiro, com as condições do parágrafo 2º.',
          corEsquerda: const Color(0xFFA78BFA),
          tituloDireita: 'Parágrafo 3º',
          textoDireita:
              'Crime de estrangeiro contra brasileiro fora do Brasil, com condições, extradição não pedida ou negada e requisição do Ministro da Justiça.',
          corDireita: const Color(0xFF38BDF8),
          conclusao:
              'Num, o brasileiro é o agente. No outro, o brasileiro é a vítima.',
        ),
      ],
    );
  }
}

class _PegadinhasPilotoArt7 extends StatelessWidget {
  const _PegadinhasPilotoArt7({required this.fonte});

  final double fonte;

  @override
  Widget build(BuildContext context) {
    // Lugar proprio das confusoes. Nada daqui se repete dentro de
    // Explicacao ou Exemplo, e nada de la se repete aqui.
    return Column(
      key: const Key('pegadinhas-piloto-cp-art7'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _CabecalhoPiloto(
          icone: Icons.troubleshoot_outlined,
          selo: 'PEGADINHAS DO ARTIGO',
          titulo: 'Onde a banca tenta confundir',
          subtitulo:
              'As trocas mais comuns em prova: tratar o inciso II como direto, esquecer uma condição e ampliar hipótese que o texto fechou.',
        ),
        const SizedBox(height: 16),
        _GradePiloto(
          filhos: [
            _CardPiloto(
              fonte: fonte,
              icone: Icons.public_off_outlined,
              cor: const Color(0xFFFB923C),
              titulo: 'Nem todo crime lá fora entra',
              texto:
                  'A lei brasileira não alcança qualquer crime no estrangeiro. Só as hipóteses dos incisos I e II e o caso do parágrafo 3º.',
            ),
            _CardPiloto(
              fonte: fonte,
              icone: Icons.flight_land_outlined,
              cor: corPrincipalClara,
              titulo: 'Brasileiro lá fora não é automático',
              texto:
                  'Crime praticado por brasileiro é inciso II, alínea b. Sem as cinco condições do parágrafo 2º, a lei brasileira não se aplica.',
            ),
            _CardPiloto(
              fonte: fonte,
              icone: Icons.gavel_outlined,
              cor: const Color(0xFF38BDF8),
              titulo: 'Absolvido lá fora: depende do inciso',
              texto:
                  'No inciso I, a absolvição estrangeira não impede. No inciso II, impede. Trocar os dois é a pegadinha clássica.',
            ),
            _CardPiloto(
              fonte: fonte,
              icone: Icons.directions_boat_outlined,
              cor: const Color(0xFF34D399),
              titulo: 'Navio e avião têm recorte',
              texto:
                  'O inciso II, alínea c, fala de aeronaves e embarcações brasileiras mercantes ou privadas, em território estrangeiro e sem julgamento lá. Não é qualquer aeronave em qualquer lugar.',
            ),
            _CardPiloto(
              fonte: fonte,
              icone: Icons.person_search_outlined,
              cor: const Color(0xFFA78BFA),
              titulo: 'Vítima brasileira não basta',
              texto:
                  'No parágrafo 3º, além da vítima brasileira, precisa das condições do parágrafo 2º, da extradição não pedida ou negada e da requisição do Ministro da Justiça.',
            ),
            _CardPiloto(
              fonte: fonte,
              icone: Icons.groups_outlined,
              cor: const Color(0xFFFACC15),
              titulo: 'Genocídio tem agente certo',
              texto:
                  'No inciso I, alínea d, genocídio só entra quando o agente for brasileiro ou domiciliado no Brasil.',
            ),
          ],
        ),
      ],
    );
  }
}

class _IdeiaPiloto extends StatelessWidget {
  const _IdeiaPiloto({required this.fonte});

  final double fonte;

  @override
  Widget build(BuildContext context) {
    return _CardIdeiaPiloto(
      fonte: fonte,
      chave: const Key('ideia-card-unico-vermelho'),
      chaveBrilho: const Key('ideia-brilho-painel-inicio'),
      selo: 'IDEIA CENTRAL',
      frase: 'Ninguém pode ser punido por um crime que ainda não existia.',
      complemento: 'E nenhuma pena vale se ela não estava prevista antes.',
    );
  }
}

class _CardIdeiaPiloto extends StatelessWidget {
  const _CardIdeiaPiloto({
    required this.fonte,
    required this.chave,
    required this.chaveBrilho,
    required this.frase,
    required this.complemento,
    this.selo = 'IDEIA',
  });

  final double fonte;
  final Key chave;
  final Key chaveBrilho;
  final String frase;
  final String complemento;
  final String selo;

  @override
  Widget build(BuildContext context) {
    // Ideia e uma frase concreta e direta, num card unico no mesmo
    // vermelho translucido do cabecalho da Explicacao, nunca vermelho
    // forte cheio. Atras do texto, o mesmo BrilhoAmbiente do painel
    // do Inicio: brilho subindo por baixo, icones juridicos subindo
    // com deriva e brasas luminosas, sem capturar toque. O
    // aprofundamento mora na Explicacao unificada, nao aqui.
    // Tipografia menor e legivel, correcao de Wesley em
    // 2026-12-23: frase no maximo 19 no celular e 21 em
    // tela larga, complemento acompanhando, sem cortar.
    final telaLarga = MediaQuery.sizeOf(context).width >= 600;
    final tamanhoFrase = (fonte + (telaLarga ? 4 : 3))
        .clamp(18.0, telaLarga ? 21.0 : 19.0)
        .toDouble();
    final tamanhoComplemento =
        fonte.clamp(15.0, telaLarga ? 16.0 : 15.5).toDouble();
    return Container(
      key: chave,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            corPrincipal.withValues(alpha: .24),
            const Color(0xFF202127),
          ],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: corPrincipal.withValues(alpha: .42)),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: BrilhoAmbiente(key: chaveBrilho),
          ),
          Padding(
            padding: telaLarga
                ? const EdgeInsets.fromLTRB(22, 22, 22, 22)
                : const EdgeInsets.fromLTRB(18, 20, 18, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: telaLarga ? 42 : 38,
                      height: telaLarga ? 42 : 38,
                      decoration: BoxDecoration(
                        color: corPrincipal.withValues(alpha: .18),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        Icons.lightbulb_outline,
                        color: corPrincipalClara,
                        size: telaLarga ? 23 : 21,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                      selo,
                      style: const TextStyle(
                        color: corPrincipalClara,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        letterSpacing: .8,
                      ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: telaLarga ? 16 : 14),
                SelectableText(
                  frase,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: tamanhoFrase,
                    height: 1.42,
                    fontWeight: FontWeight.w400,
                  ),
                ),
                const SizedBox(height: 12),
                SelectableText(
                  complemento,
                  style: TextStyle(
                    color: const Color(0xFFD7DAE0),
                    fontSize: tamanhoComplemento,
                    height: 1.55,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ExplicacaoPiloto extends StatelessWidget {
  const _ExplicacaoPiloto({required this.fonte});

  final double fonte;

  @override
  Widget build(BuildContext context) {
    // Folha unica da aba Entenda: as duas travas com a anatomia
    // de cada metade do texto, como conferir um caso, pergunta e
    // resposta, lei nova favoravel, ligacoes e as palavras do
    // artigo no rodape, sem repetir a mesma metade em duas
    // folhas. Pegadinha nao entra, tem aba propria.
    return FolhaMapaArtigoCp(
      numero: 1,
      formato: 'Entenda',
      tituloCentral: 'Anterioridade da lei',
      resumoCentral:
          'O artigo tem duas travas. Uma protege contra crime criado depois do fato. A outra protege contra pena criada ou aumentada depois dele.',
      fonte: fonte,
      ramos: const [
        RamoFolhaMapaArtigoCp(
          titulo: 'Primeira trava',
          palavraChave: 'Sem lei anterior, sem crime',
          resumo:
              'A conduta só pode ser tratada como crime se uma lei anterior ao fato já a definia como crime. Lei nova não volta no tempo para prejudicar.',
          icone: Icons.block_outlined,
          itens: [
            'Não há crime: resultado proibido sem a base legal exigida.',
            'Sem lei anterior: a lei precisa existir antes do fato.',
            'Que o defina: a lei precisa descrever a conduta como crime.',
          ],
        ),
        RamoFolhaMapaArtigoCp(
          titulo: 'Segunda trava',
          palavraChave: 'Sem previsão anterior, sem pena',
          resumo:
              'Não basta a conduta ser crime. A pena aplicável também precisa estar prevista em lei antes do fato, com seus limites.',
          icone: Icons.balance_outlined,
          itens: [
            'Não há pena: sem base legal prévia, não há punição penal.',
            'Sem prévia cominação legal: a pena precisa estar prevista em lei antes do fato.',
          ],
        ),
        RamoFolhaMapaArtigoCp(
          titulo: 'Como conferir um caso',
          palavraChave: 'Data, definição, pena e aplicação',
          resumo: 'A conferência segue a ordem do tempo, sem pular etapa.',
          icone: Icons.fact_check_outlined,
          itens: [
            'Quando o fato aconteceu: marque a data da ação ou da omissão.',
            'A lei já definia aquilo como crime: se a definição veio depois, o fato anterior não vira crime por essa lei nova.',
            'A pena já estava prevista: confira a pena e os limites que existiam na data do fato.',
            'Só então o juiz aplica: o juiz interpreta e aplica a lei ao caso concreto, sem criar crime nem pena.',
          ],
        ),
        RamoFolhaMapaArtigoCp(
          titulo: 'Pergunta e resposta',
          palavraChave: 'Quem define crime e pena?',
          resumo: 'A lei. O juiz aplica, não cria.',
          icone: Icons.help_outline,
          itens: [
            'O que precisa existir antes: lei definindo o crime e prevendo a pena.',
            'Antes de quê: antes da ação ou da omissão da pessoa.',
            'Lei nova mais grave alcança fato antigo: não, isso violaria a anterioridade do art. 1º.',
            'Lei nova mais favorável pode alcançar: pode, pela regra do art. 2º do Código Penal.',
          ],
        ),
        RamoFolhaMapaArtigoCp(
          titulo: 'Lei nova favorável',
          palavraChave: 'E se a lei nova ajudar a pessoa?',
          resumo:
              'Aí entra o art. 2º do Código Penal: lei posterior que descriminaliza a conduta ou favorece a pessoa pode alcançar fatos anteriores. O art. 1º impede a volta prejudicial, não o benefício legal.',
          icone: Icons.history_outlined,
        ),
        RamoFolhaMapaArtigoCp(
          titulo: 'Ligações diretas',
          palavraChave: 'Constituição e artigos vizinhos',
          resumo:
              'Constituição, art. 5º, XXXIX, repete a legalidade penal. Código Penal, art. 2º, trata da lei posterior favorável. O art. 3º cuida da lei excepcional ou temporária.',
          icone: Icons.link_outlined,
        ),
      ],
      rodape: _TermosPiloto(fonte: fonte),
    );
  }
}

class _ExemploPiloto extends StatelessWidget {
  const _ExemploPiloto({required this.fonte});

  final double fonte;

  @override
  Widget build(BuildContext context) {
    return FolhaMapaArtigoCp(
      numero: 1,
      formato: 'Exemplo',
      tituloCentral: 'Anterioridade da lei',
      resumoCentral:
          'A mesma conduta, em datas diferentes. Imagine vender o produto X. Em janeiro ela ainda não era crime. Em fevereiro, uma lei nova passa a defini-la como crime.',
      fonte: fonte,
      mostrarPersonagem: false,
      imagemCena: const ImagemExemploArtigoCp(
        numero: 1,
        titulo: 'A lei precisa existir antes da conduta',
      ),
      ramos: const [
        RamoFolhaMapaArtigoCp(
          titulo: 'Linha do tempo',
          palavraChave: 'Janeiro, fevereiro e depois',
          resumo: 'A data do fato decide qual lei pode alcançar a conduta.',
          icone: Icons.timeline_outlined,
          itens: [
            'Janeiro: a pessoa vende o produto X, ainda sem lei definindo isso como crime.',
            'Fevereiro: a lei nova é publicada e entra em vigor, definindo a conduta como crime, com pena prevista.',
            'Depois: tentam punir o fato de janeiro, mas não pode, porque a lei de fevereiro não é anterior ao fato.',
          ],
        ),
        RamoFolhaMapaArtigoCp(
          titulo: 'Fato em janeiro',
          palavraChave: 'Não pode ser punido pela lei de fevereiro',
          resumo:
              'Quando a pessoa agiu, ainda não havia lei anterior definindo a conduta como crime.',
          icone: Icons.event_busy_outlined,
        ),
        RamoFolhaMapaArtigoCp(
          titulo: 'Fato depois da lei',
          palavraChave: 'Aí sim pode responder',
          resumo:
              'Se a pessoa pratica a conduta depois que a lei já está vigente, pode responder pelo crime e pela pena previstos nela.',
          icone: Icons.event_available_outlined,
        ),
        RamoFolhaMapaArtigoCp(
          titulo: 'Pena que aumenta depois',
          palavraChave: 'E se só a pena aumentar depois?',
          resumo:
              'A pena maior nova não alcança o fato antigo para prejudicar a pessoa. Vale a previsão que já existia quando a conduta foi praticada, salvo lei posterior mais favorável, na regra do art. 2º.',
          icone: Icons.trending_up_outlined,
        ),
      ],
    );
  }
}

class _PegadinhasPiloto extends StatelessWidget {
  const _PegadinhasPiloto({required this.fonte});

  final double fonte;

  @override
  Widget build(BuildContext context) {
    // Lugar proprio das confusoes. Nada daqui se repete dentro de
    // Explicacao ou Exemplo, e nada de la se repete aqui.
    return Column(
      key: const Key('pegadinhas-piloto-cp-art1'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _CabecalhoPiloto(
          icone: Icons.troubleshoot_outlined,
          selo: 'PEGADINHAS DO ARTIGO',
          titulo: 'Onde a banca tenta confundir',
          subtitulo:
              'As trocas mais comuns em prova: anterioridade não é impunidade, semelhança não é lei e lei favorável não é lei grave voltando no tempo.',
        ),
        const SizedBox(height: 16),
        _GradePiloto(
          filhos: [
            _CardPiloto(
              fonte: fonte,
              icone: Icons.gavel_outlined,
              cor: const Color(0xFFFB923C),
              titulo: 'Anterioridade não é impunidade',
              texto:
                  'Se a lei já existia antes do fato, a punição pode ocorrer normalmente. O art. 1º só barra crime ou pena criados depois da conduta.',
            ),
            _CardPiloto(
              fonte: fonte,
              icone: Icons.warning_amber_outlined,
              cor: corPrincipalClara,
              titulo: 'Analogia prejudicial não cria crime',
              texto:
                  'Conduta parecida com a proibida, mas fora do texto da lei, não vira crime por semelhança. Punir por analogia em prejuízo da pessoa é proibido.',
            ),
            _CardPiloto(
              fonte: fonte,
              icone: Icons.groups_outlined,
              cor: const Color(0xFF38BDF8),
              titulo: 'O que não basta',
              texto:
                  'Reprovação moral, costume, notícia, vontade da autoridade ou semelhança com outro crime não substituem a lei anterior.',
            ),
            _CardPiloto(
              fonte: fonte,
              icone: Icons.swap_horiz_outlined,
              cor: const Color(0xFF34D399),
              titulo: 'Favorável volta, grave não volta',
              texto:
                  'Lei posterior mais favorável pode alcançar fato antigo pelo art. 2º. Lei posterior mais grave, nunca, porque isso quebra a anterioridade.',
            ),
          ],
        ),
      ],
    );
  }
}

class _TermosPiloto extends StatelessWidget {
  const _TermosPiloto({required this.fonte});

  final double fonte;

  @override
  Widget build(BuildContext context) {
    // Termos define as palavras do artigo. A comparacao entre
    // conceitos parecidos mora em Diferencas, e o erro de prova
    // mora em Pegadinhas.
    return Column(
      key: const Key('termos-piloto-cp-art1'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _CabecalhoPiloto(
          icone: Icons.translate_outlined,
          selo: 'TERMOS DO ARTIGO',
          titulo: 'As palavras, sem juridiquês',
          subtitulo:
              'Cada termo abaixo aparece no art. 1º ou é necessário para entender a frase dele sem trocar o sentido.',
        ),
        const SizedBox(height: 16),
        _GradePiloto(
          filhos: [
            _CardPiloto(
              fonte: fonte,
              icone: Icons.balance_outlined,
              cor: corPrincipalClara,
              titulo: 'Legalidade',
              texto:
                  'Crime e pena só existem quando uma lei os prevê. Autoridade, costume e reprovação moral não criam crime.',
            ),
            _CardPiloto(
              fonte: fonte,
              icone: Icons.schedule_outlined,
              cor: const Color(0xFFFACC15),
              titulo: 'Anterioridade',
              texto:
                  'A lei precisa existir antes da conduta. Lei criada depois não transforma o fato antigo em crime.',
            ),
            _CardPiloto(
              fonte: fonte,
              icone: Icons.description_outlined,
              cor: const Color(0xFF38BDF8),
              titulo: 'Cominação legal',
              texto:
                  'É a pena prevista na lei para aquele crime, com a espécie e os limites que podem ser aplicados.',
            ),
            _CardPiloto(
              fonte: fonte,
              icone: Icons.event_outlined,
              cor: const Color(0xFF34D399),
              titulo: 'Lei anterior',
              texto:
                  'É a lei que já definia a conduta como crime e previa a pena quando a pessoa agiu ou deixou de agir.',
            ),
            _CardPiloto(
              fonte: fonte,
              icone: Icons.person_outline,
              cor: const Color(0xFFA78BFA),
              titulo: 'Fato',
              texto:
                  'É a ação ou a omissão da pessoa. É a data do fato que decide qual lei pode ser usada contra ela.',
            ),
            _CardPiloto(
              fonte: fonte,
              icone: Icons.gavel_outlined,
              cor: const Color(0xFFFB923C),
              titulo: 'Pena',
              texto:
                  'É a consequência prevista para o crime. Ela também precisa estar na lei antes do fato, não basta o crime existir.',
            ),
          ],
        ),
      ],
    );
  }
}

class _DiferencasPiloto extends StatelessWidget {
  const _DiferencasPiloto({required this.fonte});

  final double fonte;

  @override
  Widget build(BuildContext context) {
    // Diferencas compara conceitos parecidos pelo criterio que os
    // separa. Nao repete o passo a passo da Explicacao, a anatomia
    // da Explicacao nem os erros de prova de Pegadinhas.
    return Column(
      key: const Key('diferencas-piloto-cp-art1'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _CabecalhoPiloto(
          icone: Icons.compare_arrows_outlined,
          selo: 'DIFERENÇAS DO ARTIGO',
          titulo: 'Parecidos, mas não iguais',
          subtitulo:
              'Compare pelo critério que separa cada par. É essa fronteira que a questão costuma trocar.',
        ),
        const SizedBox(height: 16),
        _ComparativoPiloto(
          fonte: fonte,
          pergunta: 'O que cada uma exige?',
          tituloEsquerda: 'Legalidade',
          textoEsquerda:
              'Precisa existir lei definindo o crime e prevendo a pena.',
          corEsquerda: corPrincipalClara,
          tituloDireita: 'Anterioridade',
          textoDireita:
              'Essa lei precisa existir antes da ação ou da omissão.',
          corDireita: const Color(0xFFFACC15),
          conclusao:
              'Sem lei, falha a legalidade. Com lei só depois do fato, falha a anterioridade.',
        ),
        const SizedBox(height: 12),
        _ComparativoPiloto(
          fonte: fonte,
          pergunta: 'O que a lei anterior precisa dizer?',
          tituloEsquerda: 'Definir o crime',
          textoEsquerda:
              'Descrever a conduta proibida com clareza suficiente para a pessoa saber o que não pode fazer.',
          corEsquerda: const Color(0xFF38BDF8),
          tituloDireita: 'Cominar a pena',
          textoDireita:
              'Prever a consequência e os limites da punição que podem ser aplicados.',
          corDireita: const Color(0xFF34D399),
          conclusao:
              'Uma parte diz o que é proibido. A outra diz qual punição já estava prevista.',
        ),
        const SizedBox(height: 12),
        _ComparativoPiloto(
          fonte: fonte,
          pergunta: 'Qual é a relação entre elas?',
          tituloEsquerda: 'Anterioridade',
          textoEsquerda:
              'É a exigência de entrada: a lei penal precisa vir antes do fato.',
          corEsquerda: const Color(0xFFFACC15),
          tituloDireita: 'Irretroatividade prejudicial',
          textoDireita:
              'É a consequência: lei nova mais grave não volta para alcançar fato antigo.',
          corDireita: corPrincipalClara,
          conclusao:
              'A anterioridade impede a volta prejudicial. Lei posterior favorável segue a regra própria do art. 2º.',
        ),
        const SizedBox(height: 12),
        _ComparativoPiloto(
          fonte: fonte,
          pergunta: 'Onde termina o texto da lei?',
          tituloEsquerda: 'Analogia prejudicial',
          textoEsquerda:
              'Cria proibição por semelhança com outro crime, mesmo quando a conduta ficou fora do texto.',
          corEsquerda: const Color(0xFFFB923C),
          tituloDireita: 'Interpretação do texto',
          textoDireita:
              'Procura o sentido possível dentro das palavras que a lei realmente usou.',
          corDireita: const Color(0xFFA78BFA),
          conclusao:
              'Interpretar fica dentro do texto. Analogia prejudicial sai dele para punir, e isso o art. 1º não permite.',
        ),
      ],
    );
  }
}

class _ComparativoPiloto extends StatelessWidget {
  const _ComparativoPiloto({
    required this.fonte,
    required this.pergunta,
    required this.tituloEsquerda,
    required this.textoEsquerda,
    required this.corEsquerda,
    required this.tituloDireita,
    required this.textoDireita,
    required this.corDireita,
    required this.conclusao,
  });

  final double fonte;
  final String pergunta;
  final String tituloEsquerda;
  final String textoEsquerda;
  final Color corEsquerda;
  final String tituloDireita;
  final String textoDireita;
  final Color corDireita;
  final String conclusao;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF2E3036),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: .09)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            pergunta,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16.5,
              height: 1.3,
              fontWeight: FontWeight.w400,
            ),
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              final empilhar = constraints.maxWidth < 560 ||
                  MediaQuery.textScalerOf(context).scale(1) > 1.3;
              final esquerda = _LadoComparativoPiloto(
                fonte: fonte,
                titulo: tituloEsquerda,
                texto: textoEsquerda,
                cor: corEsquerda,
              );
              final direita = _LadoComparativoPiloto(
                fonte: fonte,
                titulo: tituloDireita,
                texto: textoDireita,
                cor: corDireita,
              );
              const versus = _VersusPiloto();
              if (empilhar) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    esquerda,
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 8),
                      child: Center(child: versus),
                    ),
                    direita,
                  ],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: esquerda),
                  const Padding(
                    padding: EdgeInsets.fromLTRB(10, 18, 10, 0),
                    child: versus,
                  ),
                  Expanded(child: direita),
                ],
              );
            },
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: corPrincipal.withValues(alpha: .12),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: corPrincipal.withValues(alpha: .38),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.lightbulb_outline,
                  color: corPrincipalClara,
                  size: 20,
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: SelectableText(
                    conclusao,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: fonte,
                      height: 1.45,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LadoComparativoPiloto extends StatelessWidget {
  const _LadoComparativoPiloto({
    required this.fonte,
    required this.titulo,
    required this.texto,
    required this.cor,
  });

  final double fonte;
  final String titulo;
  final String texto;
  final Color cor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cor.withValues(alpha: .10),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: cor.withValues(alpha: .38)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            titulo,
            style: TextStyle(
              color: cor,
              fontSize: 16,
              height: 1.3,
              fontWeight: FontWeight.w400,
            ),
          ),
          const SizedBox(height: 7),
          SelectableText(
            texto,
            style: TextStyle(
              color: const Color(0xFFD7DAE0),
              fontSize: fonte,
              height: 1.45,
              fontWeight: FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }
}

class _VersusPiloto extends StatelessWidget {
  const _VersusPiloto();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 38,
      height: 38,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: const Color(0xFF2E3036),
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white.withValues(alpha: .16)),
      ),
      child: const Text(
        '×',
        style: TextStyle(
          color: Colors.white,
          fontSize: 18,
          height: 1,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _CabecalhoPiloto extends StatelessWidget {
  const _CabecalhoPiloto({
    required this.icone,
    required this.selo,
    required this.titulo,
    required this.subtitulo,
  });

  final IconData icone;
  final String selo;
  final String titulo;
  final String subtitulo;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            corPrincipal.withValues(alpha: .24),
            const Color(0xFF202127),
          ],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: corPrincipal.withValues(alpha: .42)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: corPrincipal.withValues(alpha: .18),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icone, color: corPrincipalClara, size: 23),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  selo,
                  style: const TextStyle(
                    color: corPrincipalClara,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    letterSpacing: .8,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            titulo,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 23,
              height: 1.2,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            subtitulo,
            style: const TextStyle(
              color: Color(0xFFD7DAE0),
              fontSize: 15.5,
              height: 1.45,
              fontWeight: FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }
}

class _GradePiloto extends StatelessWidget {
  const _GradePiloto({required this.filhos});

  final List<Widget> filhos;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final fonteAmpliada = MediaQuery.textScalerOf(context).scale(1) > 1.3;
        if (constraints.maxWidth < 560 || fonteAmpliada) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < filhos.length; i++) ...[
                if (i > 0) const SizedBox(height: 12),
                filhos[i],
              ],
            ],
          );
        }
        return Column(
          children: [
            for (var i = 0; i < filhos.length; i += 2) ...[
              if (i > 0) const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: filhos[i]),
                  const SizedBox(width: 12),
                  Expanded(
                    child: i + 1 < filhos.length
                        ? filhos[i + 1]
                        : const SizedBox.shrink(),
                  ),
                ],
              ),
            ],
          ],
        );
      },
    );
  }
}

class _CardPiloto extends StatelessWidget {
  const _CardPiloto({
    required this.fonte,
    required this.icone,
    required this.cor,
    required this.titulo,
    required this.texto,
    this.destaque = false,
  });

  final double fonte;
  final IconData icone;
  final Color cor;
  final String titulo;
  final String texto;
  final bool destaque;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: destaque
            ? cor.withValues(alpha: .12)
            : const Color(0xFF202127),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: destaque
              ? cor.withValues(alpha: .45)
              : Colors.white.withValues(alpha: .09),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: cor.withValues(alpha: .16),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icone, color: cor, size: 21),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 7),
                  child: Text(
                    titulo,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16.5,
                      height: 1.25,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 11),
          SelectableText(
            texto,
            style: TextStyle(
              color: const Color(0xFFD7DAE0),
              fontSize: fonte,
              height: 1.5,
              fontWeight: FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }
}

class _EntradaPiloto extends StatelessWidget {
  const _EntradaPiloto({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
      builder: (context, valor, filho) => Opacity(
        opacity: valor,
        child: Transform.translate(
          offset: Offset(0, 10 * (1 - valor)),
          child: filho,
        ),
      ),
      child: child,
    );
  }
}
