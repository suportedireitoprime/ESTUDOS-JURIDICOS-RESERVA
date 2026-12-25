import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// Regra 599, ordem de Wesley em 2026-12-24 pelo reel das 31
// melhorias de performance. Trava so do que ja aplica e da para
// contar sem servico novo: script externo zero na abertura,
// fonte local, deferred fora da abertura e select estrela so
// caindo. Redis, varias instancias, OpenTelemetry e RUM so com
// medicao e decisao de custo registrada.
void main() {
  test('performance 31 regra 599 tetos contaveis', () {
    final index = File('web/index.html').readAsStringSync();
    final scriptExterno =
        RegExp(r'<script[^>]+src="https?://').allMatches(index).length;
    expect(scriptExterno, 0,
        reason: 'script de terceiro voltou para a abertura');

    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec, contains('assets/fonts/barlow-400.ttf'));
    expect(pubspec, isNot(contains('fonts.googleapis.com')));

    final lib = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .toList();
    var deferred = 0;
    var selectEstrela = 0;
    for (final f in lib) {
      final fonte = f.readAsStringSync();
      deferred += 'deferred as'.allMatches(fonte).length;
      selectEstrela += ".select('*')".allMatches(fonte).length;
      selectEstrela += '.select("*")'.allMatches(fonte).length;
    }
    expect(deferred, greaterThanOrEqualTo(76));
    // Medido 15 em 2026-12-24, so cai, coluna nomeada sempre.
    expect(selectEstrela, lessThanOrEqualTo(15));
  });
}
