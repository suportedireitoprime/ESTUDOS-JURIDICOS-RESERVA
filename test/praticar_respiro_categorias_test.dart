import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:estudos_juridicos_flutter/questoes_flashcards_prime.dart';

void main() {
  test('regra 557 respiro unico e decks so categorias', () {
    final padrao = File('lib/praticar_padrao_estudos.dart').readAsStringSync();
    expect(padrao, contains('margemPaginaPraticarEstudos'));
    expect(padrao, contains('respiroSecaoPraticarEstudos = 26'));
    expect(padrao, contains('respiroBlocoPraticarEstudos = 16'));
    expect(padrao, contains('respiroItemPraticarEstudos = 12'));
    expect(padrao, contains('DeckCategoriaPraticarEstudos'));
    expect(padrao, contains('AcaoTopoPraticarEstudos'));
    final flash = File('lib/flashcards_prime_pagina.dart').readAsStringSync();
    expect(flash, contains("titulo: 'Códigos'"));
    expect(flash, isNot(contains("titulo: 'Código Penal',\n                    sub:")));
    expect(flash, contains('_escolhaLeiFlashcards'));
    // Regra 598: Questoes quebrada em parts da mesma biblioteca.
    final questoes = [
      'lib/questoes_prime_pagina.dart',
      'lib/questoes_prime_pagina_apoio.dart',
      'lib/questoes_prime_pagina_tela.dart',
      'lib/questoes_prime_pagina_filtro.dart',
    ].map((f) => File(f).readAsStringSync()).join('\n');
    expect(questoes, contains('_escolhaLeiQuestoes'));
    expect(questoes, contains('_abrirTrilhaQuestao(area)'));
    final licoes = File('lib/licoes_estrutura.dart').readAsStringSync();
    expect(licoes, contains('licoes-carrossel-categorias'));
    expect(licoes, contains('_escolhaLeiLicoes'));
    expect(licoes, isNot(contains('Constituição e códigos')));
    // Um carrossel so por tela, correcao 23:15 deck repetido.
    int vezes(String fonte, String trecho) => trecho.allMatches(fonte).length;
    expect(vezes(questoes, 'DECKS POR CATEGORIA'), 1);
    expect(vezes(questoes, 'questoes-carrossel-decks'), 1);
    expect(vezes(flash, 'DECKS POR CATEGORIA'), 1);
    expect(vezes(flash, 'flashcards-carrossel-decks'), 1);
    expect(vezes(licoes, 'licoes-carrossel-categorias'), 1);
  });

  test('regra 557 sessao lei artigo parte e verso limpo', () {
    const lei = FlashcardPrime(
      id: '1', pergunta: 'Pergunta', resposta: 'Resposta do caput.',
      area: 'Direito Penal', tema: 'Homicídio', tipo: 'conceitual',
      artigoNumero: '121', baseLegal: 'Código Penal, art. 121, caput',
      dica: 'Resposta do caput.', reforco: 'Dica: Resposta do caput.',
    );
    final rotulos = rotulosFlashcardPrime(lei);
    expect(rotulos.$1, 'LEI');
    expect(rotulos.$2, 'Código Penal');
    expect(rotulos.$3, 'ARTIGO');
    expect(rotulos.$4, 'Art. 121');
    expect(rotulos.$5, ('PARTE', 'Caput'));
    expect(extrasFlashcardPrime(lei).length, 1);
    const materia = FlashcardPrime(
      id: '2', pergunta: 'P', resposta: 'R',
      area: 'Direito Ambiental', tema: 'Direito Ambiental',
      subtema: 'Reserva Legal',
    );
    expect(rotulosFlashcardPrime(materia).$1, 'TEMA');
    expect(rotulosFlashcardPrime(materia).$4, 'Reserva Legal');
    // Regra 598: sessao quebrada em parts da mesma biblioteca.
    final fonte = [
      'lib/questoes_flashcards_prime.dart',
      'lib/questoes_flashcards_prime_dados.dart',
      'lib/questoes_flashcards_prime_gateway.dart',
      'lib/questoes_flashcards_prime_componentes.dart',
      'lib/questoes_flashcards_prime_tela_questoes.dart',
      'lib/questoes_flashcards_prime_tela_flashcards.dart',
    ].map((f) => File(f).readAsStringSync()).join('\n');
    expect(fonte, contains('Color(0xFF16A34A)'));
    expect(fonte, isNot(contains('Toque para virar')));
    expect(fonte, isNot(contains('Toque para voltar')));
    expect(fonte, isNot(contains('flashcard-tema-topico-verso')));
    expect(
      formatarListaNumeradaEstudos(
          'São requisitos: 1. Capacidade. 2. Objeto lícito. 3. Forma prescrita.'),
      'São requisitos:\n\n1. Capacidade.\n\n2. Objeto lícito.\n\n3. Forma prescrita.',
    );
    expect(
      formatarListaNumeradaEstudos('Art. 121 do Código Penal, Lei 8.666 de 1993.'),
      'Art. 121 do Código Penal, Lei 8.666 de 1993.',
    );
  });
}
