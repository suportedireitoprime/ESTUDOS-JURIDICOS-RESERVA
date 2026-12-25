import 'dart:io';

import 'package:estudos_juridicos_flutter/direito_desenhado_artigo5.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Direito Desenhado artigo 5 usa o asset aprovado e as 16 imagens',
      () {
    expect(
      TelaDireitoDesenhadoArtigo5Cp.assetHtml,
      'assets/direito-desenhado/artigo-5-cp/index.html',
    );
    expect(
      TelaDireitoDesenhadoArtigo5Cp.rota,
      '/direito-desenhado/artigo-5-cp',
    );
    final html = File(TelaDireitoDesenhadoArtigo5Cp.assetHtml);
    expect(html.existsSync(), isTrue);
    expect(html.lengthSync(), 92273);
    final imagens =
        Directory('assets/direito-desenhado/artigo-5-cp/assets')
            .listSync()
            .whereType<File>()
            .where((f) => f.path.endsWith('.webp'))
            .toList();
    expect(imagens, hasLength(16));
    final texto = html.readAsStringSync();
    expect(
      texto,
      contains(
        'https://pub-2253df1d9e164219b3c862e4877c6f3f.r2.dev/'
        'audioaulas/lousa/artigo-5-cp-droll-barge.mp3',
      ),
    );
    expect(texto, contains("src=\"assets/'+name+'.webp\""));
    expect(texto, contains('assets/mapa-brasil-seta.webp'));
  });

  test('sem entrada na Lei Seca regra 466, rota e catalogo ligados', () {
    final leiSeca = File('lib/lei_seca_audio.dart').readAsStringSync();
    // Regra 466: Lei Seca sem Direito Desenhado na folha do
    // artigo. A rota direta continua ligada abaixo.
    expect(leiSeca, isNot(contains('direito-desenhado-')));
    expect(leiSeca, isNot(contains('Direito Desenhado')));
    final main = File('lib/main.dart').readAsStringSync();
    expect(main, contains("'/direito-desenhado/artigo-5-cp'"));
    expect(main, contains('TelaDireitoDesenhadoArtigo5CpDeferred'));
    final fronteira = File('lib/rotas_deferred.dart').readAsStringSync();
    expect(
      fronteira,
      contains("import 'direito_desenhado_artigo5.dart' deferred as"),
    );
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec, contains('- assets/direito-desenhado/artigo-5-cp/'));
    expect(
      pubspec,
      contains('- assets/direito-desenhado/artigo-5-cp/assets/'),
    );
  });

  test('web nao usa loadFlutterAsset e Android mantem WebView', () {
    final tela =
        File('lib/direito_desenhado_artigo5.dart').readAsStringSync();
    expect(tela, contains('kIsWeb'));
    expect(tela, contains('direitoDesenhadoWeb'));
    final web = File('lib/direito_desenhado_web.dart').readAsStringSync();
    expect(web, contains('HTMLIFrameElement'));
    expect(web, contains("Uri.base.resolve('assets/\$assetHtml')"));
    expect(web, isNot(contains('loadFlutterAsset')));
  });
}
