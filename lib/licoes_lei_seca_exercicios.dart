// Exercicios Lei Seca interativos gerados do texto real do
// artigo, regra 650, ordem de Wesley em 2026-12-25 as 23h20:
// ao clicar para fazer a licao nao aparece lista de etapas
// Texto, Audio, Questoes, Flashcards, Revisao e Conclusao com
// Marcar feita. Aparece a Lei Seca interativa igual a trilha
// piloto do Codigo Penal artigos 1 a 5, preencher lacunas,
// fazer ligacao de termos, classificar, organizar e caca
// palavra, tudo montado do texto oficial do artigo vindo de
// vade_mecum_artigos, sem inventar conteudo juridico novo.
// Piloto CP 1 a 5 continua com os exercicios curados dele.
// Publicacao das Licoes, ordem de Wesley em 2026-12-29:
// nota editorial entre parenteses sai da frase sem derrubar
// o artigo inteiro, artigo revogado, vetado ou com vigencia
// encerrada monta licao honesta sobre o status dele, sem
// fingir regra vigente, e sumula curta monta pelo enunciado
// real dela. Sem texto nenhum, continua devolvendo null.
import 'dart:math';

import 'artigo_praticar_cp.dart'
    show ArtigoPraticarCp, ExercicioLicaoCp, LicaoArtigoCp;

const _paradas = <String>{
  'para',
  'pela',
  'pelo',
  'pelas',
  'pelos',
  'como',
  'quando',
  'onde',
  'sobre',
  'entre',
  'após',
  'antes',
  'depois',
  'desde',
  'contra',
  'sem',
  'com',
  'que',
  'não',
  'será',
  'serão',
  'deverá',
  'poderá',
  'pode',
  'deve',
  'art',
  'artigo',
  'parágrafo',
  'inciso',
  'alínea',
  'lei',
  'forma',
  'caso',
  'casos',
  'termos',
  'disposto',
  'seguinte',
  'seguintes',
  'respectivo',
  'respectiva',
};

/// Termos de reserva para opcoes erradas e para o classificar
/// quando o artigo e curto. Sao palavras juridicas comuns,
/// nunca afirmacao sobre o artigo.
const _reserva = <String>[
  'prescrição',
  'competência',
  'jurisdição',
  'recurso',
  'sentença',
  'citação',
  'intimação',
  'prova',
  'audiência',
  'prazo',
  'nulidade',
  'execução',
  'penhora',
  'custas',
  'honorários',
  'liminar',
];

String _limpar(String texto) => texto.replaceAll(RegExp(r'\s+'), ' ').trim();

/// Frases do artigo na ordem, sem cabecalho Art. repetido e
/// sem nota editorial entre parenteses. A nota sai da frase,
/// a frase da lei fica: antes, qualquer frase com nota de
/// incluido ou redacao caia inteira e artigo longo com inciso
/// nao montava licao. Artigo so revogado, vetado ou com
/// vigencia encerrada vira frase honesta de status, tirada do
/// proprio texto oficial, nunca regra vigente inventada.
List<String> frasesArtigoLeiSeca(String texto) {
  var corpo = _limpar(texto);
  corpo = corpo.replaceFirst(
    RegExp(r'^Art\.?\s*\d+[ºo°.]?\s*[-–.]?\s*', caseSensitive: false),
    '',
  );
  final baixo = corpo.toLowerCase();
  var limpo = corpo;
  final notaEditorial = RegExp(
    r'\([^)]*(redação|incluíd|vigência|acrescentad|alterad|renumerad|produção de efeito|vide)[^)]*\)',
    caseSensitive: false,
  );
  for (var i = 0; i < 3; i++) {
    final novo = limpo.replaceAll(notaEditorial, ' ');
    if (novo == limpo) break;
    limpo = novo;
  }
  final semStatus = _limpar(
    limpo
        .replaceAll(
          RegExp(r'\(?\s*(revogad\w*|vetado)\b[^)]*\)?', caseSensitive: false),
          ' ',
        )
        .replaceAll(
          RegExp(
            r'§\s*\d+[ºo°]?|parágrafo único|\b[IVX]+\s*[–-]|\b[a-z]\)|\b\d{2,}\b',
            caseSensitive: false,
          ),
          ' ',
        )
        .replaceAll(RegExp(r'[^A-Za-zÀ-ÖØ-öø-ÿ ]'), ' '),
  );
  final soStatus =
      (baixo.contains('revogad') ||
          baixo.contains('vetado') ||
          baixo.contains('vigência encerrada')) &&
      semStatus.length < 25;
  if (soStatus) {
    if (baixo.contains('revogad')) {
      final pela = RegExp(
        r'revogad\w*\s+pela\s+([^)]+)',
        caseSensitive: false,
      ).firstMatch(corpo);
      final origem = pela == null ? '' : ' pela ${pela.group(1)!.trim()}';
      return [
        'O texto oficial marca o artigo como revogado$origem, '
            'sem regra vigente neste artigo',
      ];
    }
    if (baixo.contains('vetado')) {
      return const [
        'O texto oficial marca o artigo como vetado, '
            'sem regra vigente neste artigo',
      ];
    }
    return const [
      'O texto oficial marca a vigência encerrada neste artigo, '
          'sem regra vigente neste artigo',
    ];
  }
  List<String> cortar(int minimo) {
    final partes = <String>[];
    for (final bruto
        in _limpar(limpo)
            .replaceAllMapped(RegExp(r'([.;])\s+'), (m) => '${m.group(1)}\n')
            .split('\n')) {
      var frase = bruto.trim().replaceAll(RegExp(r'^[.; ]+|[.; ]+$'), '');
      frase = _limpar(
        frase.replaceAll(
          RegExp(
            r'\([^)]*(redação|incluíd|revogad|vigência|acrescentad|alterad|renumerad|vetado|vide)[^)]*\)',
            caseSensitive: false,
          ),
          ' ',
        ),
      );
      if (frase.length >= minimo) partes.add(frase);
    }
    return partes;
  }

  final partes = cortar(25);
  // Sumula e artigo curtos de verdade: frase curta real vale,
  // melhor que aviso de sem texto com o texto na mao.
  return partes.isNotEmpty ? partes : cortar(15);
}

List<String> _palavras(String texto) =>
    RegExp(r'[A-Za-zÀ-ÖØ-öø-ÿ][A-Za-zÀ-ÖØ-öø-ÿ-]{3,}')
        .allMatches(texto)
        .map((m) => m.group(0)!)
        .toList();

/// Palavras chave do artigo, mais longas e fora das paradas,
/// na ordem em que aparecem, sem repetir.
List<String> termosChaveArtigoLeiSeca(String texto) {
  final vistos = <String>{};
  final termos = <String>[];
  for (final palavra in _palavras(texto)) {
    final chave = palavra.toLowerCase();
    if (_paradas.contains(chave) || palavra.length < 5) continue;
    if (!vistos.add(chave)) continue;
    termos.add(palavra);
  }
  termos.sort((a, b) => b.length.compareTo(a.length));
  if (termos.length >= 3) return termos;
  // Texto curto, sumula de uma frase so: palavra de 4 letras
  // fora das paradas completa os termos, sem inventar termo.
  vistos.addAll(termos.map((t) => t.toLowerCase()));
  for (final palavra in _palavras(texto)) {
    final chave = palavra.toLowerCase();
    if (_paradas.contains(chave) || palavra.length < 4) continue;
    if (!vistos.add(chave)) continue;
    termos.add(palavra);
  }
  termos.sort((a, b) => b.length.compareTo(a.length));
  return termos;
}

String _semAcento(String valor) {
  const mapa = {
    'á': 'A',
    'à': 'A',
    'â': 'A',
    'ã': 'A',
    'ä': 'A',
    'é': 'E',
    'è': 'E',
    'ê': 'E',
    'ë': 'E',
    'í': 'I',
    'ì': 'I',
    'î': 'I',
    'ï': 'I',
    'ó': 'O',
    'ò': 'O',
    'ô': 'O',
    'õ': 'O',
    'ö': 'O',
    'ú': 'U',
    'ù': 'U',
    'û': 'U',
    'ü': 'U',
    'ç': 'C',
    'ñ': 'N',
  };
  return valor
      .toUpperCase()
      .split('')
      .map((c) => mapa[c.toLowerCase()] ?? c)
      .join()
      .replaceAll(RegExp(r'[^A-Z]'), '');
}

List<String> _embaralhar(List<String> itens, Random aleatorio) {
  final copia = [...itens]..shuffle(aleatorio);
  if (copia.length > 1 && copia.join('|') == itens.join('|')) {
    copia.add(copia.removeAt(0));
  }
  return copia;
}

/// Cache curto da licao montada, fluidez 2026-12-30: a tela
/// de abertura e o Praticar do artigo chamam a montagem dentro
/// do build, entao cada redesenho, teclado abrindo, girar a
/// tela, remontava frases, termos e exercicios do artigo
/// inteiro de novo, artigo gigante pagando a conta a cada
/// quadro. Mesma chave e mesmo texto voltam da memoria, no
/// maximo 6 licoes guardadas, a mais antiga sai.
final _cacheLicaoMontada = <String, ArtigoPraticarCp?>{};

/// Monta a licao interativa de um artigo qualquer a partir do
/// texto oficial dele. Devolve null sem texto suficiente, e a
/// tela avisa honesto em vez de fingir exercicio.
ArtigoPraticarCp? licaoLeiSecaInterativa({
  required String chave,
  required String leiNome,
  required String numero,
  required String titulo,
  required String texto,
  String rotuloBase = '',
}) {
  final chaveCache =
      '$chave|$leiNome|$numero|$titulo|$rotuloBase|${texto.length}|${texto.hashCode}';
  if (_cacheLicaoMontada.containsKey(chaveCache)) {
    final pronta = _cacheLicaoMontada.remove(chaveCache);
    _cacheLicaoMontada[chaveCache] = pronta;
    return pronta;
  }
  final montada = _montarLicaoLeiSecaInterativa(
    chave: chave,
    leiNome: leiNome,
    numero: numero,
    titulo: titulo,
    texto: texto,
    rotuloBase: rotuloBase,
  );
  _cacheLicaoMontada[chaveCache] = montada;
  while (_cacheLicaoMontada.length > 6) {
    _cacheLicaoMontada.remove(_cacheLicaoMontada.keys.first);
  }
  return montada;
}

ArtigoPraticarCp? _montarLicaoLeiSecaInterativa({
  required String chave,
  required String leiNome,
  required String numero,
  required String titulo,
  required String texto,

  /// Rotulo da licao quando nao e artigo, por exemplo
  /// Sumula 1 ou Sumula Vinculante 1. Vazio mantem Art. numero.
  String rotuloBase = '',
}) {
  final frases = frasesArtigoLeiSeca(texto);
  // Termos do texto inteiro mais as frases montadas: sumula
  // curta cortada no art. nao perde o termo principal.
  final termosTodos = termosChaveArtigoLeiSeca('$texto ${frases.join(' ')}');
  if (frases.isEmpty || termosTodos.length < 2) return null;
  // Fluidez 2026-12-30: os exercicios usam no maximo 7
  // trechos, termo alem dos 60 mais longos so fazia cada
  // busca varrer centenas de termos contra cada frase em
  // artigo gigante. Minusculas calculadas uma vez so, antes
  // cada contains baixava frase, texto e frases juntas de
  // novo dentro do laco.
  final termos = termosTodos.take(60).toList();
  final textoBaixo = texto.toLowerCase();
  final frasesBaixo = [for (final f in frases) f.toLowerCase()];
  final juntoBaixo = frasesBaixo.join(' ');
  final termosBaixo = [for (final t in termos) t.toLowerCase()];
  final numeroInt =
      int.tryParse(RegExp(r'^\d+').firstMatch(numero)?.group(0) ?? '') ?? 0;
  final aleatorio = Random(chave.hashCode);
  final exercicios = <ExercicioLicaoCp>[];
  final rotulo = rotuloBase.trim().isNotEmpty
      ? rotuloBase.trim()
      : numeroInt > 0
      ? 'Art. $numero'
      : titulo;
  final ehSumula = rotulo.toLowerCase().startsWith('súmula');

  // 1 e 2, preencher lacunas com termo do proprio artigo.
  var lacunas = 0;
  for (var fi = 0; fi < frases.length; fi++) {
    if (lacunas >= 2) break;
    final frase = frases[fi];
    final fraseBaixo = frasesBaixo[fi];
    String? resposta;
    var respostaBaixo = '';
    for (var ti = 0; ti < termos.length; ti++) {
      if (fraseBaixo.contains(termosBaixo[ti])) {
        resposta = termos[ti];
        respostaBaixo = termosBaixo[ti];
        break;
      }
    }
    if (resposta == null) continue;
    final erradas = <String>[
      for (var ti = 0; ti < termos.length; ti++)
        if (termosBaixo[ti] != respostaBaixo &&
            !fraseBaixo.contains(termosBaixo[ti]))
          termos[ti],
      for (final t in _reserva)
        if (!textoBaixo.contains(t.toLowerCase()) &&
            !juntoBaixo.contains(t.toLowerCase()))
          t,
    ].take(3).toList();
    if (erradas.length < 3) continue;
    final enunciado = frase.replaceFirst(
      RegExp(RegExp.escape(resposta), caseSensitive: false),
      '______',
    );
    exercicios.add(
      ExercicioLicaoCp({
        'tipo': 'completar',
        'parte': 'Lei Seca, preencher lacuna',
        'enunciado': 'Complete o $rotulo: $enunciado',
        'explicacao': 'O texto do $rotulo de $leiNome diz: $frase',
        'opcoes': _embaralhar([resposta, ...erradas], aleatorio),
        'resposta': resposta,
      }),
    );
    lacunas++;
  }

  // 3, ligacao de termos: ligar cada termo ao trecho dele.
  final pares = <(String, String)>[];
  for (var ti = 0; ti < termos.length; ti++) {
    if (pares.length >= 4) break;
    final termo = termos[ti];
    for (var fi = 0; fi < frases.length; fi++) {
      final frase = frases[fi];
      if (!frasesBaixo[fi].contains(termosBaixo[ti])) continue;
      var trecho = frase.replaceFirst(
        RegExp(RegExp.escape(termo), caseSensitive: false),
        '______',
      );
      if (trecho.length > 110) trecho = '${trecho.substring(0, 107)}...';
      if (pares.any((p) => p.$2 == trecho)) break;
      pares.add((termo, trecho));
      break;
    }
  }
  if (pares.length >= 3) {
    exercicios.add(
      ExercicioLicaoCp({
        'tipo': 'ligar',
        'parte': 'Lei Seca, ligação de termos',
        'enunciado':
            'Ligue cada termo ao trecho do $rotulo onde ele aparece. Toque no termo e depois no trecho.',
        'explicacao':
            'Cada termo foi tirado do texto do $rotulo de $leiNome, no trecho ligado a ele.',
        'itens': [for (final p in pares) p.$1],
        'respostas': [for (final p in pares) p.$2],
      }),
    );
  }

  // 4, classificar termo que esta e que nao esta no artigo.
  final presentes = termos.take(2).toList();
  final ausentes = _reserva
      .where(
        (t) =>
            !textoBaixo.contains(t.toLowerCase()) &&
            !juntoBaixo.contains(t.toLowerCase()),
      )
      .take(2)
      .toList();
  if (presentes.isNotEmpty && ausentes.length == 2) {
    final itens = _embaralhar([...presentes, ...ausentes], aleatorio);
    exercicios.add(
      ExercicioLicaoCp({
        'tipo': 'classificar',
        'parte': 'Lei Seca, termos do artigo',
        'enunciado': 'Classifique cada termo pelo texto do $rotulo.',
        'explicacao':
            'Termo presente aparece no texto do $rotulo de $leiNome. Termo ausente nao aparece neste artigo.',
        'categorias': ehSumula
            ? const ['Está na súmula', 'Não está na súmula']
            : const ['Está no artigo', 'Não está no artigo'],
        'itens': itens,
        'respostas': [
          for (final item in itens)
            presentes.contains(item)
                ? (ehSumula ? 'Está na súmula' : 'Está no artigo')
                : (ehSumula ? 'Não está na súmula' : 'Não está no artigo'),
        ],
      }),
    );
  }

  // 5, organizar as partes do artigo na ordem da lei.
  if (frases.length >= 2) {
    final partes = [
      for (final frase in frases.take(4))
        frase.length > 110 ? '${frase.substring(0, 107)}...' : frase,
    ];
    exercicios.add(
      ExercicioLicaoCp({
        'tipo': 'organizar',
        'parte': 'Lei Seca, ordem do artigo',
        'enunciado': 'Organize os trechos na ordem em que aparecem no $rotulo.',
        'explicacao':
            'A ordem e a do texto oficial do $rotulo de $leiNome, do comeco para o fim.',
        'itens': partes,
        'ordem': partes,
      }),
    );
  }

  // 6, qual artigo traz este trecho.
  if (numeroInt > 0) {
    final vizinhos = <int>{
      numeroInt,
      if (numeroInt > 1) numeroInt - 1,
      numeroInt + 1,
      numeroInt + 2,
    }.toList()..sort();
    exercicios.add(
      ExercicioLicaoCp({
        'tipo': 'qual_artigo',
        'parte': ehSumula ? 'Lei Seca, qual súmula' : 'Lei Seca, qual artigo',
        'enunciado':
            'Qual ${ehSumula ? 'súmula' : 'artigo'} de $leiNome traz este trecho? "${frases.first.length > 140 ? '${frases.first.substring(0, 137)}...' : frases.first}"',
        'explicacao': 'O trecho e do $rotulo de $leiNome.',
        'opcoes': _embaralhar([
          for (final n in vizinhos)
            ehSumula ? rotulo.replaceFirst(RegExp(r'\d+.*$'), '$n') : 'Art. $n',
        ], aleatorio),
        'resposta': ehSumula
            ? rotulo.replaceFirst(RegExp(r'\d+.*$'), '$numeroInt')
            : 'Art. $numeroInt',
      }),
    );
  }

  // 7, caca palavra com os termos do artigo.
  final palavrasCaca = <String>[];
  for (final termo in termos) {
    final palavra = _semAcento(termo);
    if (palavra.length < 4 || palavra.length > 13) continue;
    if (palavrasCaca.contains(palavra)) continue;
    palavrasCaca.add(palavra);
    if (palavrasCaca.length >= 5) break;
  }
  if (palavrasCaca.length >= 3) {
    final largura = palavrasCaca.fold(0, (m, p) => max(m, p.length));
    exercicios.add(
      ExercicioLicaoCp({
        'tipo': 'caca_palavra',
        'parte': 'Lei Seca, caça-palavra',
        'enunciado': 'Encontre os termos ligados ao $rotulo.',
        'explicacao':
            'Os termos do caca palavra sairam do texto do $rotulo de $leiNome.',
        'grade': [
          for (final palavra in palavrasCaca) palavra.padRight(largura, 'X'),
        ],
        'palavras': palavrasCaca,
      }),
    );
  }

  if (exercicios.length < 3) return null;
  return ArtigoPraticarCp(
    numero: numeroInt,
    titulo: titulo,
    tema: '$leiNome, $rotulo',
    texto: _limpar(texto),
    questoes: const [],
    flashcards: const [],
    leiNome: leiNome,
    rotuloArtigo: rotulo,
    licao: LicaoArtigoCp(
      id: chave,
      titulo: '$rotulo, Lei Seca interativa',
      tituloPai: leiNome,
      exercicios: exercicios,
    ),
  );
}
