// Trava da frente capas no R2, aprovada por Mason em
// 2026-12-23: capas de livros e capas de leis moram no
// bucket aplicativo-midias em capas/ e capas-leis/, com
// cache local pelo conteudo_remoto, e as pastas pesadas nao
// voltam para a build. Fica empacotada so a reserva
// essencial lei-cover-default.webp, declarada arquivo a
// arquivo. Os originais continuam no disco para a subida.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:estudos_juridicos_flutter/capa_lei.dart';
import 'package:estudos_juridicos_flutter/conteudo_remoto.dart';
import 'package:estudos_juridicos_flutter/r2_compartilhado.dart';

/// Peso dos assets declarados no pubspec, na semantica do
/// Flutter: pasta declarada entra com os arquivos diretos
/// dela, subpasta so entra se declarada a parte, e arquivo
/// repetido conta uma vez.
({int entradas, int arquivos, int bytes}) _pesoAssetsDeclarados() {
  final linhas = File('pubspec.yaml').readAsLinesSync();
  var dentro = false;
  final declarados = <String>[];
  for (final linha in linhas) {
    if (linha.startsWith('  assets:')) {
      dentro = true;
      continue;
    }
    if (!dentro) continue;
    final item = RegExp(r'^    - (.+)$').firstMatch(linha);
    if (item != null) {
      declarados.add(item.group(1)!.trim());
    } else if (RegExp(r'^  \w').hasMatch(linha)) {
      break;
    }
  }
  final arquivos = <String>{};
  for (final declarado in declarados) {
    final pasta = Directory(declarado);
    if (pasta.existsSync()) {
      for (final entidade in pasta.listSync()) {
        if (entidade is File) arquivos.add(entidade.path);
      }
    } else if (File(declarado).existsSync()) {
      arquivos.add(declarado);
    } else {
      fail('asset declarado nao existe no disco: $declarado');
    }
  }
  var bytes = 0;
  for (final arquivo in arquivos) {
    bytes += File(arquivo).lengthSync();
  }
  return (
    entradas: declarados.length,
    arquivos: arquivos.length,
    bytes: bytes
  );
}

void main() {
  test('pubspec sem pastas pesadas, capas de leis mini embutidas', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec, isNot(contains('- assets/capas/\n')));
    expect(pubspec, isNot(contains('- assets/capas-leis/\n')));
    // Regra 486: mini 800px embutidas, 51 arquivos.
    expect(pubspec, contains('- assets/capas-leis-mini/'));
    final mini = Directory('assets/capas-leis-mini')
        .listSync()
        .whereType<File>()
        .toList();
    expect(mini.length, 51);
    final pesoMini =
        mini.fold<int>(0, (soma, f) => soma + f.lengthSync());
    expect(pesoMini, lessThan(2 * 1000 * 1000));
  });

  test('originais das capas continuam no disco para a subida', () {
    final capas = Directory('assets/capas')
        .listSync()
        .whereType<File>()
        .length;
    final capasLeis = Directory('assets/capas-leis')
        .listSync()
        .whereType<File>()
        .length;
    expect(capas, 545);
    expect(capasLeis, 51);
    expect(File('assets/capas/indice.json').existsSync(), isTrue);
  });

  test('peso declarado com mini dentro do teto regra 489', () {
    final peso = _pesoAssetsDeclarados();
    // Mini de livros, leis e audiobooks dentro da build,
    // ordem de Wesley em 2026-12-23. A regra 611 trouxe os
    // textos das leis de volta para a build e subiu o teto
    // de assets crus para 50.000.000 bytes. Medido na build
    // 180: 44.086.571 bytes, teto travado logo acima do
    // medido para so cair daqui.
    expect(peso.bytes, lessThan(50000000));
    expect(peso.bytes, lessThan(44500000));
  });

  test('capas de livros e audiobooks mini embutidas regra 489', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec, contains('- assets/capas-mini/'));
    expect(pubspec, contains('- assets/capas-audiobooks-mini/'));
    expect(pubspec, isNot(contains('- assets/capas/\n')));
    final livros = Directory('assets/capas-mini')
        .listSync()
        .whereType<File>()
        .toList();
    // 544 capas 220px mais o indice embutido.
    expect(livros.length, 545);
    final pesoLivros =
        livros.fold<int>(0, (soma, f) => soma + f.lengthSync());
    expect(pesoLivros, lessThan(4500000));
    final audiobooks = Directory('assets/capas-audiobooks-mini')
        .listSync()
        .whereType<File>()
        .toList();
    expect(audiobooks.length, 25);
    final pesoAudiobooks =
        audiobooks.fold<int>(0, (soma, f) => soma + f.lengthSync());
    expect(pesoAudiobooks, lessThan(400000));
  });

  test('capa da lei mini embutida, original segue no R2', () {
    expect(
      urlCapaLeiVacatio('cpp'),
      '$r2BaseCompartilhado/capas-leis/lei-cover-cpp.webp',
    );
    expect(
      urlCapaLeiVacatio('lep'),
      '$r2BaseCompartilhado/capas-leis/lei-cover-default.webp',
    );
    expect(assetCapaLeiDefault,
        'assets/capas-leis-mini/lei-cover-default.webp');
    expect(assetCapaLeiMini('cp'),
        'assets/capas-leis-mini/lei-cover-cp.webp');
    final fonte = File('lib/capa_lei.dart').readAsStringSync();
    expect(fonte, contains('assetCapaLeiMini(leiId)'));
    expect(fonte, isNot(contains('ImagemConteudoRemoto')));
  });

  test('biblioteca indice e mini embutidos, cheia do R2', () {
    expect(
      urlR2Conteudo('capas/indice.json'),
      '$r2BaseCompartilhado/capas/indice.json',
    );
    // Indice e capa do cartao moram no modelo, a tela so
    // consome: conferir os dois arquivos juntos mantem a
    // trava depois da divisao deferred.
    final fonte = File('lib/biblioteca.dart').readAsStringSync() +
        File('lib/biblioteca_modelo.dart').readAsStringSync();
    // Indice embutido primeiro, regra 489, R2 so de reserva.
    expect(
      fonte,
      contains("rootBundle.loadString('assets/capas-mini/indice.json')"),
    );
    expect(fonte, contains('assetCapaMiniLivro(arquivo)'));
    expect(fonte, contains("url: 'capas/\$arquivo'"));
    expect(fonte, contains('ImagemConteudoRemoto'));
    expect(fonte, isNot(contains("Image.asset('assets/capas/")));
  });

  test('landing monta o mosaico com capas mini embutidas', () {
    final fonte = File('lib/landing_page.dart').readAsStringSync();
    expect(fonte, contains("'assets/capas-mini/012efe1bc4d1afac.webp'"));
    final capas = RegExp(r"'assets/capas-mini/[0-9a-f]+\.webp'")
        .allMatches(fonte)
        .length;
    expect(capas, 24);
  });
}
