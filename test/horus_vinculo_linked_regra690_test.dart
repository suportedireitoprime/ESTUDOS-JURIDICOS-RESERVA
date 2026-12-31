import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:estudos_juridicos_flutter/horus.dart';

void main() {
  test('regra 690 escolhe vinculo verificado mais recente', () {
    final escolhido = escolherVinculoHorus([
      {'id': 'nova-sem-verificar', 'verified_at': null},
      {'id': 'antiga-verificada', 'verified_at': '2026-08-08T00:00:00Z'},
      {'id': 'trocada', 'verified_at': '2026-12-01T00:00:00Z'},
    ]);
    expect(escolhido?['id'], 'trocada');
    expect(escolherVinculoHorus([]), isNull);
  });

  test('regra 690 nome preferido ganha do nome do perfil', () {
    const status = StatusHorus(
      logado: true,
      nomePerfil: 'WN7 Corporation',
      nomePreferido: 'Wesley',
    );
    expect(status.nomeExibicao, 'Wesley');
    const vazio = StatusHorus(logado: true);
    expect(vazio.nomeExibicao, '');
  });

  test('regra 690 cache so da mesma conta', () {
    const cache = StatusHorus(logado: true, usuarioId: 'a');
    expect(cacheHorusDaConta(cache, 'a'), isTrue);
    expect(cacheHorusDaConta(cache, 'b'), isFalse);
    expect(cacheHorusDaConta(cache, null), isFalse);
  });

  test('regra 690 fonte le e escreve pelo vinculo ligado', () {
    final fonte = File('lib/horus.dart').readAsStringSync();
    expect(fonte.contains('linked_user_id.eq.'), isTrue);
    expect(fonte.contains("column: 'linked_user_id'"), isTrue);
    expect(fonte.contains('horus:status-cache:v2'), isTrue);
  });
}
