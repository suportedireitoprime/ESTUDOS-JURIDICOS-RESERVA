import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('regra 631 brilho do painel do Blog roxo igual a capa', () {
    final blog = File('lib/blog.dart').readAsStringSync();
    expect(blog, contains('const _roxoPainelBlog = Color(0xFFA855F7)'));
    expect(blog, contains('corDestaque: _roxoPainelBlog'));
    expect(blog, contains('Color(0xFF4C1D95)'));
    // Regra 631: so o brilho e o veu do painel sao roxos, o
    // vermelho principal continua no resto da tela. A trava
    // confere o trecho do painel, sem vermelho nele.
    final inicioPainel = blog.indexOf('blog-filosofo-roxo');
    final trechoPainel = blog.substring(inicioPainel, inicioPainel + 4000);
    expect(trechoPainel, contains('corDestaque: _roxoPainelBlog'));
    expect(trechoPainel, isNot(contains('Color(0xFF7F1D1D)')));
    expect(trechoPainel, isNot(contains('corDestaque: _principal')));
  });
}
