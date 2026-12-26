// Trava regra 486, ordem de Wesley em 2026-12-23: o que a
// pessoa ve na hora e toda hora vai dentro da build em
// miniatura leve, capa de lei mini e painel, fonte, icone e
// personagem ja embutidos, e o cache pre-aquecido cobre o
// resto sem segurar a abertura. Midia pesada, audio, video,
// PDF e mapa grande nunca entram na build.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('capas de leis mini embutidas e leves regra 486', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec, contains('- assets/capas-leis-mini/'));
    expect(pubspec, isNot(contains('- assets/capas-leis/\n')));
    final mini = Directory('assets/capas-leis-mini')
        .listSync()
        .whereType<File>()
        .toList();
    expect(mini.length, 51);
    final peso = mini.fold<int>(0, (soma, f) => soma + f.lengthSync());
    expect(peso, lessThan(2 * 1000 * 1000));
  });

  test('cache pre-aquecido capas leis e audiobooks regra 486', () {
    final zoom = File('lib/zoom_entrada_capa.dart').readAsStringSync();
    expect(zoom, contains('assets/capas-leis-mini/lei-cover-cf88.webp'));
    expect(zoom, contains('assets/capas-leis-mini/lei-cover-cdc.webp'));
    final audiobooks =
        File('lib/audiobooks_secao_inicio.dart').readAsStringSync();
    expect(audiobooks, contains('_precarregarCapasAudiobooks'));
    expect(audiobooks, contains('AssetImage(capaMiniAssetAudiobook(obra.slug))'));
  });

  test('capas biblioteca e audiobooks mini regra 489', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec, contains('- assets/capas-mini/'));
    expect(pubspec, contains('- assets/capas-audiobooks-mini/'));
    final modelo = File('lib/biblioteca_modelo.dart').readAsStringSync();
    expect(modelo, contains('assetCapaMiniLivro(arquivo)'));
    expect(modelo,
        contains("rootBundle.loadString('assets/capas-mini/indice.json')"));
    final audiobooks =
        File('lib/audiobooks_secao_inicio.dart').readAsStringSync();
    expect(audiobooks, contains('capaMiniAssetAudiobook(a.slug)'));
    expect(audiobooks, contains('AssetImage(capaMiniAssetAudiobook(obra.slug))'));
    expect(audiobooks,
        isNot(contains('NetworkImage(obra.capaUrl)')));
  });

  test('midia pesada fora da build regra 486', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    // Regra 611: textos das leis na build para abertura instantanea,
    // midia pesada continua fora.
    expect(pubspec, contains('- assets/leis/'));
    expect(pubspec, isNot(contains('- assets/audiobooks/')));
    expect(pubspec, isNot(contains('- assets/capas/')));
  });
}
