import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// Regra 603, ordem de Wesley em 2026-12-24: negrito so em titulo
// ou destaque pontual, resto texto normal w400, com protecao
// global contra o negrito forcado do aparelho. Teto de contagem
// so cai, nunca sobe sem ordem nova.
void main() {
  test('regra 603 negrito so titulo ou destaque, teto so cai', () {
    var forte = 0;
    var medio = 0;
    var normal = 0;
    for (final arquivo in Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))) {
      // Cena de animacao do admin e desenho, nao texto de tela.
      if (arquivo.path.contains('admin_animacoes_motor1829')) continue;
      final fonte = arquivo.readAsStringSync();
      forte += RegExp(r'FontWeight\.(bold|w600|w700|w800|w900)')
          .allMatches(fonte)
          .length;
      medio += 'FontWeight.w500'.allMatches(fonte).length;
      normal += 'FontWeight.w400'.allMatches(fonte).length;
    }
    // Antes da regra: 1789 fortes e 98 medios em lib. Mescla em
    // 2026-12-24 sobre a regra 598: 706 fortes, 1 medio, 1387 w400.
    // Build 180, regras 640 a 657: telas novas de Resumos, Inicio
    // novo e motion em escala somaram titulos e destaques,
    // medido 731 fortes, 1 medio, 1400 w400. Teto novo travado
    // no medido, so cai daqui.
    expect(forte, lessThanOrEqualTo(731),
        reason: 'peso forte so em titulo ou destaque pontual');
    expect(medio, lessThanOrEqualTo(1));
    expect(normal, greaterThanOrEqualTo(1400),
        reason: 'corpo, lista, busca e descricao em w400 explicito');

    final main = File('lib/main.dart').readAsStringSync();
    expect(main, contains('boldText: false'),
        reason: 'protecao global contra negrito forcado na raiz');
    expect(main, contains('bodyLarge: TextStyle(fontSize: 15, '
        'fontWeight: FontWeight.w400'));
    expect(main, contains('hintStyle: const TextStyle(color: corMutedTexto, '
        'fontWeight: FontWeight.w400)'));

    final simulados =
        File('lib/simulados_prime_pagina.dart').readAsStringSync();
    expect(simulados, contains('subtitle: Text(_subtituloHistorico(h))'));
    expect(simulados, contains('Suas sessões salvas, toque para retomar'));

    // Ideia Central do Vade em w400, marcador do artigo em
    // negrito e corpo normal, quebra de caput, paragrafo e
    // inciso preservada nas linhas do texto.
    final ideia =
        File('lib/artigo_estudo_conteudo.dart').readAsStringSync();
    expect(ideia, contains('conteudo.ideiaCentral'));
    final trechoIdeia = ideia.substring(ideia.indexOf("'IDEIA CENTRAL'"));
    expect(trechoIdeia.substring(0, 900), contains('FontWeight.w400'));
    expect(trechoIdeia.substring(0, 900),
        isNot(contains('FontWeight.w700')));
    final artigo = File('lib/artigo_texto_vacatio.dart').readAsStringSync();
    expect(artigo,
        contains('final negrito = TextStyle(fontWeight: FontWeight.w700'));
    expect(artigo, contains('const normal = TextStyle(fontWeight: FontWeight.w400)'));
  });
}
