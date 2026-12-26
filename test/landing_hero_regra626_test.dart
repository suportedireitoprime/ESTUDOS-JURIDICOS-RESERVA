import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('regra 626 landing hero imagens e botao sem rolar', () {
    final fonte = File('lib/landing_page.dart').readAsStringSync();
    expect(fonte, contains('landing-lei-grifada.webp'));
    expect(fonte, contains('landing-estudo-app.webp'));
    expect(fonte, contains('altura: tamanho.height'));
    expect(fonte, isNot(contains('math.max(tamanho.height, 760)')));
    expect(File('assets/images/landing/landing-lei-grifada.webp').existsSync(), isTrue);
    expect(File('assets/images/landing/landing-estudo-app.webp').existsSync(), isTrue);
  });
}
