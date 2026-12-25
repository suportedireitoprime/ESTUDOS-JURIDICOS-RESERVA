import 'dart:io';

import 'package:estudos_juridicos_flutter/animacao_joao_literal.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('João literal usa o asset aprovado e os 13 áudios', () {
    expect(
      TelaAnimacaoJoaoLiteral.assetHtml,
      'assets/animacoes/joao/index.html',
    );
    final html = File(TelaAnimacaoJoaoLiteral.assetHtml);
    expect(html.existsSync(), isTrue);
    expect(html.lengthSync(), 423772);
    final audios = Directory('assets/animacoes/joao/assets/audio')
        .listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('.mp3'))
        .toList();
    expect(audios, hasLength(13));
    final texto = html.readAsStringSync();
    for (final audio in audios) {
      final nome = audio.uri.pathSegments.last;
      expect(texto, contains('assets/audio/$nome'), reason: nome);
    }
  });

  test('web não usa loadFlutterAsset e Android mantém WebView', () {
    final tela = File('lib/animacao_joao_literal.dart').readAsStringSync();
    expect(tela, contains('kIsWeb'));
    expect(tela, contains('joaoLiteralWeb'));
    final web = File('lib/animacao_joao_web.dart').readAsStringSync();
    expect(web, contains('HTMLIFrameElement'));
    expect(web, contains("Uri.base.resolve('assets/\$assetHtml')"));
    expect(web, isNot(contains('loadFlutterAsset')));
  });
}
