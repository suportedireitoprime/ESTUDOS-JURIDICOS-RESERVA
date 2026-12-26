// Parte de questoes_prime_pagina.dart, regra 598: apoio da
// tela de Questoes, mesma biblioteca, sem mudar comportamento.
// Decks por categoria, leis mais cobradas e materias da busca
// em extensao do estado para a tela caber no teto da regra 597.
part of 'questoes_prime_pagina.dart';

extension _ApoioPaginaQuestoes on _PaginaState {
  // Leis mais cobradas, regra 571: area juridica do banco
  // ligada a lei principal dela, ordem pela contagem real de
  // questoes da area, nome completo da lei e posicao do
  // ranking compartilhado. Area sem lei principal fica so em
  // Materias, nada inventado.
  String? _slugLeiAreaQuestao(String nome) {
    final n = _normalizarNomeArea(nome);
    const mapa = <String, String>{
      'direito constitucional': 'cf',
      'direito civil': 'cc',
      'direito processual civil': 'cpc',
      'direito tributario': 'ctn',
      'direito administrativo': 'lei-servidor',
      'direito processual penal': 'cpp',
      'direito do trabalho': 'clt',
      'direito empresarial': 'lei-sa',
      'direito penal': 'cp',
      'direito previdenciario': 'lei-beneficios',
      'direito financeiro e economico': 'lei-lrf',
      'direitos humanos': 'cadh',
      'direito ambiental': 'lei-meio-ambiente',
      'direito processual do trabalho': 'clt',
      'direito do consumidor': 'cdc',
      'etica profissional': 'estatuto-oab',
      'direito eleitoral': 'ce',
      'eca': 'estatuto-eca',
      'legislacao de transito': 'ctb',
      'direito notarial e registral': 'lei-registros-publicos',
      'direito internacional': 'cadh',
      'direito da crianca e do adolescente': 'estatuto-eca',
      'estatuto da pessoa idosa': 'estatuto-idoso',
      'direito agrario': 'estatuto-terra',
      'direito digital e lgpd': 'lei-lgpd',
      'direito municipal': 'estatuto-cidade',
      'direito imobiliario': 'lei-inquilinato',
      'direito da saude': 'lsus',
      'direito maritimo e aeronautico': 'cba',
    };
    return mapa[n];
  }

  List<Map<String, dynamic>> _leisMaisCobradasQuestoes() {
    final busca = _normalizarNomeArea(_buscaAreas);
    final leis = [
      for (final a in _areas)
        if (_slugLeiAreaQuestao(_s(a['area'] ?? a['disciplina'])) != null &&
            (busca.isEmpty ||
                _normalizarNomeArea(
                  nomeCompletoLeiEstudos(
                    _slugLeiAreaQuestao(_s(a['area'] ?? a['disciplina']))!,
                    '',
                  ),
                ).contains(busca) ||
                _normalizarNomeArea(_s(a['area'] ?? a['disciplina']))
                    .contains(busca)))
          a,
    ]..sort((a, b) {
        final totalA = _i(a['total'] ?? a['total_questoes']);
        final totalB = _i(b['total'] ?? b['total_questoes']);
        final c = totalB.compareTo(totalA);
        if (c != 0) return c;
        return compararLeisMaisCobradasEstudos(
          _slugLeiAreaQuestao(_s(a['area'] ?? a['disciplina']))!,
          '',
          _slugLeiAreaQuestao(_s(b['area'] ?? b['disciplina']))!,
          '',
        );
      });
    return leis;
  }

  // Materias da busca, na ordem que ja veio do banco, maior
  // contagem primeiro. Sem alternancia abaixo da busca, regra 553.
  List<Map<String, dynamic>> _areasVisiveisQuestoes() {
    final busca = _normalizarNomeArea(_buscaAreas);
    if (busca.isEmpty) return _areas;
    return [
      for (final a in _areas)
        if (_normalizarNomeArea(_s(a['area'] ?? a['disciplina']))
            .contains(busca))
          a,
    ];
  }

  // Deck de leis do carrossel, regra 553: soma real das areas do
  // grupo, progresso respondidas sobre total e acerto da conta.
  // Grupo sem area no banco nasce honesto, sem contagem inventada.
  Map<String, dynamic> _deckQuestoes(
    String titulo,
    bool Function(String nome) entra,
  ) {
    final areas = [
      for (final a in _areas)
        if (entra(_s(a['area'] ?? a['disciplina']))) a,
    ];
    int soma(String chave) => areas.fold(0, (t, a) => t + _i(a[chave]));
    final total = areas.fold<int>(
      0,
      (t, a) => t + _i(a['total'] ?? a['total_questoes']),
    );
    return {
      'titulo': titulo,
      'disciplinas': [for (final a in areas) _s(a['area'] ?? a['disciplina'])],
      'total': total,
      'respondidas': soma('respondidas'),
      'acertos': soma('acertos_area'),
    };
  }

  List<Map<String, dynamic>> _decksQuestoes() {
    bool tem(String nome, List<String> partes) =>
        partes.any(_normalizarNomeArea(nome).contains);
    bool estatuto(String n) => tem(n, [
      'eca',
      'crianca e do adolescente',
      'pessoa idosa',
      'pessoa com deficiencia',
    ]);
    bool penais(String n) => tem(n, [
      'legislacao extravagante',
      'direito penal comum',
      'lei penal especial',
      'leis penais especiais',
    ]);
    bool oab(String n) => tem(n, ['etica profissional', 'estatuto da oab']);
    // Regra 566: sem Jurisprudencia, Sumulas ja sao a
    // jurisprudencia. Predicados exclusivos por prioridade para
    // nao contar a mesma area em dois decks.
    return [
      _deckQuestoes('Constituição', (n) => tem(n, ['constitucional'])),
      _deckQuestoes(
        'Códigos',
        (n) =>
            !tem(n, ['constitucional']) &&
            !penais(n) &&
            tem(n, [
              'penal',
              'civil',
              'trabalho',
              'tributario',
              'consumidor',
              'eleitoral',
              'militar',
              'empresarial',
              'transito',
              'processual',
            ]),
      ),
      _deckQuestoes('Estatutos', estatuto),
      _deckQuestoes('Súmulas', (n) => tem(n, ['sumula'])),
      _deckQuestoes('Leis Penais Especiais', penais),
      _deckQuestoes(
        'Leis Especiais',
        (n) =>
            grupoAreaQuestaoEstudos(n) == 'Leis especiais' &&
            !estatuto(n) &&
            !penais(n) &&
            !oab(n),
      ),
      _deckQuestoes('OAB', oab),
    ];
  }
}
