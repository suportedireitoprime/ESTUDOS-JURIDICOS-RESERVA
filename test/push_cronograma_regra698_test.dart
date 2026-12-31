import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('regra 698 cronograma piloto, teto e silencio', () {
    final funcao =
        File('supabase/functions/push-cronograma/index.ts')
            .readAsStringSync();
    expect(funcao.contains('PUSH_CRONOGRAMA_TODOS'), isTrue);
    expect(funcao.contains("eq(\"piloto\", true)"), isTrue);
    expect(funcao.contains('cronograma:'), isTrue);
    expect(funcao.contains('jaHoje >= 2'), isTrue);
    expect(funcao.contains('somente_servidor'), isTrue);
    for (final tipo in [
      'continuar_livro',
      'continuar_estudo',
      'licao_dia',
      'revisao_vencida',
      'resumo_dia',
      'audiobook',
      'radar_novidade',
    ]) {
      expect(funcao.contains(tipo), isTrue, reason: tipo);
    }
  });

  test('regra 698 tabela nova com RLS e dono', () {
    final sql = File('supabase/push-cronograma-regra698.sql')
        .readAsStringSync();
    expect(sql.contains('enable row level security'), isTrue);
    expect(sql.contains('revoke all'), isTrue);
    expect(sql.contains('auth.uid() = user_id'), isTrue);
    expect(sql.contains('unique (user_id, tipo)'), isTrue);
  });
}
