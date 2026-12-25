/// Aprofundamento do Mapa Mental principal, ordem de Mason em
/// 2026-12-19: o formato principal estava muito curto, com
/// poucos ramos e poucos elementos. Ele passa a ser o mapa
/// completo do tema, reunindo, sem inventar fato novo, os
/// destaques do infografico, a rota de decisao do fluxograma
/// e as ligacoes do diagrama do mesmo item, mais uma revisao
/// ativa montada da rota dos ramos originais.
///
/// Os ramos novos levam `aprofundamento: true` e
/// `narrar: false`: a narracao gerada dos pilotos continua
/// casando bloco a bloco com os audios ja gravados, sem trocar
/// indice nem regenerar voz por causa do aprofundamento visual.
/// O aprofundamento nasce em memoria a partir dos formatos
/// irmaos, sem duplicar o conteudo no asset nem na tabela.
library;

import 'mapa_palavra_chave.dart';

String _txtAprofundamento(Object? valor) => valor?.toString().trim() ?? '';

List<Map<String, dynamic>> _listaAprofundamento(
  Map<String, dynamic> conteudo,
  String chave,
) {
  final bruto = conteudo[chave];
  if (bruto is! List) return const [];
  return bruto
      .whereType<Map>()
      .map((item) => item.cast<String, dynamic>())
      .toList();
}

List<String> _textosAprofundamento(Object? bruto) {
  if (bruto is! List) return const [];
  return bruto
      .map(_txtAprofundamento)
      .where((texto) => texto.isNotEmpty)
      .toList();
}

String _chaveTextoAprofundamento(String texto) => texto
    .toLowerCase()
    .replaceAll(RegExp(r'[^a-z0-9]+'), ' ')
    .trim();

List<String> _semRepetirAprofundamento(Iterable<String> textos) {
  final vistos = <String>{};
  final saida = <String>[];
  for (final texto in textos) {
    final limpo = texto.trim();
    if (limpo.isEmpty) continue;
    if (!vistos.add(_chaveTextoAprofundamento(limpo))) continue;
    saida.add(limpo);
  }
  return saida;
}

Map<String, dynamic> _ramoAprofundamento(
  String titulo,
  List<String> itens,
  String nota,
) => <String, dynamic>{
  'titulo': titulo,
  // Palavra-chave grande e resumo curto na folha compacta,
  // detalhe completo ao tocar, regra 74. O resumo e a nota do
  // ramo, que ja resume para que ele serve, sem fato novo.
  // Chamada diferente do titulo, fonte unica em
  // lib/mapa_palavra_chave.dart: Destaques vira MEMORIZE, Rota
  // vira SIM OU NAO, Revisao vira TESTE-SE, sem repetir.
  'palavra_chave': palavraChaveRamoMapa({'titulo': titulo}),
  'resumo': nota,
  'itens': _semRepetirAprofundamento(itens),
  'nota': nota,
  'aprofundamento': true,
  'narrar': false,
};

bool _ehFechamentoAprofundamento(Map<String, dynamic> ramo) {
  final titulo = _chaveTextoAprofundamento(_txtAprofundamento(ramo['titulo']));
  return titulo.contains('nao confunda') || titulo.contains('pegadinha');
}

/// Devolve o conteudo do Mapa Mental principal aprofundado.
///
/// [irmaos] traz o conteudo dos outros formatos do mesmo item,
/// por tipo: `infografico`, `fluxograma` e `diagrama`. Sem
/// irmaos, como num mapa recem-gerado, o aprofundamento nasce
/// dos proprios ramos: ligacoes internas, palavras-chave e
/// revisao ativa. Idempotente: conteudo ja aprofundado volta
/// igual, sem duplicar ramo em recarga ou mescla de fontes.
Map<String, dynamic> aprofundarConteudoMapaMentalPrincipal(
  Map<String, dynamic> conteudo, {
  Map<String, Map<String, dynamic>> irmaos = const {},
}) {
  final ramosOriginais = _listaAprofundamento(conteudo, 'ramos');
  if (ramosOriginais.isEmpty) return conteudo;
  if (ramosOriginais.any((ramo) => ramo['aprofundamento'] == true)) {
    return conteudo;
  }

  final titulosOriginais = ramosOriginais
      .map((ramo) => _txtAprofundamento(ramo['titulo']))
      .where((titulo) => titulo.isNotEmpty)
      .toList();
  final titulosRota = ramosOriginais
      .where((ramo) => !_ehFechamentoAprofundamento(ramo))
      .map((ramo) => _txtAprofundamento(ramo['titulo']))
      .where((titulo) => titulo.isNotEmpty)
      .toList();
  final central = _txtAprofundamento(conteudo['central'])
      .split('\n')
      .first
      .trim();
  final tema = central.isNotEmpty
      ? central
      : _txtAprofundamento(conteudo['titulo']);

  final novos = <Map<String, dynamic>>[];

  final infografico = irmaos['infografico'];
  if (infografico != null) {
    final destaques = <String>[];
    for (final cartao in _listaAprofundamento(infografico, 'cards')) {
      final destaque = _txtAprofundamento(cartao['destaque']);
      final titulo = _txtAprofundamento(cartao['titulo']);
      final texto = _txtAprofundamento(cartao['texto']);
      if (titulo.isEmpty && texto.isEmpty) continue;
      // Contagem zero nao aprofunda o mapa principal: Paragrafos
      // 0 e Incisos 0 do lote do CP nao dizem nada a quem estuda.
      if (RegExp(r'^0(\s|$)').hasMatch(destaque)) continue;
      destaques.add(
        [
          if (destaque.isNotEmpty) destaque,
          if (titulo.isNotEmpty) titulo,
          if (texto.isNotEmpty) texto,
        ].join(' — '),
      );
    }
    if (destaques.isNotEmpty) {
      novos.add(
        _ramoAprofundamento(
          'Destaques para memorizar',
          destaques,
          'Guarde estes destaques: são os números, prazos e '
              'palavras que a banca costuma cobrar.',
        ),
      );
    }
  }

  final fluxograma = irmaos['fluxograma'];
  if (fluxograma != null) {
    final rota = <String>[];
    final entrada = _txtAprofundamento(fluxograma['entrada']);
    if (entrada.isNotEmpty) rota.add('Ponto de partida: $entrada');
    for (final decisao in _listaAprofundamento(fluxograma, 'decisoes')) {
      final pergunta = _txtAprofundamento(decisao['pergunta']);
      final seSim = _txtAprofundamento(decisao['seSim']);
      final seNao = _txtAprofundamento(decisao['seNao']);
      final base = _txtAprofundamento(decisao['base']);
      if (pergunta.isEmpty) continue;
      rota.add(
        [
          pergunta,
          if (seSim.isNotEmpty) 'Sim: $seSim',
          if (seNao.isNotEmpty) 'Não: $seNao',
          if (base.isNotEmpty) 'Base: $base',
        ].join(' '),
      );
    }
    final resultado = _txtAprofundamento(fluxograma['resultado']);
    if (resultado.isNotEmpty) rota.add('Resultado da rota: $resultado');
    if (rota.length > 1) {
      novos.add(
        _ramoAprofundamento(
          'Rota de decisão',
          rota,
          'Siga as perguntas na ordem: cada resposta muda o '
              'caminho e mostra onde o tema se decide.',
        ),
      );
    }
  }

  final diagrama = irmaos['diagrama'];
  if (diagrama != null) {
    final ligacoes = <String>[];
    for (final grupo in _listaAprofundamento(diagrama, 'grupos')) {
      final titulo = _txtAprofundamento(grupo['titulo']);
      final itens = _textosAprofundamento(grupo['itens']);
      final nota = _txtAprofundamento(grupo['nota']);
      if (titulo.isEmpty && itens.isEmpty) continue;
      ligacoes.add(
        [
          if (titulo.isNotEmpty) '$titulo:',
          if (itens.isNotEmpty) itens.join('; '),
          if (nota.isNotEmpty) nota,
        ].join(' '),
      );
    }
    if (ligacoes.isNotEmpty) {
      novos.add(
        _ramoAprofundamento(
          'Ligações e organização',
          ligacoes,
          'Veja como as partes se conectam antes de decorar '
              'cada ramo isolado.',
        ),
      );
    }
  }

  if (novos.isEmpty) {
    // Mapa sem formatos irmaos carregados: aprofunda com a
    // estrutura do proprio mapa, sem fato juridico novo.
    final ligacoesInternas = <String>[
      if (tema.isNotEmpty && titulosRota.isNotEmpty)
        'Ideia central: $tema se abre em ${titulosRota.join(', ')}.',
      for (var i = 0; i + 1 < titulosRota.length; i++)
        '${titulosRota[i]} prepara ${titulosRota[i + 1]}.',
    ];
    if (ligacoesInternas.isNotEmpty) {
      novos.add(
        _ramoAprofundamento(
          'Ligações e organização',
          ligacoesInternas,
          'Veja como as partes se conectam antes de decorar '
              'cada ramo isolado.',
        ),
      );
    }
    final palavrasChave = <String>[];
    for (final ramo in ramosOriginais) {
      final titulo = _txtAprofundamento(ramo['titulo']);
      if (titulo.isNotEmpty && !_ehFechamentoAprofundamento(ramo)) {
        palavrasChave.add(titulo);
      }
      for (final item in _textosAprofundamento(ramo['itens'])) {
        final corte = item.indexOf(':');
        if (corte > 2 && corte <= 34) {
          palavrasChave.add(item.substring(0, corte).trim());
        }
      }
    }
    final termos = _semRepetirAprofundamento(palavrasChave).take(8).toList();
    if (termos.isNotEmpty) {
      novos.add(
        _ramoAprofundamento(
          'Palavras-chave do mapa',
          [for (final termo in termos) 'Termo: $termo'],
          'Se você reconhece estas palavras, reconhece o tema '
              'inteiro na questão.',
        ),
      );
    }
  }

  final revisao = <String>[
    if (tema.isNotEmpty)
      'Explique em voz alta, sem olhar: o que é $tema e por '
          'que ele importa?',
    if (titulosRota.isNotEmpty)
      'Recite a rota do mapa na ordem: ${titulosRota.join(' → ')}.',
    for (final ramo in ramosOriginais.where(
      (ramo) => !_ehFechamentoAprofundamento(ramo),
    ))
      'Teste-se em ${_txtAprofundamento(ramo['titulo'])}: '
          'quais são os elementos deste ramo?',
    if (titulosOriginais.any(
      (titulo) => _chaveTextoAprofundamento(titulo).contains('nao confunda'),
    ))
      'Separe as confusões: volte ao ramo Não confunda e diga '
          'a diferença com as suas palavras.',
    if (titulosOriginais.any(
      (titulo) => _chaveTextoAprofundamento(titulo).contains('pegadinha'),
    ))
      'Olho vivo: releia Pegadinhas da banca e marque a '
          'palavra que derruba cada alternativa.',
    'Feche o mapa e liste todos os ramos de memória. '
        'O ramo que faltar é o que você revisa primeiro.',
  ];

  final posicaoFechamento = ramosOriginais.indexWhere(
    _ehFechamentoAprofundamento,
  );
  final ramos = <Map<String, dynamic>>[
    for (var i = 0; i < ramosOriginais.length; i++) ...[
      if (i == posicaoFechamento) ...novos,
      ramosOriginais[i],
    ],
    if (posicaoFechamento < 0) ...novos,
    _ramoAprofundamento(
      'Revisão ativa',
      revisao,
      'Se travar em algum item, volte ao ramo correspondente '
          'e tente de novo sem olhar a resposta.',
    ),
  ];

  return <String, dynamic>{
    ...conteudo,
    'ramos': ramos,
    'aprofundado': true,
  };
}

/// Quantidade de elementos de um Mapa Mental aprofundado:
/// ramos mais itens de todos os ramos. Serve para a folha
/// mostrar o tamanho real do mapa principal completo.
int totalElementosMapaMental(Map<String, dynamic> conteudo) {
  var total = 0;
  for (final ramo in _listaAprofundamento(conteudo, 'ramos')) {
    total += 1 + _textosAprofundamento(ramo['itens']).length;
    if (_txtAprofundamento(ramo['nota']).isNotEmpty) total++;
  }
  return total;
}
