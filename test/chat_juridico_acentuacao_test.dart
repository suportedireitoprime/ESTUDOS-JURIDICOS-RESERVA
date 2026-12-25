import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:estudos_juridicos_flutter/chat_juridico.dart';

void main() {
  test('regra 617 reparo devolve acentuacao completa da resposta', () {
    const semAcento =
        'Furto e a subtracao sem violencia, enquanto roubo e a '
        'subtracao com emprego de violencia ou grave ameaca a pessoa. '
        'Artigo 155 e Artigo 157 do Codigo Penal, numero 2.848, '
        'disponivel no Planalto. Nao ha duvida: a acao e juridica.';
    final reparado = repararAcentuacaoChatJuridico(semAcento);
    expect(reparado, contains('subtração'));
    expect(reparado, contains('violência'));
    expect(reparado, contains('ameaça'));
    expect(reparado, contains('Código Penal'));
    expect(reparado, contains('número'));
    expect(reparado, contains('disponível'));
    expect(reparado, contains('Não'));
    expect(reparado, contains('ação'));
    expect(reparado, contains('jurídica'));
    expect(reparado, isNot(contains('subtracao')));
    expect(reparado, isNot(contains('violencia')));
  });

  test('regra 617 nao mexe em palavra ja acentuada nem em link', () {
    const texto =
        'A subtração é violência. Veja http://www.planalto.gov.br '
        'e o artigo 121, homicídio simples.';
    expect(repararAcentuacaoChatJuridico(texto), texto);
  });

  test('regra 617 prompt do chat exige acentuacao completa', () {
    final fonte = File('lib/chat_juridico.dart').readAsStringSync();
    expect(fonte, contains('acentuação completa'));
    expect(fonte, contains('subtração, violência, ameaça, código, número, disponível e é'));
    expect(fonte, contains('Nunca responda sem acentos'));
  });
}
