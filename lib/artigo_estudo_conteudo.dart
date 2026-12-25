import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'artigo_exemplo_imagem.dart';
import 'artigo_folha_mapa_cp.dart';
import 'conteudo_remoto.dart';
import 'design_vacatio.dart' show BrilhoAmbiente;
import 'registro_erros.dart';
import 'tema_estudos.dart';

/// Conteudo de estudo do artigo gravado na tabela
/// public.artigo_estudo_conteudo do Supabase Estudos da VPS.
///
/// A folha do artigo le esta tabela por lei_slug e
/// artigo_numero. Ideia, Entenda, Exemplo e Pegadinhas vem da
/// linha real do artigo aberto. Sem linha, a folha mostra aviso
/// honesto ou a reserva local aprovada, nunca texto generico
/// fingindo conteudo do artigo.
class ConteudoEstudoArtigo {
  const ConteudoEstudoArtigo({
    required this.titulo,
    required this.ideiaCentral,
    required this.complemento,
    required this.explicacao,
    required this.exemplo,
    required this.pegadinhas,
    this.imagemUrl = '',
    this.audioUrl = '',
  });

  final String titulo;
  final String ideiaCentral;
  final String complemento;
  final Map<String, dynamic> explicacao;
  final Map<String, dynamic> exemplo;
  final List<String> pegadinhas;

  /// Imagem e audio do artigo no R2, quando a linha traz o
  /// endereco. Vazio cai na convencao de caminho dos mapas
  /// para a imagem, e sem audio inventado.
  final String imagemUrl;
  final String audioUrl;

  factory ConteudoEstudoArtigo.deMapa(Map<String, dynamic> mapa) {
    Map<String, dynamic> mapaDe(dynamic valor) =>
        valor is Map ? Map<String, dynamic>.from(valor) : const {};
    return ConteudoEstudoArtigo(
      titulo: '${mapa['titulo'] ?? ''}'.trim(),
      ideiaCentral: '${mapa['ideia_central'] ?? ''}'.trim(),
      complemento: '${mapa['complemento'] ?? ''}'.trim(),
      explicacao: mapaDe(mapa['explicacao']),
      exemplo: mapaDe(mapa['exemplo']),
      pegadinhas: [
        for (final item in (mapa['pegadinhas'] as List? ?? const []))
          if ('$item'.trim().isNotEmpty) '$item'.trim(),
      ],
      imagemUrl: urlR2Conteudo(
        '${mapa['imagem_url'] ?? mapa['imagem'] ?? ''}',
      ),
      audioUrl: urlR2Conteudo(
        '${mapa['audio_url'] ?? mapa['audio'] ?? ''}',
      ),
    );
  }

  bool get temConteudo =>
      ideiaCentral.isNotEmpty ||
      explicacao.isNotEmpty ||
      exemplo.isNotEmpty ||
      pegadinhas.isNotEmpty;

  String get explicacaoTitulo => '${explicacao['titulo'] ?? ''}'.trim();
  String get explicacaoResumo => '${explicacao['resumo'] ?? ''}'.trim();
  String get explicacaoContexto => '${explicacao['contexto'] ?? ''}'.trim();

  List<String> get passos => _textos(explicacao['passos']);
  List<String> get partes => _textos(explicacao['partes']);

  List<({String titulo, List<String> itens, String nota})> get ramos => [
    for (final ramo in (explicacao['ramos'] as List? ?? const []))
      if (ramo is Map)
        (
          titulo: '${ramo['titulo'] ?? ''}'.trim(),
          itens: _textos(ramo['itens']),
          nota: '${ramo['nota'] ?? ''}'.trim(),
        ),
  ].where((ramo) => ramo.titulo.isNotEmpty || ramo.itens.isNotEmpty).toList();

  List<({String titulo, String texto})> get termos =>
      [
            for (final termo in (explicacao['termos'] as List? ?? const []))
              if (termo is Map)
                (
                  titulo: '${termo['titulo'] ?? termo['termo'] ?? ''}'.trim(),
                  texto: '${termo['texto'] ?? termo['definicao'] ?? ''}'.trim(),
                )
              else if ('$termo'.trim().isNotEmpty)
                (titulo: '', texto: '$termo'.trim()),
          ]
          .where((termo) => termo.titulo.isNotEmpty || termo.texto.isNotEmpty)
          .toList();

  // Correcao de Mason em 2026-12-20 as 16:09: nada de meta
  // linguagem de producao na folha. Titulo natural do caso e
  // texto comecando direto com a pessoa, sem Exemplo inventado.
  String get exemploTitulo => limparMetaExemplo('${exemplo['titulo'] ?? ''}');
  String get exemploTexto => limparMetaExemplo('${exemplo['texto'] ?? ''}');

  List<String> get destaques => _textos(explicacao['destaques']);
  List<String> get fluxo => _textos(explicacao['fluxo']);
  List<String> get exemploDestaques => _textos(exemplo['destaques']);
  List<String> get exemploFluxo => _textos(exemplo['fluxo']);

  TabelaFolhaMapaArtigoCp? get tabela => _tabelaDe(explicacao['tabela']);
  TabelaFolhaMapaArtigoCp? get exemploTabela => _tabelaDe(exemplo['tabela']);

  static TabelaFolhaMapaArtigoCp? _tabelaDe(dynamic valor) {
    if (valor is! Map) return null;
    final colunas = _textos(valor['colunas']);
    final linhas = [
      for (final linha in (valor['linhas'] as List? ?? const []))
        _textos(linha),
    ].where((linha) => linha.length == colunas.length).toList();
    if (colunas.isEmpty || linhas.isEmpty) return null;
    return TabelaFolhaMapaArtigoCp(
      titulo: '${valor['titulo'] ?? ''}'.trim(),
      colunas: colunas,
      linhas: linhas,
    );
  }

  static List<String> _textos(dynamic valor) => [
    for (final item in (valor as List? ?? const []))
      if ('$item'.trim().isNotEmpty) '$item'.trim(),
  ];
}

/// Tira a meta linguagem do exemplo gravado, correcao de Mason
/// em 2026-12-20 as 16:09: a pessoa ja sabe que e exemplo, o
/// texto comeca direto com a pessoa e o caso.
String limparMetaExemplo(String texto) {
  var limpo = texto.trim();
  limpo = limpo.replaceFirst(
    RegExp(
      r'^exemplo\s+(inventado|ficticio|fictício)\s*:?\s*',
      caseSensitive: false,
    ),
    '',
  );
  limpo = limpo.replaceFirst(
    RegExp(r'^exemplo\s*:\s*', caseSensitive: false),
    '',
  );
  if (limpo.isNotEmpty) {
    limpo = limpo[0].toUpperCase() + limpo.substring(1);
  }
  return limpo.trim();
}

/// Chave do artigo na tabela artigo_estudo_conteudo.
///
/// O aplicativo mostra Art. 2, Art. 121-A e Art. 1.000. A tabela
/// grava 2, 121-A e 1.000. O ADCT da Constituicao repete a
/// numeracao do corpo permanente e entra separado como adct-1,
/// adct-2 e assim por diante, nunca misturado com o artigo de
/// mesmo numero do texto principal.
String chaveNumeroArtigoEstudo(String numero, {bool ehAdct = false}) {
  var limpo = numero
      .trim()
      .toLowerCase()
      .replaceAll('artigo', '')
      .replaceAll('art.', '')
      .replaceAll('º', '')
      .replaceAll('°', '')
      .trim();
  limpo = limpo.replaceAll(RegExp(r'\s+'), '');
  if (limpo.isEmpty) return '';
  if (ehAdct && !limpo.startsWith('adct-')) return 'adct-$limpo';
  return limpo;
}

final _cacheConteudoEstudo = <String, ConteudoEstudoArtigo>{};
final _buscasConteudoEstudo = <String, Future<ConteudoEstudoArtigo?>>{};

/// Piloto local aprovado para conferencia de Mason em
/// 2026-12-20: CPC art. 2 completo no metodo leigo, produzido
/// local e ainda nao ativado na VPS. Vence a linha generica
/// antiga da tabela ate a subida com o codigo dele. Depois de
/// ativado e conferido, esta reserva sai e a tabela volta a
/// ser a unica fonte deste artigo.
const _pilotoLocalCpcArt2 = {
  'lei_slug': 'cpc',
  'lei_nome': 'Código de Processo Civil',
  'artigo_numero': '2',
  'titulo': 'Quem pede começa, o juiz toca o processo',
  'ideia_central': 'Quem quer o processo é que dá o primeiro passo. Depois que ele nasce, o juiz faz o processo andar sozinho, etapa por etapa.',
  'complemento': 'O juiz não inventa processo por conta própria para cobrar, separar ou punir alguém. Mas, com o processo já aberto, ele não fica esperando a parte pedir cada movimento: ele manda citar, marca audiência, decide os pedidos e empurra o caso até o fim. Só nos casos em que a própria lei autoriza é que o juiz pode começar ou agir sem pedido da parte.',
  'explicacao': {
    'titulo': 'Entenda o art. 2: quem pede começa, o juiz toca o processo',
    'resumo': 'O processo só nasce quando a parte pede. Depois de nascer, quem faz ele andar é o juiz, por impulso oficial, salvo as exceções que a lei prevê.',
    'passos': [
      'Primeiro passo é da parte: quem se sente prejudicado entra com a ação e diz o que quer. Sem esse pedido, não existe processo.',
      'O juiz não começa por conta própria: ele não pode abrir uma cobrança, um divórcio ou uma indenização só porque soube do problema.',
      'Processo aberto, o juiz toca: ele manda citar a outra parte, organiza os prazos, marca audiência e decide, sem esperar a parte pedir cada etapa.',
      'Impulso oficial não é o juiz advogar: ele faz o processo andar, mas não inventa pedido novo nem decide além do que foi pedido.',
      'Exceção só com lei autorizando: em casos previstos em lei, o juiz pode agir de ofício, por exemplo determinar as provas que faltam para decidir e extinguir o processo abandonado pela parte.',
      'Se a parte abandona: quem começou e some por mais de 30 dias, sem dar andamento, pode ver o processo extinto, depois de intimado pessoalmente.',
    ],
    'partes': [
      'Art. 2º. O processo começa por iniciativa da parte e se desenvolve por impulso oficial, salvo as exceções previstas em lei.',
    ],
    'contexto': 'CAPÍTULO I › DAS NORMAS FUNDAMENTAIS DO PROCESSO CIVIL',
    'termos': [
      'iniciativa da parte: o primeiro passo de quem entra com a ação e diz ao juiz o que quer.',
      'impulso oficial: o juiz fazendo o processo já aberto andar etapa por etapa, sem esperar pedido a cada movimento.',
      'de ofício: o juiz agindo por iniciativa própria, sem pedido da parte, só quando a lei permite.',
      'citação: o chamado oficial para a outra parte saber do processo e se defender.',
    ],
    'destaques': [
      'iniciativa da parte',
      'impulso oficial',
      'exceção só com lei',
    ],
    'fluxo': [
      'A parte entra com a ação e diz o que quer',
      'O juiz manda citar a outra parte',
      'Audiência, provas e prazos andam por impulso oficial',
      'O juiz decide dentro do que foi pedido',
    ],
    'tabela': {
      'titulo': 'Quem faz o quê',
      'colunas': ['Momento', 'Quem age'],
      'linhas': [
        ['Começo do processo', 'A parte, com o pedido'],
        ['Andamento das etapas', 'O juiz, por impulso oficial'],
        ['Agir sem pedido', 'Só com lei autorizando'],
      ],
    },
    'ramos': [
      {
        'titulo': 'Quem começa',
        'itens': [
          'A parte prejudicada entra com a ação.',
          'Ela diz quem deve, o que aconteceu e o que quer.',
        ],
        'nota': 'Sem pedido, sem processo.',
      },
      {
        'titulo': 'Quem toca',
        'itens': [
          'O juiz manda citar e organiza as etapas.',
          'Audiência, provas e decisão andam por impulso oficial.',
        ],
        'nota': 'A parte não precisa pedir cada movimento.',
      },
      {
        'titulo': 'Exceção da lei',
        'itens': [
          'Só quando a lei autoriza o juiz age de ofício.',
          'Exemplo: determinar prova que falta e extinguir processo abandonado.',
        ],
        'nota': 'Exceção não vira regra.',
      },
    ],
  },
  'exemplo': {
    'titulo': 'Marina cobra o conserto do carro',
    'texto': 'Marina pagou R\$ 8.400 para a oficina de Paulo consertar o carro, o carro voltou com o mesmo defeito e Paulo se recusou a refazer o serviço ou devolver o dinheiro. Marina entra com a ação pedindo os R\$ 8.400 de volta. É ela quem dá o primeiro passo: o juiz não poderia abrir essa cobrança sozinho só porque ouviu falar do caso. Com o processo aberto, o juiz manda citar Paulo, marca a audiência e organiza as provas sem Marina precisar pedir cada etapa. No fim, ele decide dentro do que Marina pediu. Se Marina sumisse por mais de 30 dias sem dar andamento, depois de intimada pessoalmente, o juiz poderia extinguir o processo por abandono, uma das exceções previstas em lei.',
    'destaques': [
      'Marina dá o primeiro passo',
      'juiz toca as etapas',
      'decisão dentro do pedido',
    ],
    'fluxo': [
      'Marina entra com a ação pedindo R\$ 8.400',
      'O juiz manda citar Paulo',
      'Audiência e provas andam sem ela pedir cada etapa',
      'Decisão dentro do pedido, ou extinção se ela abandonar',
    ],
    'tabela': {
      'titulo': 'No caso da Marina',
      'colunas': ['Parte', 'Papel no caso'],
      'linhas': [
        ['Marina', 'Começa o processo com o pedido'],
        ['Paulo', 'Se defende depois da citação'],
        ['Juiz', 'Toca as etapas e decide'],
      ],
    },
  },
  'pegadinhas': [
    'Pergunta: o juiz pode abrir um processo sozinho porque soube de uma injustiça? Resposta: não. Quem começa é a parte. Exceção só quando a lei autoriza expressamente.',
    'Pergunta: impulso oficial quer dizer que o juiz advoga para um lado? Resposta: não. Ele faz o processo andar, mas continua imparcial e decide só dentro do que foi pedido.',
    'Pergunta: depois de entrar com a ação, a parte precisa pedir cada etapa? Resposta: não. O processo se desenvolve por impulso oficial, o juiz toca as etapas.',
    'Pergunta: se a parte abandonar o processo, ele fica parado para sempre? Resposta: não. Abandono por mais de 30 dias, com intimação pessoal, pode levar à extinção do processo.',
    'Pergunta: a exceção prevista em lei deixa o juiz fazer qualquer coisa de ofício? Resposta: não. Só o ato que a lei autoriza, como determinar prova necessária e extinguir processo abandonado.',
  ],
  'fonte': 'metodo_leigo_piloto_cpc_art2_mason_2026_12_20',
};

/// Pilotos locais CPC arts. 1, 3 e 4 refeitos em 2026-12-20
/// no padrao aprovado do art. 2, a pedido de Mason para ver
/// como ficam no novo formato. Produzidos local, ainda nao
/// ativados na VPS, vencem a linha generica antiga da tabela
/// ate a subida com o codigo dele.
const _pilotoLocalCpcArt1 = {
  'titulo': 'O processo segue a Constituição, do começo ao fim',
  'ideia_central': 'O Código de Processo Civil não manda sozinho. Ele é lido e aplicado conforme a Constituição, respeitando direitos como ser ouvido, se defender e ser tratado com igualdade.',
  'complemento': 'Se uma regra do processo for aplicada de um jeito que cala uma das partes, impede a defesa ou trata os dois lados de forma desigual sem motivo, esse jeito está errado. A Constituição é a régua que mede o processo inteiro.',
  'explicacao': {
    'titulo': 'Entenda o art. 1: a Constituição manda no processo',
    'resumo': 'Ordenar, disciplinar e interpretar o processo civil sempre passa pelos valores e pelas normas fundamentais da Constituição.',
    'passos': [
      'A Constituição vem primeiro: ela é a lei maior e nenhuma regra do processo pode passar por cima dela.',
      'O CPC organiza o caminho: prazos, audiências, provas e decisões seguem o Código, sempre lidos com a Constituição ao lado.',
      'Ser ouvido é direito: ninguém perde uma causa sem ter chance de falar, apresentar prova e se defender.',
      'Igualdade entre os lados: o juiz trata autor e réu com as mesmas oportunidades, sem favorecer um deles.',
      'Decisão precisa de motivo: o juiz explica por que decidiu, para a parte entender e poder recorrer.',
      'Se o processo fere a Constituição: a decisão pode ser anulada e o ato refeito do jeito certo.',
    ],
    'partes': [
      'Art. 1º. O processo civil será ordenado, disciplinado e interpretado conforme os valores e as normas fundamentais estabelecidos na Constituição da República Federativa do Brasil, observando-se as disposições deste Código.',
    ],
    'contexto': 'CAPÍTULO I › DAS NORMAS FUNDAMENTAIS DO PROCESSO CIVIL',
    'termos': [
      'valores e normas fundamentais: as garantias grandes da Constituição, como igualdade, defesa e devido processo legal.',
      'devido processo legal: ninguém perde direito sem um processo justo, com chance de se defender.',
      'contraditório: o direito de saber o que o outro lado disse e responder antes da decisão.',
      'ampla defesa: poder usar os meios legais para se defender, com advogado, provas e recursos.',
    ],
    'destaques': [
      'Constituição primeiro',
      'ser ouvido',
      'se defender',
      'igualdade',
    ],
    'fluxo': [
      'A Constituição fixa as garantias',
      'O CPC organiza o caminho do processo',
      'Cada regra é lida conforme a Constituição',
      'Ato que fere a garantia pode ser anulado',
    ],
    'tabela': {
      'titulo': 'A régua e o caminho',
      'colunas': ['Peça', 'Papel'],
      'linhas': [
        ['Constituição', 'Fixa os direitos e mede o processo'],
        ['CPC', 'Organiza prazos, audiência e provas'],
        ['Juiz', 'Aplica os dois juntos, ouvindo os lados'],
      ],
    },
    'ramos': [
      {
        'titulo': 'A régua',
        'itens': [
          'A Constituição mede o processo inteiro.',
          'Regra do CPC se lê conforme ela.',
        ],
        'nota': 'Constituição primeiro, Código depois.',
      },
      {
        'titulo': 'Direitos no caminho',
        'itens': [
          'Ser ouvido e se defender.',
          'Igualdade de oportunidades entre os lados.',
        ],
        'nota': 'Ninguém é calado no processo.',
      },
      {
        'titulo': 'Se ferir',
        'itens': [
          'Ato contrário à Constituição pode cair.',
          'A decisão pode ser anulada e refeita.',
        ],
        'nota': 'Processo injusto não se sustenta.',
      },
    ],
  },
  'exemplo': {
    'titulo': 'Lúcia quer ser ouvida na sua causa',
    'texto': 'Lúcia tem uma lojinha e foi processada por um fornecedor que cobra uma dívida que ela diz já ter pago. Na audiência, o juiz ouve o fornecedor com calma, mas corta Lúcia toda vez que ela tenta mostrar os comprovantes de pagamento e encerra sem deixar ela falar. Isso fere o art. 1: o processo precisa respeitar a Constituição, que garante a Lúcia ser ouvida, se defender e ser tratada com igualdade. Lúcia pode recorrer mostrando que foi calada, e a decisão tomada sem ouvir o lado dela pode ser anulada para o ato ser refeito ouvindo os dois lados.',
    'destaques': [
      'ser ouvida',
      'mostrar os comprovantes',
      'igualdade entre os lados',
    ],
    'fluxo': [
      'O fornecedor cobra a dívida na Justiça',
      'Na audiência, Lúcia é cortada toda vez que tenta falar',
      'A garantia de ser ouvida é ferida',
      'Lúcia recorre e o ato pode ser anulado e refeito',
    ],
    'tabela': {
      'titulo': 'Na audiência da Lúcia',
      'colunas': ['Lado', 'Direito'],
      'linhas': [
        ['Fornecedor', 'Ser ouvido e apresentar a cobrança'],
        ['Lúcia', 'Ser ouvida e mostrar os comprovantes'],
        ['Juiz', 'Ouvir os dois com igualdade'],
      ],
    },
  },
  'pegadinhas': [
    'Pergunta: o CPC manda sozinho, sem olhar a Constituição? Resposta: não. Ele é ordenado, disciplinado e interpretado conforme a Constituição.',
    'Pergunta: o juiz pode decidir sem ouvir um dos lados para andar mais rápido? Resposta: não. Ser ouvido e se defender é garantia constitucional.',
    'Pergunta: igualdade no processo é tratar os dois lados sempre idêntico? Resposta: é dar oportunidades iguais, corrigindo desigualdade real quando a lei manda.',
    'Pergunta: decisão sem motivo vale se o juiz tiver certeza? Resposta: não. A decisão precisa ser fundamentada para a parte entender e recorrer.',
    'Pergunta: ato do processo que fere a Constituição fica valendo? Resposta: pode ser anulado, porque a Constituição é a lei maior.',
  ],
  'fonte': 'metodo_leigo_piloto_cpc_art1_mason_2026_12_20',
};

const _pilotoLocalCpcArt3 = {
  'titulo': 'Direito ameaçado ou machucado tem porta aberta na Justiça',
  'ideia_central': 'Se um direito seu está sendo ameaçado ou já foi prejudicado, você pode pedir ajuda ao Poder Judiciário. E nem sempre precisa de briga: acordo, conciliação, mediação e arbitragem também resolvem.',
  'complemento': 'Não é preciso esperar o prejuízo acontecer para procurar a Justiça, a ameaça já basta. Ao mesmo tempo, a lei incentiva resolver conversando: o Estado promove a solução consensual e juízes, advogados, defensores e Ministério Público devem estimular conciliação e mediação, inclusive dentro do processo.',
  'explicacao': {
    'titulo': 'Entenda o art. 3: ninguém fica sem porta para reclamar',
    'resumo': 'Ameaça ou lesão a direito pode ir ao Judiciário, e os caminhos de acordo são estimulados pela própria lei.',
    'passos': [
      'Ameaça já conta: se alguém está prestes a invadir seu terreno ou cortar seu serviço sem direito, você não precisa esperar o estrago.',
      'Lesão também: se o prejuízo já aconteceu, a porta do Judiciário continua aberta para reparar.',
      'Arbitragem é permitida: se as partes combinaram em contrato, um árbitro escolhido pode decidir no lugar do juiz.',
      'Acordo é caminho oficial: o Estado promove a solução consensual dos conflitos sempre que possível.',
      'Conciliação e mediação estimuladas: juízes, advogados, defensores públicos e Ministério Público devem incentivar, inclusive com o processo já aberto.',
      'Acordo feito vale: o que fica combinado na conciliação ou mediação é levado a sério e pode ser cobrado.',
    ],
    'partes': [
      'Art. 3º. Não se excluirá da apreciação jurisdicional ameaça ou lesão a direito.',
      '§ 1º. É permitida a arbitragem, na forma da lei.',
      '§ 2º. O Estado promoverá, sempre que possível, a solução consensual dos conflitos.',
      '§ 3º. A conciliação, a mediação e outros métodos de solução consensual de conflitos deverão ser estimulados por juízes, advogados, defensores públicos e membros do Ministério Público, inclusive no curso do processo judicial.',
    ],
    'contexto': 'CAPÍTULO I › DAS NORMAS FUNDAMENTAIS DO PROCESSO CIVIL',
    'termos': [
      'apreciação jurisdicional: o juiz olhar o caso e decidir, ninguém pode fechar essa porta.',
      'ameaça a direito: o prejuízo ainda não aconteceu, mas está a caminho.',
      'arbitragem: as partes combinam que um árbitro, fora do Judiciário, vai decidir a disputa.',
      'conciliação e mediação: conversa guiada por um terceiro neutro para os lados chegarem a um acordo.',
    ],
    'destaques': ['ameaça já basta', 'porta aberta', 'acordo estimulado'],
    'fluxo': [
      'Ameaça ou lesão a direito aparece',
      'A pessoa pode procurar o Judiciário',
      'Conciliação e mediação são estimuladas',
      'Acordo ou decisão resolve o conflito',
    ],
    'tabela': {
      'titulo': 'Caminhos de solução',
      'colunas': ['Caminho', 'Como funciona'],
      'linhas': [
        ['Judiciário', 'O juiz aprecia ameaça ou lesão'],
        ['Mediação e conciliação', 'Conversa guiada até o acordo'],
        ['Arbitragem', 'Árbitro escolhido pelas partes decide'],
      ],
    },
    'ramos': [
      {
        'titulo': 'Porta aberta',
        'itens': [
          'Ameaça ou lesão, os dois podem ir ao juiz.',
          'Não precisa esperar o prejuízo.',
        ],
        'nota': 'Ninguém fica sem onde reclamar.',
      },
      {
        'titulo': 'Sem briga',
        'itens': [
          'Conciliação e mediação estimuladas pela lei.',
          'Acordo pode nascer dentro do processo.',
        ],
        'nota': 'Conversar também é Justiça.',
      },
      {
        'titulo': 'Arbitragem',
        'itens': [
          'Vale quando as partes combinaram.',
          'O árbitro decide na forma da lei.',
        ],
        'nota': 'Escolha das partes, não imposição.',
      },
    ],
  },
  'exemplo': {
    'titulo': 'Rafael e o vizinho resolvem o muro conversando',
    'texto': 'Rafael percebeu que o vizinho Carlos começou a construir um muro avançando meio metro para dentro do quintal dele. Rafael não precisava esperar o muro ficar pronto para reclamar, porque a ameaça ao direito dele já abre a porta da Justiça. Antes da briga crescer, os dois foram chamados para uma mediação: com a ajuda da mediadora, conferiram a medida do terreno, Carlos reconheceu o avanço e combinou recuar o muro para a divisa certa, com prazo escrito no acordo. O conflito se resolveu conversando, do jeito que o art. 3 estimula, e se Carlos não cumprisse o combinado, Rafael poderia cobrar o acordo na Justiça.',
    'destaques': ['ameaça já abre a porta', 'mediação', 'acordo cobrável'],
    'fluxo': [
      'O muro avança meio metro no quintal de Rafael',
      'A ameaça já permite reclamar, sem esperar o muro pronto',
      'Na mediação, a medida do terreno é conferida',
      'Carlos recua o muro no prazo do acordo',
    ],
    'tabela': {
      'titulo': 'No caso do muro',
      'colunas': ['Momento', 'O que vale'],
      'linhas': [
        ['Muro começando', 'Ameaça já conta'],
        ['Mediação', 'Conversa guiada resolve'],
        ['Acordo assinado', 'Pode ser cobrado se descumprir'],
      ],
    },
  },
  'pegadinhas': [
    'Pergunta: só pode ir à Justiça depois que o prejuízo acontecer? Resposta: não. Ameaça a direito também pode ser levada ao Judiciário.',
    'Pergunta: alguma lei pode fechar a porta do Judiciário para um tipo de reclamação? Resposta: não. Ameaça ou lesão a direito não se exclui da apreciação jurisdicional.',
    'Pergunta: arbitragem é o juiz obrigando as partes? Resposta: não. É permitida na forma da lei e nasce da escolha das partes.',
    'Pergunta: depois que o processo abre, não pode mais fazer acordo? Resposta: pode. Conciliação e mediação devem ser estimuladas inclusive no curso do processo.',
    'Pergunta: acordo em mediação é só conversa, sem valor? Resposta: tem valor e pode ser cobrado se não for cumprido.',
  ],
  'fonte': 'metodo_leigo_piloto_cpc_art3_mason_2026_12_20',
};

const _pilotoLocalCpcArt4 = {
  'titulo': 'Ganhar no papel não basta, tem que receber de verdade',
  'ideia_central': 'Você tem direito a uma solução completa do seu caso, em prazo razoável. E solução completa inclui a parte que faz a decisão acontecer de verdade, não só a sentença bonita no papel.',
  'complemento': 'Processo que demora anos sem andar fere esse direito. E ganhar a causa sem nunca receber o dinheiro, a casa ou o bem também não resolve: a atividade satisfativa é a etapa que entrega o resultado na vida real.',
  'explicacao': {
    'titulo': 'Entenda o art. 4: solução completa, sem eternidade',
    'resumo': 'Solução integral do mérito em prazo razoável, incluindo a atividade que satisfaz o direito de verdade.',
    'passos': [
      'Solução integral: o juiz resolve o caso inteiro, o mérito, e não só um pedaço da briga.',
      'Prazo razoável: o processo precisa andar em tempo justo, sem ficar parado anos numa gaveta.',
      'Razoável não é instantâneo: prova, audiência e defesa levam tempo, mas demora sem motivo não é aceita.',
      'Atividade satisfativa: depois da decisão, vem a etapa de cumprir, pagar, entregar, desocupar, fazer acontecer.',
      'Ganhar e não receber não resolve: sentença sem cumprimento deixa o direito só no papel.',
      'As partes também ajudam: quem atrasa de propósito, esconde bem ou some prejudica o prazo de todos.',
    ],
    'partes': [
      'Art. 4º. As partes têm o direito de obter em prazo razoável a solução integral do mérito, incluída a atividade satisfativa.',
    ],
    'contexto': 'CAPÍTULO I › DAS NORMAS FUNDAMENTAIS DO PROCESSO CIVIL',
    'termos': [
      'mérito: o coração da briga, quem tem razão no pedido principal.',
      'prazo razoável: tempo justo para o processo andar, sem pressa que atropela e sem demora que eterniza.',
      'atividade satisfativa: a etapa que entrega o resultado, pagamento, entrega do bem, cumprimento da ordem.',
      'solução integral: resolver o caso por completo, não deixar pedaço pendurado.',
    ],
    'destaques': [
      'solução integral',
      'prazo razoável',
      'atividade satisfativa',
    ],
    'fluxo': [
      'O caso é resolvido por completo',
      'Em prazo razoável, sem eternidade',
      'Vem a atividade satisfativa',
      'O direito é entregue na vida real',
    ],
    'tabela': {
      'titulo': 'Ganhar de verdade',
      'colunas': ['Etapa', 'O que entrega'],
      'linhas': [
        ['Sentença', 'Quem tem razão no papel'],
        ['Cumprimento', 'Pagamento, entrega ou desocupação'],
        ['Prazo razoável', 'Tempo justo em todas as etapas'],
      ],
    },
    'ramos': [
      {
        'titulo': 'Completa',
        'itens': ['O mérito inteiro resolvido.', 'Nada de pedaço pendurado.'],
        'nota': 'Solução integral, não meia solução.',
      },
      {
        'titulo': 'No tempo justo',
        'itens': [
          'Prazo razoável para andar.',
          'Demora sem motivo fere o direito.',
        ],
        'nota': 'Nem atropelo, nem eternidade.',
      },
      {
        'titulo': 'De verdade',
        'itens': [
          'Atividade satisfativa entrega o resultado.',
          'Papel sem cumprimento não basta.',
        ],
        'nota': 'Ganhar é receber.',
      },
    ],
  },
  'exemplo': {
    'titulo': 'Dona Cleusa recebe a casa de volta',
    'texto': 'Dona Cleusa alugou a casinha dela para um inquilino que parou de pagar e se recusou a sair. Ela entrou com a ação, o juiz ouviu os dois lados e decidiu a favor dela, mandando desocupar o imóvel. Pelo art. 4, o direito de dona Cleusa não termina nessa sentença: ela tem direito à solução completa em prazo razoável, incluindo a atividade satisfativa, que é a entrega real das chaves e da casa vazia. Se o inquilino enrolasse por anos depois da decisão, o processo estaria ferindo esse direito, porque ganhar no papel sem voltar para a própria casa não resolve a vida de ninguém.',
    'destaques': ['sentença não basta', 'chaves na mão', 'prazo razoável'],
    'fluxo': [
      'Dona Cleusa entra com a ação',
      'O juiz ouve os dois e decide a favor dela',
      'Vem a atividade satisfativa, desocupar a casa',
      'Ela recebe as chaves e volta para casa',
    ],
    'tabela': {
      'titulo': 'No caso da dona Cleusa',
      'colunas': ['Etapa', 'Resultado'],
      'linhas': [
        ['Sentença', 'Direito reconhecido no papel'],
        ['Desocupação', 'Casa vazia de verdade'],
        ['Chaves entregues', 'Solução completa'],
      ],
    },
  },
  'pegadinhas': [
    'Pergunta: prazo razoável quer dizer decisão imediata? Resposta: não. É tempo justo, com prova e defesa, sem demora sem motivo.',
    'Pergunta: solução integral é só a sentença? Resposta: não. Inclui a atividade satisfativa, o cumprimento de verdade.',
    'Pergunta: ganhou a causa e nunca recebeu, está tudo certo? Resposta: não. O direito é à solução completa, incluindo receber.',
    'Pergunta: o art. 4 protege só quem entra com a ação? Resposta: as partes têm esse direito, autor e réu.',
    'Pergunta: processo parado anos numa gaveta é normal e aceito? Resposta: não. Fere o direito ao prazo razoável.',
  ],
  'fonte': 'metodo_leigo_piloto_cpc_art4_mason_2026_12_20',
};

/// Lote local CPC arts. 5 a 12 integrado em 2026-12-20 dos
/// JSON cpc-lote-005-008 e cpc-lote-009-012, no mesmo padrao
/// de reserva dos pilotos arts. 1 a 4: produzido local, ainda
/// nao ativado na VPS, vence a linha generica antiga da tabela
/// ate a subida com o codigo de Mason. Destaques, fluxo de
/// 4 etapas e tabela rapida completados em 2026-12-20 nos
/// JSON do lote e nestas constantes, no padrao dos pilotos
/// arts. 1 a 4, com conteudo proprio de cada artigo.
const _loteLocalCpcArt5 = {
  'titulo': 'No processo, ninguém pode jogar sujo',
  'ideia_central': 'Quem entra num processo tem que agir com honestidade e lealdade do começo ao fim. Vale para quem cobra, para quem se defende, para o advogado, para a testemunha e também para o juiz.',
  'complemento': 'Boa-fé aqui não é só não mentir na cara dura. É também não esconder documento que muda o caso, não inventar endereço para a outra parte não se defender, não pedir de novo o que já recebeu e não mudar de posição só para atrapalhar depois de ter criado uma confiança no outro lado. Quem quebra essa regra pode ter o ato anulado, pagar multa e indenizar o prejuízo que causou, como acontece na litigância de má-fé.',
  'explicacao': {
    'titulo': 'Entenda o art. 5: honestidade de todos, o tempo todo',
    'resumo': 'Toda pessoa que participa do processo, de qualquer forma, deve se comportar de acordo com a boa-fé, sem truque, sem mentira e sem abuso.',
    'passos': [
      'Vale para todo mundo: autor, réu, advogado, testemunha, perito, oficial de justiça e juiz. Ninguém fica de fora da regra.',
      'Falar a verdade dos fatos: inventar história, alterar documento ou afirmar o que sabe ser falso quebra a boa-fé.',
      'Não esconder o jogo: omitir documento decisivo, esconder endereço da outra parte ou segurar informação para surpreender no fim é jogo sujo.',
      'Não contradizer a própria conduta: quem aceitou um acordo, recebeu o dinheiro ou criou uma confiança não pode voltar atrás só para prejudicar o outro lado.',
      'Não usar o processo como arma: entrar com ação ou recurso só para atrasar, cansar ou chantagear a outra parte é abuso do direito de processar.',
      'Quem quebra paga: o juiz pode anular o ato feito de má-fé, aplicar multa, condenar a indenizar o prejuízo e até desconsiderar a prova obtida com truque.',
    ],
    'partes': [
      'Art. 5º. Aquele que de qualquer forma participa do processo deve comportar-se de acordo com a boa-fé.',
    ],
    'contexto': 'CAPÍTULO I › DAS NORMAS FUNDAMENTAIS DO PROCESSO CIVIL',
    'termos': [
      'boa-fé processual: honestidade e lealdade na conduta dentro do processo, mesmo quando a pessoa está defendendo o próprio interesse.',
      'litigância de má-fé: o uso desonesto do processo, como mentir, esconder prova ou recorrer só para atrasar, punido com multa e indenização.',
      'comportamento contraditório: dizer ou fazer uma coisa, criar confiança no outro lado e depois agir ao contrário para tirar vantagem.',
      'abuso processual: usar um direito que existe, como recorrer, com a finalidade escondida de prejudicar ou atrasar.',
    ],
    'ramos': [
      {
        'itens': [
          'Autor e réu, com seus advogados.',
          'Testemunha, perito e oficial de justiça.',
          'O juiz também age com lealdade.',
        ],
        'nota': 'De qualquer forma participa, de qualquer forma deve boa-fé.',
        'titulo': 'Quem deve',
      },
      {
        'itens': [
          'Mentir, falsificar e esconder documento decisivo.',
          'Criar tumulto, atrasar e chantagear com o processo.',
          'Voltar atrás depois de criar confiança no outro lado.',
        ],
        'nota': 'Defender o próprio lado pode, jogar sujo não.',
        'titulo': 'O que proíbe',
      },
      {
        'itens': [
          'O ato feito com truque pode ser anulado.',
          'Multa e indenização pelo prejuízo causado.',
          'A prova obtida de má-fé perde a força.',
        ],
        'nota': 'A desonestidade sai mais cara que a derrota honesta.',
        'titulo': 'Se quebrar',
      },
    ],
    'destaques': [
      'boa-fé de todos',
      'nada de mentir ou esconder',
      'quem quebra paga',
    ],
    'fluxo': [
      'A pessoa participa do processo',
      'Age com honestidade e lealdade',
      'Sem mentira, truque ou abuso',
      'Ato desonesto pode ser punido',
    ],
    'tabela': {
      'titulo': 'Jogo limpo e jogo sujo',
      'colunas': ['Conduta', 'Resultado'],
      'linhas': [
        ['Defender o próprio lado', 'Permitido, com firmeza'],
        ['Mentir e esconder documento', 'Quebra a boa-fé'],
        ['Litigância de má-fé', 'Multa e indenização'],
      ],
    },
  },
  'exemplo': {
    'texto': 'Renata levou o notebook para a assistência de Felipe, pagou R\$ 1.900 pelo conserto e recebeu o aparelho funcionando, com recibo assinado pelos dois. Meses depois, brigada com Felipe por outro motivo, Renata entrou com uma ação cobrando os mesmos R\$ 1.900, dizendo que nunca tinha recebido o notebook de volta, e juntou só a ordem de serviço, escondendo o recibo de entrega. Felipe apresentou o recibo assinado por ela e a conversa em que Renata agradece pelo conserto. O juiz negou o pedido, reconheceu que Renata alterou a verdade dos fatos e escondeu documento decisivo, e a condenou por litigância de má-fé, com multa e pagamento das custas. Renata podia ter cobrado qualquer direito verdadeiro que tivesse contra Felipe. O que o art. 5 proíbe é usar o processo com mentira e documento escondido para tentar receber duas vezes.',
    'titulo': 'Renata cobra duas vezes o mesmo conserto',
    'destaques': ['recibo escondido', 'cobrança em dobro', 'multa por má-fé'],
    'fluxo': [
      'Renata recebe o notebook e assina o recibo',
      'Ela cobra os mesmos R\$ 1.900 escondendo o recibo',
      'Felipe mostra o recibo e a conversa de agradecimento',
      'O juiz nega o pedido e pune a má-fé',
    ],
    'tabela': {
      'titulo': 'No caso da Renata',
      'colunas': ['Peça', 'O que provou'],
      'linhas': [
        ['Recibo assinado', 'Notebook entregue funcionando'],
        ['Ordem de serviço sozinha', 'História incompleta e enganosa'],
        ['Sentença', 'Pedido negado, multa e custas'],
      ],
    },
  },
  'pegadinhas': [
    'Pergunta: a boa-fé do art. 5 vale só para autor e réu? Resposta: não. Vale para aquele que de qualquer forma participa do processo, incluindo advogado, testemunha, perito e juiz.',
    'Pergunta: defender o próprio interesse com firmeza quebra a boa-fé? Resposta: não. Cada lado pode argumentar, provar e recorrer. O que quebra é mentir, esconder, atrasar de propósito e abusar.',
    'Pergunta: esconder um documento que prejudica o próprio caso é permitido? Resposta: não, quando o documento é decisivo e a omissão serve para enganar o juiz e a outra parte, há quebra da boa-fé.',
    'Pergunta: boa-fé processual é só uma recomendação moral, sem punição? Resposta: não. A quebra pode gerar anulação do ato, multa por litigância de má-fé e indenização do prejuízo.',
    'Pergunta: quem aceitou um acordo e recebeu o dinheiro pode depois cobrar de novo alegando que mudou de ideia? Resposta: não. Voltar atrás depois de criar confiança no outro lado é comportamento contraditório e fere a boa-fé.',
  ],
  'fonte': 'metodo_leigo_cpc_lote_005_008_2026_12_20',
};
const _loteLocalCpcArt6 = {
  'titulo': 'Todos remam juntos para a decisão sair justa e a tempo',
  'ideia_central': 'Juiz, autor, réu, advogados e auxiliares devem cooperar entre si para o processo chegar, em tempo razoável, a uma decisão de mérito justa e que funcione na vida real.',
  'complemento': 'Cooperar não é abrir mão da própria defesa nem concordar com o outro lado. É cada um fazer a sua parte para o caso andar direito: o juiz esclarece o que está confuso e organiza os pontos da briga, as partes entregam os documentos que têm, indicam as provas de verdade e não criam atraso inútil. Quando todos cooperam, o juiz decide sobre o mérito, que é o pedido de verdade, em vez de o processo morrer em discussões de forma e prazo.',
  'explicacao': {
    'titulo':
        'Entenda o art. 6: cooperação para decidir o mérito, sem eternidade',
    'resumo': 'Todos os sujeitos do processo cooperam entre si para obter, em tempo razoável, decisão de mérito justa e efetiva.',
    'passos': [
      'Todos os sujeitos: a cooperação é dever do juiz, das partes, dos advogados, do Ministério Público e dos auxiliares da Justiça.',
      'O juiz coopera ativamente: ele esclarece dúvidas, pede os documentos que faltam, organiza os pontos controvertidos e avisa as partes antes de decidir algo novo.',
      'As partes cooperam com a verdade do caso: entregam os documentos que possuem, indicam onde está a prova e cumprem os prazos sem manobra de atraso.',
      'O alvo é a decisão de mérito: cooperar serve para o juiz julgar o pedido de verdade, quem tem razão na cobrança, no contrato ou no dano, e não só questões de forma.',
      'Justa e efetiva: a decisão precisa acertar o caso concreto e produzir efeito prático, com o pagamento, a entrega ou o cumprimento acontecendo de verdade.',
      'Em tempo razoável: cooperação também é ritmo. Processo que demora demais perde o sentido, e quem atrasa sem motivo trabalha contra a regra.',
    ],
    'partes': [
      'Art. 6º. Todos os sujeitos do processo devem cooperar entre si para que se obtenha, em tempo razoável, decisão de mérito justa e efetiva.',
    ],
    'contexto': 'CAPÍTULO I › DAS NORMAS FUNDAMENTAIS DO PROCESSO CIVIL',
    'termos': [
      'cooperação processual: o dever de todos ajudarem o processo a andar direito, cada um fazendo a sua parte com lealdade.',
      'decisão de mérito: a decisão sobre o pedido de verdade, quem tem razão no fundo da briga, e não só sobre forma ou prazo.',
      'tempo razoável: duração justa do processo, sem pressa que atropela a defesa e sem demora que esvazia o direito.',
      'decisão efetiva: decisão que produz resultado na vida real, com cumprimento, pagamento ou entrega de verdade.',
      'pontos controvertidos: os fatos e questões em que os dois lados discordam e que precisam de prova e decisão.',
    ],
    'ramos': [
      {
        'itens': [
          'Juiz, autor, réu e advogados.',
          'Ministério Público e auxiliares da Justiça.',
          'Ninguém assiste de camarote.',
        ],
        'nota': 'Todos os sujeitos, sem exceção.',
        'titulo': 'Quem coopera',
      },
      {
        'itens': [
          'Juiz esclarece, organiza e avisa antes de decidir.',
          'Partes entregam documentos e indicam as provas.',
          'Prazos cumpridos, sem atraso de propósito.',
        ],
        'nota': 'Cooperar não é concordar com o outro lado.',
        'titulo': 'Como coopera',
      },
      {
        'itens': [
          'Decisão de mérito, sobre o pedido de verdade.',
          'Justa no caso concreto e efetiva na prática.',
          'Em tempo razoável, sem eternidade.',
        ],
        'nota': 'O processo existe para resolver, não para durar.',
        'titulo': 'Para quê',
      },
    ],
    'destaques': ['todos cooperam', 'decisão de mérito', 'tempo razoável'],
    'fluxo': [
      'Juiz organiza os pontos da briga',
      'Partes entregam documentos e provas',
      'Perícia esclarece o fato decisivo',
      'Decisão justa, efetiva e a tempo',
    ],
    'tabela': {
      'titulo': 'Cada um faz a sua parte',
      'colunas': ['Quem', 'Como coopera'],
      'linhas': [
        ['Juiz', 'Esclarece e organiza os pontos'],
        ['Partes', 'Entregam documentos e indicam provas'],
        ['Advogados', 'Cumprem prazos sem atraso inútil'],
      ],
    },
  },
  'exemplo': {
    'texto': 'Paula comprou uma máquina de costura industrial da fábrica de Jorge para a sua confecção e, com três meses de uso, o motor queimou e a produção parou por duas semanas. Paula processou Jorge pedindo o conserto e o prejuízo dos pedidos atrasados, e Jorge respondeu que a máquina queimou por uso errado da equipe dela. Em vez de deixar a briga solta, a juíza chamou os dois advogados, organizou os pontos controvertidos em duas perguntas claras, se o defeito era de fabricação e qual foi o prejuízo real, e determinou uma perícia na máquina. Paula entregou as notas dos pedidos cancelados e o registro de manutenção, Jorge entregou o manual, o laudo interno da fábrica e liberou o técnico para acompanhar a perícia. Com o laudo mostrando defeito de fabricação, a juíza decidiu o mérito em poucos meses, condenando Jorge a consertar a máquina e pagar o prejuízo comprovado. Cada lado defendeu o seu interesse até o fim, mas todos cooperaram para a decisão sair justa, efetiva e em tempo razoável.',
    'titulo': 'Paula, a fábrica e a máquina que parou',
    'destaques': [
      'motor queimado',
      'perícia na máquina',
      'defeito de fabricação',
    ],
    'fluxo': [
      'A máquina de Paula para e a produção atrasa',
      'A juíza organiza os dois pontos controvertidos',
      'Paula e Jorge entregam documentos e a perícia acontece',
      'Jorge conserta a máquina e paga o prejuízo',
    ],
    'tabela': {
      'titulo': 'No caso da Paula',
      'colunas': ['Lado', 'O que entregou'],
      'linhas': [
        ['Paula', 'Notas dos pedidos e manutenção'],
        ['Jorge', 'Manual, laudo interno e técnico'],
        ['Juíza', 'Pontos claros e decisão de mérito'],
      ],
    },
  },
  'pegadinhas': [
    'Pergunta: cooperar significa abrir mão da própria defesa para ajudar o outro lado? Resposta: não. Cada parte continua defendendo o seu interesse. Cooperar é não atrapalhar, entregar o que tem e ajudar o caso a ser bem decidido.',
    'Pergunta: a cooperação é dever só das partes? Resposta: não. Todos os sujeitos do processo devem cooperar, e o juiz tem papel ativo de esclarecer, organizar e avisar as partes.',
    'Pergunta: decisão de mérito é qualquer decisão do juiz? Resposta: não. Mérito é o fundo do pedido, quem tem razão na briga. Decisão só sobre forma ou prazo não resolve o mérito.',
    'Pergunta: tempo razoável quer dizer processo o mais rápido possível, mesmo atropelando a defesa? Resposta: não. Razoável é o equilíbrio, sem pressa que cala um lado e sem demora que faz o direito perder o sentido.',
    'Pergunta: se uma parte esconde documento e atrasa de propósito, ela fere só a boa-fé? Resposta: fere a boa-fé do art. 5 e também o dever de cooperação do art. 6, pois trabalha contra a decisão justa e a tempo.',
  ],
  'fonte': 'metodo_leigo_cpc_lote_005_008_2026_12_20',
};
const _loteLocalCpcArt7 = {
  'titulo': 'Os dois lados jogam com as mesmas chances',
  'ideia_central': 'Autor e réu têm paridade de tratamento: as mesmas oportunidades para exercer direitos, se defender, cumprir ônus e deveres e sofrer sanções. E é o juiz quem zela para que o contraditório seja de verdade, com cada lado sabendo o que o outro disse e podendo responder antes da decisão.',
  'complemento': 'Paridade não significa tratar todo mundo de forma idêntica em qualquer situação. Quando a lei prevê uma diferença para equilibrar forças desiguais, como prazo maior para a Fazenda Pública ou a inversão do ônus da prova em favor do consumidor, isso também serve à igualdade real. O que a regra proíbe é o juiz dar chance a um lado e negar ao outro sem motivo legal, ou decidir com base em documento e argumento que a parte contrária nunca viu e não pôde responder.',
  'explicacao': {
    'titulo':
        'Entenda o art. 7: paridade de tratamento e contraditório de verdade',
    'resumo': 'É assegurada às partes paridade de tratamento nos direitos, na defesa, nos ônus, nos deveres e nas sanções, cabendo ao juiz zelar pelo efetivo contraditório.',
    'passos': [
      'Paridade é igualdade de chances: o que um lado pode fazer no processo, o outro também pode, nas mesmas condições.',
      'Vale para direitos e faculdades: pedir prova, juntar documento, recorrer e ser ouvido são oportunidades dos dois lados.',
      'Vale para a defesa: cada parte conhece os argumentos e as provas do outro e tem prazo real para responder antes da decisão.',
      'Vale para ônus, deveres e sanções: quem tem o dever de provar, cumprir prazo ou pagar multa é tratado pela mesma régua, sem privilégio inventado.',
      'Diferença prevista em lei não é privilégio: prazo em dobro para a Fazenda e inversão do ônus da prova do consumidor existem para equilibrar forças desiguais.',
      'O juiz zela pelo contraditório efetivo: ele não decide de surpresa, com base em fato ou documento que uma das partes não teve chance de enfrentar.',
    ],
    'partes': [
      'Art. 7º. É assegurada às partes paridade de tratamento em relação ao exercício de direitos e faculdades processuais, aos meios de defesa, aos ônus, aos deveres e à aplicação de sanções processuais, competindo ao juiz zelar pelo efetivo contraditório.',
    ],
    'contexto': 'CAPÍTULO I › DAS NORMAS FUNDAMENTAIS DO PROCESSO CIVIL',
    'termos': [
      'paridade de tratamento: igualdade de oportunidades entre autor e réu ao longo de todo o processo.',
      'contraditório efetivo: o direito real de saber o que o outro lado apresentou e responder antes de o juiz decidir, sem decisão de surpresa.',
      'faculdades processuais: as possibilidades que a parte pode exercer se quiser, como recorrer, pedir prova ou desistir de um pedido.',
      'ônus processual: o encargo de fazer algo para não sofrer a consequência, como o ônus de provar o que se alega.',
      'sanções processuais: punições dentro do processo, como multa por má-fé ou por ato atentatório à dignidade da Justiça.',
    ],
    'ramos': [
      {
        'itens': [
          'Direitos, faculdades e meios de defesa para os dois lados.',
          'Ônus, deveres e sanções pela mesma régua.',
          'Sem privilégio criado pelo juiz.',
        ],
        'nota': 'Paridade é a regra do jogo limpo.',
        'titulo': 'Mesmas chances',
      },
      {
        'itens': [
          'Prazo maior da Fazenda Pública, previsto em lei.',
          'Inversão do ônus da prova em favor do consumidor.',
          'Diferença que equilibra força desigual.',
        ],
        'nota': 'Tratar desigual os desiguais também é igualdade.',
        'titulo': 'Diferença da lei',
      },
      {
        'itens': [
          'Nada de decisão de surpresa.',
          'Documento novo, prazo para o outro lado responder.',
          'Contraditório de verdade, não só no papel.',
        ],
        'nota': 'Quem não pôde responder não foi ouvido.',
        'titulo': 'Juiz zelando',
      },
    ],
    'destaques': [
      'paridade de tratamento',
      'contraditório efetivo',
      'sem decisão de surpresa',
    ],
    'fluxo': [
      'Um lado apresenta prova ou argumento',
      'O outro lado conhece o material',
      'Prazo real para responder',
      'Só então o juiz decide',
    ],
    'tabela': {
      'titulo': 'Mesmas chances',
      'colunas': ['Ponto', 'Regra'],
      'linhas': [
        ['Direitos e defesa', 'Oportunidades iguais aos dois lados'],
        ['Ônus, deveres e sanções', 'Mesma régua, sem privilégio inventado'],
        ['Diferença prevista em lei', 'Equilibra forças desiguais'],
      ],
    },
  },
  'exemplo': {
    'texto': 'Sônia foi processada pelo banco por uma dívida de cartão de crédito de R\$ 14.600 e se defendeu dizendo que parte do valor era juros cobrados acima do contrato. Depois da defesa dela, o banco juntou uma planilha nova, com uma coluna de encargos que nunca tinha aparecido no processo, e pediu a condenação imediata de Sônia. A juíza não decidiu na hora. Ela mandou entregar cópia da planilha a Sônia e abriu prazo para ela se manifestar, do mesmo jeito que o banco teve prazo para responder à defesa dela. Sônia apontou que a coluna nova repetia encargos já cobrados em outra coluna, o banco foi ouvido de novo e só então a juíza decidiu, reduzindo a dívida ao valor correto. Os dois lados tiveram as mesmas chances de apresentar prova, responder e ser ouvidos, e ninguém foi condenado com base em documento que não pôde enfrentar.',
    'titulo': 'Sônia responde à planilha nova do banco',
    'destaques': [
      'planilha nova do banco',
      'prazo para responder',
      'encargo cobrado em dobro',
    ],
    'fluxo': [
      'O banco junta planilha nova de R\$ 14.600',
      'A juíza manda entregar cópia a Sônia',
      'Sônia aponta o encargo repetido e o banco responde',
      'A dívida cai para o valor correto',
    ],
    'tabela': {
      'titulo': 'Na causa da Sônia',
      'colunas': ['Momento', 'Direito garantido'],
      'linhas': [
        ['Planilha nova no processo', 'Conhecer o documento'],
        ['Prazo aberto pela juíza', 'Responder antes da decisão'],
        ['Sentença', 'Valor corrigido com os dois ouvidos'],
      ],
    },
  },
  'pegadinhas': [
    'Pergunta: paridade de tratamento obriga prazos e regras idênticos para todo mundo, sempre? Resposta: não. Diferenças previstas em lei para equilibrar forças desiguais, como o prazo da Fazenda Pública, convivem com a paridade.',
    'Pergunta: o juiz pode decidir com base em documento que só um lado viu? Resposta: não. Zelar pelo efetivo contraditório impede a decisão de surpresa, sem chance de resposta da outra parte.',
    'Pergunta: paridade vale só para a defesa? Resposta: não. Vale para direitos e faculdades, meios de defesa, ônus, deveres e aplicação de sanções processuais.',
    'Pergunta: dar prazo para a parte responder a uma prova nova é favor do juiz? Resposta: não. É dever dele, pois a paridade e o contraditório efetivo são assegurados às partes pelo art. 7.',
    'Pergunta: a inversão do ônus da prova em favor do consumidor quebra a paridade? Resposta: não. Ela equilibra a desigualdade de forças entre consumidor e empresa, servindo à igualdade real entre os lados.',
  ],
  'fonte': 'metodo_leigo_cpc_lote_005_008_2026_12_20',
};
const _loteLocalCpcArt8 = {
  'titulo': 'O juiz decide olhando a vida real, sem sair da lei',
  'ideia_central': 'Ao aplicar a lei, o juiz deve buscar os fins sociais e o bem comum, proteger e promover a dignidade da pessoa humana e observar proporcionalidade, razoabilidade, legalidade, publicidade e eficiência.',
  'complemento': 'Isso não autoriza o juiz a decidir pelo coração ou inventar regra própria. A legalidade continua mandando: a decisão nasce da lei. O art. 8 manda olhar o efeito da decisão na vida das pessoas e na sociedade, escolher a medida proporcional ao problema, agir com bom senso, decidir às claras e sem desperdício de tempo e de recursos. É o equilíbrio entre a letra da lei e a consequência humana da decisão.',
  'explicacao': {
    'titulo':
        'Entenda o art. 8: fins sociais, dignidade e os cinco cuidados do juiz',
    'resumo': 'O juiz aplica o ordenamento jurídico atendendo aos fins sociais e ao bem comum, promovendo a dignidade da pessoa humana, com proporcionalidade, razoabilidade, legalidade, publicidade e eficiência.',
    'passos': [
      'Fins sociais e bem comum: a decisão olha além da briga dos dois lados e considera o efeito dela na sociedade, sem premiar abuso nem criar injustiça coletiva.',
      'Dignidade da pessoa humana: nenhuma decisão pode esmagar a pessoa, tirando o mínimo para viver com dignidade, como moradia, alimentação e salário de subsistência.',
      'Proporcionalidade: a medida do juiz precisa caber no tamanho do problema, nem fraca a ponto de não resolver, nem pesada a ponto de punir além do necessário.',
      'Razoabilidade: bom senso no caso concreto, evitando decisão absurda que a letra fria produziria sem olhar as circunstâncias reais.',
      'Legalidade: o juiz continua preso à lei. Fins sociais e dignidade orientam a aplicação da lei, não substituem a lei pela vontade do juiz.',
      'Publicidade e eficiência: decisão às claras, fundamentada e acessível às partes, com o processo andando sem desperdício de tempo, dinheiro e atos inúteis.',
    ],
    'partes': [
      'Art. 8º. Ao aplicar o ordenamento jurídico, o juiz atenderá aos fins sociais e às exigências do bem comum, resguardando e promovendo a dignidade da pessoa humana e observando a proporcionalidade, a razoabilidade, a legalidade, a publicidade e a eficiência.',
    ],
    'contexto': 'CAPÍTULO I › DAS NORMAS FUNDAMENTAIS DO PROCESSO CIVIL',
    'termos': [
      'ordenamento jurídico: o conjunto das leis e normas do país, que o juiz aplica ao caso concreto.',
      'fins sociais e bem comum: o efeito da decisão na sociedade e no interesse de todos, além do interesse dos dois lados da briga.',
      'dignidade da pessoa humana: o valor que impede a pessoa de ser tratada como coisa e protege o mínimo para uma vida digna.',
      'proporcionalidade: equilíbrio entre a medida adotada e o problema, sem excesso e sem falta.',
      'razoabilidade: bom senso aplicado ao caso concreto, fugindo da decisão absurda.',
      'legalidade, publicidade e eficiência: decidir conforme a lei, às claras e sem desperdício de tempo e de recursos.',
    ],
    'ramos': [
      {
        'itens': [
          'Fins sociais da lei aplicada.',
          'Exigências do bem comum.',
          'Efeito da decisão além dos dois lados.',
        ],
        'nota': 'A briga é de dois, o efeito é de todos.',
        'titulo': 'Olhar amplo',
      },
      {
        'itens': [
          'Dignidade resguardada e promovida.',
          'Mínimo para viver protegido.',
          'Medida proporcional e razoável.',
        ],
        'nota': 'Ninguém vira número no processo.',
        'titulo': 'Pessoa no centro',
      },
      {
        'itens': [
          'Legalidade: preso à lei, sem inventar regra.',
          'Publicidade: decisão às claras e fundamentada.',
          'Eficiência: sem desperdício de tempo e atos.',
        ],
        'nota': 'Justiça humana, mas dentro da lei.',
        'titulo': 'Jeito de decidir',
      },
    ],
    'destaques': [
      'fins sociais e bem comum',
      'dignidade da pessoa',
      'medida proporcional',
    ],
    'fluxo': [
      'O juiz aplica a lei ao caso concreto',
      'Olha o efeito na vida da pessoa',
      'Escolhe medida proporcional e razoável',
      'Decide às claras, sem desperdício',
    ],
    'tabela': {
      'titulo': 'Os cuidados do juiz',
      'colunas': ['Cuidado', 'O que manda'],
      'linhas': [
        ['Dignidade', 'Proteger o mínimo para viver'],
        ['Proporcionalidade', 'Medida do tamanho do problema'],
        ['Legalidade', 'Decidir dentro da lei, sem inventar'],
      ],
    },
  },
  'exemplo': {
    'texto': 'André, motorista de aplicativo, devia R\$ 22.000 a uma financeira e não conseguiu pagar depois que o carro ficou dois meses na oficina. A financeira pediu o bloqueio de todo o dinheiro que caía na conta dele, inclusive o valor do trabalho do mês, que pagava o aluguel da casa onde André mora com a filha de seis anos e a compra do mercado. O juiz reconheceu a dívida e manteve a cobrança, mas limitou o desconto mensal a uma parte da renda de André, preservando o valor necessário para moradia e alimentação da família, e explicou os motivos na decisão pública do processo. A financeira continuou recebendo, mês a mês, até quitar o débito, e André continuou trabalhando e sustentando a filha. O juiz aplicou a lei da cobrança sem esmagar a dignidade de André, com medida proporcional ao problema e eficiente para os dois lados.',
    'titulo': 'O salário de André não some inteiro na dívida',
    'destaques': [
      'dívida de R\$ 22.000',
      'desconto limitado',
      'aluguel e mercado preservados',
    ],
    'fluxo': [
      'André deve R\$ 22.000 e fica sem o carro',
      'A financeira pede bloqueio de toda a renda',
      'O juiz limita o desconto mensal',
      'A dívida é paga sem tirar moradia e comida',
    ],
    'tabela': {
      'titulo': 'No caso do André',
      'colunas': ['Parte', 'Resultado'],
      'linhas': [
        ['Financeira', 'Recebe mês a mês até quitar'],
        ['André', 'Continua trabalhando e pagando'],
        ['Filha de seis anos', 'Moradia e alimentação preservadas'],
      ],
    },
  },
  'pegadinhas': [
    'Pergunta: o art. 8 permite ao juiz decidir contra a lei em nome do bem comum? Resposta: não. A legalidade está na lista do próprio artigo. Fins sociais e dignidade orientam a aplicação da lei, não autorizam ignorá-la.',
    'Pergunta: proporcionalidade e razoabilidade são a mesma coisa? Resposta: são primas, não gêmeas. Proporcionalidade mede o tamanho da medida diante do problema, razoabilidade é o bom senso no caso concreto.',
    'Pergunta: proteger a dignidade do devedor significa apagar a dívida? Resposta: não. A cobrança continua, mas sem tirar o mínimo para a pessoa viver, como moradia, alimentação e salário de subsistência.',
    'Pergunta: publicidade no art. 8 é o juiz divulgar o processo na imprensa? Resposta: não. É decidir às claras, com fundamentação acessível às partes, ressalvados os casos de segredo de justiça previstos em lei.',
    'Pergunta: eficiência é decidir rápido de qualquer jeito? Resposta: não. É resolver sem desperdício de tempo e de atos, mantendo defesa, contraditório e qualidade da decisão.',
  ],
  'fonte': 'metodo_leigo_cpc_lote_005_008_2026_12_20',
};
const _loteLocalCpcArt9 = {
  'titulo': 'Ninguém perde sem antes poder falar',
  'ideia_central': 'Antes de decidir contra uma pessoa, o juiz precisa dar a ela a chance de se manifestar. Só em três situações bem específicas a decisão pode sair antes dessa oitiva: urgência, certas hipóteses de tutela da evidência e a ordem inicial da ação monitória.',
  'complemento': 'Ser ouvida antes não é favor, é a regra que protege quem pode sair prejudicado da decisão. A pessoa precisa conhecer o pedido e ter oportunidade real de responder, juntar documento e mostrar a sua versão. As exceções existem porque, em alguns casos, esperar a resposta faria o direito perder o sentido, ou porque a lei criou um caminho rápido em que a defesa vem logo depois, como nos embargos da monitória.',
  'explicacao': {
    'contexto': 'CAPÍTULO I › DAS NORMAS FUNDAMENTAIS DO PROCESSO CIVIL',
    'partes': [
      'Art. 9º. Não se proferirá decisão contra uma das partes sem que ela seja previamente ouvida.',
      'Parágrafo único. O disposto no caput não se aplica:',
      'I - à tutela provisória de urgência;',
      'II - às hipóteses de tutela da evidência previstas no art. 311, incisos II e III;',
      'III - à decisão prevista no art. 701.',
    ],
    'passos': [
      'A regra é ouvir antes: se a decisão vai prejudicar uma das partes, ela precisa ter sido chamada a falar antes de a decisão sair.',
      'Oitiva de verdade, não de faz de conta: a pessoa precisa saber do que está sendo acusada ou cobrada e ter prazo e meio para responder e apresentar prova.',
      'Primeira exceção, a urgência: na tutela provisória de urgência, quando esperar pode causar dano grave ou fazer o direito desaparecer, o juiz pode decidir na hora e ouvir a outra parte logo depois.',
      'Segunda exceção, a evidência dos incisos II e III do art. 311: cabe decidir antes quando fica caracterizado abuso do direito de defesa ou propósito de enrolar, e também no pedido de devolução de bem fundado em prova documental de contrato de depósito, com ordem de entrega do objeto guardado sob pena de multa.',
      'Terceira exceção, a monitória do art. 701: havendo prova escrita sem força de título executivo, o juiz expede de início o mandado de pagamento, de entrega de coisa ou de cumprimento de obrigação de fazer ou não fazer, e o réu se defende depois, por embargos.',
      'Fora dessas três, não tem atalho: decisão contra quem nunca foi ouvido fere o contraditório e pode ser anulada, para o ato ser refeito com a oitiva que faltou.',
    ],
    'ramos': [
      {
        'itens': [
          'Decisão contra uma parte só depois de ouvi-la.',
          'Ela conhece o pedido e pode responder e provar.',
        ],
        'nota': 'Primeiro ouve, depois decide.',
        'titulo': 'A regra',
      },
      {
        'itens': [
          'Urgência que não pode esperar a resposta.',
          'Evidência dos incisos II e III do art. 311.',
          'Mandado inicial da monitória, do art. 701.',
        ],
        'nota': 'Exceção fechada, não é carta branca.',
        'titulo': 'As três exceções',
      },
      {
        'itens': [
          'A parte atingida é ouvida logo em seguida.',
          'Na monitória, a defesa vem por embargos.',
        ],
        'nota': 'A oitiva atrasa na exceção, não desaparece.',
        'titulo': 'Depois da exceção',
      },
    ],
    'resumo': 'Decisão contra uma das partes exige oitiva prévia dela, salvo tutela provisória de urgência, tutela da evidência dos incisos II e III do art. 311 e a decisão do art. 701.',
    'termos': [
      'previamente ouvida: chamada a se manifestar antes da decisão, com chance real de responder e provar.',
      'contraditório prévio: saber o que o outro lado pediu e poder responder antes de o juiz decidir contra você.',
      'tutela provisória de urgência: decisão rápida e temporária para evitar dano grave enquanto o processo não termina.',
      'tutela da evidência: decisão antecipada quando o direito de quem pede aparece muito claro nas provas, nas hipóteses que a lei lista.',
      'ação monitória: cobrança ou pedido de entrega com prova escrita sem força de título executivo, que começa com um mandado do juiz e admite defesa por embargos.',
    ],
    'titulo': 'Entenda o art. 9: primeiro ouve, depois decide contra',
    'destaques': [
      'ouvir antes de decidir contra',
      'três exceções fechadas',
      'oitiva depois, não some',
    ],
    'fluxo': [
      'Pedido contra uma das partes chega',
      'A regra manda ouvir essa parte antes',
      'Na exceção, decide e ouve logo depois',
      'Fora das três, decisão sem oitiva cai',
    ],
    'tabela': {
      'titulo': 'Regra e exceções',
      'colunas': ['Situação', 'Oitiva'],
      'linhas': [
        ['Caso comum', 'Antes da decisão contra'],
        [
          'Urgência e evidência dos incisos II e III',
          'Depois da decisão rápida',
        ],
        ['Monitória do art. 701', 'Defesa por embargos'],
      ],
    },
  },
  'exemplo': {
    'texto': 'Camila tem uma padaria de bairro e foi processada pelo fornecedor de farinha, que cobrou R\$ 18.700 e pediu o bloqueio imediato da conta da padaria, dizendo que ela nunca pagou nenhuma entrega. Camila tinha pago quase tudo por Pix e guardava os comprovantes. O juiz não bloqueou nada de surpresa: mandou citar Camila, ela apresentou os comprovantes e mostrou que só faltavam R\$ 2.300 de uma entrega com defeito, e a decisão saiu depois de ouvir os dois lados. Na mesma semana, a mãe de Camila precisou de uma cirurgia urgente negada pelo plano de saúde, e aí o juiz concedeu a tutela de urgência no mesmo dia, antes de ouvir o plano, porque esperar a resposta colocaria a vida dela em risco, e o plano se manifestou logo depois. Camila também viu o contrário acontecer com o irmão, que guardava o carro de um amigo por contrato de depósito e se recusava a devolver: com o contrato assinado nas mãos do dono, o juiz ordenou a entrega do carro em tutela da evidência, sem ouvir o irmão antes, sob pena de multa. E quando Camila cobrou de um cliente um cheque prescrito de R\$ 6.400 pela ação monitória, o juiz expediu de início o mandado de pagamento, e o cliente, citado, pôde se defender por embargos. Fora dessas situações, ninguém foi condenado sem antes falar.',
    'titulo': 'Camila mostra os recibos antes de qualquer bloqueio',
    'destaques': [
      'comprovantes de Pix',
      'cirurgia urgente da mãe',
      'cheque prescrito de R\$ 6.400',
    ],
    'fluxo': [
      'O fornecedor cobra R\$ 18.700 e pede bloqueio',
      'Camila é citada e mostra os Pix pagos',
      'Só faltam R\$ 2.300 da entrega com defeito',
      'Na urgência da mãe, a decisão sai no mesmo dia',
    ],
    'tabela': {
      'titulo': 'Na semana da Camila',
      'colunas': ['Caso', 'Ordem da oitiva'],
      'linhas': [
        ['Cobrança da farinha', 'Camila ouvida antes do bloqueio'],
        [
          'Cirurgia negada pelo plano',
          'Urgência decidida e plano ouvido depois',
        ],
        ['Cheque na monitória', 'Mandado inicial e defesa por embargos'],
      ],
    },
  },
  'pegadinhas': [
    'Pergunta: o juiz pode decidir contra uma parte sem ouvi-la para o processo andar mais rápido? Resposta: não. Rapidez não é exceção. Só urgência, evidência dos incisos II e III do art. 311 e a decisão monitória do art. 701 permitem decidir antes da oitiva.',
    'Pergunta: toda tutela da evidência dispensa ouvir a outra parte antes? Resposta: não. Só as hipóteses dos incisos II e III do art. 311, abuso de defesa ou propósito protelatório e pedido de devolução de bem com prova documental de depósito. As demais hipóteses do art. 311 exigem a oitiva prévia.',
    'Pergunta: na urgência, a parte atingida nunca é ouvida? Resposta: é ouvida depois. A exceção só muda a ordem, porque esperar colocaria o direito em risco. A defesa continua existindo e pode derrubar a medida.',
    'Pergunta: na monitória, o mandado inicial já é condenação definitiva sem defesa? Resposta: não. O réu é citado e pode embargar. Se embargar, o caso segue como processo comum e o juiz decide depois de ouvir os dois lados.',
    'Pergunta: ouvir a parte é só mandar uma intimação qualquer, mesmo sem prazo real para responder? Resposta: não. A oitiva precisa ser prévia e efetiva, com conhecimento do pedido e oportunidade concreta de se manifestar e provar.',
  ],
  'fonte': 'metodo_leigo_cpc_lote_009_012_2026_12_20',
};
const _loteLocalCpcArt10 = {
  'titulo': 'Nada de decisão de surpresa',
  'ideia_central': 'O juiz não pode decidir usando um fundamento que nenhuma das partes teve chance de discutir. Se ele enxerga um ponto novo no caso, precisa abrir a palavra aos dois lados antes de decidir com base nele.',
  'complemento': 'Vale para qualquer fundamento, inclusive aqueles que o juiz poderia levantar sozinho, sem pedido de ninguém, como prescrição ou falta de uma condição da ação. Vale também em qualquer instância: juiz de primeiro grau, tribunal e tribunais superiores estão presos à mesma proibição. Quem foi pego de surpresa por um fundamento nunca debatido pode pedir a anulação da decisão.',
  'explicacao': {
    'contexto': 'CAPÍTULO I › DAS NORMAS FUNDAMENTAIS DO PROCESSO CIVIL',
    'partes': [
      'Art. 10. O juiz não pode decidir, em grau algum de jurisdição, com base em fundamento a respeito do qual não se tenha dado às partes oportunidade de se manifestar, ainda que se trate de matéria sobre a qual deva decidir de ofício.',
    ],
    'passos': [
      'O problema que a regra evita: a pessoa prepara a defesa inteira sobre um assunto e perde por outro motivo, que nunca foi discutido no processo.',
      'Fundamento é a razão de decidir: pode ser um fato, uma prova, uma lei ou uma interpretação que sustenta o resultado da decisão.',
      'Se o fundamento é novo, abre a palavra: antes de decidir com base nele, o juiz intima as partes para se manifestarem sobre aquele ponto específico.',
      'Mesmo matéria de ofício entra na regra: ainda que o juiz possa conhecer da questão sozinho, sem pedido, ele não pode usá-la de surpresa para decidir.',
      'Vale em qualquer grau: primeiro grau, apelação, recurso especial e extraordinário, nenhum julgador pode surpreender as partes com fundamento não debatido.',
      'Decisão de surpresa cai: quem perdeu por fundamento nunca discutido pode recorrer e pedir a anulação, para o debate acontecer antes da nova decisão.',
    ],
    'ramos': [
      {
        'itens': [
          'Decidir por fundamento nunca debatido.',
          'Surpreender quem preparou outra defesa.',
        ],
        'nota': 'Surpresa não é fundamento válido.',
        'titulo': 'O que é proibido',
      },
      {
        'itens': [
          'Mostra o ponto novo às partes.',
          'Abre prazo para os dois lados falarem.',
          'Só depois decide usando aquele fundamento.',
        ],
        'nota': 'Debate antes, decisão depois.',
        'titulo': 'O que o juiz faz',
      },
      {
        'itens': [
          'Em qualquer grau de jurisdição.',
          'Também em matéria que ele conhece de ofício.',
        ],
        'nota': 'Nem tribunal, nem ofício, escapam da regra.',
        'titulo': 'Onde vale',
      },
    ],
    'resumo': 'Em grau algum de jurisdição o juiz decide com base em fundamento sobre o qual as partes não tiveram oportunidade de se manifestar, ainda que seja matéria de ofício.',
    'termos': [
      'decisão de surpresa: decisão apoiada em fundamento que as partes nunca tiveram chance de discutir.',
      'fundamento: a razão que sustenta a decisão, seja fato, prova, lei ou interpretação.',
      'oportunidade de se manifestar: prazo e meio reais para falar sobre o ponto antes da decisão.',
      'matéria de ofício: questão que o juiz pode examinar por iniciativa própria, sem pedido das partes.',
      'grau de jurisdição: cada nível de julgamento, do juiz de primeiro grau aos tribunais superiores.',
    ],
    'titulo': 'Entenda o art. 10: fundamento novo, palavra aberta antes',
    'destaques': [
      'nada de surpresa',
      'fundamento novo abre a palavra',
      'vale em qualquer grau',
    ],
    'fluxo': [
      'O juiz enxerga um fundamento novo',
      'Intima os dois lados sobre esse ponto',
      'As partes se manifestam e provam',
      'Só depois ele decide com esse fundamento',
    ],
    'tabela': {
      'titulo': 'Surpresa proibida',
      'colunas': ['Ponto', 'Regra'],
      'linhas': [
        ['Fundamento nunca debatido', 'Não pode sustentar a decisão'],
        ['Matéria de ofício', 'Também exige debate antes'],
        ['Tribunal em recurso', 'Preso à mesma proibição'],
      ],
    },
  },
  'exemplo': {
    'texto': 'Roberto alugou um salão comercial para o inquilino Sérgio e, depois de anos de aluguéis atrasados, entrou com a ação cobrando R\$ 54.000. Os dois lados discutiram o processo inteiro em torno dos valores: Roberto juntou o contrato e as planilhas, Sérgio apresentou recibos e alegou que parte já tinha sido paga em dinheiro. Ao estudar o caso para sentenciar, a juíza percebeu um ponto que ninguém tinha levantado: parte da dívida era muito antiga e podia estar prescrita, ou seja, velha demais para ser cobrada. Em vez de negar metade do pedido de surpresa na sentença, ela intimou Roberto e Sérgio para se manifestarem sobre a prescrição. Roberto mostrou que tinha cobrado por escrito várias vezes, interrompendo o prazo, e Sérgio respondeu com os seus argumentos. Só depois desse debate a juíza sentenciou, usando a prescrição apenas sobre a parcela que de fato estava prescrita. Se o caso subir em apelação e o tribunal enxergar outro fundamento novo, terá de abrir a palavra aos dois do mesmo jeito, porque a proibição da surpresa vale em qualquer grau.',
    'titulo': 'Roberto responde sobre a prescrição antes da sentença',
    'destaques': [
      'prescrição levantada pela juíza',
      'cobranças por escrito',
      'parcela prescrita separada',
    ],
    'fluxo': [
      'Roberto e Sérgio discutem os R\$ 54.000',
      'A juíza percebe possível prescrição',
      'Os dois se manifestam sobre o prazo',
      'A sentença usa a prescrição só na parcela velha',
    ],
    'tabela': {
      'titulo': 'No salão do Roberto',
      'colunas': ['Momento', 'O que aconteceu'],
      'linhas': [
        ['Discussão inicial', 'Valores, contrato e recibos'],
        ['Ponto novo da juíza', 'Prescrição aberta ao debate'],
        ['Sentença', 'Decisão sem surpresa para ninguém'],
      ],
    },
  },
  'pegadinhas': [
    'Pergunta: se a matéria é de ordem pública e o juiz pode conhecê-la de ofício, ele pode decidir com base nela sem ouvir as partes? Resposta: não. A regra alcança expressamente a matéria sobre a qual o juiz deva decidir de ofício. Conhecer sozinho pode, surpreender não.',
    'Pergunta: a proibição vale só para o juiz de primeiro grau? Resposta: não. Vale em grau algum de jurisdição, incluindo tribunal de apelação e tribunais superiores.',
    'Pergunta: basta a parte ter falado genericamente no processo para qualquer fundamento estar liberado? Resposta: não. A oportunidade precisa ser sobre aquele fundamento específico que vai sustentar a decisão.',
    'Pergunta: o juiz pode usar fundamento novo se ele beneficiar a parte que não foi ouvida? Resposta: a regra manda dar oportunidade de manifestação às partes sobre o fundamento antes da decisão, sem transformar a surpresa em caminho normal de julgamento.',
    'Pergunta: decisão de surpresa é só um defeito pequeno, sem consequência? Resposta: não. Ela fere o contraditório e pode ser anulada, para as partes debaterem o fundamento antes de nova decisão.',
  ],
  'fonte': 'metodo_leigo_cpc_lote_009_012_2026_12_20',
};
const _loteLocalCpcArt11 = {
  'titulo': 'Julgamento às claras e decisão explicada',
  'ideia_central': 'Todo julgamento do Poder Judiciário é público e toda decisão precisa ser fundamentada, com os motivos escritos. Decisão sem fundamento é nula. Só nos casos de segredo de justiça a presença na sala pode ficar restrita às pessoas autorizadas.',
  'complemento': 'Publicidade quer dizer que qualquer pessoa pode assistir ao julgamento e saber o que foi decidido, para a Justiça não trabalhar escondida. Fundamentação quer dizer que o juiz explica por que decidiu daquele jeito, enfrentando os argumentos importantes das partes. No segredo de justiça, como em muitos casos de família, a porta fecha para o público, mas a decisão continua precisando de fundamento do mesmo jeito.',
  'explicacao': {
    'contexto': 'CAPÍTULO I › DAS NORMAS FUNDAMENTAIS DO PROCESSO CIVIL',
    'partes': [
      'Art. 11. Todos os julgamentos dos órgãos do Poder Judiciário serão públicos, e fundamentadas todas as decisões, sob pena de nulidade.',
      'Parágrafo único. Nos casos de segredo de justiça, pode ser autorizada a presença somente das partes, de seus advogados, de defensores públicos ou do Ministério Público.',
    ],
    'passos': [
      'Julgamento público é a regra: qualquer pessoa pode entrar na sala, assistir à sessão e acompanhar o que os julgadores decidem.',
      'Publicidade protege todo mundo: com a porta aberta, a sociedade fiscaliza a Justiça e as partes sabem que nada foi combinado escondido.',
      'Toda decisão tem fundamento: o juiz escreve os motivos de fato e de direito que levaram àquele resultado, enfrentando os argumentos capazes de mudar a conclusão.',
      'Sem fundamento, a decisão é nula: a falta de explicação não é detalhe de estilo, é defeito grave que derruba a decisão.',
      'Segredo de justiça fecha a porta: nos casos que a lei protege, como muitos de família e de intimidade, pode ser autorizada só a presença das partes, dos advogados, dos defensores públicos e do Ministério Público.',
      'Segredo não dispensa fundamento: mesmo com a sala fechada, a decisão continua precisando explicar os motivos para quem tem acesso ao processo.',
    ],
    'ramos': [
      {
        'itens': [
          'Qualquer pessoa assiste ao julgamento.',
          'A sociedade fiscaliza a Justiça trabalhando.',
        ],
        'nota': 'Justiça escondida não é a regra.',
        'titulo': 'Porta aberta',
      },
      {
        'itens': [
          'Toda decisão explica o porquê.',
          'Sem fundamento, a decisão é nula.',
        ],
        'nota': 'Decidir sem explicar não vale.',
        'titulo': 'Motivo escrito',
      },
      {
        'itens': [
          'Só partes, advogados, defensores públicos e Ministério Público podem estar presentes.',
          'O fundamento continua obrigatório.',
        ],
        'nota': 'Fecha a porta, não apaga o motivo.',
        'titulo': 'Segredo de justiça',
      },
    ],
    'resumo': 'Julgamentos públicos e decisões fundamentadas, sob pena de nulidade, com presença restrita apenas nos casos de segredo de justiça.',
    'termos': [
      'julgamento público: sessão aberta, que qualquer pessoa pode assistir e acompanhar.',
      'decisão fundamentada: decisão que escreve os motivos de fato e de direito do resultado.',
      'nulidade: defeito grave que faz a decisão cair e precisar ser refeita.',
      'segredo de justiça: proteção que restringe o acesso ao processo e à sala de julgamento nos casos previstos em lei.',
      'órgãos do Poder Judiciário: juízes, tribunais e demais órgãos que julgam causas.',
    ],
    'titulo': 'Entenda o art. 11: porta aberta e motivo escrito',
    'destaques': [
      'julgamento público',
      'decisão fundamentada',
      'sem fundamento é nula',
    ],
    'fluxo': [
      'A sessão acontece de porta aberta',
      'Advogados e partes são ouvidos',
      'O juiz decide escrevendo os motivos',
      'Quem perde entende e pode recorrer',
    ],
    'tabela': {
      'titulo': 'Porta e motivo',
      'colunas': ['Regra', 'Efeito'],
      'linhas': [
        ['Publicidade', 'Qualquer pessoa assiste ao julgamento'],
        ['Fundamentação', 'Motivos de fato e de direito escritos'],
        ['Segredo de justiça', 'Sala restrita, fundamento continua'],
      ],
    },
  },
  'exemplo': {
    'texto': 'Fernanda é estudante de Direito e foi assistir, como qualquer pessoa do público, ao julgamento de uma ação de indenização no fórum da cidade dela. A porta da sala estava aberta, ela sentou nos bancos do fundo e acompanhou os advogados falando e a juíza decidindo. Na sentença, a juíza não escreveu só o resultado: explicou quais provas convenceram, por que um laudo valeu mais que o outro e qual lei sustentava a condenação, de modo que quem perdeu entendeu os motivos e pôde recorrer apontando onde discordava. Meses depois, Fernanda acompanhou a prima num processo de guarda dos filhos que tramitava em segredo de justiça. Dessa vez, a porta ficou fechada para o público e só entraram as partes, os advogados e o promotor de justiça, para proteger a intimidade das crianças. Mesmo assim, a decisão sobre a guarda veio escrita com todos os motivos, porque segredo fecha a sala, mas não dispensa o fundamento. Se a juíza tivesse decidido qualquer um dos dois casos sem explicar o porquê, a decisão seria nula.',
    'titulo': 'Fernanda assiste ao julgamento e lê os motivos',
    'destaques': [
      'porta aberta no fórum',
      'motivos escritos na sentença',
      'guarda em segredo de justiça',
    ],
    'fluxo': [
      'Fernanda entra e assiste ao julgamento',
      'A juíza explica provas, laudo e lei',
      'Quem perdeu lê os motivos e recorre',
      'Na guarda da prima, a sala fecha e o fundamento fica',
    ],
    'tabela': {
      'titulo': 'Nos dois julgamentos',
      'colunas': ['Caso', 'Como foi'],
      'linhas': [
        ['Indenização', 'Público, com Fernanda na plateia'],
        ['Guarda dos filhos', 'Segredo, só pessoas autorizadas'],
        ['As duas decisões', 'Fundamentadas, sob pena de nulidade'],
      ],
    },
  },
  'pegadinhas': [
    'Pergunta: julgamento público quer dizer que todo processo pode ser exposto sem limite? Resposta: não. Nos casos de segredo de justiça, a presença pode ficar restrita às partes, advogados, defensores públicos e Ministério Público.',
    'Pergunta: decisão sem fundamento vale se o resultado estiver certo? Resposta: não. Todas as decisões devem ser fundamentadas, sob pena de nulidade, mesmo quando o julgador tem certeza do resultado.',
    'Pergunta: no segredo de justiça, o juiz pode decidir sem explicar os motivos? Resposta: não. O segredo restringe quem assiste e quem acessa, mas a fundamentação continua obrigatória.',
    'Pergunta: quem pode estar presente num julgamento em segredo de justiça? Resposta: somente as partes, seus advogados, defensores públicos ou o Ministério Público, quando autorizada essa presença restrita.',
    'Pergunta: fundamentar é repetir o texto da lei na decisão? Resposta: não. É explicar os motivos do caso concreto, ligando os fatos e as provas à conclusão, enfrentando os argumentos importantes das partes.',
  ],
  'fonte': 'metodo_leigo_cpc_lote_009_012_2026_12_20',
};
const _loteLocalCpcArt12 = {
  'titulo': 'Sentença na ordem da fila, sem furar sem motivo',
  'ideia_central': 'Juízes e tribunais devem sentenciar e julgar seguindo, de preferência, a ordem cronológica em que os processos ficaram prontos para decisão. A lista de espera é pública, e só os casos que a própria regra exclui podem passar na frente.',
  'complemento': 'A fila conta da conclusão, o momento em que o processo chega pronto às mãos do juiz ou do relator para sentença ou acórdão. Quem concluiu primeiro, em regra, é julgado primeiro, e qualquer pessoa pode consultar a lista no cartório e na internet. As exclusões cobrem decisões que nascem prontas ou urgentes, como acordo homologado, embargos de declaração, preferências legais, metas do Conselho Nacional de Justiça e urgência reconhecida em decisão fundamentada. Pedido novo da parte não muda o lugar na fila, salvo se reabrir a instrução ou virar diligência, e processo com sentença anulada ou na hipótese do art. 1.040, inciso II, volta para o primeiro lugar.',
  'explicacao': {
    'contexto': 'CAPÍTULO I › DAS NORMAS FUNDAMENTAIS DO PROCESSO CIVIL',
    'partes': [
      'Art. 12. Os juízes e os tribunais atenderão, preferencialmente, à ordem cronológica de conclusão para proferir sentença ou acórdão.',
      '§ 1º A lista de processos aptos a julgamento deverá estar permanentemente à disposição para consulta pública em cartório e na rede mundial de computadores.',
      '§ 2º Estão excluídos da regra do caput :',
      'I - as sentenças proferidas em audiência, homologatórias de acordo ou de improcedência liminar do pedido;',
      'II - o julgamento de processos em bloco para aplicação de tese jurídica firmada em julgamento de casos repetitivos;',
      'III - o julgamento de recursos repetitivos ou de incidente de resolução de demandas repetitivas;',
      'IV - as decisões proferidas com base nos arts. 485 e 932;',
      'V - o julgamento de embargos de declaração;',
      'VI - o julgamento de agravo interno;',
      'VII - as preferências legais e as metas estabelecidas pelo Conselho Nacional de Justiça;',
      'VIII - os processos criminais, nos órgãos jurisdicionais que tenham competência penal;',
      'IX - a causa que exija urgência no julgamento, assim reconhecida por decisão fundamentada.',
      '§ 3º Após elaboração de lista própria, respeitar-se-á a ordem cronológica das conclusões entre as preferências legais.',
      '§ 4º Após a inclusão do processo na lista de que trata o § 1º, o requerimento formulado pela parte não altera a ordem cronológica para a decisão, exceto quando implicar a reabertura da instrução ou a conversão do julgamento em diligência.',
      '§ 5º Decidido o requerimento previsto no § 4º, o processo retornará à mesma posição em que anteriormente se encontrava na lista.',
      '§ 6º Ocupará o primeiro lugar na lista prevista no § 1º ou, conforme o caso, no § 3º, o processo que:',
      'I - tiver sua sentença ou acórdão anulado, salvo quando houver necessidade de realização de diligência ou de complementação da instrução;',
      'II - se enquadrar na hipótese do art. 1.040, inciso II.',
    ],
    'passos': [
      'A fila é pela conclusão: juízes e tribunais atendem preferencialmente à ordem cronológica em que os processos ficaram prontos para sentença ou acórdão, e a lista dos aptos a julgamento fica permanentemente disponível para consulta pública em cartório e na rede mundial de computadores.',
      'Nove exclusões podem passar na frente: sentenças em audiência, homologatórias de acordo ou de improcedência liminar do pedido; julgamento em bloco para aplicar tese de casos repetitivos; recursos repetitivos e incidente de resolução de demandas repetitivas; decisões dos arts. 485 e 932; embargos de declaração; agravo interno; preferências legais e metas do Conselho Nacional de Justiça; processos criminais nos órgãos com competência penal; e causa urgente assim reconhecida por decisão fundamentada.',
      'Preferência legal tem fila própria: depois de elaborada a lista própria das preferências, respeita-se a ordem cronológica das conclusões também entre elas, para um preferencial não furar o outro sem critério.',
      'Pedido novo não compra lugar: depois que o processo entra na lista, requerimento da parte não altera a ordem cronológica, exceto quando implicar reabertura da instrução ou conversão do julgamento em diligência.',
      'Quem sai para diligência volta ao mesmo lugar: decidido o requerimento que reabriu a instrução ou converteu o julgamento em diligência, o processo retorna à mesma posição que ocupava antes na lista.',
      'Primeiro lugar em dois casos: ocupa o primeiro lugar da lista o processo com sentença ou acórdão anulado, salvo se precisar de diligência ou complementação da instrução, e também o processo enquadrado no art. 1.040, inciso II, o reexame pelo tribunal de origem depois da tese firmada em recurso repetitivo.',
    ],
    'ramos': [
      {
        'itens': [
          'Ordem cronológica de conclusão para sentença ou acórdão.',
          'Lista pública em cartório e na internet.',
        ],
        'nota': 'Quem ficou pronto primeiro, julga primeiro.',
        'titulo': 'A fila',
      },
      {
        'itens': [
          'Acordo homologado, improcedência liminar e sentença em audiência.',
          'Repetitivos, embargos de declaração e agravo interno.',
          'Preferências legais, metas do CNJ, criminais e urgência fundamentada.',
        ],
        'nota': 'Só as exclusões escritas furam a fila.',
        'titulo': 'Quem passa na frente',
      },
      {
        'itens': [
          'Pedido novo não muda a posição, salvo reabertura da instrução ou diligência.',
          'Depois da diligência, volta à mesma posição.',
          'Sentença anulada e hipótese do art. 1.040, inciso II, vão ao primeiro lugar.',
        ],
        'nota': 'Ninguém perde o lugar por pedir.',
        'titulo': 'Lugar protegido',
      },
    ],
    'resumo': 'Ordem cronológica de conclusão para sentença ou acórdão, com lista pública, exclusões expressas, preferências em lista própria e retorno ao primeiro lugar nas hipóteses previstas.',
    'termos': [
      'conclusão: o momento em que o processo, já pronto, chega ao juiz ou relator para sentença ou acórdão. É dessa data que a fila conta.',
      'ordem cronológica: julgar na sequência do tempo, quem ficou pronto primeiro é decidido primeiro, de preferência.',
      'lista de processos aptos a julgamento: a fila pública dos processos prontos para decisão, consultável em cartório e na internet.',
      'preferências legais: prioridades que a lei dá a certas pessoas ou causas, organizadas em lista própria com ordem cronológica entre elas.',
      'conversão do julgamento em diligência: pausa no julgamento para colher uma prova ou esclarecer um ponto antes de decidir.',
      'casos repetitivos: muitos processos iguais sobre a mesma questão, julgados com uma tese única que depois é aplicada em bloco.',
    ],
    'titulo': 'Entenda o art. 12: fila pública para sentenciar',
    'destaques': [
      'ordem cronológica de conclusão',
      'lista pública',
      'exclusões escritas na lei',
    ],
    'fluxo': [
      'O processo fica concluso para sentença',
      'Entra na lista pública de julgamento',
      'Exclusões da lei podem passar na frente',
      'Sentença sai na ordem da fila',
    ],
    'tabela': {
      'titulo': 'A fila da sentença',
      'colunas': ['Situação', 'Lugar'],
      'linhas': [
        ['Processo concluso', 'Na ordem cronológica da lista'],
        ['Acordo, urgência e preferências', 'Excluídos da fila comum'],
        ['Sentença anulada', 'Primeiro lugar da lista'],
      ],
    },
  },
  'exemplo': {
    'texto': 'Carlos processou a construtora que atrasou a entrega do apartamento dele e, depois da audiência e das provas, o processo ficou concluso para sentença, entrando na lista pública que ele passou a consultar pela internet. Carlos viu outros casos serem decididos antes do dele sem que isso fosse furo de fila: uma vizinha fechou acordo em audiência e teve a sentença homologatória na hora, um pedido sem fundamento foi julgado improcedente liminarmente, dezenas de processos iguais sobre a mesma taxa foram decididos em bloco com a tese dos casos repetitivos, um recurso repetitivo e um incidente de resolução de demandas repetitivas foram julgados pelo tribunal, decisões de extinção e decisões do relator saíram pelos arts. 485 e 932, embargos de declaração e um agravo interno foram resolvidos fora da fila, uma idosa com preferência legal e uma meta do Conselho Nacional de Justiça avançaram, um processo criminal da mesma vara com competência penal foi julgado antes e um caso de urgência, reconhecida em decisão fundamentada, passou na frente. Entre os preferenciais, Carlos percebeu que também havia ordem: a lista própria respeitava a cronologia das conclusões. Ele apresentou um requerimento pedindo pressa e o lugar dele não mudou, porque pedido da parte não altera a ordem. Quando o juiz converteu o julgamento em diligência para ouvir uma testemunha que faltava, o processo saiu da fila por um tempo e, decidida a diligência, voltou exatamente à mesma posição. No fim, a sentença saiu, a construtora recorreu e o tribunal anulou a decisão por falta de fundamentação: sem necessidade de nova prova, o processo de Carlos ocupou o primeiro lugar da lista para a nova sentença, do mesmo jeito que aconteceria com um caso enquadrado no art. 1.040, inciso II, voltando para reexame depois de tese firmada em recurso repetitivo.',
    'titulo': 'Carlos acompanha o lugar dele na lista',
    'destaques': [
      'lista consultada pela internet',
      'diligência sem perder o lugar',
      'sentença anulada volta ao topo',
    ],
    'fluxo': [
      'O processo de Carlos fica concluso',
      'Ele acompanha a lista pública',
      'A diligência pausa e ele volta à mesma posição',
      'Anulada a sentença, ele vai ao primeiro lugar',
    ],
    'tabela': {
      'titulo': 'Na fila do Carlos',
      'colunas': ['Momento', 'Posição'],
      'linhas': [
        ['Conclusão para sentença', 'Entra na lista pública'],
        ['Pedido de pressa', 'Não muda o lugar'],
        ['Sentença anulada', 'Primeiro lugar para nova decisão'],
      ],
    },
  },
  'pegadinhas': [
    'Pergunta: a ordem cronológica é absoluta, sem nenhuma exceção? Resposta: não. Ela é preferencial e o § 2º exclui nove grupos, como acordo homologado, embargos de declaração, preferências legais e urgência fundamentada.',
    'Pergunta: a fila conta da data em que a ação foi protocolada? Resposta: não. Conta da conclusão, quando o processo ficou pronto para sentença ou acórdão nas mãos do juiz ou do relator.',
    'Pergunta: apresentar um requerimento pedindo pressa faz o processo andar na lista? Resposta: não. Depois da inclusão na lista, o requerimento não altera a ordem, exceto se implicar reabertura da instrução ou conversão do julgamento em diligência, e nesse caso o processo depois retorna à mesma posição.',
    'Pergunta: quem tem preferência legal fura até os outros preferenciais mais antigos? Resposta: não. Elaborada a lista própria, respeita-se a ordem cronológica das conclusões entre as preferências legais.',
    'Pergunta: sentença anulada volta para o fim da fila? Resposta: não. O processo ocupa o primeiro lugar da lista, salvo se houver necessidade de diligência ou complementação da instrução. O mesmo primeiro lugar vale para a hipótese do art. 1.040, inciso II.',
  ],
  'fonte': 'metodo_leigo_cpc_lote_009_012_2026_12_20',
};

/// Lote local CPC arts. 13 a 16 integrado em 2026-12-20 do
/// JSON cpc-lote-013-016, no mesmo padrao dos lotes arts. 5 a 12:
/// produzido local, ainda nao ativado na VPS, vence a linha
/// generica antiga da tabela ate a subida com o codigo de Mason.
const _loteLocalCpcArt13 = {
  'titulo': 'Processo no Brasil segue a regra brasileira',
  'ideia_central': 'A jurisdição civil brasileira é regida pelas normas processuais do Brasil. Só foge disso a disposição específica de tratado, convenção ou acordo internacional de que o Brasil seja parte.',
  'complemento': 'Isso vale mesmo quando a briga envolve empresa ou pessoa de outro país, contrato assinado fora ou dinheiro vindo do exterior. Quem julga aqui dentro conduz o processo pelo CPC e pelas leis processuais brasileiras: citação, prazos, provas, audiência e recursos seguem a regra da casa. A exceção não é qualquer costume estrangeiro nem cláusula solta do contrato. É preciso um tratado, convenção ou acordo internacional assinado pelo Brasil tratando daquele ponto específico, como acontece com a citação de pessoa que mora fora ou com a cooperação entre países.',
  'explicacao': {
    'titulo': 'Entenda o art. 13: a regra do processo é a brasileira',
    'resumo': 'A jurisdição civil será regida pelas normas processuais brasileiras, ressalvadas as disposições específicas de tratados, convenções ou acordos internacionais de que o Brasil seja parte.',
    'passos': [
      'Regra da casa: processo civil julgado no Brasil anda pelas normas processuais brasileiras, do primeiro ato até o recurso.',
      'Vale com estrangeiro no meio: empresa de outro país, contrato assinado fora ou bem no exterior não mudam, sozinhos, a regra do processo daqui.',
      'Exceção tem endereço certo: só disposição específica de tratado, convenção ou acordo internacional de que o Brasil seja parte afasta a regra brasileira.',
      'Específica quer dizer sobre aquele ponto: o tratado pode cuidar da citação no exterior ou da prova colhida fora, e o resto do processo continua pelo CPC.',
      'Cláusula do contrato não é tratado: as partes podem escolher muita coisa no negócio, mas não trocam a lei processual do juiz brasileiro por vontade própria.',
      'Se não há tratado sobre o ponto, aplica o CPC inteiro, sem importar prazo, forma ou recurso de outro país.',
    ],
    'partes': [
      'Art. 13. A jurisdição civil será regida pelas normas processuais brasileiras, ressalvadas as disposições específicas previstas em tratados, convenções ou acordos internacionais de que o Brasil seja parte.',
    ],
    'contexto': 'CAPÍTULO II › DA APLICAÇÃO DAS NORMAS PROCESSUAIS',
    'termos': [
      'jurisdição civil: o poder de julgar as causas civis, exercido pelos juízes e tribunais brasileiros.',
      'normas processuais brasileiras: as regras de como o processo anda aqui, CPC e leis processuais do Brasil.',
      'tratado, convenção ou acordo internacional: compromisso firmado entre países, que o Brasil assinou e incorporou.',
      'disposição específica: a regra do tratado sobre aquele ponto exato do processo, não uma autorização geral para usar lei estrangeira.',
    ],
    'ramos': [
      {
        'titulo': 'Regra geral',
        'itens': [
          'Citação, prazos e provas pelo CPC.',
          'Audiência e recursos pela lei brasileira.',
          'Vale com parte estrangeira no processo.',
        ],
        'nota': 'Quem julga aqui, conduz pela regra daqui.',
      },
      {
        'titulo': 'Exceção',
        'itens': [
          'Tratado, convenção ou acordo internacional.',
          'Brasil precisa ser parte do compromisso.',
          'Só no ponto específico que ele regula.',
        ],
        'nota': 'Exceção assinada entre países, não inventada.',
      },
      {
        'titulo': 'Não afasta',
        'itens': [
          'Costume ou prazo de outro país.',
          'Cláusula solta escolhendo lei processual estrangeira.',
          'Vontade de uma das partes.',
        ],
        'nota': 'Contrato não vira tratado.',
      },
    ],
    'destaques': [
      'regra brasileira',
      'tratado específico afasta',
      'cláusula não é tratado',
    ],
    'fluxo': [
      'A causa é julgada no Brasil',
      'O processo anda pelas normas brasileiras',
      'Há tratado específico sobre um ponto',
      'Só esse ponto segue o tratado',
    ],
    'tabela': {
      'titulo': 'Regra e exceção',
      'colunas': ['Situação', 'O que vale'],
      'linhas': [
        ['Processo civil no Brasil', 'Normas processuais brasileiras'],
        [
          'Tratado específico do Brasil',
          'A disposição do tratado naquele ponto',
        ],
        ['Cláusula do contrato', 'Não troca a lei do processo'],
      ],
    },
  },
  'exemplo': {
    'texto': 'Beatriz tem uma importadora em São Paulo e comprou máquinas de uma fornecedora alemã, pagando metade adiantada. As máquinas nunca chegaram e Beatriz processou a empresa alemã no Brasil, pedindo o dinheiro de volta e o prejuízo dos pedidos parados. A fornecedora respondeu dizendo que, como o contrato foi assinado na Alemanha, o processo deveria seguir os prazos e as formas da lei alemã. O juiz não aceitou: a causa está sendo julgada pela jurisdição civil brasileira, então citação, prazos, provas e recursos seguem as normas processuais brasileiras. Para citar a empresa lá na Alemanha, o juiz usou o caminho de cooperação previsto em convenção internacional de que o Brasil é parte, porque nesse ponto específico existe disposição de tratado. O resto do processo inteiro continuou andando pelo CPC, como manda o art. 13.',
    'titulo': 'Beatriz cobra a fornecedora alemã no Brasil',
    'destaques': [
      'máquinas que não chegaram',
      'prazo alemão recusado',
      'citação por convenção',
    ],
    'fluxo': [
      'Beatriz paga metade e as máquinas não chegam',
      'Ela processa a fornecedora alemã no Brasil',
      'A empresa pede a lei processual alemã',
      'O juiz aplica o CPC e cita pela convenção',
    ],
    'tabela': {
      'titulo': 'No caso da Beatriz',
      'colunas': ['Ponto', 'Regra aplicada'],
      'linhas': [
        ['Prazos e provas', 'Normas brasileiras'],
        ['Citação na Alemanha', 'Convenção internacional'],
        ['Contrato assinado fora', 'Não muda a regra do processo'],
      ],
    },
  },
  'pegadinhas': [
    'Pergunta: contrato assinado em outro país faz o processo brasileiro seguir a lei processual de lá? Resposta: não. A jurisdição civil é regida pelas normas processuais brasileiras.',
    'Pergunta: qualquer tratado afasta o CPC inteiro? Resposta: não. Só a disposição específica do tratado sobre aquele ponto, e o Brasil precisa ser parte dele.',
    'Pergunta: as partes podem escolher no contrato a lei processual estrangeira para o juiz brasileiro? Resposta: não. Cláusula do contrato não é tratado e não troca a regra do processo daqui.',
    'Pergunta: empresa estrangeira ré no Brasil recebe prazos diferentes dos da parte brasileira? Resposta: não. O processo anda pelas mesmas normas brasileiras para os dois lados.',
    'Pergunta: citar pessoa que mora fora pode seguir convenção internacional? Resposta: sim. É o exemplo clássico da exceção do art. 13, disposição específica de tratado de que o Brasil é parte.',
  ],
  'fonte': 'metodo_leigo_cpc_lote_013_016_2026_12_20',
};
const _loteLocalCpcArt14 = {
  'titulo': 'Regra nova vale já, mas não apaga o que já foi feito',
  'ideia_central': 'A norma processual nova não retroage: ela se aplica imediatamente aos processos em curso, respeitados os atos já praticados e as situações consolidadas sob a lei revogada.',
  'complemento': 'É o sistema de isolamento dos atos: cada ato do processo obedece à regra do seu tempo. O que já foi feito e valeu continua valendo, ninguém refaz citação, audiência ou prova só porque a regra mudou depois. Mas o processo não congela na lei antiga até acabar: os atos seguintes, ainda não praticados, já nascem sob a norma nova, mesmo num processo que começou anos antes. E situação consolidada, como prazo já encerrado ou direito processual já adquirido, fica protegida contra a mudança.',
  'explicacao': {
    'titulo': 'Entenda o art. 14: vale já, sem voltar no tempo',
    'resumo': 'A norma processual não retroagirá e será aplicável imediatamente aos processos em curso, respeitados os atos praticados e as situações consolidadas sob a norma revogada.',
    'passos': [
      'Não retroage: a regra nova não alcança o passado para desfazer o que já foi praticado e valeu.',
      'Aplica imediatamente: processo em curso não espera acabar. Os atos seguintes já seguem a norma nova.',
      'Ato praticado fica: citação feita, audiência realizada e prova colhida sob a lei antiga continuam válidos.',
      'Situação consolidada fica: prazo encerrado, preclusão consumada e posição processual já adquirida não são reabertos pela regra nova.',
      'Cada ato no seu tempo: é o isolamento dos atos processuais, o passado pela lei antiga e o futuro pela lei nova.',
      'Prazo correndo pede cuidado: a contagem segue a regra que protege o ato já iniciado, sem encurtar de surpresa o tempo de quem já estava contando.',
    ],
    'partes': [
      'Art. 14. A norma processual não retroagirá e será aplicável imediatamente aos processos em curso, respeitados os atos processuais praticados e as situações jurídicas consolidadas sob a vigência da norma revogada.',
    ],
    'contexto': 'CAPÍTULO II › DA APLICAÇÃO DAS NORMAS PROCESSUAIS',
    'termos': [
      'retroagir: voltar no tempo para atingir ato já praticado, o que a norma processual nova não faz.',
      'aplicação imediata: a regra nova passa a valer já nos processos em curso, para os atos seguintes.',
      'ato processual praticado: o que já foi feito no processo, como citação, audiência e juntada de prova.',
      'situação jurídica consolidada: posição já fechada sob a lei antiga, como prazo encerrado ou direito processual adquirido.',
    ],
    'ramos': [
      {
        'titulo': 'Passado',
        'itens': [
          'Atos praticados continuam válidos.',
          'Situações consolidadas ficam protegidas.',
          'Ninguém refaz o que já valeu.',
        ],
        'nota': 'A regra nova não apaga a história.',
      },
      {
        'titulo': 'Futuro',
        'itens': [
          'Atos seguintes seguem a norma nova.',
          'Vale já nos processos em curso.',
          'Não espera o processo acabar.',
        ],
        'nota': 'Processo velho, regra nova daqui para frente.',
      },
      {
        'titulo': 'Cuidado',
        'itens': [
          'Prazo em curso não encurta de surpresa.',
          'Preclusão consumada não reabre.',
          'Cada ato obedece à regra do seu tempo.',
        ],
        'nota': 'Isolamento dos atos processuais.',
      },
    ],
    'destaques': ['não retroage', 'vale imediatamente', 'ato feito fica'],
    'fluxo': [
      'A norma processual nova entra em vigor',
      'Atos já praticados continuam valendo',
      'Situações consolidadas ficam protegidas',
      'Atos seguintes seguem a regra nova',
    ],
    'tabela': {
      'titulo': 'Antes e depois da regra nova',
      'colunas': ['Momento', 'Regra que vale'],
      'linhas': [
        ['Ato já praticado', 'A lei antiga, ato respeitado'],
        ['Situação consolidada', 'Protegida, não reabre'],
        ['Ato seguinte no processo', 'A norma nova, imediatamente'],
      ],
    },
  },
  'exemplo': {
    'texto': 'O escritório do advogado André cuidava da cobrança de um cliente contra uma construtora, e o processo já tinha citação feita, contestação apresentada e audiência de conciliação realizada quando entrou em vigor uma norma processual nova mudando a forma de intimação das partes e o jeito de apresentar certa prova. A construtora pediu para anular a citação e a audiência, dizendo que elas não seguiam a forma nova. O juiz negou: aqueles atos foram praticados e valeram sob a norma da época, e a regra nova não retroage para desfazê-los. Ao mesmo tempo, o juiz avisou que as intimações seguintes e a prova ainda não apresentada já seguiriam a norma nova, porque ela se aplica imediatamente ao processo em curso. André não precisou refazer nada do passado, mas precisou se adaptar já para o próximo ato, exatamente como o art. 14 desenha.',
    'titulo': 'André e a regra que mudou no meio do processo',
    'destaques': [
      'citação já feita',
      'audiência respeitada',
      'próximo ato na regra nova',
    ],
    'fluxo': [
      'O processo de André anda com citação e audiência feitas',
      'Entra em vigor uma norma processual nova',
      'A construtora pede para anular os atos antigos',
      'O juiz mantém o passado e aplica a regra nova daqui para frente',
    ],
    'tabela': {
      'titulo': 'No caso do André',
      'colunas': ['Ato', 'Destino'],
      'linhas': [
        ['Citação e audiência antigas', 'Válidas, sem refazer'],
        ['Pedido de anulação', 'Negado, regra não retroage'],
        ['Intimações seguintes', 'Já na norma nova'],
      ],
    },
  },
  'pegadinhas': [
    'Pergunta: norma processual nova só vale para processo que começar depois dela? Resposta: não. Ela se aplica imediatamente aos processos em curso, para os atos seguintes.',
    'Pergunta: ato praticado sob a lei antiga precisa ser refeito na forma nova? Resposta: não. Os atos praticados são respeitados, a regra nova não retroage.',
    'Pergunta: situação consolidada, como prazo já encerrado, pode ser reaberta pela lei nova? Resposta: não. As situações consolidadas sob a norma revogada ficam protegidas.',
    'Pergunta: o processo em curso fica congelado na lei antiga até terminar? Resposta: não. Só o passado fica na lei antiga. O futuro do processo já segue a norma nova.',
    'Pergunta: cada ato obedece à regra do seu tempo tem nome? Resposta: sim, isolamento dos atos processuais, que é o sistema adotado pelo art. 14.',
  ],
  'fonte': 'metodo_leigo_cpc_lote_013_016_2026_12_20',
};
const _loteLocalCpcArt15 = {
  'titulo': 'Onde falta regra, o CPC empresta a dele',
  'ideia_central': 'Na ausência de normas que regulem processos eleitorais, trabalhistas ou administrativos, as disposições do CPC se aplicam de forma supletiva e subsidiária.',
  'complemento': 'Supletiva é completar o que falta: a lei própria existe, mas não cuidou de um ponto, e o CPC preenche o buraco. Subsidiária é ajudar a interpretar e aplicar a regra que existe, quando ela não resolve sozinha. O CPC não atropela a lei eleitoral, a CLT ou a lei do processo administrativo: onde elas têm regra própria, é ela que vale. Ele entra como reserva, para o processo não ficar sem caminho quando a norma especial silencia, como numa intimação, num prazo ou numa forma de prova não previstos.',
  'explicacao': {
    'titulo': 'Entenda o art. 15: o CPC como reserva dos outros processos',
    'resumo': 'Na ausência de normas que regulem processos eleitorais, trabalhistas ou administrativos, o CPC se aplica supletiva e subsidiariamente.',
    'passos': [
      'Três territórios: processos eleitorais, trabalhistas e administrativos podem receber a ajuda do CPC.',
      'Na ausência de norma: o CPC só entra onde a lei própria não regulou aquele ponto. Silêncio da lei especial é a porta de entrada.',
      'Supletiva completa: falta a regra do ponto, o CPC empresta a dele para o processo andar.',
      'Subsidiária ajuda: a regra própria existe, mas não resolve sozinha, e o CPC ajuda a interpretar e aplicar.',
      'Não atropela a lei especial: onde a CLT, a lei eleitoral ou a lei administrativa têm regra própria, é ela que manda.',
      'Reserva, não substituto: o CPC é o plano B do sistema, para nenhum processo ficar sem caminho por falta de regra.',
    ],
    'partes': [
      'Art. 15. Na ausência de normas que regulem processos eleitorais, trabalhistas ou administrativos, as disposições deste Código lhes serão aplicadas supletiva e subsidiariamente.',
    ],
    'contexto': 'CAPÍTULO II › DA APLICAÇÃO DAS NORMAS PROCESSUAIS',
    'termos': [
      'aplicação supletiva: completar o que falta na lei própria com a regra do CPC.',
      'aplicação subsidiária: usar o CPC para ajudar a interpretar e aplicar a regra especial existente.',
      'processo administrativo: o procedimento dentro da Administração Pública, como um recurso contra multa ou benefício negado.',
      'lei especial: a norma própria daquele processo, como a CLT no trabalhista e o Código Eleitoral no eleitoral.',
    ],
    'ramos': [
      {
        'titulo': 'Onde entra',
        'itens': [
          'Processo eleitoral sem regra do ponto.',
          'Processo trabalhista com buraco na CLT.',
          'Processo administrativo sem forma prevista.',
        ],
        'nota': 'Só na ausência de norma própria.',
      },
      {
        'titulo': 'Como entra',
        'itens': [
          'Supletiva, completando o que falta.',
          'Subsidiária, ajudando a interpretar.',
          'Sem atropelar a lei especial.',
        ],
        'nota': 'Reserva que completa, não substitui.',
      },
      {
        'titulo': 'Limite',
        'itens': [
          'Regra própria existente continua mandando.',
          'CPC não muda prazo da CLT por vontade.',
          'Compatibilidade com o processo especial.',
        ],
        'nota': 'Ajuda só onde cabe.',
      },
    ],
    'destaques': [
      'na ausência de regra',
      'supletiva e subsidiária',
      'não atropela a lei especial',
    ],
    'fluxo': [
      'O processo especial silencia num ponto',
      'Não há norma própria para aquilo',
      'O CPC empresta a regra dele',
      'O processo anda sem atropelar a lei especial',
    ],
    'tabela': {
      'titulo': 'Supletiva e subsidiária',
      'colunas': ['Jeito', 'O que faz'],
      'linhas': [
        ['Supletiva', 'Completa a regra que falta'],
        ['Subsidiária', 'Ajuda a interpretar a que existe'],
        ['Lei especial com regra', 'É ela que vale, CPC não entra'],
      ],
    },
  },
  'exemplo': {
    'texto': 'Sônia recebeu uma multa da prefeitura por uma placa na fachada da sua papelaria e entrou com recurso no processo administrativo municipal. A lei do município regulava o recurso e o prazo, mas não dizia nada sobre como ela seria intimada da decisão nem sobre o que acontecia se a intimação fosse feita para endereço errado. A servidora que cuidava do caso aplicou, nesse buraco, as regras de intimação do CPC, de forma supletiva: intimação no endereço certo, com prazo contado do jeito do Código. Sônia foi intimada corretamente, apresentou a defesa a tempo e a multa caiu porque a placa estava regular. O prazo do recurso continuou sendo o da lei municipal, porque ali havia regra própria. O CPC só emprestou a regra onde a lei do processo administrativo silenciava, como o art. 15 permite.',
    'titulo': 'Sônia, a multa da placa e a regra emprestada',
    'destaques': [
      'multa da prefeitura',
      'lei municipal sem intimação',
      'CPC completando o buraco',
    ],
    'fluxo': [
      'Sônia recorre da multa no processo administrativo',
      'A lei municipal não regula a intimação',
      'A servidora aplica a intimação do CPC supletivamente',
      'Sônia se defende a tempo e a multa cai',
    ],
    'tabela': {
      'titulo': 'No caso da Sônia',
      'colunas': ['Ponto', 'Regra aplicada'],
      'linhas': [
        ['Prazo do recurso', 'Lei municipal, regra própria'],
        ['Forma da intimação', 'CPC, de forma supletiva'],
        ['Resultado', 'Defesa a tempo, multa anulada'],
      ],
    },
  },
  'pegadinhas': [
    'Pergunta: o CPC substitui a CLT no processo trabalhista? Resposta: não. Ele só entra na ausência de norma trabalhista, de forma supletiva e subsidiária.',
    'Pergunta: supletiva e subsidiária são a mesma coisa? Resposta: não. Supletiva completa a regra que falta, subsidiária ajuda a interpretar a que existe.',
    'Pergunta: onde a lei eleitoral tem regra própria, o CPC pode trocar por outra? Resposta: não. Havendo norma própria, é ela que vale e o CPC não atropela.',
    'Pergunta: processo administrativo também pode receber regra do CPC? Resposta: sim. O art. 15 cita eleitorais, trabalhistas e administrativos.',
    'Pergunta: o CPC entra mesmo havendo regra especial clara sobre o ponto? Resposta: não. A porta de entrada é a ausência de norma que regule aquele ponto.',
  ],
  'fonte': 'metodo_leigo_cpc_lote_013_016_2026_12_20',
};
const _loteLocalCpcArt16 = {
  'titulo': 'Juízes e tribunais julgam em todo o Brasil',
  'ideia_central': 'A jurisdição civil é exercida pelos juízes e pelos tribunais em todo o território nacional, conforme as disposições do CPC.',
  'complemento': 'Jurisdição é o poder de dizer o direito no caso concreto, julgar a briga e mandar cumprir a decisão. No civil, esse poder mora nos juízes, que decidem em primeiro grau, e nos tribunais, que revisam e julgam os recursos e as causas próprias. E ele cobre o país inteiro: não existe pedaço do território nacional sem jurisdição civil, da capital à cidade pequena do interior. Conforme o CPC quer dizer que esse exercício segue as regras do Código, competência, procedimento e limites desenhados nele, e não a vontade solta de cada julgador.',
  'explicacao': {
    'titulo': 'Entenda o art. 16: jurisdição civil em todo o território',
    'resumo': 'A jurisdição civil é exercida pelos juízes e pelos tribunais em todo o território nacional, conforme as disposições deste Código.',
    'passos': [
      'Jurisdição é poder de julgar: dizer quem tem razão na briga civil e mandar cumprir o que foi decidido.',
      'Juízes exercem em primeiro grau: é o juiz da vara que recebe a ação, ouve as partes, colhe a prova e sentencia.',
      'Tribunais também exercem: julgam recursos contra as decisões dos juízes e as causas que a lei entrega direto a eles.',
      'Em todo o território nacional: o poder de julgar cobre o país inteiro, sem buraco onde a jurisdição civil não chegue.',
      'Conforme o CPC: o exercício segue as disposições do Código, competência de cada juízo, procedimento e limites da decisão.',
      'Não é poder solto: juiz e tribunal julgam dentro das regras, e a decisão fora delas pode ser corrigida pelo recurso.',
    ],
    'partes': [
      'Art. 16. A jurisdição civil é exercida pelos juízes e pelos tribunais em todo o território nacional, conforme as disposições deste Código.',
    ],
    'contexto': 'LIVRO II › DA FUNÇÃO JURISDICIONAL › TÍTULO I › DA JURISDIÇÃO E DA AÇÃO',
    'termos': [
      'jurisdição: o poder de julgar e mandar cumprir a decisão no caso concreto.',
      'juiz: o julgador de primeiro grau, que recebe a ação e sentencia na vara.',
      'tribunal: o órgão colegiado que julga recursos e causas próprias, como o tribunal de justiça do estado.',
      'território nacional: todo o espaço do país, onde a jurisdição civil brasileira alcança.',
    ],
    'ramos': [
      {
        'titulo': 'Quem exerce',
        'itens': [
          'Juízes, em primeiro grau.',
          'Tribunais, nos recursos e causas próprias.',
          'Sempre conforme o CPC.',
        ],
        'nota': 'Dois andares do mesmo poder de julgar.',
      },
      {
        'titulo': 'Onde exerce',
        'itens': [
          'Em todo o território nacional.',
          'Capital e cidade pequena do interior.',
          'Sem buraco de jurisdição.',
        ],
        'nota': 'O país inteiro coberto.',
      },
      {
        'titulo': 'Como exerce',
        'itens': [
          'Competência de cada juízo respeitada.',
          'Procedimento do Código seguido.',
          'Decisão fora da regra cabe recurso.',
        ],
        'nota': 'Poder com regra, não vontade solta.',
      },
    ],
    'destaques': [
      'juízes e tribunais',
      'todo o território nacional',
      'conforme o CPC',
    ],
    'fluxo': [
      'Surge uma briga civil em qualquer cidade',
      'O juiz local exerce a jurisdição',
      'Quem perde pode recorrer ao tribunal',
      'A decisão é cumprida no território nacional',
    ],
    'tabela': {
      'titulo': 'Juiz e tribunal',
      'colunas': ['Quem', 'O que faz'],
      'linhas': [
        ['Juiz', 'Recebe a ação e sentencia'],
        ['Tribunal', 'Julga recursos e causas próprias'],
        ['Os dois', 'Exercem conforme o CPC'],
      ],
    },
  },
  'exemplo': {
    'texto': 'Seu Antônio tem uma mercearia numa cidade pequena do interior e vendeu fiado para um fazendeiro da região, que acumulou R\$ 26.000 em compras e parou de pagar. Seu Antônio entrou com a ação de cobrança no fórum da própria comarca, e o juiz local citou o fazendeiro, ouviu as testemunhas da mercearia e sentenciou condenando ao pagamento. O fazendeiro recorreu, e o tribunal de justiça do estado revisou o caso e manteve a condenação. Quando ele tentou dizer que, por morar em fazenda longe da capital, nenhuma decisão alcançaria os bens dele, o oficial de justiça penhorou gado e equipamentos na propriedade para garantir o pagamento. Da cidade pequena ao tribunal, a jurisdição civil foi exercida em todo o território, conforme o CPC, como o art. 16 estabelece.',
    'titulo': 'Seu Antônio cobra o fiado da mercearia',
    'destaques': [
      'fiado de R\$ 26.000',
      'juiz da comarca sentencia',
      'tribunal mantém a condenação',
    ],
    'fluxo': [
      'O fazendeiro para de pagar o fiado da mercearia',
      'Seu Antônio processa no fórum da comarca',
      'O juiz condena e o tribunal mantém no recurso',
      'A penhora alcança os bens na fazenda',
    ],
    'tabela': {
      'titulo': 'No caso do seu Antônio',
      'colunas': ['Etapa', 'Quem exerceu'],
      'linhas': [
        ['Ação e sentença', 'Juiz da comarca'],
        ['Recurso', 'Tribunal de justiça'],
        ['Penhora na fazenda', 'Jurisdição cumprindo a decisão'],
      ],
    },
  },
  'pegadinhas': [
    'Pergunta: jurisdição civil é exercida só pelos tribunais? Resposta: não. Pelos juízes e pelos tribunais, conforme o CPC.',
    'Pergunta: cidade pequena do interior fica fora da jurisdição civil? Resposta: não. Ela é exercida em todo o território nacional.',
    'Pergunta: juiz exerce jurisdição do jeito que quiser? Resposta: não. Conforme as disposições do CPC, competência, procedimento e limites do Código.',
    'Pergunta: tribunal só revisa decisão de juiz? Resposta: não só. Ele julga recursos e também as causas que a lei entrega direto a ele.',
    'Pergunta: jurisdição é só declarar quem tem razão? Resposta: não. Inclui mandar cumprir a decisão, com penhora e execução se precisar.',
  ],
  'fonte': 'metodo_leigo_cpc_lote_013_016_2026_12_20',
};

/// Lote local CPC arts. 17 a 20 integrado em 2026-12-20 do
/// JSON cpc-lote-017-020, no mesmo padrao dos lotes arts. 5 a 16:
/// produzido local, ainda nao ativado na VPS, vence a linha
/// generica antiga da tabela ate a subida com o codigo de Mason.
const _loteLocalCpcArt17 = {
  'titulo': 'Para entrar no processo, precisa ser o seu caso',
  'ideia_central': 'Para postular em juízo é necessário ter interesse e legitimidade: a pessoa precisa de um motivo real para o processo e ser a pessoa certa para pedir aquele direito.',
  'complemento': 'Interesse é a necessidade e a utilidade do processo: sem a decisão do juiz, o direito fica travado ou ameaçado, e a decisão pedida precisa servir para resolver. Legitimidade é ser o dono da relação discutida: quem sofreu o dano cobra, quem deve responde. Curiosidade, vontade de ajudar sem autorização ou briga dos outros não abrem a porta do processo. Faltando interesse ou legitimidade, o juiz pode extinguir o processo sem julgar o mérito, porque a ação nasceu com a pessoa errada ou sem necessidade.',
  'explicacao': {
    'titulo': 'Entenda o art. 17: interesse e legitimidade, os dois juntos',
    'resumo':
        'Para postular em juízo é necessário ter interesse e legitimidade.',
    'passos': [
      'Postular é pedir ao juiz: entrar com a ação, recorrer ou pedir uma providência no processo.',
      'Interesse é precisar do processo: a decisão tem de ser necessária e útil para proteger o direito.',
      'Legitimidade é ser a pessoa certa: quem pede é o titular do direito ou quem a lei autoriza, e contra quem deve responder.',
      'Os dois juntos: interesse sem legitimidade não basta, e legitimidade sem interesse também não.',
      'Curiosidade não é interesse: querer saber da briga alheia ou fiscalizar por conta própria não abre processo.',
      'Sem um dos dois, o processo pode acabar sem mérito: o juiz reconhece a falta e extingue, sem dizer quem tinha razão no fundo.',
    ],
    'partes': [
      'Art. 17. Para postular em juízo é necessário ter interesse e legitimidade.',
    ],
    'contexto': 'LIVRO II › DA FUNÇÃO JURISDICIONAL › TÍTULO I › DA JURISDIÇÃO E DA AÇÃO',
    'termos': [
      'postular em juízo: pedir ao Poder Judiciário, como autor, réu que se defende ou recorrente.',
      'interesse processual: a necessidade e a utilidade da decisão para proteger o direito.',
      'legitimidade: ser a pessoa certa da relação, titular do direito ou autorizado pela lei.',
      'mérito: o fundo da briga, quem tem razão sobre o direito discutido.',
    ],
    'ramos': [
      {
        'titulo': 'Interesse',
        'itens': [
          'Necessidade da decisão.',
          'Utilidade do pedido.',
          'Direito travado ou ameaçado.',
        ],
        'nota': 'Processo precisa servir para alguma coisa.',
      },
      {
        'titulo': 'Legitimidade',
        'itens': [
          'Pessoa certa para pedir.',
          'Contra a pessoa certa.',
          'Titular ou autorizado pela lei.',
        ],
        'nota': 'Não é qualquer um que entra.',
      },
      {
        'titulo': 'Sem um dos dois',
        'itens': [
          'Curiosidade não abre processo.',
          'Briga alheia fica com o dono.',
          'Extinção sem julgar o mérito.',
        ],
        'nota': 'A porta fecha na entrada.',
      },
    ],
    'destaques': ['interesse real', 'pessoa certa', 'os dois juntos'],
    'fluxo': [
      'Surge um direito travado ou ameaçado',
      'A pessoa certa percebe a necessidade',
      'Ela postula em juízo com interesse',
      'O juiz examina o mérito da briga',
    ],
    'tabela': {
      'titulo': 'Interesse e legitimidade',
      'colunas': ['Requisito', 'Pergunta que responde'],
      'linhas': [
        ['Interesse', 'Preciso mesmo do juiz para resolver?'],
        ['Legitimidade', 'Sou a pessoa certa para pedir?'],
        ['Faltando um', 'Processo pode acabar sem mérito'],
      ],
    },
  },
  'exemplo': {
    'texto': 'Renata estacionou o carro na rua da feira e, ao voltar, encontrou a lateral amassada e um bilhete do motorista que bateu e fugiu, com a placa anotada por um feirante. O conserto ficou em R\$ 4.700 e o motorista se recusou a pagar, dizendo que a culpa era do trânsito. Renata entrou com a ação cobrando o conserto: ela tem interesse, porque sem a decisão do juiz o prejuízo fica no bolso dela, e tem legitimidade, porque o carro amassado é dela e quem bateu é o réu certo. O vizinho de Renata, que achou o caso um absurdo e queria processar o motorista por conta própria, não poderia: o dano não é dele, falta legitimidade, por maior que seja a indignação. O juiz julgou o pedido de Renata e condenou o motorista a pagar o conserto, exatamente porque quem postulou tinha interesse e legitimidade, como o art. 17 exige.',
    'titulo': 'Renata cobra o conserto do carro amassado',
    'destaques': [
      'carro amassado na feira',
      'prejuízo de R\$ 4.700',
      'vizinho sem legitimidade',
    ],
    'fluxo': [
      'O motorista bate no carro de Renata e foge',
      'Ele se recusa a pagar o conserto',
      'Renata, dona do carro, entra com a ação',
      'O juiz condena o motorista a pagar',
    ],
    'tabela': {
      'titulo': 'No caso da Renata',
      'colunas': ['Pessoa', 'Situação'],
      'linhas': [
        ['Renata', 'Interesse e legitimidade, pode postular'],
        ['Vizinho indignado', 'Sem legitimidade, não pode'],
        ['Motorista que bateu', 'Réu certo da cobrança'],
      ],
    },
  },
  'pegadinhas': [
    'Pergunta: basta ter interesse para postular em juízo? Resposta: não. O art. 17 exige interesse e legitimidade, os dois juntos.',
    'Pergunta: posso processar quem prejudicou meu vizinho porque achei injusto? Resposta: não. Sem ser o titular do direito ou autorizado pela lei, falta legitimidade.',
    'Pergunta: interesse é só vontade de entrar com processo? Resposta: não. É necessidade e utilidade da decisão para proteger o direito.',
    'Pergunta: faltando legitimidade, o juiz julga o mérito mesmo assim? Resposta: não. O processo pode ser extinto sem resolução do mérito.',
    'Pergunta: legitimidade vale só para o autor? Resposta: não. O réu também precisa ser a pessoa certa para responder pela relação discutida.',
  ],
  'fonte': 'metodo_leigo_cpc_lote_017_020_2026_12_20',
};
const _loteLocalCpcArt18 = {
  'titulo': 'Direito dos outros, só com autorização da lei',
  'ideia_central': 'Ninguém pode pleitear direito alheio em nome próprio, salvo quando autorizado pelo ordenamento jurídico. Havendo substituição processual, o substituído pode intervir como assistente litisconsorcial.',
  'complemento': 'A regra protege o dono do direito: só ele decide se processa, quando e como. A exceção é a substituição processual, quando a lei autoriza alguém a defender em nome próprio o direito de outra pessoa, como o sindicato defendendo a categoria e a associação defendendo os associados nos casos previstos. Quem substitui é parte no processo, mas o direito continua sendo do substituído, que pode entrar ao lado dele como assistente litisconsorcial para acompanhar e ajudar na defesa do próprio direito. Autorização de boca, amizade ou boa intenção não substituem a autorização do ordenamento jurídico.',
  'explicacao': {
    'titulo': 'Entenda o art. 18: direito alheio só com autorização',
    'resumo': 'Ninguém poderá pleitear direito alheio em nome próprio, salvo quando autorizado pelo ordenamento jurídico. Havendo substituição processual, o substituído poderá intervir como assistente litisconsorcial.',
    'passos': [
      'Regra: direito alheio em nome próprio, não. Quem pleiteia é o dono do direito.',
      'Exceção autorizada: quando o ordenamento jurídico permite, outra pessoa defende o direito em nome próprio.',
      'Isso é substituição processual: o substituto entra como parte, mas o direito defendido é do substituído.',
      'Exemplos clássicos: sindicato pela categoria e associação pelos associados, nos casos que a lei prevê.',
      'O substituído pode entrar junto: como assistente litisconsorcial, acompanhando a defesa do direito dele.',
      'Boa intenção não autoriza: amizade, parentesco ou indignação, sem previsão no ordenamento, não bastam.',
    ],
    'partes': [
      'Art. 18. Ninguém poderá pleitear direito alheio em nome próprio, salvo quando autorizado pelo ordenamento jurídico.',
      'Parágrafo único. Havendo substituição processual, o substituído poderá intervir como assistente litisconsorcial.',
    ],
    'contexto': 'LIVRO II › DA FUNÇÃO JURISDICIONAL › TÍTULO I › DA JURISDIÇÃO E DA AÇÃO',
    'termos': [
      'direito alheio: o direito que pertence a outra pessoa.',
      'substituição processual: defender em nome próprio, com autorização da lei, o direito de outra pessoa.',
      'substituído: o dono do direito defendido pelo substituto.',
      'assistente litisconsorcial: o substituído que entra no processo ao lado do substituto para ajudar na defesa.',
    ],
    'ramos': [
      {
        'titulo': 'Regra',
        'itens': [
          'Direito alheio, dono pleiteia.',
          'Em nome próprio, só o titular.',
          'Boa intenção não autoriza.',
        ],
        'nota': 'O dono decide pelo direito dele.',
      },
      {
        'titulo': 'Exceção',
        'itens': [
          'Autorização do ordenamento jurídico.',
          'Substituição processual.',
          'Sindicato e associação nos casos da lei.',
        ],
        'nota': 'Exceção escrita na lei.',
      },
      {
        'titulo': 'Substituído',
        'itens': [
          'Direito continua sendo dele.',
          'Pode intervir no processo.',
          'Entra como assistente litisconsorcial.',
        ],
        'nota': 'Ele acompanha a própria defesa.',
      },
    ],
    'destaques': [
      'direito alheio não',
      'exceção com autorização',
      'substituído pode entrar',
    ],
    'fluxo': [
      'O direito pertence a outra pessoa',
      'A lei autoriza alguém a defendê-lo',
      'O substituto pleiteia em nome próprio',
      'O substituído pode entrar como assistente',
    ],
    'tabela': {
      'titulo': 'Regra e exceção',
      'colunas': ['Situação', 'Pode pleitear?'],
      'linhas': [
        ['Amigo indignado, sem lei', 'Não, direito alheio'],
        ['Sindicato pela categoria', 'Sim, substituição autorizada'],
        ['Trabalhador substituído', 'Pode entrar como assistente'],
      ],
    },
  },
  'exemplo': {
    'texto': 'A fábrica onde Jorge trabalha cortou as horas extras de toda a categoria sem pagar o que já tinha sido trabalhado, e muitos colegas tinham medo de processar sozinhos e perder o emprego. O sindicato da categoria entrou com a ação em nome próprio cobrando as horas extras de todos os trabalhadores, porque a Constituição e a lei autorizam o sindicato a defender os direitos da categoria: é substituição processual, o direito é dos trabalhadores, mas quem pleiteia é o sindicato. Jorge, um dos substituídos, pediu para intervir no processo como assistente litisconsorcial, juntando os cartões de ponto dele e acompanhando as audiências ao lado do sindicato. Quando um colega de outra fábrica, sem autorização nenhuma, tentou cobrar em nome próprio o direito dos vizinhos de bairro, o juiz não aceitou: direito alheio em nome próprio só com autorização do ordenamento jurídico, como o art. 18 estabelece.',
    'titulo': 'O sindicato cobra as horas extras da categoria',
    'destaques': [
      'horas extras cortadas',
      'sindicato autorizado pela lei',
      'Jorge entra como assistente',
    ],
    'fluxo': [
      'A fábrica corta as horas extras da categoria',
      'Os trabalhadores têm medo de processar sozinhos',
      'O sindicato pleiteia em nome próprio',
      'Jorge intervém como assistente litisconsorcial',
    ],
    'tabela': {
      'titulo': 'No caso do Jorge',
      'colunas': ['Quem', 'Papel no processo'],
      'linhas': [
        ['Sindicato', 'Substituto, pleiteia em nome próprio'],
        ['Jorge e colegas', 'Substituídos, donos do direito'],
        ['Colega sem autorização', 'Não pode pleitear direito alheio'],
      ],
    },
  },
  'pegadinhas': [
    'Pergunta: posso pleitear o direito do meu amigo em nome próprio porque ele autorizou de boca? Resposta: não. A autorização precisa vir do ordenamento jurídico, não da amizade.',
    'Pergunta: na substituição processual, o direito passa a ser do substituto? Resposta: não. O direito continua do substituído, o substituto só defende em nome próprio.',
    'Pergunta: o substituído fica de fora do processo? Resposta: não precisa. Ele pode intervir como assistente litisconsorcial.',
    'Pergunta: sindicato defendendo a categoria é exemplo de substituição processual? Resposta: sim, é um dos exemplos clássicos autorizados pelo ordenamento.',
    'Pergunta: assistente litisconsorcial é o mesmo que testemunha? Resposta: não. Ele é parte ao lado do substituto, defendendo o próprio direito, não só contando o que viu.',
  ],
  'fonte': 'metodo_leigo_cpc_lote_017_020_2026_12_20',
};
const _loteLocalCpcArt19 = {
  'titulo': 'Às vezes, só a declaração já resolve',
  'ideia_central': 'O interesse do autor pode limitar-se à declaração da existência, da inexistência ou do modo de ser de uma relação jurídica, ou da autenticidade ou da falsidade de um documento.',
  'complemento': 'Nem todo processo pede dinheiro ou obrigação de fazer. Às vezes a pessoa só precisa que o juiz declare como as coisas são: que um contrato existe ou não existe, que uma relação terminou, qual é o modo de ser dela, ou que a assinatura de um documento é autêntica ou falsa. Essa declaração tira a incerteza que trava a vida da pessoa, permite negociar, vender, contratar e se defender com segurança. O pedido é só declaratório, mas a sentença tem força: depois dela, ninguém rediscute aquela existência, inexistência ou autenticidade entre as partes.',
  'explicacao': {
    'titulo': 'Entenda o art. 19: pedir só a declaração',
    'resumo': 'O interesse do autor pode limitar-se à declaração da existência, da inexistência ou do modo de ser de uma relação jurídica, ou da autenticidade ou da falsidade de documento.',
    'passos': [
      'Interesse pode ser só declarar: o autor não precisa pedir dinheiro nem obrigação junto.',
      'Relação jurídica: o juiz declara se ela existe, se não existe ou qual é o modo de ser dela.',
      'Documento: o juiz declara se ele é autêntico ou falso, como assinatura contestada.',
      'Incerteza que trava: sem saber se deve, se é dono ou se assinou, a pessoa não consegue seguir a vida.',
      'A declaração resolve: com a sentença, a situação fica certa entre as partes e a incerteza acaba.',
      'Não é opinião do juiz: é sentença declaratória, com força de coisa julgada sobre aquele ponto.',
    ],
    'partes': [
      'Art. 19. O interesse do autor pode limitar-se à declaração:',
      'I - da existência, da inexistência ou do modo de ser de uma relação jurídica;',
      'II - da autenticidade ou da falsidade de documento.',
    ],
    'contexto': 'LIVRO II › DA FUNÇÃO JURISDICIONAL › TÍTULO I › DA JURISDIÇÃO E DA AÇÃO',
    'termos': [
      'relação jurídica: o vínculo de direitos e deveres entre pessoas, como contrato, dívida ou sociedade.',
      'modo de ser: como a relação é de verdade, seus contornos, limites e conteúdo.',
      'autenticidade: o documento ser verdadeiro, de quem parece ter assinado.',
      'falsidade: o documento não ser verdadeiro, como assinatura forjada.',
    ],
    'ramos': [
      {
        'titulo': 'Relação jurídica',
        'itens': [
          'Existência da relação.',
          'Inexistência da relação.',
          'Modo de ser da relação.',
        ],
        'nota': 'O juiz diz como as coisas são.',
      },
      {
        'titulo': 'Documento',
        'itens': [
          'Autenticidade do documento.',
          'Falsidade do documento.',
          'Assinatura contestada resolvida.',
        ],
        'nota': 'Verdadeiro ou falso, declarado.',
      },
      {
        'titulo': 'Efeito',
        'itens': [
          'Incerteza que travava acaba.',
          'Sentença com força entre as partes.',
          'Vida destravada com segurança.',
        ],
        'nota': 'Declarar já resolve.',
      },
    ],
    'destaques': [
      'só a declaração basta',
      'relação ou documento',
      'incerteza resolvida',
    ],
    'fluxo': [
      'A incerteza trava a vida da pessoa',
      'Ela pede só a declaração ao juiz',
      'O juiz examina relação ou documento',
      'A sentença declara como as coisas são',
    ],
    'tabela': {
      'titulo': 'O que pode ser declarado',
      'colunas': ['Objeto', 'Declaração possível'],
      'linhas': [
        ['Relação jurídica', 'Existe, não existe ou modo de ser'],
        ['Documento', 'Autêntico ou falso'],
        ['Pedido', 'Só a declaração, sem dinheiro junto'],
      ],
    },
  },
  'exemplo': {
    'texto': 'Camila recebeu uma cobrança de uma financeira dizendo que ela tinha assinado um empréstimo de R\$ 18.000, mas Camila nunca assinou contrato nenhum com aquela empresa e a assinatura do documento apresentado não era dela. Antes que a cobrança virasse negativação, Camila entrou com ação pedindo só a declaração de falsidade do documento e de inexistência da relação de empréstimo entre ela e a financeira. O juiz mandou fazer perícia grafotécnica, o perito confirmou que a assinatura era forjada e a sentença declarou o documento falso e inexistente o contrato. Camila não pediu dinheiro nenhum naquele processo: a declaração bastou para a financeira retirar a cobrança e para ela limpar o nome com segurança, exatamente o interesse que o art. 19 reconhece.',
    'titulo': 'Camila pede a declaração da assinatura falsa',
    'destaques': [
      'cobrança de R\$ 18.000',
      'assinatura que não é dela',
      'perícia confirma a falsidade',
    ],
    'fluxo': [
      'A financeira cobra um empréstimo que Camila não fez',
      'A assinatura do contrato não é dela',
      'Camila pede só a declaração de falsidade',
      'A sentença declara o documento falso e a cobrança cai',
    ],
    'tabela': {
      'titulo': 'No caso da Camila',
      'colunas': ['Pedido', 'Resultado'],
      'linhas': [
        ['Falsidade do documento', 'Declarada após a perícia'],
        ['Inexistência do empréstimo', 'Declarada na sentença'],
        ['Dinheiro no processo', 'Não pediu, a declaração bastou'],
      ],
    },
  },
  'pegadinhas': [
    'Pergunta: ação declaratória precisa pedir dinheiro junto? Resposta: não. O interesse pode limitar-se à declaração, como diz o art. 19.',
    'Pergunta: o juiz pode declarar que uma relação jurídica não existe? Resposta: sim. Existência, inexistência e modo de ser são declarados pelo inciso I.',
    'Pergunta: documento com assinatura falsa pode ser objeto de declaração? Resposta: sim. Autenticidade ou falsidade de documento é o inciso II.',
    'Pergunta: sentença declaratória é só uma opinião sem força? Resposta: não. Ela faz coisa julgada entre as partes sobre o ponto declarado.',
    'Pergunta: modo de ser da relação também pode ser declarado? Resposta: sim. Não é só existe ou não existe, o juiz declara como a relação é.',
  ],
  'fonte': 'metodo_leigo_cpc_lote_017_020_2026_12_20',
};
const _loteLocalCpcArt20 = {
  'titulo': 'Declarar continua cabendo, mesmo depois da violação',
  'ideia_central': 'É admissível a ação meramente declaratória, ainda que tenha ocorrido a violação do direito. A pessoa não perde o caminho da declaração só porque o dano já aconteceu.',
  'complemento': 'Muita gente pensa que, depois da violação, só cabe cobrar indenização ou exigir cumprimento. O art. 20 diz o contrário: mesmo com o direito já violado, a ação só de declaração continua admissível. Às vezes declarar que a dívida não existe, que o contrato acabou ou que o documento é falso resolve o problema inteiro, sem precisar de pedido condenatório junto. A violação não apaga o interesse de tirar a incerteza, e a declaração pode ser o passo que destrava acordo, limpa o nome ou prepara a cobrança seguinte com a situação já certa.',
  'explicacao': {
    'titulo': 'Entenda o art. 20: violação não fecha a porta da declaração',
    'resumo': 'É admissível a ação meramente declaratória, ainda que tenha ocorrido a violação do direito.',
    'passos': [
      'Ação meramente declaratória: pede só a declaração, sem condenação junto.',
      'Admissível sempre: a porta continua aberta mesmo depois do problema acontecer.',
      'Ainda que tenha ocorrido a violação: o direito já foi desrespeitado, e mesmo assim declarar cabe.',
      'Violação não apaga o interesse: a incerteza continua travando e a declaração continua útil.',
      'Declarar pode resolver tudo: dívida inexistente declarada encerra cobrança e negativação.',
      'Também pode ser o primeiro passo: situação certa primeiro, cobrança ou cumprimento depois, se precisar.',
    ],
    'partes': [
      'Art. 20. É admissível a ação meramente declaratória, ainda que tenha ocorrido a violação do direito.',
    ],
    'contexto': 'LIVRO II › DA FUNÇÃO JURISDICIONAL › TÍTULO I › DA JURISDIÇÃO E DA AÇÃO',
    'termos': [
      'ação meramente declaratória: a ação que pede só a declaração do juiz, sem condenação.',
      'violação do direito: o desrespeito já acontecido, como cobrança indevida ou negativação.',
      'admissível: aceita pelo juiz, o caminho processual está aberto.',
      'interesse declaratório: a utilidade de tirar a incerteza com a sentença.',
    ],
    'ramos': [
      {
        'titulo': 'Regra',
        'itens': [
          'Declaratória é admissível.',
          'Mesmo após a violação.',
          'Sem precisar condenar junto.',
        ],
        'nota': 'A porta não fecha com o dano.',
      },
      {
        'titulo': 'Utilidade',
        'itens': [
          'Tira a incerteza que trava.',
          'Encerra cobrança indevida.',
          'Prepara acordo ou cobrança.',
        ],
        'nota': 'Declarar continua servindo.',
      },
      {
        'titulo': 'Não confunda',
        'itens': [
          'Não é prêmio de consolação.',
          'Não exige pedido de dinheiro.',
          'Não perde força por ser só declaração.',
        ],
        'nota': 'Sentença declaratória vale.',
      },
    ],
    'destaques': [
      'declarar continua cabendo',
      'mesmo depois da violação',
      'incerteza tirada',
    ],
    'fluxo': [
      'O direito é violado e a incerteza fica',
      'A pessoa pede só a declaração',
      'O juiz declara a situação real',
      'A cobrança indevida perde o chão',
    ],
    'tabela': {
      'titulo': 'Antes e depois da violação',
      'colunas': ['Momento', 'Declaratória cabe?'],
      'linhas': [
        ['Antes da violação', 'Sim, para tirar a incerteza'],
        ['Depois da violação', 'Sim, o art. 20 garante'],
        ['Com pedido de dinheiro', 'Pode, mas não é obrigatório'],
      ],
    },
  },
  'exemplo': {
    'texto': 'Thiago pagou à vista um celular numa loja de bairro e guardou o recibo, mas dois meses depois começou a receber ligações e cartas de cobrança de uma financeira, dizendo que ele devia as parcelas de um financiamento que nunca fez, e o nome dele foi negativado. O direito de Thiago já tinha sido violado pela cobrança e pela negativação, e mesmo assim ele entrou com ação meramente declaratória pedindo a declaração de inexistência da dívida. A financeira tentou dizer que, depois da violação, ele deveria ter pedido indenização, mas o juiz aplicou o art. 20: a declaratória é admissível ainda que tenha ocorrido a violação. A sentença declarou que a dívida não existia, a financeira retirou a negativação e Thiago, com a situação certa, cobrou depois a indenização pelo nome sujo.',
    'titulo': 'Thiago declara que a dívida não existe',
    'destaques': [
      'celular pago à vista',
      'cobrança e nome negativado',
      'declaração mesmo após a violação',
    ],
    'fluxo': [
      'Thiago paga o celular à vista e guarda o recibo',
      'A financeira cobra dívida que não existe e negativa',
      'Ele pede só a declaração de inexistência',
      'A sentença declara e a negativação é retirada',
    ],
    'tabela': {
      'titulo': 'No caso do Thiago',
      'colunas': ['Fato', 'Efeito'],
      'linhas': [
        ['Violação já ocorrida', 'Não fecha a declaratória'],
        ['Sentença declaratória', 'Dívida inexistente declarada'],
        ['Depois da declaração', 'Indenização cobrada com segurança'],
      ],
    },
  },
  'pegadinhas': [
    'Pergunta: depois da violação do direito, ação só declaratória ainda cabe? Resposta: sim. O art. 20 diz que ela é admissível ainda que tenha ocorrido a violação.',
    'Pergunta: quem sofreu negativação indevida é obrigado a pedir indenização junto? Resposta: não. Pode pedir só a declaração de inexistência da dívida.',
    'Pergunta: ação meramente declaratória pede condenação? Resposta: não. Meramente declaratória pede só a declaração do juiz.',
    'Pergunta: declarar dívida inexistente depois da cobrança resolve alguma coisa? Resposta: sim. Tira o chão da cobrança e da negativação entre as partes.',
    'Pergunta: a violação apaga o interesse de declarar? Resposta: não. A incerteza continua e a declaração continua útil, por isso o art. 20 a mantém admissível.',
  ],
  'fonte': 'metodo_leigo_cpc_lote_017_020_2026_12_20',
};

/// Lote local CPC arts. 21 a 24 integrado em 2026-12-20 do
/// JSON cpc-lote-021-024, no mesmo padrao dos lotes arts. 5 a 20:
/// produzido local, ainda nao ativado na VPS, vence a linha
/// generica antiga da tabela ate a subida com o codigo de Mason.
const _loteLocalCpcArt21 = {
  'titulo': 'Réu no Brasil, obrigação ou fato aqui: juiz brasileiro julga',
  'ideia_central': 'Compete à autoridade judiciária brasileira processar e julgar quando o réu estiver domiciliado no Brasil, quando a obrigação tiver de ser cumprida no Brasil ou quando o fundamento for fato ocorrido ou ato praticado no Brasil.',
  'complemento': 'A nacionalidade do réu não importa: estrangeiro domiciliado no Brasil responde aqui. Empresa estrangeira com agência, filial ou sucursal no Brasil é considerada domiciliada aqui para esse fim. Também abre a porta brasileira a obrigação que devia ser cumprida no Brasil, como entregar mercadoria em São Paulo, e o fato ou ato acontecido no Brasil, como um acidente ou um contrato executado aqui. Basta uma dessas ligações com o Brasil.',
  'explicacao': {
    'titulo':
        'Entenda o art. 21: três ligações que trazem o caso para o Brasil',
    'resumo': 'Réu domiciliado no Brasil, obrigação a cumprir no Brasil ou fato e ato no Brasil: a autoridade judiciária brasileira processa e julga.',
    'passos': [
      'Réu domiciliado no Brasil: qualquer que seja a nacionalidade dele, o processo pode correr aqui.',
      'Empresa estrangeira com agência, filial ou sucursal no Brasil é considerada domiciliada no Brasil.',
      'Obrigação a cumprir no Brasil: entrega, pagamento ou serviço que devia acontecer aqui também traz o caso.',
      'Fato ocorrido no Brasil: acidente, dano ou acontecimento que fundamenta o pedido e aconteceu aqui.',
      'Ato praticado no Brasil: contrato assinado ou executado aqui serve de ligação com a jurisdição brasileira.',
      'Basta uma ligação: preenchido um dos incisos, a autoridade judiciária brasileira é competente.',
    ],
    'partes': [
      'Art. 21. Compete à autoridade judiciária brasileira processar e julgar as ações em que:',
      'I - o réu, qualquer que seja a sua nacionalidade, estiver domiciliado no Brasil;',
      'II - no Brasil tiver de ser cumprida a obrigação;',
      'III - o fundamento seja fato ocorrido ou ato praticado no Brasil.',
      'Parágrafo único. Para o fim do disposto no inciso I, considera-se domiciliada no Brasil a pessoa jurídica estrangeira que nele tiver agência, filial ou sucursal.',
    ],
    'contexto': 'LIVRO II › DA FUNÇÃO JURISDICIONAL › TÍTULO II › DOS LIMITES DA JURISDIÇÃO NACIONAL',
    'termos': [
      'domiciliado: quem tem domicílio, a sede jurídica da vida ou da empresa, no lugar.',
      'autoridade judiciária brasileira: o juiz brasileiro, com poder de processar e julgar a causa.',
      'obrigação: o dever de entregar, pagar ou fazer alguma coisa assumido no contrato.',
      'filial ou sucursal: a unidade da empresa estrangeira instalada e funcionando no Brasil.',
    ],
    'ramos': [
      {
        'titulo': 'Réu aqui',
        'itens': [
          'Domiciliado no Brasil.',
          'Nacionalidade não importa.',
          'Filial conta como domicílio.',
        ],
        'nota': 'A pessoa responde onde mora ou se instala.',
      },
      {
        'titulo': 'Obrigação aqui',
        'itens': [
          'Entrega no Brasil.',
          'Pagamento no Brasil.',
          'Serviço no Brasil.',
        ],
        'nota': 'O cumprimento puxa o processo.',
      },
      {
        'titulo': 'Fato ou ato aqui',
        'itens': [
          'Fato ocorrido no Brasil.',
          'Ato praticado no Brasil.',
          'Fundamento ligado ao país.',
        ],
        'nota': 'O acontecimento cria a ligação.',
      },
    ],
    'destaques': [
      'réu domiciliado no Brasil',
      'obrigação cumprida aqui',
      'fato ou ato no Brasil',
    ],
    'fluxo': [
      'Surge uma ligação do caso com o Brasil',
      'O réu mora aqui, a obrigação é aqui ou o fato foi aqui',
      'A ação é proposta perante juiz brasileiro',
      'O juiz processa e julga a causa',
    ],
    'tabela': {
      'titulo': 'As três ligações do art. 21',
      'colunas': ['Ligação', 'Exemplo'],
      'linhas': [
        ['Réu domiciliado', 'Estrangeiro que mora no Brasil'],
        ['Obrigação no Brasil', 'Entrega combinada em São Paulo'],
        ['Fato ou ato no Brasil', 'Acidente ou contrato executado aqui'],
      ],
    },
  },
  'exemplo': {
    'texto': 'Camila tem uma loja de cosméticos em São Paulo e comprou R\$ 60.000 em equipamentos de uma empresa alemã que mantém filial na capital paulista, com entrega combinada na loja dela. Os equipamentos chegaram com defeito grave e a filial se recusou a trocar, dizendo que a matriz ficava na Alemanha e que Camila deveria processar lá. Camila entrou com a ação no Brasil: a empresa estrangeira tem filial aqui, então é considerada domiciliada no Brasil, e a obrigação de entregar os equipamentos devia ser cumprida em São Paulo. Duas ligações do art. 21 estavam presentes, e o juiz brasileiro processou, julgou e condenou a empresa a trocar os equipamentos e indenizar o prejuízo da loja.',
    'titulo': 'Camila processa a empresa estrangeira com filial aqui',
    'destaques': [
      'equipamentos de R\$ 60.000',
      'filial em São Paulo',
      'entrega na loja dela',
    ],
    'fluxo': [
      'Camila compra equipamentos da empresa alemã',
      'A entrega defeituosa acontece em São Paulo',
      'A filial se recusa a trocar os equipamentos',
      'O juiz brasileiro julga e condena a empresa',
    ],
    'tabela': {
      'titulo': 'No caso da Camila',
      'colunas': ['Ligação', 'Onde aparece'],
      'linhas': [
        ['Filial no Brasil', 'Empresa considerada domiciliada aqui'],
        ['Obrigação no Brasil', 'Entrega combinada na loja em São Paulo'],
        ['Resultado', 'Juiz brasileiro processa e julga'],
      ],
    },
  },
  'pegadinhas': [
    'Pergunta: réu estrangeiro só pode ser processado no país dele? Resposta: não. Domiciliado no Brasil, qualquer que seja a nacionalidade, ele responde perante a autoridade judiciária brasileira.',
    'Pergunta: empresa estrangeira sem sede, mas com filial no Brasil, escapa do juiz brasileiro? Resposta: não. Com agência, filial ou sucursal aqui, ela é considerada domiciliada no Brasil.',
    'Pergunta: obrigação que devia ser cumprida no Brasil pode ser cobrada aqui mesmo com réu fora? Resposta: sim. O inciso II abre essa porta.',
    'Pergunta: fato ocorrido no Brasil fundamenta ação aqui? Resposta: sim. Fato ocorrido ou ato praticado no Brasil é a terceira ligação do artigo.',
    'Pergunta: precisam existir as três ligações juntas? Resposta: não. Basta uma delas para a competência brasileira.',
  ],
  'fonte': 'metodo_leigo_cpc_lote_021_024_2026_12_20',
};
const _loteLocalCpcArt22 = {
  'titulo': 'Alimentos, consumo e submissão também vêm para o Brasil',
  'ideia_central': 'Compete ainda à autoridade judiciária brasileira julgar alimentos quando o credor tiver domicílio ou residência no Brasil ou o réu mantiver vínculos aqui, relações de consumo com consumidor no Brasil e causas em que as partes se submeterem à jurisdição nacional.',
  'complemento': 'O art. 22 amplia o art. 21 em três frentes. Nos alimentos, protege quem precisa receber: credor morando no Brasil pode pedir aqui, e réu com bens, renda ou benefícios no Brasil também responde aqui. No consumo, o consumidor domiciliado ou residente no Brasil processa aqui, mesmo contra fornecedor de fora. E se as partes se submeterem à jurisdição nacional, expressa ou tacitamente, o juiz brasileiro julga porque elas aceitaram.',
  'explicacao': {
    'titulo': 'Entenda o art. 22: alimentos, consumo e aceitação das partes',
    'resumo': 'Alimentos com credor no Brasil ou réu com vínculos aqui, consumo com consumidor no Brasil e submissão das partes trazem o caso para cá.',
    'passos': [
      'Alimentos, primeira porta: o credor, quem deve receber, tem domicílio ou residência no Brasil.',
      'Alimentos, segunda porta: o réu mantém vínculos no Brasil, como bens, renda ou benefícios econômicos.',
      'Consumo: relação de consumo com consumidor domiciliado ou residente no Brasil é julgada aqui.',
      'Submissão expressa: as partes escrevem no contrato que aceitam a jurisdição brasileira.',
      'Submissão tácita: as partes aceitam pelo comportamento, sem escrever, como o réu que se defende sem contestar a jurisdição.',
      'O art. 22 soma ao art. 21: são portas a mais, não substituem as três ligações anteriores.',
    ],
    'partes': [
      'Art. 22. Compete, ainda, à autoridade judiciária brasileira processar e julgar as ações:',
      'I - de alimentos, quando:',
      'a) o credor tiver domicílio ou residência no Brasil;',
      'b) o réu mantiver vínculos no Brasil, tais como posse ou propriedade de bens, recebimento de renda ou obtenção de benefícios econômicos;',
      'II - decorrentes de relações de consumo, quando o consumidor tiver domicílio ou residência no Brasil;',
      'III - em que as partes, expressa ou tacitamente, se submeterem à jurisdição nacional.',
    ],
    'contexto': 'LIVRO II › DA FUNÇÃO JURISDICIONAL › TÍTULO II › DOS LIMITES DA JURISDIÇÃO NACIONAL',
    'termos': [
      'credor de alimentos: quem tem direito de receber a pensão, como o filho ou o ex-cônjuge necessitado.',
      'vínculos no Brasil: bens, renda ou benefícios econômicos que o réu mantém aqui.',
      'relação de consumo: compra ou serviço entre consumidor e fornecedor.',
      'submissão tácita: aceitação da jurisdição pelo comportamento, sem declaração escrita.',
    ],
    'ramos': [
      {
        'titulo': 'Alimentos',
        'itens': [
          'Credor no Brasil.',
          'Ou réu com vínculos aqui.',
          'Bens, renda ou benefícios.',
        ],
        'nota': 'Quem precisa receber fica protegido.',
      },
      {
        'titulo': 'Consumo',
        'itens': [
          'Consumidor no Brasil.',
          'Domicílio ou residência aqui.',
          'Fornecedor pode ser de fora.',
        ],
        'nota': 'O consumidor não precisa viajar para processar.',
      },
      {
        'titulo': 'Submissão',
        'itens': [
          'Expressa, escrita no contrato.',
          'Tácita, pelo comportamento.',
          'Partes aceitam o juiz daqui.',
        ],
        'nota': 'Quem aceita, responde aqui.',
      },
    ],
    'destaques': [
      'credor de alimentos no Brasil',
      'consumidor no Brasil',
      'submissão à jurisdição nacional',
    ],
    'fluxo': [
      'Surge alimentos, consumo ou aceitação das partes',
      'O credor ou o consumidor está no Brasil',
      'Ou o réu mantém vínculos e aceita a jurisdição',
      'O juiz brasileiro processa e julga',
    ],
    'tabela': {
      'titulo': 'As três frentes do art. 22',
      'colunas': ['Frente', 'Ligação com o Brasil'],
      'linhas': [
        ['Alimentos', 'Credor aqui ou réu com vínculos aqui'],
        ['Consumo', 'Consumidor domiciliado ou residente aqui'],
        ['Submissão', 'Partes aceitam, expressa ou tacitamente'],
      ],
    },
  },
  'exemplo': {
    'texto': 'Juliana mora em Belo Horizonte com o filho de sete anos, e o pai da criança foi morar em Portugal depois da separação, parando de pagar a pensão combinada. Ele mantém um apartamento alugado em Belo Horizonte, de onde recebe renda todo mês. Juliana entrou com a ação de alimentos no Brasil: ela e o filho, credores dos alimentos, têm domicílio aqui, e o pai ainda mantém vínculo econômico no país com o aluguel do apartamento. O juiz brasileiro fixou a pensão e determinou o desconto sobre a renda do imóvel, exatamente pelas duas portas do inciso I do art. 22, sem Juliana precisar processar em Portugal.',
    'titulo': 'Juliana pede alimentos do pai que mora fora',
    'destaques': [
      'filho de sete anos',
      'pai morando em Portugal',
      'apartamento alugado aqui',
    ],
    'fluxo': [
      'O pai para de pagar a pensão do filho',
      'Juliana e o filho moram em Belo Horizonte',
      'O pai mantém renda de aluguel no Brasil',
      'O juiz brasileiro fixa e cobra a pensão',
    ],
    'tabela': {
      'titulo': 'No caso da Juliana',
      'colunas': ['Porta do art. 22', 'Como se abre'],
      'linhas': [
        ['Credor no Brasil', 'Juliana e o filho moram aqui'],
        ['Vínculo do réu', 'Renda do apartamento alugado'],
        ['Resultado', 'Alimentos julgados no Brasil'],
      ],
    },
  },
  'pegadinhas': [
    'Pergunta: pai morando fora só pode ser cobrado alimentos no país dele? Resposta: não. Credor com domicílio ou residência no Brasil pode pedir aqui.',
    'Pergunta: réu sem morar aqui, mas com bens e renda no Brasil, responde por alimentos aqui? Resposta: sim. Vínculos como posse de bens e recebimento de renda abrem a porta.',
    'Pergunta: consumidor no Brasil precisa processar fornecedor estrangeiro fora do país? Resposta: não. Relação de consumo com consumidor domiciliado ou residente aqui é julgada no Brasil.',
    'Pergunta: submissão à jurisdição nacional precisa ser escrita? Resposta: não. Pode ser expressa ou tácita, pelo comportamento das partes.',
    'Pergunta: o art. 22 substitui as hipóteses do art. 21? Resposta: não. Ele acrescenta portas novas, como diz o compete, ainda.',
  ],
  'fonte': 'metodo_leigo_cpc_lote_021_024_2026_12_20',
};
const _loteLocalCpcArt23 = {
  'titulo': 'Imóvel, herança e partilha no Brasil: só juiz brasileiro',
  'ideia_central': 'Compete à autoridade judiciária brasileira, com exclusão de qualquer outra, julgar ações relativas a imóveis no Brasil, inventário e partilha de bens situados aqui e partilha de bens no Brasil em divórcio, separação ou dissolução de união estável.',
  'complemento': 'Exclusão de qualquer outra é a força do art. 23: nessas matérias, nenhum juiz estrangeiro decide no lugar do brasileiro. Imóvel situado no Brasil é discutido aqui. Sucessão hereditária com bens aqui tem confirmação de testamento particular, inventário e partilha no Brasil, mesmo que o autor da herança seja estrangeiro ou more fora. Divórcio, separação judicial ou dissolução de união estável com bens no Brasil também tem a partilha feita aqui, ainda que o titular seja estrangeiro ou domiciliado fora.',
  'explicacao': {
    'titulo': 'Entenda o art. 23: competência exclusiva, sem juiz estrangeiro',
    'resumo': 'Imóvel no Brasil, inventário e partilha de bens aqui e partilha no fim do casamento ou da união: só a autoridade judiciária brasileira.',
    'passos': [
      'Com exclusão de qualquer outra: é competência exclusiva, juiz estrangeiro não substitui o brasileiro.',
      'Imóveis situados no Brasil: ações relativas a esses imóveis são conhecidas aqui.',
      'Sucessão hereditária: confirmação de testamento particular e inventário e partilha de bens situados no Brasil.',
      'Estrangeiro ou morando fora não muda: autor da herança estrangeiro ou domiciliado fora continua com inventário aqui dos bens daqui.',
      'Fim do casamento ou da união: divórcio, separação judicial ou dissolução de união estável partilham os bens do Brasil aqui.',
      'Titular estrangeiro também não muda: a partilha dos bens situados no Brasil é feita pela autoridade brasileira.',
    ],
    'partes': [
      'Art. 23. Compete à autoridade judiciária brasileira, com exclusão de qualquer outra:',
      'I - conhecer de ações relativas a imóveis situados no Brasil;',
      'II - em matéria de sucessão hereditária, proceder à confirmação de testamento particular e ao inventário e à partilha de bens situados no Brasil, ainda que o autor da herança seja de nacionalidade estrangeira ou tenha domicílio fora do território nacional;',
      'III - em divórcio, separação judicial ou dissolução de união estável, proceder à partilha de bens situados no Brasil, ainda que o titular seja de nacionalidade estrangeira ou tenha domicílio fora do território nacional.',
    ],
    'contexto': 'LIVRO II › DA FUNÇÃO JURISDICIONAL › TÍTULO II › DOS LIMITES DA JURISDIÇÃO NACIONAL',
    'termos': [
      'competência exclusiva: só aquele juiz pode decidir, com exclusão de qualquer outro.',
      'sucessão hereditária: a transmissão dos bens de quem morreu para os herdeiros.',
      'inventário e partilha: levantar os bens da herança e dividir entre os herdeiros.',
      'autor da herança: a pessoa que morreu e deixou os bens.',
    ],
    'ramos': [
      {
        'titulo': 'Imóvel aqui',
        'itens': [
          'Ação sobre imóvel no Brasil.',
          'Conhecimento pelo juiz daqui.',
          'Exclusão de qualquer outro.',
        ],
        'nota': 'A terra manda no foro.',
      },
      {
        'titulo': 'Herança aqui',
        'itens': [
          'Testamento particular confirmado aqui.',
          'Inventário e partilha dos bens daqui.',
          'Mesmo com autor estrangeiro.',
        ],
        'nota': 'Bens no Brasil, inventário no Brasil.',
      },
      {
        'titulo': 'Partilha aqui',
        'itens': [
          'Divórcio, separação ou dissolução.',
          'Bens situados no Brasil.',
          'Mesmo com titular de fora.',
        ],
        'nota': 'A divisão dos bens daqui é daqui.',
      },
    ],
    'destaques': [
      'exclusão de qualquer outra',
      'imóveis situados no Brasil',
      'inventário e partilha aqui',
    ],
    'fluxo': [
      'Existe imóvel, herança ou partilha no Brasil',
      'A matéria é das exclusivas do art. 23',
      'Nenhum juiz estrangeiro decide no lugar',
      'A autoridade brasileira julga e partilha',
    ],
    'tabela': {
      'titulo': 'Competência exclusiva do art. 23',
      'colunas': ['Matéria', 'Regra'],
      'linhas': [
        ['Imóvel no Brasil', 'Ação conhecida aqui'],
        ['Sucessão com bens aqui', 'Inventário e partilha aqui'],
        ['Divórcio ou dissolução', 'Partilha dos bens daqui aqui'],
      ],
    },
  },
  'exemplo': {
    'texto': 'Beatriz e o irmão Rafael perderam o pai, que morava no Canadá havia vinte anos, mas mantinha uma casa em Curitiba e uma conta com investimentos no Brasil. Um primo sugeriu fazer todo o inventário no Canadá, onde o pai morava. Beatriz procurou um advogado e soube que a casa e os bens situados no Brasil entram em inventário e partilha perante a autoridade judiciária brasileira, com exclusão de qualquer outra, mesmo o pai tendo domicílio fora do país. O inventário brasileiro levantou a casa de Curitiba, pagou as dívidas e partilhou o restante entre Beatriz e Rafael, sem depender de decisão canadense sobre os bens daqui.',
    'titulo': 'Beatriz faz o inventário da casa de Curitiba',
    'destaques': [
      'pai morava no Canadá',
      'casa em Curitiba',
      'inventário só no Brasil',
    ],
    'fluxo': [
      'O pai morre morando no Canadá',
      'Ele deixa casa e bens no Brasil',
      'O inventário dos bens daqui abre aqui',
      'A partilha entrega a casa aos irmãos',
    ],
    'tabela': {
      'titulo': 'No caso da Beatriz',
      'colunas': ['Fato', 'Consequência'],
      'linhas': [
        ['Pai domiciliado fora', 'Não tira a competência brasileira'],
        ['Casa situada no Brasil', 'Inventário e partilha aqui'],
        ['Juiz estrangeiro', 'Excluído dessa partilha'],
      ],
    },
  },
  'pegadinhas': [
    'Pergunta: juiz estrangeiro pode decidir sobre imóvel situado no Brasil? Resposta: não. É competência exclusiva da autoridade judiciária brasileira.',
    'Pergunta: autor da herança morando fora leva o inventário dos bens do Brasil para fora? Resposta: não. Inventário e partilha de bens situados aqui são feitos aqui.',
    'Pergunta: testamento particular de bens no Brasil é confirmado onde? Resposta: no Brasil, em matéria de sucessão hereditária do inciso II.',
    'Pergunta: divórcio feito fora partilha os bens situados no Brasil? Resposta: a partilha dos bens daqui compete à autoridade brasileira, com exclusão de qualquer outra.',
    'Pergunta: titular estrangeiro muda a partilha dos bens do Brasil? Resposta: não. Ainda que estrangeiro ou domiciliado fora, a partilha dos bens daqui é brasileira.',
  ],
  'fonte': 'metodo_leigo_cpc_lote_021_024_2026_12_20',
};
const _loteLocalCpcArt24 = {
  'titulo': 'Processo lá fora não trava o processo no Brasil',
  'ideia_central': 'A ação proposta perante tribunal estrangeiro não induz litispendência e não obsta a que a autoridade judiciária brasileira conheça da mesma causa e das conexas, ressalvados tratados internacionais e acordos bilaterais em vigor no Brasil.',
  'complemento': 'Litispendência é a mesma causa já pendente em outro juízo, que normalmente trava a segunda ação. Com tribunal estrangeiro, a regra muda: o processo lá fora não induz litispendência aqui e não impede o juiz brasileiro de conhecer da mesma causa e das que lhe são conexas. A ressalva são os tratados internacionais e acordos bilaterais em vigor no Brasil que digam o contrário. E a pendência de causa no Brasil não impede a homologação de sentença estrangeira quando ela for exigida para produzir efeitos aqui.',
  'explicacao': {
    'titulo': 'Entenda o art. 24: dois processos podem andar, um lá e um aqui',
    'resumo': 'Ação em tribunal estrangeiro não induz litispendência nem obsta o juiz brasileiro, salvo tratado ou acordo em contrário.',
    'passos': [
      'Tribunal estrangeiro primeiro: a ação proposta lá fora não induz litispendência no Brasil.',
      'Mesma causa aqui: a autoridade brasileira pode conhecer da mesma causa, mesmo com processo lá fora.',
      'Causas conexas também: as causas ligadas à principal podem ser conhecidas pelo juiz brasileiro.',
      'Ressalva dos tratados: tratados internacionais e acordos bilaterais em vigor no Brasil podem dizer o contrário.',
      'Homologação continua possível: causa pendente no Brasil não impede homologar sentença estrangeira exigida para efeitos aqui.',
      'Sentença estrangeira com efeitos no Brasil: quando a homologação é exigida, ela segue o caminho próprio dela.',
    ],
    'partes': [
      'Art. 24. A ação proposta perante tribunal estrangeiro não induz litispendência e não obsta a que a autoridade judiciária brasileira conheça da mesma causa e das que lhe são conexas, ressalvadas as disposições em contrário de tratados internacionais e acordos bilaterais em vigor no Brasil.',
      'Parágrafo único. A pendência de causa perante a jurisdição brasileira não impede a homologação de sentença judicial estrangeira quando exigida para produzir efeitos no Brasil.',
    ],
    'contexto': 'LIVRO II › DA FUNÇÃO JURISDICIONAL › TÍTULO II › DOS LIMITES DA JURISDIÇÃO NACIONAL',
    'termos': [
      'litispendência: a mesma causa já pendente em outro juízo, que em regra trava a ação repetida.',
      'causas conexas: causas ligadas entre si pelo pedido ou pela causa de pedir.',
      'homologação: o reconhecimento no Brasil de uma sentença estrangeira para ela produzir efeitos aqui.',
      'tratado internacional: acordo entre países, que pode trazer regra diferente para o caso.',
    ],
    'ramos': [
      {
        'titulo': 'Processo lá fora',
        'itens': [
          'Não induz litispendência.',
          'Não obsta o juiz brasileiro.',
          'Mesma causa pode andar aqui.',
        ],
        'nota': 'Lá fora não trava aqui.',
      },
      {
        'titulo': 'Ressalva',
        'itens': [
          'Tratados internacionais.',
          'Acordos bilaterais em vigor.',
          'Disposição em contrário vale.',
        ],
        'nota': 'O tratado pode mudar a regra.',
      },
      {
        'titulo': 'Homologação',
        'itens': [
          'Causa pendente no Brasil.',
          'Não impede homologar sentença de fora.',
          'Quando exigida para efeitos aqui.',
        ],
        'nota': 'Os dois caminhos coexistem.',
      },
    ],
    'destaques': [
      'não induz litispendência',
      'não obsta o juiz brasileiro',
      'ressalva dos tratados',
    ],
    'fluxo': [
      'Uma ação é proposta em tribunal estrangeiro',
      'A mesma causa é proposta no Brasil',
      'Sem tratado em contrário, o juiz daqui conhece',
      'Os dois processos seguem seus caminhos',
    ],
    'tabela': {
      'titulo': 'Processo fora e processo aqui',
      'colunas': ['Situação', 'Efeito'],
      'linhas': [
        ['Ação no tribunal estrangeiro', 'Não induz litispendência aqui'],
        ['Mesma causa no Brasil', 'Juiz brasileiro pode conhecer'],
        ['Tratado em contrário', 'A ressalva pode travar'],
      ],
    },
  },
  'exemplo': {
    'texto': 'Ricardo importa peças para a fábrica dele em Campinas e assinou contrato com um fornecedor estrangeiro, que entregou peças defeituosas e ainda cobrou o preço cheio. O fornecedor entrou primeiro com ação no tribunal do país dele cobrando a fatura. Ricardo, que teve a linha de produção parada por causa das peças, entrou com ação no Brasil pedindo indenização e a declaração de que não devia o valor cobrado. O fornecedor alegou litispendência, dizendo que a causa já estava lá fora. O juiz brasileiro afastou a alegação: ação perante tribunal estrangeiro não induz litispendência nem obsta o conhecimento da mesma causa e das conexas aqui, sem tratado em contrário entre os países, e o processo de Ricardo seguiu no Brasil.',
    'titulo': 'Ricardo processa aqui mesmo com ação lá fora',
    'destaques': [
      'peças defeituosas na fábrica',
      'ação primeiro lá fora',
      'litispendência afastada',
    ],
    'fluxo': [
      'O fornecedor entrega peças defeituosas',
      'Ele processa Ricardo no país dele',
      'Ricardo entra com a ação no Brasil',
      'O juiz brasileiro conhece da causa',
    ],
    'tabela': {
      'titulo': 'No caso do Ricardo',
      'colunas': ['Alegação', 'Resposta do art. 24'],
      'linhas': [
        ['Já tem processo lá fora', 'Não induz litispendência aqui'],
        ['Mesma causa não pode andar', 'Não obsta o juiz brasileiro'],
        ['Sem tratado em contrário', 'Processo daqui segue'],
      ],
    },
  },
  'pegadinhas': [
    'Pergunta: ação em tribunal estrangeiro induz litispendência no Brasil? Resposta: não. O art. 24 diz expressamente que não induz.',
    'Pergunta: processo lá fora impede o juiz brasileiro de conhecer da mesma causa? Resposta: não obsta, nem da mesma causa nem das conexas.',
    'Pergunta: tratado internacional pode mudar essa regra? Resposta: sim. Ficam ressalvadas as disposições em contrário de tratados e acordos bilaterais em vigor.',
    'Pergunta: causa pendente no Brasil impede homologar sentença estrangeira? Resposta: não impede, quando a homologação é exigida para produzir efeitos no Brasil.',
    'Pergunta: litispendência entre dois processos brasileiros segue a mesma regra do art. 24? Resposta: não. O artigo trata de tribunal estrangeiro, dentro do Brasil a litispendência tem regra própria.',
  ],
  'fonte': 'metodo_leigo_cpc_lote_021_024_2026_12_20',
};

/// Lote local CPC arts. 25 a 28 integrado em 2026-12-20 do
/// JSON cpc-lote-025-028, no mesmo padrao dos lotes arts. 5 a 24:
/// produzido local, ainda nao ativado na VPS, vence a linha
/// generica antiga da tabela ate a subida com o codigo de Mason.
const _loteLocalCpcArt25 = {
  'titulo': 'Contrato escolheu foro estrangeiro exclusivo: o Brasil sai da causa',
  'ideia_central': 'Não compete ao juiz brasileiro processar e julgar a ação quando o contrato internacional tem cláusula de eleição de foro exclusivo estrangeiro e o réu argui essa cláusula na contestação.',
  'complemento': 'A cláusula precisa estar em contrato internacional, eleger foro estrangeiro exclusivo e ser arguida pelo réu na contestação. Cumpridos esses requisitos, o juiz brasileiro reconhece que a causa foi combinada para outro país. A regra não vale nas hipóteses de competência internacional exclusiva do Capítulo, como imóvel, inventário e partilha de bens no Brasil. Também se aplicam as exigências do art. 63, parágrafos 1º a 4º, sobre a cláusula de eleição de foro.',
  'explicacao': {
    'titulo': 'Entenda o art. 25: a escolha do foro estrangeiro afasta o juiz brasileiro',
    'resumo': 'Cláusula exclusiva estrangeira em contrato internacional, arguida pelo réu na contestação, retira a causa da autoridade judiciária brasileira.',
    'passos': [
      'Contrato internacional: a relação atravessa fronteiras, como empresa brasileira comprando de fornecedor estrangeiro.',
      'Cláusula de eleição de foro: as partes escrevem onde as brigas do contrato serão julgadas.',
      'Foro exclusivo estrangeiro: o contrato aponta só o tribunal de outro país, sem alternativa brasileira.',
      'Réu argui na contestação: ele precisa levantar a cláusula na defesa, no momento próprio.',
      'Exceção da competência exclusiva: imóvel, herança e partilha de bens no Brasil continuam só com juiz brasileiro.',
      'Regras do art. 63: a cláusula também precisa respeitar os parágrafos 1º a 4º daquele artigo.',
    ],
    'partes': [
      'Art. 25. Não compete à autoridade judiciária brasileira o processamento e o julgamento da ação quando houver cláusula de eleição de foro exclusivo estrangeiro em contrato internacional, arguida pelo réu na contestação.',
      '§ 1º Não se aplica o disposto no caput às hipóteses de competência internacional exclusiva previstas neste Capítulo.',
      '§ 2º Aplica-se à hipótese do caput o art. 63, §§ 1º a 4º.',
    ],
    'contexto': 'LIVRO II › DA FUNÇÃO JURISDICIONAL › TÍTULO II › DOS LIMITES DA JURISDIÇÃO NACIONAL',
    'termos': [
      'foro: o lugar e o tribunal onde a causa deve ser julgada.',
      'cláusula de eleição de foro: a parte do contrato em que as partes escolhem onde processar.',
      'contestação: a defesa apresentada pelo réu no processo.',
      'competência internacional exclusiva: matéria que só o juiz brasileiro pode julgar.',
    ],
    'ramos': [
      {
        'titulo': 'A cláusula',
        'itens': [
          'Contrato internacional.',
          'Foro estrangeiro exclusivo.',
          'Escolha escrita pelas partes.',
        ],
        'nota': 'O combinado aponta para fora.',
      },
      {
        'titulo': 'O momento',
        'itens': [
          'Réu argui a cláusula.',
          'Arguição na contestação.',
          'Sem arguição, a trava não opera igual.',
        ],
        'nota': 'A defesa precisa levantar o ponto.',
      },
      {
        'titulo': 'O limite',
        'itens': [
          'Competência exclusiva fica no Brasil.',
          'Imóvel e partilha daqui não saem.',
          'Art. 63 também se aplica.',
        ],
        'nota': 'Nem toda causa pode ser exportada.',
      },
    ],
    'destaques': [
      'foro exclusivo estrangeiro',
      'réu argui na contestação',
      'competência exclusiva fica',
    ],
    'fluxo': [
      'As partes assinam contrato internacional',
      'O contrato elege foro estrangeiro exclusivo',
      'O réu argui a cláusula na contestação',
      'O juiz brasileiro reconhece a incompetência',
    ],
    'tabela': {
      'titulo': 'Quando o Brasil sai da causa',
      'colunas': [
        'Requisito',
        'Efeito',
      ],
      'linhas': [
        [
          'Cláusula exclusiva estrangeira',
          'Foro combinado fica fora',
        ],
        [
          'Arguição na contestação',
          'Réu levanta a cláusula a tempo',
        ],
        [
          'Competência exclusiva brasileira',
          'Cláusula não afasta o juiz daqui',
        ],
      ],
    },
  },
  'exemplo': {
    'texto': 'Helena dirige uma importadora em São Paulo e assinou contrato internacional com um fornecedor europeu para comprar máquinas, com cláusula expressa de eleição de foro exclusivo em Amsterdã. As máquinas chegaram com defeito e Helena entrou com a ação no Brasil pedindo indenização. O fornecedor apresentou contestação arguindo a cláusula e mostrando que as duas empresas tinham negociado aquela escolha. Como não era matéria de competência internacional exclusiva brasileira, o juiz reconheceu que não competia à autoridade judiciária brasileira processar e julgar a ação, e Helena precisou cobrar no foro estrangeiro escolhido no contrato.',
    'titulo': 'Helena assina foro exclusivo em Amsterdã',
    'destaques': [
      'contrato internacional',
      'foro exclusivo estrangeiro',
      'cláusula arguida na contestação',
    ],
    'fluxo': [
      'Helena compra máquinas de fornecedor europeu',
      'O contrato escolhe Amsterdã como foro exclusivo',
      'Ela processa no Brasil e o réu contesta',
      'O juiz brasileiro afasta a causa daqui',
    ],
    'tabela': {
      'titulo': 'No caso da Helena',
      'colunas': [
        'Fato',
        'Consequência',
      ],
      'linhas': [
        [
          'Cláusula em contrato internacional',
          'Foro estrangeiro escolhido',
        ],
        [
          'Réu argui na contestação',
          'Requisito do art. 25 cumprido',
        ],
        [
          'Sem competência exclusiva',
          'Ação segue no foro escolhido',
        ],
      ],
    },
  },
  'pegadinhas': [
    'Pergunta: qualquer cláusula de foro estrangeiro afasta o juiz brasileiro? Resposta: não. Precisa ser foro exclusivo estrangeiro em contrato internacional e o réu precisa arguir na contestação.',
    'Pergunta: o juiz pode afastar a causa mesmo se o réu não arguir a cláusula? Resposta: o artigo exige a arguição pelo réu na contestação para a regra operar.',
    'Pergunta: cláusula estrangeira tira do Brasil ação sobre imóvel situado aqui? Resposta: não. Nas hipóteses de competência internacional exclusiva, o caput não se aplica.',
    'Pergunta: basta escrever foro estrangeiro de qualquer jeito? Resposta: não. Aplica-se também o art. 63, parágrafos 1º a 4º.',
    'Pergunta: contrato só brasileiro entra no art. 25? Resposta: não. O artigo fala de cláusula em contrato internacional.',
  ],
  'fonte': 'metodo_leigo_cpc_lote_025_028_2026_12_20',
};

const _loteLocalCpcArt26 = {
  'titulo': 'Cooperação entre países com tratado, igualdade e autoridade central',
  'ideia_central': 'A cooperação jurídica internacional é regida por tratado de que o Brasil faz parte e observa devido processo legal, igualdade de tratamento, publicidade, autoridade central e transmissão espontânea de informações.',
  'complemento': 'Sem tratado, a cooperação pode acontecer com base em reciprocidade manifestada por via diplomática, mas reciprocidade não é exigida para homologação de sentença estrangeira. Nenhum ato pode contrariar ou produzir resultado incompatível com as normas fundamentais do Estado brasileiro. Se não houver designação específica, o Ministério da Justiça exerce as funções de autoridade central, que recebe e transmite os pedidos.',
  'explicacao': {
    'titulo': 'Entenda o art. 26: as regras da ponte jurídica entre países',
    'resumo': 'Tratado manda na cooperação, com garantias do devido processo, igualdade, publicidade, autoridade central e limite nas normas fundamentais brasileiras.',
    'passos': [
      'Tratado como base: a cooperação segue o tratado internacional de que o Brasil faz parte.',
      'Devido processo no Estado requerente: o pedido precisa respeitar as garantias de quem pede e de quem é atingido.',
      'Igualdade de tratamento: nacionais e estrangeiros, residentes ou não, acessam a justiça em igualdade, com assistência aos necessitados.',
      'Publicidade com sigilo protegido: o processo é público, salvo sigilo previsto na lei brasileira ou na do Estado requerente.',
      'Autoridade central e informações: existe canal oficial para receber e transmitir pedidos, inclusive com transmissão espontânea de informações.',
      'Sem tratado, reciprocidade diplomática: a cooperação pode se apoiar em reciprocidade, sem exigi-la para homologar sentença estrangeira e sem ferir normas fundamentais brasileiras.',
    ],
    'partes': [
      'Art. 26. A cooperação jurídica internacional será regida por tratado de que o Brasil faz parte e observará:',
      'I - o respeito às garantias do devido processo legal no Estado requerente;',
      'II - a igualdade de tratamento entre nacionais e estrangeiros, residentes ou não no Brasil, em relação ao acesso à justiça e à tramitação dos processos, assegurando-se assistência judiciária aos necessitados;',
      'III - a publicidade processual, exceto nas hipóteses de sigilo previstas na legislação brasileira ou na do Estado requerente;',
      'IV - a existência de autoridade central para recepção e transmissão dos pedidos de cooperação;',
      'V - a espontaneidade na transmissão de informações a autoridades estrangeiras.',
      '§ 1º Na ausência de tratado, a cooperação jurídica internacional poderá realizar-se com base em reciprocidade, manifestada por via diplomática.',
      '§ 2º Não se exigirá a reciprocidade referida no § 1º para homologação de sentença estrangeira.',
      '§ 3º Na cooperação jurídica internacional não será admitida a prática de atos que contrariem ou que produzam resultados incompatíveis com as normas fundamentais que regem o Estado brasileiro.',
      '§ 4º O Ministério da Justiça exercerá as funções de autoridade central na ausência de designação específica.',
    ],
    'contexto': 'LIVRO II › DA FUNÇÃO JURISDICIONAL › TÍTULO II › CAPÍTULO II › DA COOPERAÇÃO INTERNACIONAL › SEÇÃO I › DISPOSIÇÕES GERAIS',
    'termos': [
      'Estado requerente: o país que pede a cooperação.',
      'autoridade central: o órgão oficial que recebe e transmite os pedidos entre países.',
      'reciprocidade: cooperar porque o outro país também coopera em situação parecida.',
      'homologação: reconhecimento de sentença estrangeira para produzir efeitos no Brasil.',
    ],
    'ramos': [
      {
        'titulo': 'As garantias',
        'itens': [
          'Devido processo legal.',
          'Igualdade de tratamento.',
          'Assistência aos necessitados.',
        ],
        'nota': 'Cooperar não atropela direitos.',
      },
      {
        'titulo': 'O canal',
        'itens': [
          'Autoridade central recebe.',
          'Autoridade central transmite.',
          'Informações podem ir espontaneamente.',
        ],
        'nota': 'Pedido tem caminho oficial.',
      },
      {
        'titulo': 'Os limites',
        'itens': [
          'Sem tratado, reciprocidade diplomática.',
          'Homologação dispensa reciprocidade.',
          'Normas fundamentais brasileiras travam o ato.',
        ],
        'nota': 'A ponte tem regras e fronteira.',
      },
    ],
    'destaques': [
      'tratado rege a cooperação',
      'igualdade de tratamento',
      'autoridade central',
    ],
    'fluxo': [
      'Um país precisa de ajuda jurídica do Brasil',
      'O tratado ou a reciprocidade abre o caminho',
      'A autoridade central recebe e transmite o pedido',
      'O ato acontece com garantias e limites',
    ],
    'tabela': {
      'titulo': 'As bases do art. 26',
      'colunas': [
        'Base',
        'Como funciona',
      ],
      'linhas': [
        [
          'Com tratado',
          'O tratado de que o Brasil faz parte rege',
        ],
        [
          'Sem tratado',
          'Reciprocidade por via diplomática',
        ],
        [
          'Sem autoridade designada',
          'Ministério da Justiça exerce a função',
        ],
      ],
    },
  },
  'exemplo': {
    'texto': 'Paulo é brasileiro e responde a um processo no exterior em que uma testemunha importante mora no Brasil. A autoridade estrangeira enviou pedido de cooperação para ouvir essa testemunha, e o pedido chegou pela autoridade central brasileira. Paulo, que não tinha dinheiro para advogado no Brasil, recebeu assistência judiciária e foi tratado em igualdade com um estrangeiro na mesma situação. A audiência respeitou o devido processo e a publicidade cabível, sem expor dado protegido por sigilo. A cooperação andou pelo canal oficial, exatamente como o art. 26 organiza a ponte entre os países.',
    'titulo': 'Paulo recebe assistência na cooperação',
    'destaques': [
      'testemunha mora no Brasil',
      'pedido pela autoridade central',
      'assistência judiciária garantida',
    ],
    'fluxo': [
      'O processo estrangeiro precisa de testemunha aqui',
      'O pedido chega pela autoridade central',
      'Paulo recebe assistência e igualdade',
      'A testemunha é ouvida com garantias',
    ],
    'tabela': {
      'titulo': 'No caso do Paulo',
      'colunas': [
        'Garantia',
        'Onde aparece',
      ],
      'linhas': [
        [
          'Autoridade central',
          'Recebe e transmite o pedido',
        ],
        [
          'Igualdade',
          'Brasileiro e estrangeiro no mesmo acesso',
        ],
        [
          'Assistência judiciária',
          'Paulo necessitado não fica sem defesa',
        ],
      ],
    },
  },
  'pegadinhas': [
    'Pergunta: cooperação internacional só existe com tratado? Resposta: não. Sem tratado, pode se basear em reciprocidade manifestada por via diplomática.',
    'Pergunta: homologação de sentença estrangeira exige reciprocidade? Resposta: não. O parágrafo 2º dispensa essa exigência.',
    'Pergunta: estrangeiro não residente pode ser tratado pior no acesso à justiça? Resposta: não. O artigo manda igualdade entre nacionais e estrangeiros, residentes ou não.',
    'Pergunta: publicidade da cooperação é absoluta? Resposta: não. Há exceção para sigilo previsto na lei brasileira ou na do Estado requerente.',
    'Pergunta: quem é a autoridade central se ninguém foi designado? Resposta: o Ministério da Justiça exerce as funções na ausência de designação específica.',
  ],
  'fonte': 'metodo_leigo_cpc_lote_025_028_2026_12_20',
};

const _loteLocalCpcArt27 = {
  'titulo': 'Citar, provar, homologar e socorrer: o objeto da cooperação',
  'ideia_central': 'A cooperação jurídica internacional tem por objeto citação, intimação e notificação, colheita de provas e informações, homologação e cumprimento de decisão, medida de urgência, assistência jurídica e outra medida não proibida pela lei brasileira.',
  'complemento': 'A lista mostra para que a ponte entre países serve. Ela alcança atos judiciais e extrajudiciais de comunicação, busca de prova e informação, decisão estrangeira que precisa valer e ser cumprida, urgência que não pode esperar, assistência jurídica internacional e qualquer outra medida judicial ou extrajudicial que a lei brasileira não proíba.',
  'explicacao': {
    'titulo': 'Entenda o art. 27: para que serve a cooperação internacional',
    'resumo': 'Citação, prova, homologação, urgência, assistência e outra medida não proibida pela lei brasileira são os objetos da cooperação.',
    'passos': [
      'Citação, intimação e notificação: avisar oficialmente a pessoa no outro país, em ato judicial ou extrajudicial.',
      'Colheita de provas: ouvir testemunha, juntar documento e obter informações para o processo estrangeiro ou brasileiro.',
      'Homologação e cumprimento de decisão: fazer a decisão estrangeira valer e ser executada no Brasil.',
      'Medida judicial de urgência: conceder proteção rápida quando esperar causaria dano difícil de reparar.',
      'Assistência jurídica internacional: apoiar juridicamente quem precisa dentro da cooperação entre países.',
      'Outra medida não proibida: qualquer medida judicial ou extrajudicial que a lei brasileira não proíba também pode ser objeto.',
    ],
    'partes': [
      'Art. 27. A cooperação jurídica internacional terá por objeto:',
      'I - citação, intimação e notificação judicial e extrajudicial;',
      'II - colheita de provas e obtenção de informações;',
      'III - homologação e cumprimento de decisão;',
      'IV - concessão de medida judicial de urgência;',
      'V - assistência jurídica internacional;',
      'VI - qualquer outra medida judicial ou extrajudicial não proibida pela lei brasileira.',
    ],
    'contexto': 'LIVRO II › DA FUNÇÃO JURISDICIONAL › TÍTULO II › CAPÍTULO II › DA COOPERAÇÃO INTERNACIONAL › SEÇÃO I › DISPOSIÇÕES GERAIS',
    'termos': [
      'citação: o chamado oficial para a pessoa entrar no processo e se defender.',
      'colheita de provas: produzir e reunir prova, como ouvir testemunha e obter documento.',
      'medida de urgência: proteção rápida do juiz antes da decisão final.',
      'assistência jurídica internacional: apoio jurídico prestado na cooperação entre países.',
    ],
    'ramos': [
      {
        'titulo': 'Comunicar e provar',
        'itens': [
          'Citação e intimação.',
          'Notificação judicial e extrajudicial.',
          'Provas e informações.',
        ],
        'nota': 'A pessoa é avisada e a prova anda.',
      },
      {
        'titulo': 'Decidir e cumprir',
        'itens': [
          'Homologação de decisão.',
          'Cumprimento no Brasil.',
          'Medida de urgência.',
        ],
        'nota': 'Decisão de fora ganha efeito aqui.',
      },
      {
        'titulo': 'Apoiar e completar',
        'itens': [
          'Assistência jurídica internacional.',
          'Outra medida cabível.',
          'Nada proibido pela lei brasileira.',
        ],
        'nota': 'A lista fecha sem abrir para o proibido.',
      },
    ],
    'destaques': [
      'citação e intimação',
      'colheita de provas',
      'medida de urgência',
    ],
    'fluxo': [
      'Surge uma necessidade em outro país',
      'O pedido entra na cooperação internacional',
      'A medida é citada, provada ou homologada',
      'O processo estrangeiro ou brasileiro avança',
    ],
    'tabela': {
      'titulo': 'Os objetos do art. 27',
      'colunas': [
        'Objeto',
        'Exemplo',
      ],
      'linhas': [
        [
          'Comunicação',
          'Citar pessoa que mora no Brasil',
        ],
        [
          'Prova',
          'Ouvir testemunha e obter informação',
        ],
        [
          'Decisão e urgência',
          'Homologar decisão e proteger bem',
        ],
      ],
    },
  },
  'exemplo': {
    'texto': 'Lívia mora em Recife e foi citada para responder a um processo que corre no exterior sobre uma sociedade que ela tinha com um sócio estrangeiro. A citação chegou por cooperação jurídica internacional, com o envelope oficial entregue na casa dela. Depois, o juiz estrangeiro pediu a colheita de prova de um contador que também mora no Brasil e a obtenção de extratos da sociedade. Lívia conseguiu se defender sabendo do processo desde o início, e a prova produzida aqui foi transmitida pelo canal da cooperação, nos objetos dos incisos I e II do art. 27.',
    'titulo': 'Lívia é citada em Recife para processo de fora',
    'destaques': [
      'citação por cooperação',
      'contador ouvido no Brasil',
      'defesa desde o início',
    ],
    'fluxo': [
      'O processo corre no exterior',
      'Lívia é citada em Recife pela cooperação',
      'O contador presta prova no Brasil',
      'A prova é transmitida ao juiz estrangeiro',
    ],
    'tabela': {
      'titulo': 'No caso da Lívia',
      'colunas': [
        'Objeto',
        'Como aparece',
      ],
      'linhas': [
        [
          'Citação',
          'Envelope oficial entregue em casa',
        ],
        [
          'Colheita de provas',
          'Contador ouvido no Brasil',
        ],
        [
          'Informações',
          'Extratos obtidos e transmitidos',
        ],
      ],
    },
  },
  'pegadinhas': [
    'Pergunta: cooperação internacional serve só para citação? Resposta: não. Ela também alcança prova, homologação, urgência, assistência e outra medida não proibida.',
    'Pergunta: notificação extrajudicial entra no objeto? Resposta: sim. O inciso I fala de citação, intimação e notificação judicial e extrajudicial.',
    'Pergunta: decisão estrangeira pode ser homologada e cumprida pela cooperação? Resposta: sim. Homologação e cumprimento de decisão estão no inciso III.',
    'Pergunta: medida urgente precisa esperar o fim do processo estrangeiro? Resposta: não. Concessão de medida judicial de urgência é objeto próprio do inciso IV.',
    'Pergunta: qualquer medida imaginável entra no inciso VI? Resposta: não. Só medida judicial ou extrajudicial não proibida pela lei brasileira.',
  ],
  'fonte': 'metodo_leigo_cpc_lote_025_028_2026_12_20',
};

const _loteLocalCpcArt28 = {
  'titulo': 'Auxílio direto: ajuda sem decisão estrangeira para homologar',
  'ideia_central': 'Cabe auxílio direto quando a medida não decorre diretamente de decisão de autoridade jurisdicional estrangeira a ser submetida a juízo de delibação no Brasil.',
  'complemento': 'Delibação é o exame que o Brasil faz de uma decisão estrangeira antes de ela produzir efeitos aqui, como na homologação. Se a medida pedida não nasce diretamente de uma decisão judicial estrangeira desse tipo, o caminho é o auxílio direto: a autoridade brasileira ajuda de forma direta, sem transformar o pedido em julgamento sobre uma sentença de fora. Localizar pessoa, obter informação e praticar ato de cooperação sem decisão estrangeira a homologar são o terreno típico do auxílio direto.',
  'explicacao': {
    'titulo': 'Entenda o art. 28: quando a ajuda é direta, sem delibação',
    'resumo': 'Sem decisão jurisdicional estrangeira para passar pelo juízo de delibação no Brasil, a medida segue por auxílio direto.',
    'passos': [
      'Medida pedida por outro país: localizar pessoa, obter informação ou praticar ato de cooperação no Brasil.',
      'Sem decisão judicial estrangeira direta: o pedido não nasce de sentença ou decisão de juiz de fora.',
      'Sem juízo de delibação: não há decisão estrangeira para o Brasil examinar e homologar antes.',
      'Auxílio direto é o caminho: a autoridade brasileira coopera diretamente na medida pedida.',
      'Com decisão estrangeira a homologar, muda a via: sentença de fora que precisa valer aqui segue homologação, não auxílio direto.',
      'A pergunta que decide a via: a medida decorre diretamente de decisão jurisdicional estrangeira submetida a delibação? Se não, auxílio direto.',
    ],
    'partes': [
      'Art. 28. Cabe auxílio direto quando a medida não decorrer diretamente de decisão de autoridade jurisdicional estrangeira a ser submetida a juízo de delibação no Brasil.',
    ],
    'contexto': 'LIVRO II › DA FUNÇÃO JURISDICIONAL › TÍTULO II › CAPÍTULO II › DA COOPERAÇÃO INTERNACIONAL › SEÇÃO II › DO AUXÍLIO DIRETO',
    'termos': [
      'auxílio direto: cooperação prestada diretamente, sem homologar decisão estrangeira.',
      'delibação: exame da decisão estrangeira para ela produzir efeitos no Brasil.',
      'autoridade jurisdicional estrangeira: o juiz ou tribunal do outro país.',
      'medida: o ato concreto pedido na cooperação, como localizar pessoa ou obter informação.',
    ],
    'ramos': [
      {
        'titulo': 'O pedido',
        'itens': [
          'Medida de cooperação.',
          'Ajuda pedida ao Brasil.',
          'Ato concreto a praticar aqui.',
        ],
        'nota': 'O pedido é de ajuda, não de sentença.',
      },
      {
        'titulo': 'O que não existe',
        'itens': [
          'Sem decisão judicial estrangeira direta.',
          'Sem sentença para homologar.',
          'Sem juízo de delibação.',
        ],
        'nota': 'Falta a peça que exigiria homologação.',
      },
      {
        'titulo': 'O caminho',
        'itens': [
          'Auxílio direto cabe.',
          'Autoridade brasileira ajuda.',
          'Cooperação anda sem delibação.',
        ],
        'nota': 'Direto porque não há decisão a examinar.',
      },
    ],
    'destaques': [
      'auxílio direto',
      'sem decisão estrangeira',
      'sem juízo de delibação',
    ],
    'fluxo': [
      'Um país pede ajuda ao Brasil',
      'A medida não nasce de decisão judicial estrangeira',
      'Não há sentença para passar por delibação',
      'O Brasil coopera por auxílio direto',
    ],
    'tabela': {
      'titulo': 'Auxílio direto ou homologação',
      'colunas': [
        'Situação',
        'Via',
      ],
      'linhas': [
        [
          'Localizar testemunha no Brasil',
          'Auxílio direto',
        ],
        [
          'Obter informação sem sentença de fora',
          'Auxílio direto',
        ],
        [
          'Fazer sentença estrangeira valer aqui',
          'Homologação, com delibação',
        ],
      ],
    },
  },
  'exemplo': {
    'texto': 'Uma autoridade estrangeira investigava um desvio e precisava localizar uma testemunha que tinha se mudado para o Brasil, além de confirmar o endereço atual dela. Não havia sentença nem decisão de juiz estrangeiro para produzir efeitos aqui, só um pedido de ajuda para encontrar a pessoa e obter informações. O pedido seguiu por auxílio direto: a autoridade brasileira localizou a testemunha, confirmou o endereço e transmitiu as informações pelo canal da cooperação, sem juízo de delibação, porque nenhuma decisão jurisdicional estrangeira precisava ser homologada.',
    'titulo': 'Testemunha localizada por auxílio direto',
    'destaques': [
      'testemunha mudou para o Brasil',
      'endereço confirmado aqui',
      'sem sentença para homologar',
    ],
    'fluxo': [
      'A investigação estrangeira perde a testemunha',
      'O pedido de ajuda chega ao Brasil',
      'A autoridade brasileira localiza a pessoa',
      'As informações voltam pelo canal oficial',
    ],
    'tabela': {
      'titulo': 'No caso da testemunha',
      'colunas': [
        'Elemento',
        'Consequência',
      ],
      'linhas': [
        [
          'Sem decisão judicial estrangeira',
          'Nada para homologar',
        ],
        [
          'Sem juízo de delibação',
          'Via direta aberta',
        ],
        [
          'Medida de localização',
          'Auxílio direto do art. 28',
        ],
      ],
    },
  },
  'pegadinhas': [
    'Pergunta: auxílio direto serve para fazer sentença estrangeira valer no Brasil? Resposta: não. Sentença estrangeira que precisa produzir efeitos aqui segue homologação, com delibação.',
    'Pergunta: o que é juízo de delibação? Resposta: o exame da decisão estrangeira antes de ela produzir efeitos no Brasil.',
    'Pergunta: localizar testemunha no Brasil sem decisão judicial estrangeira cabe em auxílio direto? Resposta: sim. A medida não decorre diretamente de decisão a ser submetida a delibação.',
    'Pergunta: basta o pedido vir de outro país para ser auxílio direto? Resposta: não. O critério é a medida não decorrer diretamente de decisão jurisdicional estrangeira a delibar.',
    'Pergunta: auxílio direto dispensa qualquer regra da cooperação? Resposta: não. Ele é uma via da cooperação internacional e segue as regras dela.',
  ],
  'fonte': 'metodo_leigo_cpc_lote_025_028_2026_12_20',
};

ConteudoEstudoArtigo? conteudoPilotoLocalArtigo(
  String leiSlug,
  String artigoNumero,
) {
  if (leiSlug.trim().toLowerCase() != 'cpc') return null;
  final piloto = switch (chaveNumeroArtigoEstudo(artigoNumero)) {
    '1' => _pilotoLocalCpcArt1,
    '2' => _pilotoLocalCpcArt2,
    '3' => _pilotoLocalCpcArt3,
    '4' => _pilotoLocalCpcArt4,
    '5' => _loteLocalCpcArt5,
    '6' => _loteLocalCpcArt6,
    '7' => _loteLocalCpcArt7,
    '8' => _loteLocalCpcArt8,
    '9' => _loteLocalCpcArt9,
    '10' => _loteLocalCpcArt10,
    '11' => _loteLocalCpcArt11,
    '12' => _loteLocalCpcArt12,
    '13' => _loteLocalCpcArt13,
    '14' => _loteLocalCpcArt14,
    '15' => _loteLocalCpcArt15,
    '16' => _loteLocalCpcArt16,
    '17' => _loteLocalCpcArt17,
    '18' => _loteLocalCpcArt18,
    '19' => _loteLocalCpcArt19,
    '20' => _loteLocalCpcArt20,
    '21' => _loteLocalCpcArt21,
    '22' => _loteLocalCpcArt22,
    '23' => _loteLocalCpcArt23,
    '24' => _loteLocalCpcArt24,
    '25' => _loteLocalCpcArt25,
    '26' => _loteLocalCpcArt26,
    '27' => _loteLocalCpcArt27,
    '28' => _loteLocalCpcArt28,
    _ => null,
  };
  if (piloto == null) return null;
  return ConteudoEstudoArtigo.deMapa(Map<String, dynamic>.from(piloto));
}



/// Busca a linha real do artigo em artigo_estudo_conteudo,
/// arquitetura de Mason em 2026-12-21: texto no Supabase,
/// imagem e audio no R2, nada pesado na build. O JSON local
/// de assets/estudo saiu do pacote e nao vence mais a tabela.
///
/// Ordem honesta: memoria da sessao, cache local do aparelho
/// com atualizacao em segundo plano, e Supabase na primeira
/// abertura. Sem login, sem chave publica, sem rede e sem
/// cache, devolve nulo e a folha mostra aviso honesto, nunca
/// texto generico fingindo conteudo do artigo. A leitura da
/// tabela e somente para pessoa logada, como manda a policy.
Future<ConteudoEstudoArtigo?> buscarConteudoEstudoArtigo({
  required String leiSlug,
  required String artigoNumero,
  bool ehAdct = false,
}) async {
  final slug = leiSlug.trim().toLowerCase();
  final piloto = conteudoPilotoLocalArtigo(slug, artigoNumero);
  if (piloto != null) return piloto;
  final chaveNumero = chaveNumeroArtigoEstudo(artigoNumero, ehAdct: ehAdct);
  if (slug.isEmpty || chaveNumero.isEmpty) return null;
  final chaveCache = '$slug|$chaveNumero';
  final emMemoria = _cacheConteudoEstudo[chaveCache];
  if (emMemoria != null) return emMemoria;
  return _buscasConteudoEstudo.putIfAbsent(chaveCache, () async {
    try {
      final doAparelho = await CacheConteudoRemoto.lerJsonCache(
        'artigo_estudo_conteudo/$slug/$chaveNumero',
      );
      if (doAparelho is Map) {
        final conteudo = ConteudoEstudoArtigo.deMapa(
          Map<String, dynamic>.from(doAparelho),
        );
        if (conteudo.temConteudo) {
          _cacheConteudoEstudo[chaveCache] = conteudo;
          // Atualiza para a proxima abertura sem segurar esta.
          unawaited(_atualizarConteudoEstudoArtigo(slug, chaveNumero));
          return conteudo;
        }
      }
      return await _atualizarConteudoEstudoArtigo(slug, chaveNumero);
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'artigo_estudo_conteudo');
      return null;
    } finally {
      _buscasConteudoEstudo.remove(chaveCache);
    }
  });
}

Future<ConteudoEstudoArtigo?> _atualizarConteudoEstudoArtigo(
  String slug,
  String chaveNumero,
) async {
  try {
    if (supabaseAnonKey.isEmpty) return null;
    if (Supabase.instance.client.auth.currentUser == null) return null;
    // select aberto de proposito: imagem_url, audio_url e
    // grifo_pronto entram na linha sem quebrar build antiga
    // quando a coluna ainda nao existe na VPS.
    final linha = await Supabase.instance.client
        .from('artigo_estudo_conteudo')
        .select()
        .eq('lei_slug', slug)
        .eq('artigo_numero', chaveNumero)
        .eq('ativo', true)
        .maybeSingle()
        .timeout(const Duration(seconds: 8));
    if (linha == null) return null;
    final mapa = Map<String, dynamic>.from(linha);
    final conteudo = ConteudoEstudoArtigo.deMapa(mapa);
    if (!conteudo.temConteudo) return null;
    _cacheConteudoEstudo['$slug|$chaveNumero'] = conteudo;
    await CacheConteudoRemoto.gravarJsonCache(
      'artigo_estudo_conteudo/$slug/$chaveNumero',
      mapa,
    );
    return conteudo;
  } catch (erro, stack) {
    registrarErroEstudos(erro, stack, 'artigo_estudo_conteudo');
    return null;
  }
}

/// Imagem propria do artigo nos mapas mentais, quando o lote da
/// lei ja foi gerado, cp, cc, cpc, eoab e ei. E a mesma imagem
/// do mapa mental na Cena do Exemplo e no personagem do
/// Entenda, correcao de Mason em 2026-12-20 as 15:43. Sem lote,
/// volta vazio e a tela mostra aviso honesto no quadro branco,
/// nunca capa da lei, personagem pixelada generica nem imagem
/// de outro artigo fingindo ser a cena dele.
/// URL da cena no R2. Nome antigo mantido, agora URL com
/// cache local na exibicao e nao asset empacotado.
String assetImagemArtigoEstudo(String leiSlug, String artigoNumero) {
  final slug = leiSlug.trim().toLowerCase();
  final chave = chaveNumeroArtigoEstudo(artigoNumero);
  const leisComImagemPropria = {'cp', 'cc', 'cpc', 'eoab', 'ei'};
  if (slug == 'cp' && chave == '1') {
    return urlR2Conteudo(
      'mapas/personagem-codigo-penal-art1-legalidade.jpg',
    );
  }
  if (slug == 'cp' && chave == '2') {
    return urlR2Conteudo('mapas/personagem-codigo-penal-art2-tempo.jpg');
  }
  if (leisComImagemPropria.contains(slug) &&
      RegExp(r'^[0-9]+(?:-[a-z]+)*$').hasMatch(chave)) {
    return urlR2Conteudo('mapas/$slug/personagem-$slug-art-$chave.jpg');
  }
  return '';
}

/// Abas Ideia, Entenda, Exemplo e Pegadinhas com o conteudo real
/// da tabela, no formato aprovado anterior, restaurado em
/// 2026-12-20 depois dos prints de Mason: Ideia no card vermelho
/// com brilho animado varrendo o painel, Entenda na folha igual
/// ao mapa mental com personagem, ramos e espinha, Exemplo na
/// mesma folha com a Cena do Exemplo e a imagem da pessoa, e
/// Pegadinhas no cabecalho com cards do padrao anterior. Trocar
/// a fonte do conteudo nunca troca a apresentacao aprovada.
class ConteudoEstudoArtigoView extends StatelessWidget {
  const ConteudoEstudoArtigoView({
    super.key,
    required this.conteudo,
    required this.aba,
    required this.fonte,
    this.leiSlug = '',
    this.leiNome = '',
    this.artigoNumero = '',
    this.ehAdct = false,
  });

  final ConteudoEstudoArtigo conteudo;
  final String aba;
  final double fonte;
  final String leiSlug;
  final String leiNome;
  final String artigoNumero;
  final bool ehAdct;

  String get _chave => chaveNumeroArtigoEstudo(artigoNumero, ehAdct: ehAdct);

  String get _identificador => '${leiSlug.trim().toLowerCase()}-art$_chave';

  String get _rotuloArtigo {
    final numero = artigoNumero.trim();
    if (ehAdct) return 'ADCT, Art. $numero';
    return numero.toLowerCase().startsWith('art') ? numero : 'Art. $numero';
  }

  String get _selo {
    if (ehAdct) return 'ADCT';
    final numero = _chave;
    return numero.isEmpty ? '' : numero.toUpperCase();
  }

  int get _numeroInteiro =>
      int.tryParse(RegExp(r'^[0-9]+').firstMatch(_chave)?.group(0) ?? '') ?? 0;

  String get _assetImagem => conteudo.imagemUrl.isNotEmpty
      ? conteudo.imagemUrl
      : assetImagemArtigoEstudo(leiSlug, artigoNumero);

  @override
  Widget build(BuildContext context) {
    final tamanho = fonte.clamp(15.0, 20.0).toDouble();
    return switch (aba) {
      'Ideia' => _IdeiaEstudo(
        conteudo: conteudo,
        fonte: tamanho,
        identificador: _identificador,
      ),
      'Entenda' => _EntendaEstudo(
        conteudo: conteudo,
        fonte: tamanho,
        leiNome: leiNome,
        rotuloArtigo: _rotuloArtigo,
        selo: _selo,
        numero: _numeroInteiro,
        assetImagem: _assetImagem,
        identificador: _identificador,
      ),
      'Exemplo' => _ExemploEstudo(
        conteudo: conteudo,
        fonte: tamanho,
        leiNome: leiNome,
        rotuloArtigo: _rotuloArtigo,
        selo: _selo,
        numero: _numeroInteiro,
        assetImagem: _assetImagem,
        identificador: _identificador,
      ),
      'Pegadinhas' => _PegadinhasEstudo(conteudo: conteudo, fonte: tamanho),
      _ => const SizedBox.shrink(),
    };
  }
}

/// Aviso honesto enquanto busca ou quando nao ha linha na
/// tabela. Nunca mostra frase generica como se fosse a ideia,
/// o exemplo ou a pegadinha do artigo.
class AvisoConteudoEstudoArtigo extends StatelessWidget {
  const AvisoConteudoEstudoArtigo({
    super.key,
    required this.aba,
    required this.carregando,
    required this.fonte,
  });

  final String aba;
  final bool carregando;
  final double fonte;

  @override
  Widget build(BuildContext context) {
    final tamanho = fonte.clamp(15.0, 20.0).toDouble();
    return Column(
      key: Key('aviso-conteudo-estudo-$aba'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          aba,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: corPrincipal,
          ),
        ),
        const SizedBox(height: 16),
        if (carregando) ...[
          const SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(
              strokeWidth: 2.4,
              color: corPrincipal,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Buscando o conteúdo deste artigo.',
            style: TextStyle(
              fontSize: tamanho,
              fontWeight: FontWeight.w400,
              height: 1.5,
              color: Colors.white,
            ),
          ),
        ] else
          Text(
            'Conteúdo de estudo ainda não cadastrado para este artigo. '
            'O texto completo está na aba Artigo.',
            style: TextStyle(
              fontSize: tamanho,
              fontWeight: FontWeight.w400,
              height: 1.5,
              color: Colors.white,
            ),
          ),
      ],
    );
  }
}

/// Ideia no card vermelho aprovado, com o brilho animado do
/// painel varrendo atras do conteudo, restaurado em 2026-12-20.
/// O BrilhoAmbiente e o mesmo do card do piloto e do Inicio,
/// para em reducao de movimento e nao pisca forte.
class _IdeiaEstudo extends StatelessWidget {
  const _IdeiaEstudo({
    required this.conteudo,
    required this.fonte,
    required this.identificador,
  });
  final ConteudoEstudoArtigo conteudo;
  final double fonte;
  final String identificador;

  @override
  Widget build(BuildContext context) {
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
      key: const Key('ideia-conteudo-estudo-tabela'),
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
            child: BrilhoAmbiente(
              key: Key('ideia-brilho-painel-$identificador'),
            ),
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
                    const Expanded(
                      child: Text(
                        'IDEIA CENTRAL',
                        style: TextStyle(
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
                  conteudo.ideiaCentral,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: tamanhoFrase,
                    height: 1.42,
                    fontWeight: FontWeight.w400,
                  ),
                ),
                if (conteudo.complemento.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  SelectableText(
                    conteudo.complemento,
                    style: TextStyle(
                      color: const Color(0xFFD7DAE0),
                      fontSize: tamanhoComplemento,
                      fontWeight: FontWeight.w400,
                      height: 1.55,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Entenda na folha igual ao mapa mental aprovado, personagem,
/// titulo central, resumo, ramos na espinha pontilhada, com o
/// conteudo real da tabela nos ramos.
class _EntendaEstudo extends StatelessWidget {
  const _EntendaEstudo({
    required this.conteudo,
    required this.fonte,
    required this.leiNome,
    required this.rotuloArtigo,
    required this.selo,
    required this.numero,
    required this.assetImagem,
    required this.identificador,
  });
  final ConteudoEstudoArtigo conteudo;
  final double fonte;
  final String leiNome;
  final String rotuloArtigo;
  final String selo;
  final int numero;
  final String assetImagem;
  final String identificador;

  @override
  Widget build(BuildContext context) {
    final titulo = conteudo.explicacaoTitulo.isNotEmpty
        ? conteudo.explicacaoTitulo
        : conteudo.titulo;
    // Regra 297: resumo do topo nao repete o complemento do
    // ramo Central. Sem resumo proprio, topo fica sem resumo.
    final resumo =
        conteudo.explicacaoResumo.isNotEmpty &&
            conteudo.explicacaoResumo != conteudo.complemento
        ? conteudo.explicacaoResumo
        : '';
    return FolhaMapaArtigoCp(
      numero: numero,
      formato: 'Entenda',
      tituloCentral: titulo.isEmpty ? rotuloArtigo : titulo,
      resumoCentral: resumo,
      fonte: fonte,
      leiNome: leiNome,
      rotuloArtigo: rotuloArtigo,
      seloTexto: selo,
      assetPersonagem: assetImagem,
      identificador: identificador,
      ramos: [
        RamoFolhaMapaArtigoCp(
          titulo: 'Central',
          palavraChave: conteudo.ideiaCentral,
          resumo: conteudo.complemento,
          icone: Icons.hub_outlined,
          destaques: conteudo.destaques,
        ),
        if (conteudo.explicacaoContexto.isNotEmpty)
          RamoFolhaMapaArtigoCp(
            titulo: 'Contexto',
            palavraChave: 'Onde este artigo mora',
            resumo: conteudo.explicacaoContexto,
            icone: Icons.menu_book_outlined,
          ),
        if (conteudo.passos.isNotEmpty)
          RamoFolhaMapaArtigoCp(
            titulo: 'Passo a passo',
            palavraChave: 'A ordem de conferir o caso',
            resumo: 'Sem pular etapa, do fato ate a consequencia.',
            icone: Icons.route_outlined,
            itens: conteudo.passos,
            fluxo: conteudo.fluxo,
          ),
        if (conteudo.tabela != null)
          RamoFolhaMapaArtigoCp(
            titulo: 'Tabela rápida',
            palavraChave: conteudo.tabela!.titulo,
            resumo: '',
            icone: Icons.table_chart_outlined,
            tabela: conteudo.tabela,
          ),
        for (final ramo in conteudo.ramos)
          RamoFolhaMapaArtigoCp(
            titulo: ramo.titulo,
            palavraChave: ramo.itens.isEmpty ? '' : ramo.itens.first,
            resumo: ramo.nota,
            itens: ramo.itens.length <= 1 ? const [] : ramo.itens.sublist(1),
          ),
        if (conteudo.partes.isNotEmpty)
          RamoFolhaMapaArtigoCp(
            titulo: 'Partes do artigo',
            palavraChave: 'Cada parte no seu papel',
            resumo: '',
            icone: Icons.account_tree_outlined,
            itens: conteudo.partes,
          ),
        if (conteudo.termos.isNotEmpty)
          RamoFolhaMapaArtigoCp(
            titulo: 'Palavras do artigo',
            palavraChave: 'Sem juridiquês',
            resumo: 'Os termos que aparecem no artigo ou são necessários para entender a frase dele sem trocar o sentido.',
            icone: Icons.translate_outlined,
            itens: [
              for (final termo in conteudo.termos)
                termo.titulo.isEmpty
                    ? termo.texto
                    : '${termo.titulo}: ${termo.texto}',
            ],
          ),
      ],
    );
  }
}

/// Exemplo na mesma folha aprovada, Cena do Exemplo com a
/// imagem da pessoa logo depois do resumo e ramos do caso,
/// conteudo real da tabela.
class _ExemploEstudo extends StatelessWidget {
  const _ExemploEstudo({
    required this.conteudo,
    required this.fonte,
    required this.leiNome,
    required this.rotuloArtigo,
    required this.selo,
    required this.numero,
    required this.assetImagem,
    required this.identificador,
  });
  final ConteudoEstudoArtigo conteudo;
  final double fonte;
  final String leiNome;
  final String rotuloArtigo;
  final String selo;
  final int numero;
  final String assetImagem;
  final String identificador;

  @override
  Widget build(BuildContext context) {
    final tituloCena = conteudo.exemploTitulo.isNotEmpty
        ? conteudo.exemploTitulo
        : 'Exemplo do $rotuloArtigo';
    return FolhaMapaArtigoCp(
      numero: numero,
      formato: 'Exemplo',
      tituloCentral: conteudo.titulo.isEmpty ? rotuloArtigo : conteudo.titulo,
      resumoCentral: '', // regra 297: exemplo uma vez so, no ramo Cena
      fonte: fonte,
      leiNome: leiNome,
      rotuloArtigo: rotuloArtigo,
      seloTexto: selo,
      assetPersonagem: assetImagem,
      identificador: identificador,
      mostrarPersonagem: false,
      imagemCena: ImagemExemploArtigoCp(
        numero: numero,
        titulo: tituloCena,
        assetImagem: assetImagem,
        rotuloArtigo: rotuloArtigo,
        identificador: identificador,
      ),
      ramos: [
        RamoFolhaMapaArtigoCp(
          titulo: 'Cena',
          palavraChave: tituloCena,
          resumo: conteudo.exemploTexto,
          icone: Icons.play_circle_outline,
          destaques: conteudo.exemploDestaques,
          fluxo: conteudo.exemploFluxo,
        ),
        RamoFolhaMapaArtigoCp(
          titulo: 'Como o artigo decide',
          palavraChave: conteudo.ideiaCentral,
          resumo: conteudo.complemento,
          icone: Icons.balance_outlined,
          tabela: conteudo.exemploTabela,
        ),
        // Regra 297: passos moram no Entenda, nao repetem aqui.
      ],
    );
  }
}

/// Pegadinhas no padrao anterior aprovado, cabecalho com selo e
/// cards em grade, conteudo real da tabela.
class _PegadinhasEstudo extends StatelessWidget {
  const _PegadinhasEstudo({required this.conteudo, required this.fonte});
  final ConteudoEstudoArtigo conteudo;
  final double fonte;

  @override
  Widget build(BuildContext context) {
    if (conteudo.pegadinhas.isEmpty) {
      return AvisoConteudoEstudoArtigo(
        aba: 'Pegadinhas',
        carregando: false,
        fonte: fonte,
      );
    }
    return Column(
      key: const Key('pegadinhas-conteudo-estudo-tabela'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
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
                    child: const Icon(
                      Icons.troubleshoot_outlined,
                      color: corPrincipalClara,
                      size: 23,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'PEGADINHAS DO ARTIGO',
                      style: TextStyle(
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
              const Text(
                'Onde a banca tenta confundir',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 23,
                  height: 1.2,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'As trocas mais comuns em prova, guardadas só nesta aba, sem repetir o Entenda.',
                style: TextStyle(
                  color: Color(0xFFD7DAE0),
                  fontSize: 15.5,
                  height: 1.45,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        LayoutBuilder(
          builder: (context, constraints) {
            final escala = MediaQuery.textScalerOf(context).scale(1);
            final duasColunas = constraints.maxWidth >= 560 && escala <= 1.15;
            final cards = [
              for (final pegadinha in conteudo.pegadinhas)
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: const Color(0xFF2E3036),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: .09),
                    ),
                  ),
                  child: SelectableText(
                    pegadinha,
                    style: TextStyle(
                      color: const Color(0xFFD7DAE0),
                      fontSize: fonte,
                      fontWeight: FontWeight.w400,
                      height: 1.5,
                    ),
                  ),
                ),
            ];
            if (!duasColunas) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < cards.length; i++) ...[
                    if (i > 0) const SizedBox(height: 12),
                    cards[i],
                  ],
                ],
              );
            }
            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                for (final card in cards)
                  SizedBox(width: (constraints.maxWidth - 12) / 2, child: card),
              ],
            );
          },
        ),
      ],
    );
  }
}
