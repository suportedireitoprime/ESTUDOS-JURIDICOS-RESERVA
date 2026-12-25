import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('todo grupo da busca geral existe na ordem declarada', () {
    final fonte = File('lib/busca_geral_inicio.dart').readAsStringSync();
    final ordem = RegExp(r"static const _ordemGrupos = \[([^\]]+)\]")
        .firstMatch(fonte)!
        .group(1)!;
    final declarados = RegExp(r"'([^']+)'")
        .allMatches(ordem)
        .map((m) => m.group(1)!)
        .toSet();
    final usados = <String>{
      for (final m in RegExp(r"grupo: '([^']+)'").allMatches(fonte))
        m.group(1)!,
      // Grupo ternario de questoes e flashcards.
      for (final m
          in RegExp(r"grupo: questao \? '([^']+)' : '([^']+)'")
              .allMatches(fonte)) ...[m.group(1)!, m.group(2)!],
    };
    // Grupo fora da ordem entra na contagem e nunca renderiza:
    // foi o filme invisivel da busca geral.
    expect(usados.difference(declarados), isEmpty);
    expect(declarados, contains('Vídeos e filmes'));
  });
}
