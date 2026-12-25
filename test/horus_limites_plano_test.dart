import 'dart:io';

import 'package:estudos_juridicos_flutter/horus.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('regra 544 limite de PDF do Horus', () {
    expect(pdfDentroLimiteHorus(bytes: limitePdfHorusBytes, paginas: 100),
        isTrue);
    expect(
        pdfDentroLimiteHorus(bytes: limitePdfHorusBytes + 1, paginas: 10),
        isFalse);
    expect(pdfDentroLimiteHorus(bytes: 1000, paginas: 101), isFalse);
    expect(limitePdfHorusDiaPlano, 10);
    expect(limitePdfHorusTeste, 1);
  });

  test('regra 544 plano ativo, teste valido e teste acabou', () {
    final inicio = DateTime(2026, 12, 23, 22);
    expect(
        decisaoAcessoHorus(
            planoAtivo: true, primeiroContato: null, agora: inicio),
        DecisaoHorus.planoAtivo);
    expect(
        decisaoAcessoHorus(
            planoAtivo: false,
            primeiroContato: inicio,
            agora: inicio.add(const Duration(days: 2))),
        DecisaoHorus.testeValido);
    expect(
        decisaoAcessoHorus(
            planoAtivo: false,
            primeiroContato: inicio,
            agora: inicio.add(const Duration(days: 3))),
        DecisaoHorus.testeAcabou);
    expect(mensagemTesteAcabouHorus, contains('tempo de teste'));
    expect(mensagemTesteAcabouHorus, contains('ative um plano'));
  });

  test('regra 544 descricao do Horus sem negrito', () {
    final fonte = File('lib/horus.dart').readAsStringSync();
    expect(fonte, contains('capacidade.descricao'));
    expect('FontWeight.w400'.allMatches(fonte).length,
        greaterThanOrEqualTo(6));
    expect(fonte, contains('1 PDF por vez, ate 20 MB e 100 paginas'));
  });
}
