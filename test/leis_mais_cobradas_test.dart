// Trava regra 571: Leis mais cobradas nas tres telas, nome
// completo nunca abreviatura do banco, ordem pela incidencia
// de questoes por area e relevancia de OAB e concurso.
import 'dart:io';

import 'package:estudos_juridicos_flutter/praticar_padrao_estudos.dart';
import 'package:flutter_test/flutter_test.dart';


// Regra 598: biblioteca quebrada em parts da mesma
// biblioteca. A trava le o arquivo principal mais as
// parts dele, senao procura no arquivo errado.
String _fonteBiblioteca(String caminho) {
  final principal = File(caminho).readAsStringSync();
  final pasta = caminho.substring(0, caminho.lastIndexOf('/') + 1);
  final partes = RegExp(r"^part '([^']+)';", multiLine: true)
      .allMatches(principal)
      .map((m) => File('$pasta${m.group(1)}').readAsStringSync());
  return [principal, ...partes].join('\n');
}

void main() {
  test('nome completo da lei pelo slug regra 571', () {
    expect(nomeCompletoLeiEstudos('lei:lei-abuso-autoridade', 'Abuso Aut.'),
        'Lei de Abuso de Autoridade');
    expect(nomeCompletoLeiEstudos('lei:lei-acao-popular', 'Ação Pop.'),
        'Lei da Ação Popular');
    expect(nomeCompletoLeiEstudos('lei:cf', 'Constituição Federal'),
        'Constituição Federal de 1988');
    expect(nomeCompletoLeiEstudos('lei:clt', 'CLT'),
        'Consolidação das Leis do Trabalho');
    expect(nomeCompletoLeiEstudos('lei:desconhecida', 'Nome do Banco'),
        'Nome do Banco');
    // Nenhum nome completo termina em abreviatura com ponto.
    for (final nome in nomesCompletosLeisEstudos.values) {
      expect(nome.endsWith('.'), isFalse, reason: nome);
    }
    expect(nomesCompletosLeisEstudos.length, greaterThanOrEqualTo(170));
  });

  test('ordem do ranking regra 571', () {
    expect(posicaoLeiMaisCobradaEstudos('lei:cf'), 1);
    expect(
        posicaoLeiMaisCobradaEstudos('cc') <
            posicaoLeiMaisCobradaEstudos('cp'),
        isTrue);
    expect(
        posicaoLeiMaisCobradaEstudos('cp') <
            posicaoLeiMaisCobradaEstudos('lei:lei-abuso-autoridade'),
        isTrue);
    final slugs = ['lei:lei-tortura', 'lei:cp', 'lei:cf', 'lei:cc']
      ..sort((a, b) => compararLeisMaisCobradasEstudos(a, '', b, ''));
    expect(slugs.first, 'lei:cf');
    expect(slugs[1], 'lei:cc');
    // Sem duplicado na ordem nomeada.
    expect(ordemLeisMaisCobradasEstudos.toSet().length,
        ordemLeisMaisCobradasEstudos.length);
  });

  test('tres telas com secao Leis mais cobradas regra 571', () {
    for (final arquivo in [
      'lib/flashcards_prime_pagina.dart',
      'lib/questoes_prime_pagina.dart',
      'lib/licoes_estrutura.dart',
    ]) {
      final fonte = _fonteBiblioteca(arquivo);
      expect(fonte.toLowerCase(), contains('leis mais cobradas'),
          reason: arquivo);
      expect(fonte, contains('criterioLeisMaisCobradasEstudos'),
          reason: arquivo);
      expect(fonte, contains('nomeCompletoLeiEstudos'), reason: arquivo);
      expect(fonte, isNot(contains('LEIS EM LISTA')), reason: arquivo);
    }
  });

  test('card compacto descricao uma linha antigas fora regra 580', () {
    // Descricao curta de uma linha, sem corte de sentido.
    expect(criterioLeisMaisCobradasEstudos, 'Mais cobradas em OAB e concurso.');
    expect(criterioLeisMaisCobradasEstudos.length, lessThanOrEqualTo(34));
    final licoes = File('lib/licoes_estrutura.dart').readAsStringSync();
    // Sem secao Constituicoes antigas embaixo da lista principal.
    expect(licoes, isNot(contains("_TituloSecaoLicoes('Constituições antigas')")));
    expect(licoes, contains('compacta: true'));
    expect(licoes, contains('maxLines: 1'));
    // Busca do catalogo continua achando constituicao antiga pelo
    // nome completo guardado no mapa compartilhado.
    expect(nomeCompletoLeiEstudos('lei:constituicao-1824', 'CF/1824'),
        'Constituição Imperial de 1824');
    for (final arquivo in [
      'lib/flashcards_prime_pagina.dart',
      'lib/questoes_prime_pagina.dart',
    ]) {
      final fonte = _fonteBiblioteca(arquivo);
      expect(fonte, contains('compacto: true'), reason: arquivo);
      expect(fonte, contains('maxLines: 1'), reason: arquivo);
    }
    final padrao =
        File('lib/praticar_padrao_estudos.dart').readAsStringSync();
    expect(padrao, contains('final bool compacto'));
    expect(padrao, contains('vertical: 10'));
  });
}
