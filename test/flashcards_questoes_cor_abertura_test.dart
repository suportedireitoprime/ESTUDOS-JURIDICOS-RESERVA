import 'dart:io';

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
  test('regra 529 cor por funcao, sem quadrado e abertura instantanea', () {
    final tema = File('lib/tema_estudos.dart').readAsStringSync();
    final flash = File('lib/flashcards_prime_pagina.dart').readAsStringSync();
    final questoes = _fonteBiblioteca('lib/questoes_prime_pagina.dart');
    final simulados =
        File('lib/simulados_prime_pagina.dart').readAsStringSync();
    final rotas = File('lib/rotas_deferred.dart').readAsStringSync();
    final praticar = File('lib/praticar_opcoes.dart').readAsStringSync();

    expect(tema, contains('corFlashcardsEstudos = Color(0xFF38BDF8)'));
    expect(tema, contains('corQuestoesEstudos = Color(0xFFE11D48)'));
    expect(flash, contains('0xFF38BDF8'));
    expect(flash, isNot(contains('0xFF1E3A8A')));
    expect(questoes, contains('0xFFE11D48'));
    expect(praticar, contains('Icons.quiz_outlined,\n      Color(0xFFE11D48)'));
    expect(
        praticar, contains('Icons.style_outlined,\n      Color(0xFF38BDF8)'));

    // Circulo direto sobre o painel, sem quadrado atras.
    for (final fonte in [flash, questoes, simulados]) {
      expect(fonte, contains('sem quadrado'));
    }

    // Abertura sem tela de carregamento segurando.
    expect(flash, contains('bool _carregando = false;'));
    expect(flash, contains('List<_Area> _areas = _areasReserva;'));
    expect(questoes, isNot(contains('LinearProgressIndicator(minHeight: 2)')));
    expect(rotas, contains('questoes_pagina.loadLibrary,\n      flashcards_pagina.loadLibrary'));
  });
}
