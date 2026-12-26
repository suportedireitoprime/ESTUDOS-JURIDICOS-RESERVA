import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// Regra 657, correcao de Wesley em 2026-12-26: sao mais de
// duzentas animacoes, aplicar o flutter_motion_studio em
// escala e nao so piloto. Trava de contagem: wrappers nos
// cinco arquivos motion, telas reais usando, pacote fora da
// abertura e nenhuma rota com fade do pacote.
void main() {
  test('motion em escala, contagem e abertura intacta', () {
    final arquivosMotion = [
      'lib/motion_studio_estudos.dart',
      'lib/motion_conta_estudos.dart',
      'lib/motion_estudo_estudos.dart',
      'lib/motion_navegacao_estudos.dart',
      'lib/motion_cenas_estudos.dart',
    ];
    var wrappers = 0;
    for (final caminho in arquivosMotion) {
      final texto = File(caminho).readAsStringSync();
      expect(texto, contains('flutter_motion_studio'));
      expect(texto, isNot(contains('SharedAxisRoute(')));
      expect(texto, isNot(contains('SharedAxisTransition(')));
      wrappers += RegExp(r'class \w+ extends (StatelessWidget|StatefulWidget)')
          .allMatches(texto)
          .length;
    }
    expect(wrappers, greaterThanOrEqualTo(190));

    final importadores = Directory('lib')
        .listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .where((f) => f.readAsStringSync().contains("import 'motion_"))
        .map((f) => f.uri.pathSegments.last)
        .toSet();
    expect(importadores.length, greaterThanOrEqualTo(40));
    // Abertura intacta: main, inicio, login e onboarding fora.
    expect(importadores, isNot(contains('main.dart')));
    expect(importadores, isNot(contains('inicio.dart')));
    expect(importadores, isNot(contains('login.dart')));
    expect(importadores, isNot(contains('onboarding.dart')));
  });
}
