import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('regra 631 brilho do painel do Blog roxo igual a capa', () {
    final blog = File('lib/blog.dart').readAsStringSync();
    expect(blog, contains('const _roxoPainelBlog = Color(0xFFA855F7)'));
    expect(blog, contains('corDestaque: _roxoPainelBlog'));
    expect(blog, contains('Color(0xFF4C1D95)'));
    expect(blog, isNot(contains('Color(0xFF7F1D1D)')));
  });
}
