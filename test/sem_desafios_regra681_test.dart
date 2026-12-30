// Trava regra 681: sem desafios em Questoes, Licoes e
// Flashcards, minimalista e direto, pessoa escolhe e responde.
// Funcoes e rotas vivas por dentro, so a interface esconde.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('regra 681 sem desafio nas tres funcoes', () {
    final questoes =
        File('lib/questoes_prime_pagina_tela.dart').readAsStringSync();
    final flash = File('lib/flashcards_prime_pagina.dart').readAsStringSync();
    final licoes = File('lib/licoes_estrutura.dart').readAsStringSync();
    final busca = File('lib/busca_geral_inicio.dart').readAsStringSync();
    final universal = File('lib/busca_universal.dart').readAsStringSync();
    final padrao = File('lib/praticar_padrao_estudos.dart').readAsStringSync();
    // Sem card de desafio nem meta na interface das tres.
    expect(questoes, isNot(contains("Key('questoes-desafio-hoje')")));
    expect(flash, isNot(contains("Key('flashcards-desafio-hoje')")));
    expect(questoes, isNot(contains('metaHoje')));
    expect(flash, isNot(contains('metaHoje')));
    expect(licoes, isNot(contains('metaHoje')));
    expect(flash, isNot(contains('Desafio de hoje')));
    // Questoes nao chama mais a RPC de desafio na abertura.
    expect(questoes, isNot(contains("rpc('questoes_desafio_status')")));
    // Busca sem desafio, Praticar abre o hub basico de escolha.
    expect(busca, isNot(contains('Desafios por lei')));
    expect(busca, contains('TelaPraticarOpcoesVacatio'));
    expect(universal, isNot(contains('capítulos e desafios')));
    // Basico preservado: escolher materia, deck e responder.
    expect(questoes, contains("Key('questoes-busca-areas')"));
    expect(flash, contains("Key('flashcards-busca-materias')"));
    expect(licoes, contains('licoes-carrossel-categorias'));
    // Reversivel: componentes e telas vivos por dentro.
    expect(padrao, contains('class DesafioHojePraticarEstudos'));
    expect(licoes, contains('class _CartaoDesafioDiarioLicoes'));
    expect(questoes, contains('_desafiosPage'));
  });
}
