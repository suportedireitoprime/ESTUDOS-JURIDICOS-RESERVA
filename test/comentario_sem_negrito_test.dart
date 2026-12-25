import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('regra 602 comentario Questoes sem negrito peso normal', () {
    final arquivoQuestoes = File(
      'lib/questoes_flashcards_prime_tela_questoes.dart',
    );
    final questoes = arquivoQuestoes.existsSync()
        ? arquivoQuestoes.readAsStringSync()
        : File('lib/questoes_flashcards_prime.dart').readAsStringSync();
    final inicio = questoes.indexOf('void _abrirComentario');
    final fim = questoes.indexOf('void _abrirGrade', inicio);
    expect(inicio, greaterThanOrEqualTo(0));
    expect(fim, greaterThan(inicio));
    final comentario = questoes.substring(inicio, fim);

    expect(
      comentario.contains('PesoNormalSemNegritoForcadoEstudos'),
      isTrue,
    );
    expect(comentario.contains('FontWeight.w400'), isTrue);
    for (final peso in ['w500', 'w600', 'w700', 'w800', 'w900', 'bold']) {
      expect(
        comentario.contains('FontWeight.$peso'),
        isFalse,
        reason: 'comentario nao pode usar FontWeight.$peso',
      );
    }
    expect(questoes.contains("'FUNDAMENTO RÁPIDO'"), isTrue);
    expect(
      questoes.contains(
        'PesoNormalSemNegritoForcadoEstudos(\n'
        '                              child: Text(\n'
        '                                fundamento,',
      ),
      isTrue,
    );

    final arquivoFlashcards = File(
      'lib/questoes_flashcards_prime_tela_flashcards.dart',
    );
    final flashcards = arquivoFlashcards.existsSync()
        ? arquivoFlashcards.readAsStringSync()
        : questoes;
    expect(flashcards.contains('flashcard-pergunta-peso-normal'), isTrue);
    expect(flashcards.contains('flashcard-resposta-peso-normal'), isTrue);
    expect(
      'PesoNormalSemNegritoForcadoEstudos'.allMatches(flashcards).length,
      greaterThanOrEqualTo(2),
    );

    final licoes = File('lib/licoes_estrutura.dart').readAsStringSync();
    for (final peso in ['w500', 'w600', 'w700', 'w800', 'w900', 'bold']) {
      expect(
        licoes.contains('FontWeight.$peso'),
        isFalse,
        reason: 'licoes nao pode usar FontWeight.$peso no conteudo',
      );
    }
  });
}
