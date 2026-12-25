import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Trava da regra 584, correcao de Wesley em 2026-12-24 pelo
/// Galaxy: folha do player das Pilulas com a lista embaixo
/// travando, voltar rente a barra de notificacao, cards das
/// Pilulas contornados e artigos carregando sem lista.
void main() {
  test('folha do player rola livre sem gesto da folha competindo', () {
    final player = File('lib/player_global.dart').readAsStringSync();
    expect(player, contains('enableDrag: false'));
    expect(player, contains("Key('folha-player-rolagem')"));
    expect(player, contains('controller: _rolagemFolha'));
    expect(player, contains('AlwaysScrollableScrollPhysics'));
  });

  test('voltar da capa com margem de seguranca e altura responsiva', () {
    final design = File('lib/design_vacatio.dart').readAsStringSync();
    expect(design, contains('top: 16 + insetTopo'));
    expect(design, contains('left: desktop ? 24 : 16'));
    expect(design, contains('respiroFonte'));
    expect(design, contains('respiroEstreita'));
    // Audiobooks usa o voltar padrao compartilhado e SafeArea,
    // nao mais o Positioned proprio com insetTopo.
    final audiobooks = File('lib/audiobooks_telas.dart').readAsStringSync();
    expect(audiobooks, contains('BotaoVoltarTopoEstudos('));
    expect(audiobooks, contains('SafeArea('));
  });

  test('pilulas sem contorno nos cards e esqueleto de lista', () {
    // Regra 598: tela virou part de pilulas.dart.
    final pilulas = File('lib/pilulas.dart').readAsStringSync() +
        File('lib/pilulas_tela.dart').readAsStringSync();
    expect(pilulas.contains('Border.all'), isFalse);
    expect(pilulas.contains('side: BorderSide'), isFalse);
    expect(pilulas, contains("Key('pilulas-esqueleto-artigos')"));
    expect(pilulas, contains('0xFF2E3036'));
  });
}
