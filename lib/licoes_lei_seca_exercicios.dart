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

String _limpar(String texto) =>
    texto.replaceAll(RegExp(r'\s+'), ' ').trim();

/// Frases do artigo na ordem, sem cabecalho Art. repetido e
/// sem nota editorial entre parenteses no fim.
List<String> frasesArtigoLeiSeca(String texto) {
  var t = _limpar(texto);
  t = t.replaceFirst(
    RegExp(r'^Art\.?\s*\d+[ºo°.]?\s*[-–.]?\s*', caseSensitive: false),
    '',
  );
  final partes = <String>[];
  for (final bruto in t
      .replaceAllMapped(RegExp(r'([.;])\s+'), (m) => '${m.group(1)}\n')
      .split('\n')) {
    final frase = bruto.trim();
    if (frase.length < 25) continue;
    if (RegExp(r'\(.*(redação|incluído|revogado|vigência)', caseSensitive: false)
        .hasMatch(frase)) {
      continue;
    }
    partes.add(frase);
  }
  return partes;
}

List<String> _palavras(String texto) => RegExp(
  r'[A-Za-zÀ-ÖØ-öø-ÿ][A-Za-zÀ-ÖØ-öø-ÿ-]{3,}',
).allMatches(texto).map((m) => m.group(0)!).toList();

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
  return termos;
}

String _semAcento(String valor) {
  const mapa = {
    'á': 'A', 'à': 'A', 'â': 'A', 'ã': 'A', 'ä': 'A',
    'é': 'E', 'è': 'E', 'ê': 'E', 'ë': 'E',
    'í': 'I', 'ì': 'I', 'î': 'I', 'ï': 'I',
    'ó': 'O', 'ò': 'O', 'ô': 'O', 'õ': 'O', 'ö': 'O',
    'ú': 'U', 'ù': 'U', 'û': 'U', 'ü': 'U',
    'ç': 'C', 'ñ': 'N',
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

/// Monta a licao interativa de um artigo qualquer a partir do
/// texto oficial dele. Devolve null sem texto suficiente, e a
/// tela avisa honesto em vez de fingir exercicio.
ArtigoPraticarCp? licaoLeiSecaInterativa({
  required String chave,
  required String leiNome,
  required String numero,
  required String titulo,
  required String texto,
}) {
  final frases = frasesArtigoLeiSeca(texto);
  final termos = termosChaveArtigoLeiSeca(texto);
  if (frases.isEmpty || termos.length < 3) return null;
  final numeroInt =
      int.tryParse(RegExp(r'^\d+').firstMatch(numero)?.group(0) ?? '') ?? 0;
  final aleatorio = Random(chave.hashCode);
  final exercicios = <ExercicioLicaoCp>[];
  final rotulo = numeroInt > 0 ? 'Art. $numero' : titulo;

  // 1 e 2, preencher lacunas com termo do proprio artigo.
  var lacunas = 0;
  for (final frase in frases) {
    if (lacunas >= 2) break;
    final candidatos = termos
        .where((t) => frase.toLowerCase().contains(t.toLowerCase()))
        .toList();
    if (candidatos.isEmpty) continue;
    final resposta = candidatos.first;
    final erradas = <String>[
      for (final t in termos)
        if (t.toLowerCase() != resposta.toLowerCase() &&
            !frase.toLowerCase().contains(t.toLowerCase()))
          t,
      for (final t in _reserva)
        if (!texto.toLowerCase().contains(t.toLowerCase())) t,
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
  for (final termo in termos) {
    if (pares.length >= 4) break;
    for (final frase in frases) {
      if (!frase.toLowerCase().contains(termo.toLowerCase())) continue;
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
      .where((t) => !texto.toLowerCase().contains(t.toLowerCase()))
      .take(2)
      .toList();
  if (presentes.length == 2 && ausentes.length == 2) {
    final itens = _embaralhar([...presentes, ...ausentes], aleatorio);
    exercicios.add(
      ExercicioLicaoCp({
        'tipo': 'classificar',
        'parte': 'Lei Seca, termos do artigo',
        'enunciado': 'Classifique cada termo pelo texto do $rotulo.',
        'explicacao':
            'Termo presente aparece no texto do $rotulo de $leiNome. Termo ausente nao aparece neste artigo.',
        'categorias': const ['Está no artigo', 'Não está no artigo'],
        'itens': itens,
        'respostas': [
          for (final item in itens)
            presentes.contains(item)
                ? 'Está no artigo'
                : 'Não está no artigo',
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
        'enunciado':
            'Organize os trechos na ordem em que aparecem no $rotulo.',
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
        'parte': 'Lei Seca, qual artigo',
        'enunciado':
            'Qual artigo de $leiNome traz este trecho? "${frases.first.length > 140 ? '${frases.first.substring(0, 137)}...' : frases.first}"',
        'explicacao': 'O trecho e do $rotulo de $leiNome.',
        'opcoes': _embaralhar(
          [for (final n in vizinhos) 'Art. $n'],
          aleatorio,
        ),
        'resposta': 'Art. $numeroInt',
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
          for (final palavra in palavrasCaca)
            palavra.padRight(largura, 'X'),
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
