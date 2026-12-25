// Parte de pilulas.dart, regra 598: arquivo gigante quebrado por
// tela, lista, player e dados, mesma biblioteca, sem mudar
// comportamento. Nao importar direto, importar pilulas.dart.

part of 'pilulas.dart';

/// As 100 pílulas com áudio confirmado no real, data/pilulas.ts e
/// data/pilulas100.ts: 10 por área, artigos 1 a 10, com Cornell e
/// resumo. Artigo fora daqui é em breve, sem URL inventada.
const pilulasDisponiveis = <PilulaDisponivel>[
  PilulaDisponivel(
      areaId: "penal",
      numero: 1,
      titulo: "Legalidade",
      duracao: "2 min 10 s",
      audioUrl:
          "$r2BaseCompartilhado/pilulas/codigo-penal/artigo-1.mp3",
      resumo:
          "Resumo em uma frase: sem lei anterior definindo o crime e a pena, ninguém pode ser punido.",
      cornell: [
        ParCornellVacatio("Quando uma conduta é crime?",
            "Só quando lei anterior já definia aquela conduta como crime."),
        ParCornellVacatio("E a pena, de onde vem?",
            "Também precisa estar cominada em lei anterior ao fato."),
        ParCornellVacatio("Lei nova pode punir fato antigo?",
            "Não. Sem lei anterior, não há crime nem pena para aquele fato."),
        ParCornellVacatio("Como eu lembro amanhã?",
            "Primeiro a lei avisa, só depois o Estado pode punir.")
      ]),
  PilulaDisponivel(
      areaId: "penal",
      numero: 2,
      titulo: "Lei penal no tempo",
      duracao: "2 min 13 s",
      audioUrl:
          "$r2BaseCompartilhado/pilulas/codigo-penal/artigo-2.mp3",
      resumo:
          "Resumo em uma frase: lei posterior mais leve beneficia a pessoa, lei mais grave não retroage.",
      cornell: [
        ParCornellVacatio("Lei nova deixou de ser crime, e agora?",
            "Ninguém pode ser punido e apagam-se os efeitos penais da condenação."),
        ParCornellVacatio("Lei nova diminuiu a pena?",
            "Vale para fatos anteriores, mesmo com sentença transitada em julgado."),
        ParCornellVacatio("Lei nova aumentou a pena?",
            "Não volta para prejudicar. Só vale para fatos depois dela."),
        ParCornellVacatio("Como eu lembro amanhã?",
            "Lei que ajuda volta no tempo. Lei que prejudica, não.")
      ]),
  PilulaDisponivel(
      areaId: "penal",
      numero: 3,
      titulo: "Lei excepcional ou temporária",
      duracao: "2 min 11 s",
      audioUrl:
          "$r2BaseCompartilhado/pilulas/codigo-penal/artigo-3.mp3",
      resumo:
          "Resumo em uma frase: o fim da lei temporária ou excepcional não apaga o fato cometido durante a vigência.",
      cornell: [
        ParCornellVacatio("O que é lei temporária?",
            "Lei com prazo certo para acabar, feita para um período determinado."),
        ParCornellVacatio("E lei excepcional?",
            "Lei para situação fora do normal, dura enquanto durar a emergência."),
        ParCornellVacatio("Acabou a lei, escapa quem agiu nela?",
            "Não. Aplica-se ao fato praticado durante a sua vigência."),
        ParCornellVacatio("Como eu lembro amanhã?",
            "Nasceu para acabar, mas quem agiu enquanto valia continua respondendo.")
      ]),
  PilulaDisponivel(
      areaId: "penal",
      numero: 4,
      titulo: "Tempo do crime",
      duracao: "2 min 21 s",
      audioUrl:
          "$r2BaseCompartilhado/pilulas/codigo-penal/artigo-4.mp3",
      resumo:
          "O crime é considerado praticado no momento da ação ou da omissão, mesmo que o resultado aconteça depois.",
      cornell: [
        ParCornellVacatio("Qual momento conta como tempo do crime?",
            "O momento da ação ou da omissão."),
        ParCornellVacatio("O resultado posterior muda a data do crime?",
            "Não, ainda que o resultado ocorra em outro momento."),
        ParCornellVacatio("Por que a regra importa?",
            "Ela ajuda a definir a lei aplicável e circunstâncias ligadas à data da conduta."),
        ParCornellVacatio(
            "No envenenamento com morte dias depois, qual data vale?",
            "A data em que a pessoa envenenou, pois foi o momento da ação.")
      ]),
  PilulaDisponivel(
      areaId: "penal",
      numero: 5,
      titulo: "Territorialidade",
      duracao: "2 min 16 s",
      audioUrl:
          "$r2BaseCompartilhado/pilulas/codigo-penal/artigo-5.mp3",
      resumo:
          "Resumo em uma frase: dentro da casa, regra da casa. Cômodo brasileiro passeando continua sendo casa. Visita estrangeira dentro da casa segue a regra da casa.",
      cornell: [
        ParCornellVacatio("Qual é a regra principal do artigo 5º?",
            "Crime cometido no território brasileiro segue a lei brasileira. Isso é a territorialidade."),
        ParCornellVacatio("E navio ou avião brasileiro lá fora?",
            "Continua sendo pedaço do Brasil. Se for do governo, sempre. Se for particular, só em alto-mar ou no espaço aéreo correspondente."),
        ParCornellVacatio(
            "E navio ou avião estrangeiro particular aqui dentro?",
            "Responde pela lei brasileira quando está em pouso no Brasil, em porto brasileiro ou no mar territorial."),
        ParCornellVacatio("Como eu lembro disso amanhã?",
            "Brasileiro lá fora carrega um pedaço do Brasil. Estrangeiro aqui dentro responde pela lei daqui.")
      ]),
  PilulaDisponivel(
      areaId: "penal",
      numero: 6,
      titulo: "Lugar do crime",
      duracao: "2 min 18 s",
      audioUrl:
          "$r2BaseCompartilhado/pilulas/codigo-penal/artigo-6.mp3",
      resumo:
          "O lugar do crime é onde ocorreu a conduta, no todo ou em parte, e onde se produziu ou deveria produzir-se o resultado.",
      cornell: [
        ParCornellVacatio("Onde o crime é considerado praticado?",
            "Onde ocorreu a ação ou omissão, no todo ou em parte, e onde se produziu ou deveria produzir-se o resultado."),
        ParCornellVacatio("Pode haver mais de um lugar do crime?",
            "Sim, o lugar da conduta e o lugar do resultado podem contar."),
        ParCornellVacatio("E se o resultado não acontecer?",
            "Conta o lugar onde ele deveria produzir-se."),
        ParCornellVacatio(
            "No envio de explosivo entre cidades, quais lugares contam?",
            "A cidade do envio e a cidade do resultado.")
      ]),
  PilulaDisponivel(
      areaId: "penal",
      numero: 7,
      titulo: "Extraterritorialidade",
      duracao: "2 min 26 s",
      audioUrl:
          "$r2BaseCompartilhado/pilulas/codigo-penal/artigo-7.mp3",
      resumo:
          "A lei brasileira alcança certos crimes cometidos no exterior, sempre em casos graves contra o Brasil e, em outros, mediante condições.",
      cornell: [
        ParCornellVacatio("O que é extraterritorialidade?",
            "É a aplicação da lei brasileira a crime cometido fora do território nacional, nos casos previstos."),
        ParCornellVacatio(
            "Cite um caso em que a lei brasileira sempre se aplica.",
            "Crime contra a vida ou a liberdade do Presidente da República, ou contra o patrimônio público brasileiro."),
        ParCornellVacatio("Quais condições existem nos outros casos?",
            "Entre elas, entrar no Brasil, o fato ser crime no país de origem e não ter havido absolvição ou pena cumprida no exterior."),
        ParCornellVacatio(
            "Crime de brasileiro no exterior pode ser julgado aqui?",
            "Sim, se as condições do artigo sétimo forem atendidas.")
      ]),
  PilulaDisponivel(
      areaId: "penal",
      numero: 8,
      titulo: "Pena cumprida no estrangeiro",
      duracao: "2 min 30 s",
      audioUrl:
          "$r2BaseCompartilhado/pilulas/codigo-penal/artigo-8.mp3",
      resumo:
          "A pena cumprida no estrangeiro pelo mesmo fato é computada na pena brasileira idêntica ou a atenua quando diversa.",
      cornell: [
        ParCornellVacatio("A pena cumprida no estrangeiro conta no Brasil?",
            "Sim, ela atenua ou é computada na pena brasileira."),
        ParCornellVacatio("Quando ela é computada?",
            "Quando a pena estrangeira e a brasileira são idênticas."),
        ParCornellVacatio("Quando ela apenas atenua?",
            "Quando as penas são diversas, de naturezas diferentes."),
        ParCornellVacatio(
            "Se cumpriu dois anos fora e foi condenado a três aqui, o que ocorre?",
            "Os dois anos são computados, restando em regra um ano.")
      ]),
  PilulaDisponivel(
      areaId: "penal",
      numero: 9,
      titulo: "Eficácia de sentença estrangeira",
      duracao: "2 min 26 s",
      audioUrl:
          "$r2BaseCompartilhado/pilulas/codigo-penal/artigo-9.mp3",
      resumo:
          "A sentença estrangeira homologada no Brasil pode obrigar à reparação, restituições e efeitos civis, e sujeitar o condenado a medida de segurança.",
      cornell: [
        ParCornellVacatio(
            "Sentença estrangeira vale automaticamente no Brasil?",
            "Não, ela precisa ser homologada para produzir os efeitos previstos."),
        ParCornellVacatio("Para que serve a homologação?",
            "Para obrigar à reparação do dano, restituições, outros efeitos civis e sujeitar a medida de segurança."),
        ParCornellVacatio("O que significa homologar?",
            "Reconhecer oficialmente a decisão estrangeira para valer no Brasil."),
        ParCornellVacatio("Qual condição pode ser exigida?",
            "Tratado ou requisição do Ministro da Justiça, quando a lei brasileira produz os mesmos efeitos.")
      ]),
  PilulaDisponivel(
      areaId: "penal",
      numero: 10,
      titulo: "Contagem de prazo",
      duracao: "2 min 20 s",
      audioUrl:
          "$r2BaseCompartilhado/pilulas/codigo-penal/artigo-10.mp3",
      resumo:
          "No prazo penal, o dia do começo é incluído e dias, meses e anos seguem o calendário comum.",
      cornell: [
        ParCornellVacatio("Como se conta o prazo penal?",
            "O dia do começo é incluído no cômputo."),
        ParCornellVacatio(
            "Como contam dias, meses e anos?", "Pelo calendário comum."),
        ParCornellVacatio(
            "Prazo de cinco dias começando no dia dez termina quando?",
            "No dia quatorze, pois o dia dez já conta como primeiro."),
        ParCornellVacatio("Essa regra é igual à de outras áreas?",
            "Não, no Direito Penal o dia do começo conta.")
      ]),
  PilulaDisponivel(
      areaId: "civil",
      numero: 1,
      titulo: "Capacidade de direitos e deveres",
      duracao: "2 min 27 s",
      audioUrl:
          "$r2BaseCompartilhado/pilulas/codigo-civil/artigo-1.mp3",
      resumo: "Toda pessoa é capaz de direitos e deveres na ordem civil.",
      cornell: [
        ParCornellVacatio("Quem é capaz de direitos e deveres na ordem civil?",
            "Toda pessoa."),
        ParCornellVacatio("Uma criança pode ter direitos?",
            "Sim, pode ser titular de direitos, embora seja representada nos atos."),
        ParCornellVacatio("Ter direitos é o mesmo que exercer atos sozinho?",
            "Não, são ideias diferentes tratadas nos artigos seguintes."),
        ParCornellVacatio("Um bebê pode receber herança?",
            "Sim, pois toda pessoa é capaz de direitos.")
      ]),
  PilulaDisponivel(
      areaId: "civil",
      numero: 2,
      titulo: "Começo da personalidade civil",
      duracao: "2 min 26 s",
      audioUrl:
          "$r2BaseCompartilhado/pilulas/codigo-civil/artigo-2.mp3",
      resumo:
          "A personalidade civil começa do nascimento com vida, e os direitos do nascituro são protegidos desde a concepção.",
      cornell: [
        ParCornellVacatio(
            "Quando começa a personalidade civil?", "Do nascimento com vida."),
        ParCornellVacatio(
            "Quem é o nascituro?", "A criança concebida e ainda não nascida."),
        ParCornellVacatio(
            "Os direitos do nascituro são protegidos desde quando?",
            "Desde a concepção, a lei os põe a salvo."),
        ParCornellVacatio("Herança pode ficar reservada para bebê não nascido?",
            "Sim, aguardando o nascimento com vida.")
      ]),
  PilulaDisponivel(
      areaId: "civil",
      numero: 3,
      titulo: "Absolutamente incapazes",
      duracao: "2 min 28 s",
      audioUrl:
          "$r2BaseCompartilhado/pilulas/codigo-civil/artigo-3.mp3",
      resumo:
          "Os menores de dezesseis anos são absolutamente incapazes de exercer pessoalmente os atos da vida civil e são representados.",
      cornell: [
        ParCornellVacatio("Quem é absolutamente incapaz hoje?",
            "Os menores de dezesseis anos."),
        ParCornellVacatio("Isso significa que a criança não tem direitos?",
            "Não, ela tem direitos, mas é representada nos atos."),
        ParCornellVacatio("Quem age pelo menor de dezesseis anos?",
            "O representante legal, em regra os pais ou o tutor."),
        ParCornellVacatio(
            "Contrato assinado sozinho por criança de dez anos é válido?",
            "Em regra não, pode ser nulo por falta de capacidade.")
      ]),
  PilulaDisponivel(
      areaId: "civil",
      numero: 4,
      titulo: "Relativamente incapazes",
      duracao: "2 min 29 s",
      audioUrl:
          "$r2BaseCompartilhado/pilulas/codigo-civil/artigo-4.mp3",
      resumo:
          "Relativamente incapazes participam dos atos da vida civil com assistência, como adolescentes de dezesseis a dezoito anos e pródigos.",
      cornell: [
        ParCornellVacatio("Quem são os relativamente incapazes?",
            "Maiores de dezesseis e menores de dezoito anos, ébrios habituais e viciados em tóxico, quem não pode exprimir vontade e os pródigos."),
        ParCornellVacatio("Qual a diferença para o absolutamente incapaz?",
            "O relativamente incapaz é assistido e participa do ato; o absolutamente é representado."),
        ParCornellVacatio("Quem é o pródigo?",
            "Quem gasta os bens de forma descontrolada, pondo em risco o patrimônio."),
        ParCornellVacatio(
            "Adolescente de dezessete anos precisa de assistência?",
            "Sim, para certos atos da vida civil.")
      ]),
  PilulaDisponivel(
      areaId: "civil",
      numero: 5,
      titulo: "Fim da menoridade e emancipação",
      duracao: "2 min 25 s",
      audioUrl:
          "$r2BaseCompartilhado/pilulas/codigo-civil/artigo-5.mp3",
      resumo:
          "A menoridade cessa aos dezoito anos, e antes disso a incapacidade pode cessar pela emancipação nos casos previstos em lei.",
      cornell: [
        ParCornellVacatio(
            "Quando cessa a menoridade?", "Aos dezoito anos completos."),
        ParCornellVacatio("O que é emancipação?",
            "É a cessação antecipada da incapacidade do menor, nos casos da lei."),
        ParCornellVacatio("Cite um caso de emancipação.",
            "Casamento, concessão dos pais, emprego público efetivo, formatura superior ou economia própria."),
        ParCornellVacatio("Emancipação vale para tudo?",
            "Ela trata da capacidade civil; outras leis podem manter idades mínimas próprias.")
      ]),
  PilulaDisponivel(
      areaId: "civil",
      numero: 6,
      titulo: "Fim da existência da pessoa natural",
      duracao: "2 min 24 s",
      audioUrl:
          "$r2BaseCompartilhado/pilulas/codigo-civil/artigo-6.mp3",
      resumo:
          "A existência da pessoa natural termina com a morte, presumida quanto ao ausente nos casos de sucessão definitiva.",
      cornell: [
        ParCornellVacatio(
            "Quando termina a existência da pessoa natural?", "Com a morte."),
        ParCornellVacatio("Quem é o ausente?",
            "Quem desaparece do domicílio sem notícias nem representante."),
        ParCornellVacatio("Quando se presume a morte do ausente?",
            "Nos casos em que a lei autoriza a abertura de sucessão definitiva."),
        ParCornellVacatio("O que acontece com os bens após a morte?",
            "Abre se a sucessão para transmissão aos herdeiros, conforme a lei.")
      ]),
  PilulaDisponivel(
      areaId: "civil",
      numero: 7,
      titulo: "Morte presumida",
      duracao: "2 min 25 s",
      audioUrl:
          "$r2BaseCompartilhado/pilulas/codigo-civil/artigo-7.mp3",
      resumo:
          "A morte presumida sem ausência cabe em perigo de vida com morte extremamente provável ou desaparecimento em guerra, após buscas esgotadas.",
      cornell: [
        ParCornellVacatio("Quando cabe morte presumida sem ausência?",
            "Quando é extremamente provável a morte de quem estava em perigo de vida, ou desaparecido em guerra não encontrado até dois anos após seu término."),
        ParCornellVacatio("É preciso fazer buscas antes?",
            "Sim, a declaração só pode ser requerida depois de esgotadas buscas e investigações."),
        ParCornellVacatio(
            "O que a sentença deve fixar?", "A data provável do falecimento."),
        ParCornellVacatio("Qual a diferença para o ausente do artigo sexto?",
            "Aqui a declaração é direta, sem decretação de ausência, pelas circunstâncias do caso.")
      ]),
  PilulaDisponivel(
      areaId: "civil",
      numero: 8,
      titulo: "Morte simultânea",
      duracao: "2 min 26 s",
      audioUrl:
          "$r2BaseCompartilhado/pilulas/codigo-civil/artigo-8.mp3",
      resumo:
          "Se pessoas morrem na mesma ocasião sem prova da ordem, presumem-se simultaneamente mortas e uma não herda da outra.",
      cornell: [
        ParCornellVacatio("O que presume o artigo oitavo?",
            "Que morreram simultaneamente, se não for possível saber quem morreu primeiro."),
        ParCornellVacatio("Como isso se chama?",
            "Comoriência, ou morte simultânea presumida."),
        ParCornellVacatio("Um herda do outro na morte simultânea?",
            "Não, os bens de cada um vão aos respectivos herdeiros."),
        ParCornellVacatio("E se houver prova da ordem das mortes?",
            "Usa se a prova, e quem sobreviveu pode herdar de quem morreu antes.")
      ]),
  PilulaDisponivel(
      areaId: "civil",
      numero: 9,
      titulo: "Atos sujeitos a registro",
      duracao: "2 min 17 s",
      audioUrl:
          "$r2BaseCompartilhado/pilulas/codigo-civil/artigo-9.mp3",
      resumo:
          "Nascimentos, casamentos, óbitos, emancipação, interdição e sentença de ausência ou morte presumida são registrados em registro público.",
      cornell: [
        ParCornellVacatio("Quais atos serão registrados em registro público?",
            "Nascimentos, casamentos, óbitos, emancipação, interdição e sentença declaratória de ausência e morte presumida."),
        ParCornellVacatio("Para que serve o registro público?",
            "Para dar publicidade e prova segura dos fatos da vida civil."),
        ParCornellVacatio("Emancipação precisa de registro?",
            "Sim, por outorga dos pais ou por sentença do juiz."),
        ParCornellVacatio("Por que registrar a interdição?",
            "Para proteger a pessoa e informar terceiros de que ela precisa de curador para certos atos.")
      ]),
  PilulaDisponivel(
      areaId: "civil",
      numero: 10,
      titulo: "Atos sujeitos a averbação",
      duracao: "2 min 22 s",
      audioUrl:
          "$r2BaseCompartilhado/pilulas/codigo-civil/artigo-10.mp3",
      resumo:
          "São averbados divórcio e outras mudanças do casamento, reconhecimento de filiação e adoção, atualizando o registro público.",
      cornell: [
        ParCornellVacatio("O que é averbação?",
            "É a anotação oficial de uma mudança em registro já existente."),
        ParCornellVacatio("Quais sentenças são averbadas?",
            "As que decretam nulidade ou anulação de casamento, divórcio, separação judicial e restabelecimento da sociedade conjugal."),
        ParCornellVacatio("Reconhecimento de filiação é averbado?",
            "Sim, atos judiciais ou extrajudiciais que declaram ou reconhecem a filiação."),
        ParCornellVacatio("Adoção é averbada?",
            "Sim, os atos judiciais ou extrajudiciais de adoção.")
      ]),
  PilulaDisponivel(
      areaId: "constitucional",
      numero: 1,
      titulo: "Fundamentos da República e poder do povo",
      duracao: "2 min 29 s",
      audioUrl:
          "$r2BaseCompartilhado/pilulas/constituicao-federal/artigo-1.mp3",
      resumo:
          "O Brasil é Estado Democrático de Direito com cinco fundamentos, e todo o poder emana do povo.",
      cornell: [
        ParCornellVacatio("Quais são os cinco fundamentos da República?",
            "Soberania, cidadania, dignidade da pessoa humana, valores sociais do trabalho e da livre iniciativa, e pluralismo político."),
        ParCornellVacatio("O que significa soberania?",
            "Que o Brasil manda em si mesmo, sem outro país dando ordens aqui dentro."),
        ParCornellVacatio("De quem emana todo o poder?",
            "Do povo, que o exerce por representantes eleitos ou diretamente, nos termos da Constituição."),
        ParCornellVacatio("O que é pluralismo político?",
            "A convivência de ideias, partidos e opiniões diferentes, sem uma única visão obrigatória.")
      ]),
  PilulaDisponivel(
      areaId: "constitucional",
      numero: 2,
      titulo: "Separação dos Poderes",
      duracao: "2 min 30 s",
      audioUrl:
          "$r2BaseCompartilhado/pilulas/constituicao-federal/artigo-2.mp3",
      resumo:
          "Legislativo, Executivo e Judiciário são independentes e harmônicos entre si.",
      cornell: [
        ParCornellVacatio("Quais são os três Poderes da União?",
            "Legislativo, Executivo e Judiciário."),
        ParCornellVacatio("Qual é a função principal de cada Poder?",
            "O Legislativo faz as leis, o Executivo administra e executa, e o Judiciário julga os conflitos."),
        ParCornellVacatio("O que significa Poderes independentes e harmônicos?",
            "Nenhum é empregado do outro, mas todos devem conviver em equilíbrio."),
        ParCornellVacatio("O que são freios e contrapesos?",
            "Mecanismos de controle mútuo, como o veto presidencial e o controle de constitucionalidade pelo Judiciário.")
      ]),
  PilulaDisponivel(
      areaId: "constitucional",
      numero: 3,
      titulo: "Objetivos fundamentais da República",
      duracao: "2 min 28 s",
      audioUrl:
          "$r2BaseCompartilhado/pilulas/constituicao-federal/artigo-3.mp3",
      resumo:
          "Quatro objetivos: sociedade livre, justa e solidária, desenvolvimento, fim da pobreza e bem de todos sem discriminação.",
      cornell: [
        ParCornellVacatio("Quais são os quatro objetivos fundamentais?",
            "Construir sociedade livre, justa e solidária; garantir o desenvolvimento nacional; erradicar a pobreza e reduzir desigualdades; promover o bem de todos sem discriminação."),
        ParCornellVacatio("Erradicar e reduzir são a mesma coisa no artigo?",
            "Não. A pobreza e a marginalização devem ser erradicadas, e as desigualdades sociais e regionais devem ser reduzidas."),
        ParCornellVacatio("O que significa sociedade solidária?",
            "Aquela em que ninguém é abandonado à própria sorte."),
        ParCornellVacatio("A lista de preconceitos do artigo é fechada?",
            "Não. Ele cita exemplos e proíbe quaisquer outras formas de discriminação.")
      ]),
  PilulaDisponivel(
      areaId: "constitucional",
      numero: 4,
      titulo: "Princípios das relações internacionais",
      duracao: "2 min 29 s",
      audioUrl:
          "$r2BaseCompartilhado/pilulas/constituicao-federal/artigo-4.mp3",
      resumo:
          "Nas relações internacionais valem paz, direitos humanos, não intervenção, igualdade entre Estados e asilo político.",
      cornell: [
        ParCornellVacatio(
            "Quantos princípios regem as relações internacionais do Brasil?",
            "Dez princípios, listados nos incisos do artigo quarto."),
        ParCornellVacatio("O que é não intervenção?",
            "A regra de não se meter nos assuntos internos de outro Estado."),
        ParCornellVacatio("O que é autodeterminação dos povos?",
            "O direito de cada povo escolher seu próprio destino político."),
        ParCornellVacatio("O que diz o parágrafo único?",
            "Que o Brasil buscará a integração econômica, política, social e cultural dos povos da América Latina.")
      ]),
  PilulaDisponivel(
      areaId: "constitucional",
      numero: 5,
      titulo: "Direitos e garantias fundamentais",
      duracao: "2 min 28 s",
      audioUrl:
          "$r2BaseCompartilhado/pilulas/constituicao-federal/artigo-5.mp3",
      resumo:
          "Todos são iguais perante a lei, com garantia de vida, liberdade, igualdade, segurança e propriedade.",
      cornell: [
        ParCornellVacatio(
            "Quais são os cinco direitos do caput do artigo quinto?",
            "Vida, liberdade, igualdade, segurança e propriedade."),
        ParCornellVacatio("Para quem o artigo quinto garante esses direitos?",
            "Para brasileiros e estrangeiros residentes no país."),
        ParCornellVacatio("O que significa igualdade perante a lei?",
            "Que a regra vale para todos, sem distinção de qualquer natureza."),
        ParCornellVacatio(
            "Quando alguém pode entrar na casa de outra pessoa sem consentimento?",
            "Nas hipóteses da Constituição, como flagrante delito, desastre, socorro ou ordem judicial durante o dia.")
      ]),
  PilulaDisponivel(
      areaId: "constitucional",
      numero: 6,
      titulo: "Direitos sociais",
      duracao: "2 min 25 s",
      audioUrl:
          "$r2BaseCompartilhado/pilulas/constituicao-federal/artigo-6.mp3",
      resumo:
          "Educação, saúde, alimentação, trabalho, moradia, transporte, lazer e proteção social são direitos sociais.",
      cornell: [
        ParCornellVacatio("Quais são os direitos sociais do artigo sexto?",
            "Educação, saúde, alimentação, trabalho, moradia, transporte, lazer, segurança, previdência social, proteção à maternidade e à infância e assistência aos desamparados."),
        ParCornellVacatio("Por que o transporte entrou na lista?",
            "Porque sem se deslocar a pessoa não chega ao emprego, à escola nem ao hospital."),
        ParCornellVacatio("O que é assistência aos desamparados?",
            "A rede de proteção para quem não consegue se manter sozinho e não tem quem o sustente."),
        ParCornellVacatio(
            "Os direitos sociais dependem de quê para sair do papel?",
            "De políticas públicas, orçamento e normas que detalham cada direito.")
      ]),
  PilulaDisponivel(
      areaId: "constitucional",
      numero: 7,
      titulo: "Direitos dos trabalhadores urbanos e rurais",
      duracao: "2 min 21 s",
      audioUrl:
          "$r2BaseCompartilhado/pilulas/constituicao-federal/artigo-7.mp3",
      resumo:
          "Salário mínimo, jornada de oito horas, férias com um terço a mais, décimo terceiro e FGTS protegem o trabalhador.",
      cornell: [
        ParCornellVacatio("Qual é a jornada normal máxima prevista?",
            "Oito horas diárias e quarenta e quatro horas semanais."),
        ParCornellVacatio("Quanto a mais valem as férias?",
            "Pelo menos um terço a mais do que o salário normal."),
        ParCornellVacatio("Quanto vale a hora extra, no mínimo?",
            "Pelo menos cinquenta por cento a mais que a remuneração normal."),
        ParCornellVacatio("É permitido pagar menos por motivo de sexo ou cor?",
            "Não. A Constituição proíbe diferença de salários por sexo, idade, cor ou estado civil.")
      ]),
  PilulaDisponivel(
      areaId: "constitucional",
      numero: 8,
      titulo: "Liberdade de associação profissional e sindical",
      duracao: "2 min 29 s",
      audioUrl:
          "$r2BaseCompartilhado/pilulas/constituicao-federal/artigo-8.mp3",
      resumo:
          "Associação sindical é livre, sem interferência do Estado, com unicidade por categoria e filiação voluntária.",
      cornell: [
        ParCornellVacatio(
            "O Estado pode autorizar ou proibir a fundação de um sindicato?",
            "Não pode exigir autorização nem interferir, ressalvado o registro no órgão competente."),
        ParCornellVacatio("O que é unicidade sindical?",
            "Só pode existir um sindicato por categoria na mesma base territorial, que não pode ser menor que um município."),
        ParCornellVacatio("Alguém pode ser obrigado a se filiar a sindicato?",
            "Não. Ninguém é obrigado a se filiar ou a se manter filiado."),
        ParCornellVacatio("O dirigente sindical tem alguma proteção?",
            "Sim. Não pode ser dispensado do registro da candidatura até um ano após o mandato, salvo falta grave.")
      ]),
  PilulaDisponivel(
      areaId: "constitucional",
      numero: 9,
      titulo: "Direito de greve",
      duracao: "2 min 30 s",
      audioUrl:
          "$r2BaseCompartilhado/pilulas/constituicao-federal/artigo-9.mp3",
      resumo:
          "Greve é direito dos trabalhadores, com atendimento mínimo nos serviços essenciais e punição para abusos.",
      cornell: [
        ParCornellVacatio(
            "Quem decide sobre a oportunidade e os interesses da greve?",
            "Os próprios trabalhadores."),
        ParCornellVacatio("A greve é um direito absoluto?",
            "Não. A lei define serviços essenciais e o atendimento das necessidades inadiáveis da comunidade."),
        ParCornellVacatio("O que acontece em caso de abuso na greve?",
            "Os responsáveis ficam sujeitos às penas da lei."),
        ParCornellVacatio("Por que a greve existe como direito?",
            "Para equilibrar a relação entre empregado e empregador na negociação coletiva.")
      ]),
  PilulaDisponivel(
      areaId: "constitucional",
      numero: 10,
      titulo: "Participação nos colegiados de órgãos públicos",
      duracao: "2 min 29 s",
      audioUrl:
          "$r2BaseCompartilhado/pilulas/constituicao-federal/artigo-10.mp3",
      resumo:
          "Trabalhadores e empregadores participam dos colegiados públicos sobre temas profissionais e previdenciários.",
      cornell: [
        ParCornellVacatio("O que o artigo décimo assegura?",
            "A participação de trabalhadores e empregadores nos colegiados de órgãos públicos que tratam de seus interesses profissionais ou previdenciários."),
        ParCornellVacatio("O que é um colegiado?",
            "Um grupo de pessoas que discute e decide junto, como um conselho."),
        ParCornellVacatio("Quais interesses estão em jogo?",
            "Interesses profissionais, ligados ao trabalho, e previdenciários, ligados à previdência social."),
        ParCornellVacatio("Por que essa participação importa?",
            "Melhora a decisão e dá legitimidade, ouvindo quem vive o problema no dia a dia.")
      ]),
  PilulaDisponivel(
      areaId: "administrativo",
      numero: 1,
      titulo: "Regime jurídico dos servidores federais",
      duracao: "2 min 29 s",
      audioUrl:
          "$r2BaseCompartilhado/pilulas/lei-8112/artigo-1.mp3",
      resumo:
          "A Lei 8.112 rege os servidores civis da União, autarquias e fundações públicas federais.",
      cornell: [
        ParCornellVacatio("Para quem vale a Lei 8.112?",
            "Para os servidores públicos civis da União, das autarquias e das fundações públicas federais."),
        ParCornellVacatio("Como se chama esse regime?",
            "Regime estatutário, porque as regras estão no estatuto, que é a própria lei."),
        ParCornellVacatio("Servidor estadual segue essa lei?",
            "Não. Segue o estatuto do seu estado. O municipal segue o do município."),
        ParCornellVacatio("Empregado de empresa estatal segue esse estatuto?",
            "Em regra não. Segue a Consolidação das Leis do Trabalho.")
      ]),
  PilulaDisponivel(
      areaId: "administrativo",
      numero: 2,
      titulo: "Quem é servidor público",
      duracao: "2 min 27 s",
      audioUrl:
          "$r2BaseCompartilhado/pilulas/lei-8112/artigo-2.mp3",
      resumo: "Servidor é a pessoa legalmente investida em cargo público.",
      cornell: [
        ParCornellVacatio("Qual é a definição de servidor na Lei 8.112?",
            "A pessoa legalmente investida em cargo público."),
        ParCornellVacatio(
            "Terceirizado que trabalha em órgão público é servidor?",
            "Não, porque não foi investido em cargo público."),
        ParCornellVacatio("Quando ocorre a investidura?",
            "Com a posse, conforme o artigo sétimo da lei."),
        ParCornellVacatio("Estagiário é servidor?",
            "Não. Estágio segue regras próprias e não é investidura em cargo público.")
      ]),
  PilulaDisponivel(
      areaId: "administrativo",
      numero: 3,
      titulo: "O que é cargo público",
      duracao: "2 min 28 s",
      audioUrl:
          "$r2BaseCompartilhado/pilulas/lei-8112/artigo-3.mp3",
      resumo:
          "Cargo público é criado por lei, tem nome próprio e vencimento pago pelos cofres públicos.",
      cornell: [
        ParCornellVacatio("O que é cargo público?",
            "O conjunto de atribuições e responsabilidades previstas na estrutura organizacional, cometidas a um servidor."),
        ParCornellVacatio("Como um cargo público é criado?",
            "Por lei, com denominação própria e vencimento pago pelos cofres públicos."),
        ParCornellVacatio("Quem pode ocupar um cargo público?",
            "Todos os brasileiros que preencham os requisitos estabelecidos em lei."),
        ParCornellVacatio("Cargo vago deixa de existir?",
            "Não. Ele continua na estrutura até ser provido ou extinto por lei.")
      ]),
  PilulaDisponivel(
      areaId: "administrativo",
      numero: 4,
      titulo: "Proibição de serviço gratuito",
      duracao: "2 min 29 s",
      audioUrl:
          "$r2BaseCompartilhado/pilulas/lei-8112/artigo-4.mp3",
      resumo:
          "Serviço gratuito à administração é proibido, salvo os casos previstos em lei.",
      cornell: [
        ParCornellVacatio("Qual é a regra do artigo quarto?",
            "É proibida a prestação de serviços gratuitos, salvo os casos previstos em lei."),
        ParCornellVacatio("Por que essa proibição existe?",
            "Para proteger o trabalhador, o interesse público e evitar burla ao concurso público."),
        ParCornellVacatio("Existe serviço voluntário permitido?",
            "Sim, nos casos previstos em lei, com regras próprias e sem vínculo empregatício."),
        ParCornellVacatio(
            "Trabalhar de graça num órgão para ganhar experiência é permitido?",
            "Não, fora das hipóteses previstas em lei.")
      ]),
  PilulaDisponivel(
      areaId: "administrativo",
      numero: 5,
      titulo: "Requisitos para investidura em cargo público",
      duracao: "2 min 28 s",
      audioUrl:
          "$r2BaseCompartilhado/pilulas/lei-8112/artigo-5.mp3",
      resumo:
          "Seis requisitos básicos: nacionalidade, direitos políticos, quitação, escolaridade, dezoito anos e aptidão.",
      cornell: [
        ParCornellVacatio(
            "Quais são os seis requisitos básicos de investidura?",
            "Nacionalidade brasileira, gozo dos direitos políticos, quitação militar e eleitoral, escolaridade exigida, idade mínima de dezoito anos e aptidão física e mental."),
        ParCornellVacatio("Estrangeiro pode ocupar cargo público?",
            "Nos casos previstos em lei, como professores e cientistas em universidades e instituições de pesquisa federais."),
        ParCornellVacatio("Como se comprova a aptidão física e mental?",
            "Em inspeção médica oficial."),
        ParCornellVacatio("Outros requisitos podem ser exigidos?",
            "Sim, quando as atribuições do cargo justificarem e a lei estabelecer.")
      ]),
  PilulaDisponivel(
      areaId: "administrativo",
      numero: 6,
      titulo: "Provimento dos cargos públicos",
      duracao: "2 min 29 s",
      audioUrl:
          "$r2BaseCompartilhado/pilulas/lei-8112/artigo-6.mp3",
      resumo:
          "Provimento é ato da autoridade competente de cada Poder para preencher cargo vago.",
      cornell: [
        ParCornellVacatio("O que é provimento?",
            "O ato de preencher um cargo público vago, colocando uma pessoa nele."),
        ParCornellVacatio("Quem faz o provimento?",
            "A autoridade competente de cada Poder, mediante ato formal."),
        ParCornellVacatio("Cada Poder provê os próprios cargos?",
            "Sim, respeitando a independência entre os Poderes."),
        ParCornellVacatio("Onde estão as formas de provimento?",
            "No artigo oitavo da lei, como nomeação, promoção e reintegração.")
      ]),
  PilulaDisponivel(
      areaId: "administrativo",
      numero: 7,
      titulo: "Investidura com a posse",
      duracao: "2 min 19 s",
      audioUrl:
          "$r2BaseCompartilhado/pilulas/lei-8112/artigo-7.mp3",
      resumo: "A investidura em cargo público ocorre com a posse.",
      cornell: [
        ParCornellVacatio(
            "Quando ocorre a investidura em cargo público?", "Com a posse."),
        ParCornellVacatio(
            "A aprovação no concurso já investe a pessoa no cargo?",
            "Não. Nem a aprovação nem a nomeação. A investidura é com a posse."),
        ParCornellVacatio(
            "O que acontece se o nomeado não tomar posse no prazo?",
            "A nomeação pode ser tornada sem efeito."),
        ParCornellVacatio("Qual é a sequência até o exercício?",
            "Aprovação, nomeação, posse com investidura e exercício.")
      ]),
  PilulaDisponivel(
      areaId: "administrativo",
      numero: 8,
      titulo: "Formas de provimento",
      duracao: "2 min 29 s",
      audioUrl:
          "$r2BaseCompartilhado/pilulas/lei-8112/artigo-8.mp3",
      resumo:
          "Sete formas de provimento: nomeação, promoção, readaptação, reversão, aproveitamento, reintegração e recondução.",
      cornell: [
        ParCornellVacatio("Quais são as sete formas de provimento?",
            "Nomeação, promoção, readaptação, reversão, aproveitamento, reintegração e recondução."),
        ParCornellVacatio("O que é reintegração?",
            "O retorno do servidor demitido quando a demissão é anulada, com ressarcimento das vantagens."),
        ParCornellVacatio("O que é readaptação?",
            "A colocação do servidor com limitação física ou mental em cargo compatível com sua condição."),
        ParCornellVacatio("O que é recondução?",
            "O retorno do servidor estável ao cargo anteriormente ocupado, nas hipóteses da lei.")
      ]),
  PilulaDisponivel(
      areaId: "administrativo",
      numero: 9,
      titulo: "Nomeação para cargo efetivo e em comissão",
      duracao: "2 min 29 s",
      audioUrl:
          "$r2BaseCompartilhado/pilulas/lei-8112/artigo-9.mp3",
      resumo:
          "Nomeação efetiva vem de concurso; nomeação em comissão é cargo de confiança, livre nomeação e exoneração.",
      cornell: [
        ParCornellVacatio("Quais são os dois tipos de nomeação do artigo nono?",
            "Em caráter efetivo e em comissão, inclusive na condição de interino."),
        ParCornellVacatio("Cargo efetivo exige o quê?",
            "Concurso público de provas ou de provas e títulos."),
        ParCornellVacatio("Cargo em comissão é de que natureza?",
            "De confiança, com livre nomeação e livre exoneração, para direção, chefia e assessoramento."),
        ParCornellVacatio(
            "O que o servidor efetivo adquire após o estágio probatório?",
            "Estabilidade, após avaliação de desempenho.")
      ]),
  PilulaDisponivel(
      areaId: "administrativo",
      numero: 10,
      titulo: "Concurso público, validade e reserva de vagas",
      duracao: "2 min 21 s",
      audioUrl:
          "$r2BaseCompartilhado/pilulas/lei-8112/artigo-10.mp3",
      resumo:
          "Cargo efetivo exige concurso, respeitando classificação, validade de até dois anos prorrogável uma vez e reserva de vagas.",
      cornell: [
        ParCornellVacatio("A nomeação para cargo efetivo depende de quê?",
            "De prévia habilitação em concurso público de provas ou de provas e títulos."),
        ParCornellVacatio("Qual é a validade do concurso?",
            "Até dois anos, prorrogável uma única vez por igual período."),
        ParCornellVacatio("Pode abrir novo concurso com aprovados aguardando?",
            "Não, enquanto houver aprovado em concurso anterior com validade não expirada."),
        ParCornellVacatio(
            "Qual é a reserva de vagas para pessoas com deficiência?",
            "Até vinte por cento das vagas oferecidas no edital.")
      ]),
  PilulaDisponivel(
      areaId: "processo-civil",
      numero: 1,
      titulo: "A Constituição manda no processo civil",
      duracao: "2 min 22 s",
      audioUrl:
          "$r2BaseCompartilhado/pilulas/codigo-processo-civil/artigo-1.mp3",
      resumo:
          "O artigo primeiro manda organizar, disciplinar e interpretar o processo civil conforme os valores e as normas fundamentais da Constituição, sem abandonar as regras do próprio Código de Processo Civil.",
      cornell: [
        ParCornellVacatio("Qual é a regra central do artigo primeiro?",
            "O processo civil segue a Constituição e o Código."),
        ParCornellVacatio("O que significa ordenar e disciplinar o processo?",
            "As etapas e os atos do processo devem respeitar direitos fundamentais."),
        ParCornellVacatio(
            "Como o juiz deve interpretar uma regra com mais de uma leitura possível?",
            "Quando uma regra admite mais de uma leitura, vale a leitura compatível com a Constituição."),
        ParCornellVacatio("Qual exemplo mostra essa proteção na prática?",
            "Uma cobrança não pode atropelar o direito de defesa de quem é cobrado.")
      ]),
  PilulaDisponivel(
      areaId: "processo-civil",
      numero: 2,
      titulo: "Quem começa o processo e quem faz ele andar",
      duracao: "2 min 23 s",
      audioUrl:
          "$r2BaseCompartilhado/pilulas/codigo-processo-civil/artigo-2.mp3",
      resumo:
          "O processo civil começa por iniciativa da parte interessada e depois se desenvolve por impulso oficial, salvo as exceções previstas em lei.",
      cornell: [
        ParCornellVacatio("Quem começa o processo civil?",
            "Quem tem interesse provoca o Judiciário."),
        ParCornellVacatio("Quem faz o processo andar depois do início?",
            "Depois do início, o juiz faz o processo caminhar."),
        ParCornellVacatio("Existem exceções a essa regra?",
            "A lei pode prever situações diferentes."),
        ParCornellVacatio("Como isso aparece em uma cobrança de aluguel?",
            "A pessoa entra com a ação e o juiz determina os atos seguintes.")
      ]),
  PilulaDisponivel(
      areaId: "processo-civil",
      numero: 3,
      titulo: "Nenhum direito fica sem porta no Judiciário",
      duracao: "2 min 29 s",
      audioUrl:
          "$r2BaseCompartilhado/pilulas/codigo-processo-civil/artigo-3.mp3",
      resumo:
          "Ameaça ou lesão a direito não pode ser excluída da apreciação do Judiciário, e o artigo também estimula arbitragem, conciliação, mediação e outros meios consensuais.",
      cornell: [
        ParCornellVacatio(
            "Ameaça ou lesão a direito pode ficar fora do Judiciário?",
            "Ameaça ou lesão a direito pode ser levada ao juiz."),
        ParCornellVacatio(
            "A arbitragem é permitida?", "É permitida na forma da lei."),
        ParCornellVacatio("O Estado deve promover solução consensual?",
            "O Estado deve promovê-la sempre que possível."),
        ParCornellVacatio("Quem deve estimular conciliação e mediação?",
            "Juízes, advogados, defensores e Ministério Público.")
      ]),
  PilulaDisponivel(
      areaId: "processo-civil",
      numero: 4,
      titulo: "Decisão em prazo razoável e resultado de verdade",
      duracao: "2 min 27 s",
      audioUrl:
          "$r2BaseCompartilhado/pilulas/codigo-processo-civil/artigo-4.mp3",
      resumo:
          "As partes têm direito a obter, em prazo razoável, a solução integral do mérito, incluindo a atividade que torna o resultado efetivo na vida real.",
      cornell: [
        ParCornellVacatio("O que é prazo razoável no processo?",
            "O processo não pode demorar sem justificativa."),
        ParCornellVacatio("O que significa solução integral do mérito?",
            "O juiz deve enfrentar o mérito do conflito."),
        ParCornellVacatio("O que é atividade satisfativa?",
            "O resultado precisa produzir efeito prático."),
        ParCornellVacatio("Qual exemplo mostra resultado de verdade?",
            "Ganhar a cobrança e conseguir receber o valor.")
      ]),
  PilulaDisponivel(
      areaId: "processo-civil",
      numero: 5,
      titulo: "Boa fé para todo mundo no processo",
      duracao: "2 min 22 s",
      audioUrl:
          "$r2BaseCompartilhado/pilulas/codigo-processo-civil/artigo-5.mp3",
      resumo:
          "Toda pessoa que participa do processo, de qualquer forma, deve se comportar de acordo com a boa fé, com lealdade, honestidade e respeito às regras.",
      cornell: [
        ParCornellVacatio("Quem deve agir com boa fé no processo?",
            "Todos que participam do processo."),
        ParCornellVacatio("O que significa boa fé aqui?",
            "Lealdade, honestidade e coerência."),
        ParCornellVacatio("O que a boa fé proíbe?",
            "Mentira, manobra desleal e abuso de direito processual."),
        ParCornellVacatio("Qual exemplo fere a boa fé?",
            "Não esconder documento decisivo nem inventar fato.")
      ]),
  PilulaDisponivel(
      areaId: "processo-civil",
      numero: 6,
      titulo: "Cooperação para uma decisão justa e efetiva",
      duracao: "2 min 24 s",
      audioUrl:
          "$r2BaseCompartilhado/pilulas/codigo-processo-civil/artigo-6.mp3",
      resumo:
          "Todos os sujeitos do processo devem cooperar entre si para obter, em tempo razoável, uma decisão de mérito justa e efetiva.",
      cornell: [
        ParCornellVacatio("Quem tem dever de cooperar no processo?",
            "Vale para todos os sujeitos do processo."),
        ParCornellVacatio("Qual é o objetivo da cooperação?",
            "Decisão de mérito justa e efetiva."),
        ParCornellVacatio("A cooperação ajuda no tempo do processo?",
            "A cooperação também ajuda no prazo razoável."),
        ParCornellVacatio("Como cooperar na prática?",
            "Entregar documentos e esclarecer pontos confusos.")
      ]),
  PilulaDisponivel(
      areaId: "processo-civil",
      numero: 7,
      titulo: "Tratamento igual para os dois lados",
      duracao: "2 min 23 s",
      audioUrl:
          "$r2BaseCompartilhado/pilulas/codigo-processo-civil/artigo-7.mp3",
      resumo:
          "As partes têm paridade de tratamento em direitos, defesa, ônus, deveres e sanções, e o juiz deve zelar pelo contraditório efetivo.",
      cornell: [
        ParCornellVacatio("O que é paridade de tratamento?",
            "Tratamento equilibrado entre as partes."),
        ParCornellVacatio("Em quais pontos a paridade deve valer?",
            "Direitos, defesa, ônus, deveres e sanções."),
        ParCornellVacatio("O que é contraditório efetivo?",
            "Chance real de falar e influenciar a decisão."),
        ParCornellVacatio("Qual é o papel do juiz nessa garantia?",
            "Zelar para que o equilíbrio aconteça.")
      ]),
  PilulaDisponivel(
      areaId: "processo-civil",
      numero: 8,
      titulo: "O juiz decide olhando para a sociedade e para a dignidade",
      duracao: "2 min 30 s",
      audioUrl:
          "$r2BaseCompartilhado/pilulas/codigo-processo-civil/artigo-8.mp3",
      resumo:
          "Ao aplicar o ordenamento jurídico, o juiz deve atender aos fins sociais e ao bem comum, proteger a dignidade humana e observar proporcionalidade, razoabilidade, legalidade, publicidade e eficiência.",
      cornell: [
        ParCornellVacatio("O que são fins sociais na decisão judicial?",
            "A decisão deve servir à sociedade."),
        ParCornellVacatio("Por que o bem comum importa?",
            "O interesse coletivo entra na aplicação da lei."),
        ParCornellVacatio("Como a dignidade humana deve ser tratada?",
            "Deve ser resguardada e promovida."),
        ParCornellVacatio("Quais critérios o juiz deve observar?",
            "Proporcionalidade, razoabilidade, legalidade, publicidade e eficiência.")
      ]),
  PilulaDisponivel(
      areaId: "processo-civil",
      numero: 9,
      titulo: "Ninguém perde sem ser ouvido antes",
      duracao: "2 min 27 s",
      audioUrl:
          "$r2BaseCompartilhado/pilulas/codigo-processo-civil/artigo-9.mp3",
      resumo:
          "Em regra, não se profere decisão contra uma parte sem que ela seja previamente ouvida, com exceções legais para tutela de urgência, certas hipóteses de tutela da evidência e a decisão do artigo setecentos e um.",
      cornell: [
        ParCornellVacatio("Qual é a regra geral sobre ouvir a parte?",
            "Ouvir antes de decidir contra alguém."),
        ParCornellVacatio(
            "Qual é a exceção de urgência?", "Tutela provisória de urgência."),
        ParCornellVacatio("Quais hipóteses de tutela da evidência são exceção?",
            "Hipóteses dos incisos dois e três do artigo trezentos e onze."),
        ParCornellVacatio("Qual é a outra exceção prevista?",
            "Decisão prevista no artigo setecentos e um.")
      ]),
  PilulaDisponivel(
      areaId: "processo-civil",
      numero: 10,
      titulo: "Nada de decisão surpresa sobre o fundamento",
      duracao: "2 min 18 s",
      audioUrl:
          "$r2BaseCompartilhado/pilulas/codigo-processo-civil/artigo-10.mp3",
      resumo:
          "O juiz não pode decidir com base em fundamento sobre o qual as partes não tiveram oportunidade de se manifestar, mesmo em matéria que ele deva conhecer de ofício.",
      cornell: [
        ParCornellVacatio("O que o artigo décimo proíbe?",
            "Decisão surpresa sobre o fundamento."),
        ParCornellVacatio("A regra vale em quais graus de jurisdição?",
            "Primeira instância e tribunais."),
        ParCornellVacatio("Vale mesmo em matéria de ofício?",
            "A parte deve poder se manifestar."),
        ParCornellVacatio("Qual exemplo mostra a regra funcionando?",
            "Juiz percebe prescrição e abre prazo para debate.")
      ]),
  PilulaDisponivel(
      areaId: "processo-penal",
      numero: 1,
      titulo: "Onde vale o Código de Processo Penal",
      duracao: "2 min 28 s",
      audioUrl:
          "$r2BaseCompartilhado/pilulas/codigo-processo-penal/artigo-1.mp3",
      resumo:
          "O processo penal é regido pelo Código de Processo Penal em todo o território brasileiro, com ressalvas para tratados, prerrogativas constitucionais, Justiça Militar e processos especiais indicados no texto.",
      cornell: [
        ParCornellVacatio("Qual é a regra geral do artigo primeiro?",
            "O Código vale em todo o território brasileiro."),
        ParCornellVacatio("Quais tratados e regras são ressalvados?",
            "Tratados e regras de direito internacional."),
        ParCornellVacatio("O que são as prerrogativas constitucionais citadas?",
            "Presidente, ministros e ministros do Supremo em situações constitucionais."),
        ParCornellVacatio("Quais processos especiais o texto menciona?",
            "Processos da Justiça Militar e hipóteses especiais do texto.")
      ]),
  PilulaDisponivel(
      areaId: "processo-penal",
      numero: 2,
      titulo: "Lei processual nova vale desde logo",
      duracao: "2 min 29 s",
      audioUrl:
          "$r2BaseCompartilhado/pilulas/codigo-processo-penal/artigo-2.mp3",
      resumo:
          "A lei processual penal se aplica desde logo aos atos futuros, sem prejudicar a validade dos atos já realizados sob a lei anterior.",
      cornell: [
        ParCornellVacatio("Quando a lei processual penal nova começa a valer?",
            "A lei processual nova vale desde logo."),
        ParCornellVacatio(
            "Os atos feitos sob a lei anterior continuam válidos?",
            "Continuam válidos se foram feitos sob a lei antiga."),
        ParCornellVacatio("Qual é a ideia central do artigo?",
            "Não refazer o passado só porque a regra mudou."),
        ParCornellVacatio("Como isso aparece em uma audiência futura?",
            "Nova regra de audiência vale para audiências futuras.")
      ]),
  PilulaDisponivel(
      areaId: "processo-penal",
      numero: 3,
      titulo: "Quando a lei processual não traz a resposta pronta",
      duracao: "2 min 29 s",
      audioUrl:
          "$r2BaseCompartilhado/pilulas/codigo-processo-penal/artigo-3.mp3",
      resumo:
          "A lei processual penal admite interpretação extensiva, aplicação analógica e suplemento dos princípios gerais de direito para preencher lacunas e resolver dúvidas.",
      cornell: [
        ParCornellVacatio("O que é interpretação extensiva?",
            "Ampliar o alcance da regra dentro do seu sentido."),
        ParCornellVacatio("O que é aplicação analógica?",
            "Aplicar solução de caso parecido a situação sem regra própria."),
        ParCornellVacatio("Para que servem os princípios gerais de direito?",
            "Ajudam a completar o sistema jurídico."),
        ParCornellVacatio("Qual é o limite dessas ferramentas?",
            "Não criar crime nem pena por analogia prejudicial.")
      ]),
  PilulaDisponivel(
      areaId: "processo-penal",
      numero: 4,
      titulo: "Polícia judiciária apura o fato e a autoria",
      duracao: "2 min 28 s",
      audioUrl:
          "$r2BaseCompartilhado/pilulas/codigo-processo-penal/artigo-4.mp3",
      resumo:
          "A polícia judiciária é exercida pelas autoridades policiais em suas circunscrições e tem por fim apurar infrações penais e sua autoria, sem excluir autoridades administrativas com a mesma função por lei.",
      cornell: [
        ParCornellVacatio("Quem exerce a polícia judiciária?",
            "Autoridades policiais em suas circunscrições."),
        ParCornellVacatio("Qual é a finalidade da polícia judiciária?",
            "Apurar infrações penais e autoria."),
        ParCornellVacatio("O que é circunscrição?",
            "Área territorial de atuação da autoridade."),
        ParCornellVacatio(
            "Autoridades administrativas podem ter função semelhante?",
            "Autoridades administrativas podem ter função semelhante por lei.")
      ]),
  PilulaDisponivel(
      areaId: "processo-penal",
      numero: 5,
      titulo: "Como o inquérito policial começa",
      duracao: "2 min 24 s",
      audioUrl:
          "$r2BaseCompartilhado/pilulas/codigo-processo-penal/artigo-5.mp3",
      resumo:
          "Nos crimes de ação pública, o inquérito pode começar de ofício, por requisição judicial ou do Ministério Público, ou a requerimento do ofendido ou de seu representante, com regras especiais para representação e ação privada.",
      cornell: [
        ParCornellVacatio("Quando o inquérito começa de ofício?",
            "A própria autoridade policial inicia nos crimes de ação pública."),
        ParCornellVacatio("Quem pode requisitar ou requerer o inquérito?",
            "Juiz, Ministério Público, ofendido ou representante."),
        ParCornellVacatio("Sem representação, o inquérito pode começar?",
            "Sem ela, certos inquéritos não começam."),
        ParCornellVacatio("Como fica o crime de ação privada?",
            "Só a requerimento de quem pode intentá-la.")
      ]),
  PilulaDisponivel(
      areaId: "processo-penal",
      numero: 6,
      titulo: "Primeiros cuidados da polícia ao saber do crime",
      duracao: "2 min 24 s",
      audioUrl:
          "$r2BaseCompartilhado/pilulas/codigo-processo-penal/artigo-6.mp3",
      resumo:
          "Ao saber da infração penal, a autoridade policial deve preservar o local, apreender objetos ligados ao fato após liberação pericial, colher provas, ouvir envolvidos e adotar as demais providências listadas no artigo.",
      cornell: [
        ParCornellVacatio("O que fazer com o local do fato?",
            "Preservar estado e conservação até os peritos."),
        ParCornellVacatio("Como tratar objetos e provas?",
            "Apreender objetos e colher elementos de esclarecimento."),
        ParCornellVacatio("Quem deve ser ouvido no início?",
            "Ouvir ofendido e indiciado com as garantias aplicáveis."),
        ParCornellVacatio(
            "O que mais deve ser apurado sobre o indiciado e seus filhos?",
            "Antecedentes, vida pregressa e informações sobre filhos da pessoa presa.")
      ]),
  PilulaDisponivel(
      areaId: "processo-penal",
      numero: 7,
      titulo: "Reprodução simulada dos fatos",
      duracao: "2 min 25 s",
      audioUrl:
          "$r2BaseCompartilhado/pilulas/codigo-processo-penal/artigo-7.mp3",
      resumo:
          "Para verificar se a infração poderia ter sido praticada de determinado modo, a autoridade policial pode fazer a reprodução simulada dos fatos, desde que não contrarie a moralidade ou a ordem pública.",
      cornell: [
        ParCornellVacatio("Para que serve a reprodução simulada?",
            "Testar se o fato poderia ocorrer daquele modo."),
        ParCornellVacatio("Quem pode realizá-la?", "A autoridade policial."),
        ParCornellVacatio("Qual é o limite expresso no artigo?",
            "Não contrariar moralidade nem ordem pública."),
        ParCornellVacatio("Qual exemplo mostra sua utilidade?",
            "Simular trajeto, tempo e campo de visão.")
      ]),
  PilulaDisponivel(
      areaId: "processo-penal",
      numero: 8,
      titulo: "Prisão em flagrante segue regras próprias",
      duracao: "2 min 29 s",
      audioUrl:
          "$r2BaseCompartilhado/pilulas/codigo-processo-penal/artigo-8.mp3",
      resumo:
          "Havendo prisão em flagrante, deve ser observado o capítulo do Código que trata especificamente dessa prisão, com suas hipóteses, formalidades e garantias.",
      cornell: [
        ParCornellVacatio("Qual é a situação tratada no artigo oitavo?",
            "Prisão em flagrante."),
        ParCornellVacatio("O que o artigo manda observar?",
            "Observar o capítulo específico do Código."),
        ParCornellVacatio("Para que servem essas regras próprias?",
            "Aplicar hipóteses, formalidades e garantias próprias."),
        ParCornellVacatio("Como isso aparece em uma detenção após furto?",
            "Pessoa detida logo após o fato é levada à autoridade policial.")
      ]),
  PilulaDisponivel(
      areaId: "processo-penal",
      numero: 9,
      titulo: "Inquérito organizado em um só processado",
      duracao: "2 min 27 s",
      audioUrl:
          "$r2BaseCompartilhado/pilulas/codigo-processo-penal/artigo-9.mp3",
      resumo:
          "Todas as peças do inquérito policial devem ficar reunidas em um só processado, reduzidas a escrito ou datilografadas e, nesse caso, rubricadas pela autoridade.",
      cornell: [
        ParCornellVacatio("Como as peças do inquérito devem ficar?",
            "As peças do inquérito ficam reunidas."),
        ParCornellVacatio(
            "Por que reduzir os atos a escrito?", "Registro formal dos atos."),
        ParCornellVacatio("Para que serve a rubrica da autoridade?",
            "A autoridade rubrica as peças datilografadas."),
        ParCornellVacatio("Qual é a finalidade dessa organização?",
            "Organização, controle e confiabilidade.")
      ]),
  PilulaDisponivel(
      areaId: "processo-penal",
      numero: 10,
      titulo: "Prazos para terminar o inquérito",
      duracao: "2 min 27 s",
      audioUrl:
          "$r2BaseCompartilhado/pilulas/codigo-processo-penal/artigo-10.mp3",
      resumo:
          "O inquérito deve terminar em dez dias se o indiciado estiver preso em flagrante ou preventivamente, e em trinta dias se estiver solto, com relatório final e possibilidade de novas diligências quando o fato for difícil e o indiciado estiver solto.",
      cornell: [
        ParCornellVacatio("Qual é o prazo do inquérito com indiciado preso?",
            "Prazo de dez dias."),
        ParCornellVacatio("Qual é o prazo com indiciado solto?",
            "Prazo de trinta dias, com ou sem fiança."),
        ParCornellVacatio("O que acontece no relatório final?",
            "A autoridade relata o apurado e envia ao juiz."),
        ParCornellVacatio(
            "E se o fato for difícil e o indiciado estiver solto?",
            "Com indiciado solto, pode pedir devolução para novas diligências.")
      ]),
  PilulaDisponivel(
      areaId: "trabalho",
      numero: 1,
      titulo: "O que é a CLT",
      duracao: "2 min 28 s",
      audioUrl:
          "$r2BaseCompartilhado/pilulas/clt/artigo-1.mp3",
      resumo:
          "A CLT concentra as regras do trabalho no Brasil, para o empregado sozinho e para os trabalhadores em grupo.",
      cornell: [
        ParCornellVacatio("Para que serve a CLT?",
            "Reúne as regras das relações individuais e coletivas de trabalho."),
        ParCornellVacatio("Relações individuais são o quê?",
            "As relações entre um empregado e o seu empregador."),
        ParCornellVacatio("Relações coletivas envolvem quem?",
            "Grupos, como sindicatos e categorias de trabalhadores."),
        ParCornellVacatio("Onde procurar a regra do trabalho?",
            "Primeiro na CLT, o conjunto central dessas normas.")
      ]),
  PilulaDisponivel(
      areaId: "trabalho",
      numero: 2,
      titulo: "Quem é o empregador",
      duracao: "2 min 24 s",
      audioUrl:
          "$r2BaseCompartilhado/pilulas/clt/artigo-2.mp3",
      resumo:
          "Empregador é quem assume o risco, contrata, paga e comanda o trabalho.",
      cornell: [
        ParCornellVacatio("Quem é empregador?",
            "A empresa que assume os riscos, admite, assalaria e dirige o trabalho pessoal."),
        ParCornellVacatio("Quem arca com o prejuízo do negócio?",
            "A empresa, nunca o empregado."),
        ParCornellVacatio("Quem se equipara a empregador?",
            "Profissionais liberais e entidades sem fins lucrativos que contratam empregados."),
        ParCornellVacatio("Mesmos sócios formam grupo de empresas?",
            "Não sozinho. É preciso interesse integrado, comunhão de interesses e atuação conjunta.")
      ]),
  PilulaDisponivel(
      areaId: "trabalho",
      numero: 3,
      titulo: "Quem é o empregado",
      duracao: "2 min 25 s",
      audioUrl:
          "$r2BaseCompartilhado/pilulas/clt/artigo-3.mp3",
      resumo:
          "Empregado é pessoa física, com trabalho contínuo, subordinação e salário.",
      cornell: [
        ParCornellVacatio("Quem é empregado?",
            "Pessoa física que presta serviço não eventual, sob dependência e mediante salário."),
        ParCornellVacatio("Empresa pode ser empregada?",
            "Não. Empregado é sempre pessoa física."),
        ParCornellVacatio("O que é serviço não eventual?",
            "Trabalho contínuo e regular, não um bico isolado."),
        ParCornellVacatio("Trabalho manual vale menos?",
            "Não. Não há distinção entre trabalho intelectual, técnico ou manual.")
      ]),
  PilulaDisponivel(
      areaId: "trabalho",
      numero: 4,
      titulo: "Tempo de serviço efetivo",
      duracao: "2 min 19 s",
      audioUrl:
          "$r2BaseCompartilhado/pilulas/clt/artigo-4.mp3",
      resumo:
          "Tempo à disposição do empregador é tempo de serviço, mesmo aguardando ordens.",
      cornell: [
        ParCornellVacatio("O que conta como serviço efetivo?",
            "O período à disposição do empregador, executando ou aguardando ordens."),
        ParCornellVacatio("Esperar ordem conta?",
            "Sim, porque o empregado não está livre nesse tempo."),
        ParCornellVacatio("Existe exceção?",
            "Sim, quando regra especial disser expressamente o contrário."),
        ParCornellVacatio("A empresa pode decidir sozinha?",
            "Não. É preciso disposição expressa na lei.")
      ]),
  PilulaDisponivel(
      areaId: "trabalho",
      numero: 5,
      titulo: "Salário igual para trabalho igual",
      duracao: "2 min 21 s",
      audioUrl:
          "$r2BaseCompartilhado/pilulas/clt/artigo-5.mp3",
      resumo:
          "Salário se mede pelo valor do trabalho, nunca pelo sexo de quem trabalha.",
      cornell: [
        ParCornellVacatio("Trabalho de igual valor pede o quê?",
            "Salário igual, sem distinção de sexo."),
        ParCornellVacatio("O que define o salário?",
            "O valor do trabalho, e não quem o realiza."),
        ParCornellVacatio("Igual valor é só cargo idêntico?",
            "Não. Olha-se a realidade do trabalho, a responsabilidade e a entrega."),
        ParCornellVacatio("Diferença sem justificativa vale?",
            "Não. Deve ser corrigida, com cobrança dos atrasados.")
      ]),
  PilulaDisponivel(
      areaId: "trabalho",
      numero: 6,
      titulo: "Trabalho em casa",
      duracao: "2 min 26 s",
      audioUrl:
          "$r2BaseCompartilhado/pilulas/clt/artigo-6.mp3",
      resumo:
          "O lugar do trabalho não muda o direito. Em casa ou na empresa, o vínculo é o mesmo.",
      cornell: [
        ParCornellVacatio("Trabalhar em casa muda os direitos?",
            "Não, havendo relação de emprego os direitos são os mesmos."),
        ParCornellVacatio("O que define o emprego?",
            "Trabalho contínuo, subordinação e salário, e não o endereço."),
        ParCornellVacatio("Ordem por aplicativo conta?",
            "Sim. Meios telemáticos equivalem ao comando pessoal e direto."),
        ParCornellVacatio("Controle por sistema é subordinação?",
            "Sim, do mesmo jeito que o chefe presente na sala.")
      ]),
  PilulaDisponivel(
      areaId: "trabalho",
      numero: 7,
      titulo: "Quem fica fora da CLT",
      duracao: "2 min 29 s",
      audioUrl:
          "$r2BaseCompartilhado/pilulas/clt/artigo-7.mp3",
      resumo:
          "Domésticos, rurais e servidores públicos têm regimes próprios, fora da CLT.",
      cornell: [
        ParCornellVacatio("A CLT vale para todos?",
            "Não. Domésticos, rurais e funcionários públicos ficam fora, em regra."),
        ParCornellVacatio("Quem é empregado doméstico?",
            "Quem presta serviço não econômico a pessoa ou família, na residência."),
        ParCornellVacatio("Quem é trabalhador rural?",
            "Quem exerce função ligada à agricultura e à pecuária, sem caráter industrial ou comercial."),
        ParCornellVacatio("Esses grupos estão desprotegidos?",
            "Não. Seguem leis e regimes próprios.")
      ]),
  PilulaDisponivel(
      areaId: "trabalho",
      numero: 8,
      titulo: "Quando falta regra na lei",
      duracao: "2 min 30 s",
      audioUrl:
          "$r2BaseCompartilhado/pilulas/clt/artigo-8.mp3",
      resumo:
          "Faltando lei, o juiz usa decisões anteriores, semelhanças, equidade e princípios, protegendo o interesse público.",
      cornell: [
        ParCornellVacatio("Sem regra para o caso, decide como?",
            "Por jurisprudência, analogia, equidade, princípios, usos e costumes e direito comparado."),
        ParCornellVacatio("O que é jurisprudência?",
            "O conjunto de decisões dos tribunais em casos parecidos."),
        ParCornellVacatio("O que é analogia?",
            "Aplicar ao caso novo a solução de caso semelhante já regulado."),
        ParCornellVacatio("Qual é o limite da decisão?",
            "Nenhum interesse particular ou de classe prevalece sobre o interesse público.")
      ]),
  PilulaDisponivel(
      areaId: "trabalho",
      numero: 9,
      titulo: "Fraude à CLT é nula",
      duracao: "2 min 28 s",
      audioUrl:
          "$r2BaseCompartilhado/pilulas/clt/artigo-9.mp3",
      resumo:
          "Truque para fugir da CLT não vale. A realidade do trabalho fala mais alto que o papel.",
      cornell: [
        ParCornellVacatio(
            "Acordo para fugir da CLT vale?", "Não. É nulo de pleno direito."),
        ParCornellVacatio("Quais atos são nulos?",
            "Os praticados para desvirtuar, impedir ou fraudar a CLT."),
        ParCornellVacatio("Nulo de pleno direito significa o quê?",
            "Não vale, como se nunca tivesse existido, de forma automática."),
        ParCornellVacatio("O que vence, papel ou realidade?",
            "A realidade dos fatos da relação de trabalho.")
      ]),
  PilulaDisponivel(
      areaId: "trabalho",
      numero: 10,
      titulo: "Mudança na empresa",
      duracao: "2 min 21 s",
      audioUrl:
          "$r2BaseCompartilhado/pilulas/clt/artigo-10.mp3",
      resumo:
          "A empresa pode mudar de dono e de forma. Os direitos já adquiridos não mudam junto.",
      cornell: [
        ParCornellVacatio("Empresa mudou de dono, e os direitos?",
            "Continuam. Alteração na estrutura jurídica não afeta direitos adquiridos."),
        ParCornellVacatio("O que é estrutura jurídica?",
            "A forma legal da empresa, sócios, tipo de sociedade e nome registrado."),
        ParCornellVacatio("O tempo de serviço zera?",
            "Não. O contrato continua e o tempo segue contando."),
        ParCornellVacatio(
            "Quem assume as obrigações?", "O novo responsável pela empresa.")
      ]),
  PilulaDisponivel(
      areaId: "tributario",
      numero: 1,
      titulo: "Para que serve o CTN",
      duracao: "2 min 23 s",
      audioUrl:
          "$r2BaseCompartilhado/pilulas/codigo-tributario-nacional/artigo-1.mp3",
      resumo:
          "O CTN é a lei geral que organiza o sistema tributário brasileiro para todos os entes.",
      cornell: [
        ParCornellVacatio("Para que serve o CTN?",
            "Regula o sistema tributário e traz as normas gerais do direito tributário."),
        ParCornellVacatio("Vale para quais entes?",
            "União, estados, Distrito Federal e municípios."),
        ParCornellVacatio("O CTN cria cada imposto?",
            "Não. Ele traz as regras gerais de funcionamento do sistema."),
        ParCornellVacatio(
            "Qual é o fundamento dele?", "A Constituição Federal.")
      ]),
  PilulaDisponivel(
      areaId: "tributario",
      numero: 2,
      titulo: "As regras do sistema tributário",
      duracao: "2 min 27 s",
      audioUrl:
          "$r2BaseCompartilhado/pilulas/codigo-tributario-nacional/artigo-2.mp3",
      resumo:
          "O sistema tributário é uma pirâmide de regras, com a Constituição no topo.",
      cornell: [
        ParCornellVacatio("O que rege o sistema tributário?",
            "Constituição, leis complementares, resoluções do Senado e leis de cada ente."),
        ParCornellVacatio("Quem desenha o mapa dos tributos?",
            "A Constituição, definindo a competência de cada ente."),
        ParCornellVacatio("Cada ente legisla onde?",
            "Só dentro dos limites da sua competência."),
        ParCornellVacatio("Município pode criar imposto estadual?",
            "Não. Seria invasão de competência e cobrança inválida.")
      ]),
  PilulaDisponivel(
      areaId: "tributario",
      numero: 3,
      titulo: "O que é tributo",
      duracao: "2 min 25 s",
      audioUrl:
          "$r2BaseCompartilhado/pilulas/codigo-tributario-nacional/artigo-3.mp3",
      resumo:
          "Tributo é pagamento obrigatório em dinheiro, criado por lei, sem ser castigo.",
      cornell: [
        ParCornellVacatio("O que é tributo?",
            "Prestação pecuniária compulsória, criada por lei, que não é sanção de ato ilícito."),
        ParCornellVacatio("Compulsória significa o quê?",
            "Obrigatória. Não é escolha nem doação."),
        ParCornellVacatio(
            "Multa é tributo?", "Não. Multa é punição por infração."),
        ParCornellVacatio("Como o tributo é cobrado?",
            "Por atividade administrativa plenamente vinculada à lei.")
      ]),
  PilulaDisponivel(
      areaId: "tributario",
      numero: 4,
      titulo: "Natureza do tributo e fato gerador",
      duracao: "2 min 19 s",
      audioUrl:
          "$r2BaseCompartilhado/pilulas/codigo-tributario-nacional/artigo-4.mp3",
      resumo:
          "Em tributo, o nome não manda. Quem revela a natureza da cobrança é o fato gerador.",
      cornell: [
        ParCornellVacatio("O que define a natureza do tributo?",
            "O fato gerador da respectiva obrigação."),
        ParCornellVacatio("O nome dado pela lei importa?",
            "Não. Denominação e características formais são irrelevantes."),
        ParCornellVacatio("O destino do dinheiro importa?",
            "Não. A destinação da arrecadação também é irrelevante."),
        ParCornellVacatio("O que é fato gerador?",
            "O acontecimento que faz nascer a obrigação de pagar.")
      ]),
  PilulaDisponivel(
      areaId: "tributario",
      numero: 5,
      titulo: "Impostos, taxas e contribuições de melhoria",
      duracao: "2 min 18 s",
      audioUrl:
          "$r2BaseCompartilhado/pilulas/codigo-tributario-nacional/artigo-5.mp3",
      resumo:
          "Imposto financia tudo, taxa paga serviço ou fiscalização e contribuição de melhoria cobra do valorizado pela obra.",
      cornell: [
        ParCornellVacatio("Quais são as espécies de tributo?",
            "Impostos, taxas e contribuições de melhoria."),
        ParCornellVacatio("Imposto exige serviço em troca?",
            "Não. Ele financia a máquina pública como um todo."),
        ParCornellVacatio("Taxa é cobrada por quê?",
            "Por serviço público específico ou pelo exercício do poder de polícia."),
        ParCornellVacatio("Contribuição de melhoria cobra de quem?",
            "De quem teve o imóvel valorizado por obra pública.")
      ]),
  PilulaDisponivel(
      areaId: "tributario",
      numero: 6,
      titulo: "Competência tributária plena",
      duracao: "2 min 30 s",
      audioUrl:
          "$r2BaseCompartilhado/pilulas/codigo-tributario-nacional/artigo-6.mp3",
      resumo:
          "Quem tem competência legisla por completo sobre o seu tributo, dentro da moldura constitucional.",
      cornell: [
        ParCornellVacatio("Competência tributária inclui o quê?",
            "A competência legislativa plena sobre o tributo atribuído."),
        ParCornellVacatio("Plena significa ilimitada?",
            "Não. Valem os limites da Constituição e das normas gerais."),
        ParCornellVacatio("O ente precisa de autorização de outro?",
            "Não. Dentro do seu campo, legisla por inteiro."),
        ParCornellVacatio("Quais leis limitam estados e municípios?",
            "Constituições estaduais, leis orgânicas e o próprio CTN.")
      ]),
  PilulaDisponivel(
      areaId: "tributario",
      numero: 7,
      titulo: "Competência não se delega",
      duracao: "2 min 25 s",
      audioUrl:
          "$r2BaseCompartilhado/pilulas/codigo-tributario-nacional/artigo-7.mp3",
      resumo:
          "O poder de criar tributo não se delega. Só o trabalho de arrecadar e fiscalizar muda de mãos.",
      cornell: [
        ParCornellVacatio("Pode delegar o poder de criar tributo?",
            "Não. A competência tributária é indelegável."),
        ParCornellVacatio("O que pode ser atribuído a outro ente?",
            "Arrecadar, fiscalizar e executar atos em matéria tributária."),
        ParCornellVacatio("A atribuição pode ser revogada?",
            "Sim, a qualquer tempo, por ato unilateral de quem a conferiu."),
        ParCornellVacatio("Banco que recebe guia é delegação?",
            "Não. É só tarefa operacional de arrecadação.")
      ]),
  PilulaDisponivel(
      areaId: "tributario",
      numero: 8,
      titulo: "Não usar a competência",
      duracao: "2 min 29 s",
      audioUrl:
          "$r2BaseCompartilhado/pilulas/codigo-tributario-nacional/artigo-8.mp3",
      resumo:
          "Competência tributária não se perde por falta de uso e não passa para outro ente.",
      cornell: [
        ParCornellVacatio("Ente não criou o tributo, outro pode?",
            "Não. O não exercício não transfere a competência."),
        ParCornellVacatio("A competência se perde com o tempo?",
            "Não. Continua com o ente que a Constituição escolheu."),
        ParCornellVacatio("Por que essa regra existe?",
            "Para manter o equilíbrio da federação e a segurança do contribuinte."),
        ParCornellVacatio("O ente pode criar depois?",
            "Sim, pode exercer a competência quando resolver.")
      ]),
  PilulaDisponivel(
      areaId: "tributario",
      numero: 9,
      titulo: "Limites ao poder de tributar",
      duracao: "2 min 20 s",
      audioUrl:
          "$r2BaseCompartilhado/pilulas/codigo-tributario-nacional/artigo-9.mp3",
      resumo:
          "O artigo nove reúne as cercas do poder de tributar e protege contribuinte, entes, religião, educação e cultura.",
      cornell: [
        ParCornellVacatio("Pode criar tributo sem lei?",
            "Não. É vedado instituir ou majorar tributo sem lei."),
        ParCornellVacatio("Pode cobrar sobre fato passado?",
            "Não. Fato anterior à lei não pode ser tributado por ela."),
        ParCornellVacatio("Um ente cobra imposto do outro?",
            "Não. Vale a imunidade recíproca entre os entes."),
        ParCornellVacatio("Livro e templo pagam imposto?",
            "Não. Há imunidade para templos, livros, jornais, periódicos e papel de impressão.")
      ]),
  PilulaDisponivel(
      areaId: "tributario",
      numero: 10,
      titulo: "Tributo não pode barrar a circulação",
      duracao: "2 min 24 s",
      audioUrl:
          "$r2BaseCompartilhado/pilulas/codigo-tributario-nacional/artigo-10.mp3",
      resumo:
          "Tributo não vira barreira entre estados e municípios. Só o pedágio pela via conservada fica fora da proibição.",
      cornell: [
        ParCornellVacatio("Pode tributar para barrar o tráfego?",
            "Não. É vedado limitar o tráfego de pessoas ou bens por tributos."),
        ParCornellVacatio("Vale entre estados e municípios?",
            "Sim, para tributos interestaduais e intermunicipais."),
        ParCornellVacatio("Qual é a exceção?",
            "O pedágio pelo uso de vias conservadas pelo poder público."),
        ParCornellVacatio("Por que o pedágio é permitido?",
            "Porque paga a conservação da via, e não é barreira de circulação.")
      ]),
  PilulaDisponivel(
      areaId: "consumidor",
      numero: 1,
      titulo: "Proteção do consumidor é assunto de todos",
      duracao: "2 min 25 s",
      audioUrl:
          "$r2BaseCompartilhado/pilulas/codigo-defesa-consumidor/artigo-1.mp3",
      resumo:
          "O Código de Defesa do Consumidor protege quem compra por regra de ordem pública e de interesse social, que contrato nenhum pode afastar.",
      cornell: [
        ParCornellVacatio("O que o artigo primeiro estabelece?",
            "Normas de proteção e defesa do consumidor."),
        ParCornellVacatio("Essas normas são de que natureza?",
            "De ordem pública e de interesse social."),
        ParCornellVacatio("Um contrato pode afastar essa proteção?",
            "Não, a cláusula que retira direito do código pode ser inválida."),
        ParCornellVacatio("Por que o interesse é social?",
            "Porque o problema repetido de muitos consumidores vira problema coletivo.")
      ]),
  PilulaDisponivel(
      areaId: "consumidor",
      numero: 2,
      titulo: "Quem é consumidor",
      duracao: "2 min 23 s",
      audioUrl:
          "$r2BaseCompartilhado/pilulas/codigo-defesa-consumidor/artigo-2.mp3",
      resumo:
          "Consumidor é pessoa física, jurídica ou coletividade que adquire ou utiliza produto ou serviço como destinatário final.",
      cornell: [
        ParCornellVacatio("Quem é consumidor?",
            "Quem adquire ou utiliza produto ou serviço como destinatário final."),
        ParCornellVacatio("Empresa pode ser consumidora?",
            "Sim, pessoa jurídica também pode ser consumidora."),
        ParCornellVacatio("Quem usa sem ter comprado é consumidor?",
            "Sim, a lei fala em adquire ou utiliza."),
        ParCornellVacatio("A coletividade é protegida?",
            "Sim, o parágrafo único equipara a coletividade a consumidor.")
      ]),
  PilulaDisponivel(
      areaId: "consumidor",
      numero: 3,
      titulo: "Quem é fornecedor, produto e serviço",
      duracao: "2 min 28 s",
      audioUrl:
          "$r2BaseCompartilhado/pilulas/codigo-defesa-consumidor/artigo-3.mp3",
      resumo:
          "Fornecedor é toda a cadeia que produz, importa, distribui, vende ou presta serviço, e produto e serviço têm definição ampla.",
      cornell: [
        ParCornellVacatio("Quem é fornecedor?",
            "Quem produz, distribui, comercializa produto ou presta serviço."),
        ParCornellVacatio("Órgão público pode ser fornecedor?",
            "Sim, pessoa jurídica pública também entra na definição."),
        ParCornellVacatio("O que é produto?",
            "Qualquer bem móvel ou imóvel, material ou imaterial."),
        ParCornellVacatio("Banco e seguro são serviço?",
            "Sim, inclusive atividades bancárias, financeiras, de crédito e securitárias.")
      ]),
  PilulaDisponivel(
      areaId: "consumidor",
      numero: 4,
      titulo: "A política nacional das relações de consumo",
      duracao: "2 min 28 s",
      audioUrl:
          "$r2BaseCompartilhado/pilulas/codigo-defesa-consumidor/artigo-4.mp3",
      resumo:
          "A política nacional protege o consumidor vulnerável com educação, fiscalização e harmonia entre quem compra e quem vende.",
      cornell: [
        ParCornellVacatio("Qual é o objetivo da política nacional?",
            "Atender necessidades do consumidor com dignidade, saúde, segurança e harmonia."),
        ParCornellVacatio("Qual é o primeiro princípio?",
            "Reconhecer a vulnerabilidade do consumidor no mercado."),
        ParCornellVacatio("A lei quer guerra com as empresas?",
            "Não, quer harmonização de interesses com proteção do lado mais fraco."),
        ParCornellVacatio("Educação do consumidor entra onde?",
            "É princípio expresso, junto com informação sobre direitos e deveres.")
      ]),
  PilulaDisponivel(
      areaId: "consumidor",
      numero: 5,
      titulo: "Os instrumentos de defesa do consumidor",
      duracao: "2 min 28 s",
      audioUrl:
          "$r2BaseCompartilhado/pilulas/codigo-defesa-consumidor/artigo-5.mp3",
      resumo:
          "Assistência gratuita, promotorias, delegacias especializadas, juizados e associações executam a defesa do consumidor.",
      cornell: [
        ParCornellVacatio("Quem ajuda o consumidor carente?",
            "A assistência jurídica integral e gratuita."),
        ParCornellVacatio("Quem cuida dos casos coletivos?",
            "As promotorias de justiça de defesa do consumidor."),
        ParCornellVacatio("Onde resolver conflito de menor valor?",
            "Nos juizados especiais de pequenas causas."),
        ParCornellVacatio("Associações têm papel na lei?",
            "Sim, o poder público deve estimular sua criação e desenvolvimento.")
      ]),
  PilulaDisponivel(
      areaId: "consumidor",
      numero: 6,
      titulo: "Os direitos básicos do consumidor",
      duracao: "2 min 28 s",
      audioUrl:
          "$r2BaseCompartilhado/pilulas/codigo-defesa-consumidor/artigo-6.mp3",
      resumo:
          "O artigo sexto lista direitos básicos como segurança, informação clara, proteção contra abusos e reparação de danos.",
      cornell: [
        ParCornellVacatio("Qual é o primeiro direito básico?",
            "Proteção da vida, da saúde e da segurança."),
        ParCornellVacatio("Informação clara é direito básico?",
            "Sim, com quantidade, características, qualidade, preço e riscos."),
        ParCornellVacatio("Quando inverte o ônus da prova?",
            "Quando a alegação é verossímil ou o consumidor é hipossuficiente."),
        ParCornellVacatio("Dano moral entra na lista?",
            "Sim, prevenção e reparação de danos patrimoniais e morais.")
      ]),
  PilulaDisponivel(
      areaId: "consumidor",
      numero: 7,
      titulo: "Outros direitos além do código",
      duracao: "2 min 28 s",
      audioUrl:
          "$r2BaseCompartilhado/pilulas/codigo-defesa-consumidor/artigo-7.mp3",
      resumo:
          "Direitos de outras leis, tratados e princípios somam ao código, e vários autores da ofensa respondem solidariamente.",
      cornell: [
        ParCornellVacatio("O código exclui outros direitos?",
            "Não, ele é piso de proteção, não teto."),
        ParCornellVacatio("Que outras fontes valem?",
            "Tratados, outras leis, regulamentos, princípios, analogia, costumes e equidade."),
        ParCornellVacatio("O que é responder solidariamente?",
            "Cada responsável pode ser cobrado pela reparação inteira."),
        ParCornellVacatio("Quem se acerta depois?",
            "As empresas responsáveis se acertam entre si.")
      ]),
  PilulaDisponivel(
      areaId: "consumidor",
      numero: 8,
      titulo: "Produtos e serviços não podem oferecer risco escondido",
      duracao: "2 min 25 s",
      audioUrl:
          "$r2BaseCompartilhado/pilulas/codigo-defesa-consumidor/artigo-8.mp3",
      resumo:
          "Produtos e serviços não podem trazer risco escondido, e risco normal exige informação clara que acompanha o produto.",
      cornell: [
        ParCornellVacatio("Produto pode oferecer risco?",
            "Só o risco normal e previsível pela natureza e fruição."),
        ParCornellVacatio("Mesmo com risco normal, o que é obrigatório?",
            "Dar informações necessárias e adequadas ao consumidor."),
        ParCornellVacatio("Produto industrial informa como?",
            "Por impressos apropriados que acompanham o produto."),
        ParCornellVacatio("O que a lei proíbe de verdade?",
            "O risco escondido, sem aviso ao consumidor.")
      ]),
  PilulaDisponivel(
      areaId: "consumidor",
      numero: 9,
      titulo: "Aviso ostensivo para produto perigoso",
      duracao: "2 min 24 s",
      audioUrl:
          "$r2BaseCompartilhado/pilulas/codigo-defesa-consumidor/artigo-9.mp3",
      resumo:
          "Produto potencialmente nocivo ou perigoso exige aviso ostensivo e adequado, sem prejuízo de outras medidas de proteção.",
      cornell: [
        ParCornellVacatio("Produto perigoso pode ser vendido?",
            "Pode, mas com informação ostensiva e adequada sobre o perigo."),
        ParCornellVacatio("O que é informação ostensiva?",
            "Aviso bem visível, que chama atenção de quem pega o produto."),
        ParCornellVacatio("Avisar é a única obrigação?",
            "Não, outras medidas cabíveis podem ser exigidas em cada caso."),
        ParCornellVacatio("Letra miúda no verso basta?",
            "Não, o aviso precisa ser ostensivo e compreensível.")
      ]),
  PilulaDisponivel(
      areaId: "consumidor",
      numero: 10,
      titulo: "Produto de alto risco não pode ir ao mercado",
      duracao: "2 min 27 s",
      audioUrl:
          "$r2BaseCompartilhado/pilulas/codigo-defesa-consumidor/artigo-10.mp3",
      resumo:
          "Produto de alto grau de perigo não vai ao mercado, e perigo descoberto depois exige aviso imediato e chamamento.",
      cornell: [
        ParCornellVacatio("Produto de alto risco pode ser vendido?",
            "Não, se o fornecedor sabe ou deveria saber do alto grau de perigo."),
        ParCornellVacatio("E se o perigo aparece depois da venda?",
            "Comunicar imediatamente autoridades e consumidores por anúncios."),
        ParCornellVacatio("Quem paga os anúncios do chamamento?",
            "O próprio fornecedor, às suas expensas."),
        ParCornellVacatio("O governo também alerta?",
            "Sim, União, estados, Distrito Federal e municípios devem informar.")
      ]),
  PilulaDisponivel(
      areaId: "crianca-adolescente",
      numero: 1,
      titulo: "Proteção integral da criança e do adolescente",
      duracao: "2 min 22 s",
      audioUrl:
          "$r2BaseCompartilhado/pilulas/eca/artigo-1.mp3",
      resumo:
          "O estatuto garante proteção integral à criança e ao adolescente, sujeitos de direitos em todas as áreas da vida.",
      cornell: [
        ParCornellVacatio("Sobre o que dispõe o estatuto?",
            "Sobre a proteção integral à criança e ao adolescente."),
        ParCornellVacatio("O que é proteção integral?",
            "Garantir direitos em todas as áreas da vida, sem pedaços."),
        ParCornellVacatio("Criança é sujeito de direitos?",
            "Sim, é pessoa completa, não apenas alguém sob ordens dos adultos."),
        ParCornellVacatio("Quem divide a responsabilidade?",
            "Família, comunidade, sociedade e poder público.")
      ]),
  PilulaDisponivel(
      areaId: "crianca-adolescente",
      numero: 2,
      titulo: "Quem é criança e quem é adolescente",
      duracao: "2 min 22 s",
      audioUrl:
          "$r2BaseCompartilhado/pilulas/eca/artigo-2.mp3",
      resumo:
          "Criança tem até doze anos incompletos, adolescente vai dos doze aos dezoito, com exceção expressa até vinte e um.",
      cornell: [
        ParCornellVacatio("Quem é criança para o estatuto?",
            "A pessoa até doze anos de idade incompletos."),
        ParCornellVacatio("Quem é adolescente?",
            "A pessoa entre doze e dezoito anos de idade."),
        ParCornellVacatio("Criança responde como adolescente?",
            "Não, para a criança aplicam se medidas de proteção."),
        ParCornellVacatio("O estatuto alcança maiores de dezoito?",
            "Excepcionalmente, nos casos expressos, até vinte e um anos.")
      ]),
  PilulaDisponivel(
      areaId: "crianca-adolescente",
      numero: 3,
      titulo:
          "Todos os direitos fundamentais, sem prejuízo da proteção integral",
      duracao: "2 min 27 s",
      audioUrl:
          "$r2BaseCompartilhado/pilulas/eca/artigo-3.mp3",
      resumo:
          "Criança e adolescente têm todos os direitos fundamentais, somados à proteção integral para se desenvolver com liberdade e dignidade.",
      cornell: [
        ParCornellVacatio("Criança tem direitos fundamentais?",
            "Sim, todos os inerentes à pessoa humana."),
        ParCornellVacatio("A proteção integral substitui esses direitos?",
            "Não, ela se soma, sem prejuízo dos direitos fundamentais."),
        ParCornellVacatio("Que desenvolvimento a lei garante?",
            "Físico, mental, moral, espiritual e social."),
        ParCornellVacatio(
            "Em que condições?", "Em condições de liberdade e de dignidade.")
      ]),
  PilulaDisponivel(
      areaId: "crianca-adolescente",
      numero: 4,
      titulo: "Prioridade absoluta é dever de todos",
      duracao: "2 min 28 s",
      audioUrl:
          "$r2BaseCompartilhado/pilulas/eca/artigo-4.mp3",
      resumo:
          "É dever de família, comunidade, sociedade e poder público assegurar direitos da criança e do adolescente com prioridade absoluta.",
      cornell: [
        ParCornellVacatio("Quem tem o dever de assegurar os direitos?",
            "Família, comunidade, sociedade em geral e poder público."),
        ParCornellVacatio("O que é prioridade absoluta?",
            "Criança e adolescente vêm primeiro, com primazia e precedência."),
        ParCornellVacatio("A prioridade vale no orçamento?",
            "Sim, destinação privilegiada de recursos públicos para infância e juventude."),
        ParCornellVacatio("Quais direitos entram na lista?",
            "Vida, saúde, alimentação, educação, esporte, lazer, cultura, dignidade e convivência.")
      ]),
  PilulaDisponivel(
      areaId: "crianca-adolescente",
      numero: 5,
      titulo: "Nenhuma criança pode ser vítima de violência ou negligência",
      duracao: "2 min 28 s",
      audioUrl:
          "$r2BaseCompartilhado/pilulas/eca/artigo-5.mp3",
      resumo:
          "Nenhuma criança ou adolescente pode sofrer negligência, discriminação, exploração ou violência, e a omissão também é punida.",
      cornell: [
        ParCornellVacatio("O que o artigo quinto proíbe?",
            "Negligência, discriminação, exploração, violência, crueldade e opressão."),
        ParCornellVacatio("Omissão também é punida?",
            "Sim, atentado por ação ou omissão aos direitos fundamentais."),
        ParCornellVacatio("O que é negligência?",
            "Descuido, deixar de cuidar, alimentar, tratar e proteger."),
        ParCornellVacatio("Quem percebe sinais deve fazer o quê?",
            "Comunicar ao conselho tutelar ou às autoridades.")
      ]),
  PilulaDisponivel(
      areaId: "crianca-adolescente",
      numero: 6,
      titulo: "Como interpretar o estatuto",
      duracao: "2 min 28 s",
      audioUrl:
          "$r2BaseCompartilhado/pilulas/eca/artigo-6.mp3",
      resumo:
          "Interpretar o estatuto exige olhar fins sociais, bem comum e a condição peculiar de pessoa em desenvolvimento.",
      cornell: [
        ParCornellVacatio("O que considerar ao interpretar o estatuto?",
            "Fins sociais, bem comum, direitos e deveres e a condição de pessoa em desenvolvimento."),
        ParCornellVacatio("Criança é adulto em miniatura?",
            "Não, está em desenvolvimento e precisa de proteção por fase."),
        ParCornellVacatio("A voz do adolescente conta?",
            "Sim, com autonomia crescente, sem decidir sozinha."),
        ParCornellVacatio("Qual é o coração do artigo sexto?",
            "A condição peculiar de pessoa em desenvolvimento.")
      ]),
  PilulaDisponivel(
      areaId: "crianca-adolescente",
      numero: 7,
      titulo: "Direito à vida e à saúde desde o nascimento",
      duracao: "2 min 28 s",
      audioUrl:
          "$r2BaseCompartilhado/pilulas/eca/artigo-7.mp3",
      resumo:
          "Vida e saúde são protegidas por políticas públicas que permitem nascer e crescer de forma sadia, harmoniosa e digna.",
      cornell: [
        ParCornellVacatio("Qual direito o artigo sétimo garante?",
            "Proteção à vida e à saúde da criança e do adolescente."),
        ParCornellVacatio(
            "Por qual meio?", "Mediante políticas sociais públicas efetivas."),
        ParCornellVacatio("Saúde é só tratar doença?",
            "Não, é nascimento e desenvolvimento sadio e harmonioso."),
        ParCornellVacatio("Depende só da família?",
            "Não, o poder público deve organizar serviços para todos.")
      ]),
  PilulaDisponivel(
      areaId: "crianca-adolescente",
      numero: 8,
      titulo: "Atendimento humanizado à gestante",
      duracao: "2 min 27 s",
      audioUrl:
          "$r2BaseCompartilhado/pilulas/eca/artigo-8.mp3",
      resumo:
          "A gestante tem atendimento humanizado no Sistema Único de Saúde, com acompanhante, vínculo ao local do parto e apoio psicológico.",
      cornell: [
        ParCornellVacatio("O que é assegurado à gestante?",
            "Atendimento humanizado na gravidez, no parto e no pós parto pelo Sistema Único de Saúde."),
        ParCornellVacatio("Ela pode ter acompanhante?",
            "Sim, acompanhante de sua preferência no acompanhamento, no parto e no pós parto imediato."),
        ParCornellVacatio("Existe apoio psicológico?",
            "Sim, na gravidez e depois do parto, inclusive no estado emocional do pós parto."),
        ParCornellVacatio("E apoio alimentar?",
            "Sim, à gestante e à mãe que amamenta, quando necessitarem.")
      ]),
  PilulaDisponivel(
      areaId: "crianca-adolescente",
      numero: 9,
      titulo: "Condições para amamentar",
      duracao: "2 min 28 s",
      audioUrl:
          "$r2BaseCompartilhado/pilulas/eca/artigo-9.mp3",
      resumo:
          "Poder público, instituições e empregadores devem garantir condições adequadas ao aleitamento materno, inclusive para mães presas.",
      cornell: [
        ParCornellVacatio("Quem deve propiciar condições ao aleitamento?",
            "Poder público, instituições e empregadores."),
        ParCornellVacatio("Por que condições adequadas importam?",
            "Sem tempo e lugar apropriados, a amamentação é interrompida cedo."),
        ParCornellVacatio("Filhos de mães presas estão incluídos?",
            "Sim, inclusive aos filhos de mães em medida privativa de liberdade."),
        ParCornellVacatio("Aleitamento é o quê?",
            "É a amamentação, que protege o bebê e fortalece o vínculo.")
      ]),
  PilulaDisponivel(
      areaId: "crianca-adolescente",
      numero: 10,
      titulo: "Obrigações dos hospitais com o recém nascido",
      duracao: "2 min 25 s",
      audioUrl:
          "$r2BaseCompartilhado/pilulas/eca/artigo-10.mp3",
      resumo:
          "Hospitais identificam o recém nascido, guardam prontuário por dezoito anos, dão declaração de nascimento e apoiam a amamentação.",
      cornell: [
        ParCornellVacatio("Como o recém nascido é identificado?",
            "Pelo registro da impressão plantar e digital e da digital da mãe."),
        ParCornellVacatio("Por quanto tempo guardar o prontuário?",
            "Pelo prazo de dezoito anos, em prontuários individuais."),
        ParCornellVacatio("Que documento o hospital fornece?",
            "Declaração de nascimento com as intercorrências do parto e do desenvolvimento do bebê."),
        ParCornellVacatio("O hospital apoia a amamentação?",
            "Sim, orientando sobre aleitamento, alojamento conjunto e bancos de leite.")
      ]),
];

