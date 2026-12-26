import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:estudos_juridicos_flutter/questoes_flashcards_prime.dart';

void main() {
  test('regra 593 contagem materia curta assunto so da materia', () {
    final linhas = <Map<String, dynamic>>[
      {
        'disciplina': 'Direito Penal',
        'tema_central': 'Noções Fundamentais',
        'assunto': 'Princípios limitadores do poder punitivo estatal',
        'cargo': 'Concurso público',
        'banca': 'FGV',
        'ano': 2025,
      },
      {
        'disciplina': 'Direito Penal',
        'tema_central': 'Noções Fundamentais',
        'assunto': 'Fontes do Direito Penal',
        'cargo': 'Concurso público',
        'banca': 'FGV',
        'ano': 2025,
      },
      {
        'disciplina': 'Direito Penal',
        'tema_central': 'Tipicidade',
        'assunto': 'Conduta',
        'cargo': 'Concurso público',
        'banca': 'FGV',
        'ano': 2025,
      },
    ];
    final counts = contagensFiltroQuestoesPrime(
      linhas,
      segmentos: const ['concursos'],
      disciplinas: const ['Direito Penal'],
      materias: const ['Noções Fundamentais'],
    );
    expect(counts['total'], 2);
    expect((counts['materias'] as Map).keys, contains('Tipicidade'));
    expect((counts['assuntos'] as Map).keys, isNot(contains('Conduta')));
    expect(
      (counts['assuntos'] as Map).keys,
      contains('Princípios limitadores do poder punitivo estatal'),
    );
  });

  test('regra 593 ordem obrigatoria sem todos opcionais livres', () {
    // Filtro mora na part questoes_prime_pagina_filtro.dart, regra 598.
    final questoes =
        File('lib/questoes_prime_pagina_filtro.dart').readAsStringSync();
    final flashcards =
        File('lib/flashcards_prime_pagina.dart').readAsStringSync();
    final motor = File('lib/questoes_flashcards_prime_gateway.dart')
        .readAsStringSync();
    final sql = File(
      'docs/sql/filtro_segmento_area_materia_assunto_2026_12_24.sql',
    ).readAsStringSync();

    final ordemQuestoes = questoes.indexOf("rotulo: 'Segmento'");
    final areaQuestoes = questoes.indexOf("rotulo: 'Área'");
    final materiaQuestoes = questoes.indexOf("rotulo: 'Matéria'");
    final assuntoQuestoes = questoes.indexOf("rotulo: 'Assunto'");
    expect(ordemQuestoes, lessThan(areaQuestoes));
    expect(areaQuestoes, lessThan(materiaQuestoes));
    expect(materiaQuestoes, lessThan(assuntoQuestoes));
    expect(questoes, isNot(contains("'Todas as disciplinas'")));
    expect(questoes, isNot(contains("'Todos os assuntos'")));
    expect(questoes, contains('Opcional, sem filtro de status'));
    expect(questoes, contains('Opcional, sem filtro de banca'));
    expect(questoes, contains('Opcional, sem filtro de ano'));
    expect(questoes, contains("'20 questões, padrão'"));
    expect(questoes, contains('_passosObrigatorios'));

    final ordemCards = flashcards.indexOf("rotulo: 'Segmento'");
    final areaCards = flashcards.indexOf("rotulo: 'Área'");
    final materiaCards = flashcards.indexOf("rotulo: 'Matéria'");
    final assuntoCards = flashcards.indexOf("rotulo: 'Assunto'");
    expect(ordemCards, lessThan(areaCards));
    expect(areaCards, lessThan(materiaCards));
    expect(materiaCards, lessThan(assuntoCards));
    expect(flashcards, isNot(contains("title: const Text('Todos'")));
    expect(flashcards, isNot(contains('Todos os cards')));
    expect(flashcards, isNot(contains('Tipo de Flashcard')));
    expect(flashcards, contains('Opcional, sem filtro de status'));
    expect(flashcards, contains("'20 flashcards, padrão'"));
    expect(flashcards, contains("valor: 'lei_artigo'"));

    expect(motor, contains("'_materias': f.materias.isEmpty"));
    expect(motor, contains("q = q.inFilter('subtema', f.assuntos)"));
    expect(sql, contains('flashcards_filtro_counts'));
    expect(sql, contains('limit 1000'));
  });
}
