import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('regra 611 textos das 138 leis dentro da build', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec, contains('- assets/leis/'));
    final catalogo = File('lib/catalogo_leis.dart').readAsStringSync();
    final ids = RegExp(r"Lei\(id: '([^']+)'")
        .allMatches(catalogo)
        .map((m) => m.group(1)!)
        .toList();
    expect(ids.length, 138);
    var registros = 0;
    var bytes = 0;
    for (final id in ids) {
      final arquivo = File('assets/leis/$id.json');
      expect(arquivo.existsSync(), isTrue, reason: 'sem texto da lei $id');
      bytes += arquivo.lengthSync();
      final mapa = jsonDecode(arquivo.readAsStringSync()) as Map;
      final artigos = mapa['artigos'] as List;
      expect(artigos, isNotEmpty, reason: 'lei $id vazia na build');
      registros += artigos.length;
    }
    expect(registros, 23591);
    expect(bytes, 13825804);
  });

  test('regra 611 abertura da lei le da build sem esperar rede', () {
    final main = File('lib/main.dart').readAsStringSync();
    expect(main, contains("_lerDaBuild"));
    expect(main, contains("rootBundle.loadString('assets/leis/"));
    // Banco so em segundo plano quando ha texto local.
    expect(main, contains('unawaited('));
    // Primeiro quadro sem Artigos (0) nem carregando, patch
    // vade-instantaneo-176: precarrega no toque do card e a
    // tela nasce com a lista pronta quando existe.
    expect(main, contains('static void precarregar(Lei lei)'));
    expect(main, contains('LeisRemotas.precarregar(lei)'));
    final tela = File('lib/tela_lei_aberta.dart').readAsStringSync();
    expect(tela, contains('LeisEmbutidas.pronta(widget.lei)'));
    expect(tela, isNot(contains('Carregando artigos desta lei')));
  });
}
