import 'dart:io';

import 'package:estudos_juridicos_flutter/direito_desenhado_artigos12.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Direito Desenhado artigos 1 e 2, mesmo estilo do artigo 5', () {
    expect(
      TelaDireitoDesenhadoArtigo1Cp.assetHtml,
      'assets/direito-desenhado/artigo-1-cp/index.html',
    );
    expect(
      TelaDireitoDesenhadoArtigo2Cp.assetHtml,
      'assets/direito-desenhado/artigo-2-cp/index.html',
    );
    expect(TelaDireitoDesenhadoArtigo1Cp.rota,
        '/direito-desenhado/artigo-1-cp');
    expect(TelaDireitoDesenhadoArtigo2Cp.rota,
        '/direito-desenhado/artigo-2-cp');
    for (final n in [1, 2]) {
      final html =
          File('assets/direito-desenhado/artigo-$n-cp/index.html');
      expect(html.existsSync(), isTrue);
      final texto = html.readAsStringSync();
      expect(texto, contains('Direito Desenhado'));
      expect(texto, contains('20 cenas'));
      expect(
        texto,
        contains(
          'https://pub-2253df1d9e164219b3c862e4877c6f3f.r2.dev/'
          'audioaulas/lousa/artigo-$n-cp-droll-barge.mp3',
        ),
      );
      final imagens =
          Directory('assets/direito-desenhado/artigo-$n-cp/assets')
              .listSync()
              .whereType<File>()
              .where((f) => f.path.endsWith('.webp'))
              .toList();
      expect(imagens, hasLength(4));
    }
  });

  test('sem entrada na Lei Seca regra 466, rotas e pubspec ligados', () {
    final leiSeca = File('lib/lei_seca_audio.dart').readAsStringSync();
    // Regra 466: Lei Seca sem Direito Desenhado na folha do
    // artigo. As rotas diretas continuam ligadas abaixo.
    expect(leiSeca, isNot(contains('TelaDireitoDesenhadoArtigo1Cp')));
    expect(leiSeca, isNot(contains('TelaDireitoDesenhadoArtigo2Cp')));
    expect(leiSeca, isNot(contains('Direito Desenhado')));
    final main = File('lib/main.dart').readAsStringSync();
    expect(main, contains("'/direito-desenhado/artigo-1-cp'"));
    expect(main, contains("'/direito-desenhado/artigo-2-cp'"));
    final fronteira = File('lib/rotas_deferred.dart').readAsStringSync();
    expect(
      fronteira,
      contains("import 'direito_desenhado_artigos12.dart'"),
    );
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec, contains('- assets/direito-desenhado/artigo-1-cp/'));
    expect(pubspec, contains('- assets/direito-desenhado/artigo-2-cp/'));
  });
}
