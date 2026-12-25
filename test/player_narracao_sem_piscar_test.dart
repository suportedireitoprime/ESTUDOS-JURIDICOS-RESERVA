import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Trava do player da narracao piscando, print de Mason em
/// 2026-12-21: a folha do artigo mostrava a propria capsula acima
/// do rodape e o overlay global mostrava outra quase no mesmo
/// lugar. As duas reconstruiam a cada tick de posicao e piscavam
/// uma sobre a outra. Correcao no padrao do Dicionario: tela com
/// player proprio esconde a capsula global, e a propria ignora a
/// ocultacao. Autocorrecao no mesmo defeito em Pilulas, que tinha
/// capsula propria no rodape mais a global do overlay.
void main() {
  test('artigo esconde a capsula global so na narracao dele', () {
    final main = File('lib/tela_artigo_aberto.dart').readAsStringSync();
    expect(main, contains('_sincronizarOcultacaoMiniplayerGlobal()'));
    expect(main, contains('faixa.id == _idFaixaNarracao'));
    expect(main, contains('faixa.id == _idFaixaPilula'));
    expect(main, contains('ocultarMiniplayerGlobal()'));
    // Fechou o artigo, a global volta se o audio continuar.
    // Token proprio, regra 607: liberar so a ocultacao desta tela.
    expect(main, contains('mostrarMiniplayerGlobal(_ocultacaoMiniplayer)'));
    // Capsula propria do artigo ignora a ocultacao.
    expect(main, contains('ignorarOcultacaoGlobal: true'));
    // Trava de estado: ocultar nao repete a cada tick de posicao.
    expect(
      main,
      contains('if (deveOcultar == _ocultandoMiniplayerGlobal) return;'),
    );
  });

  test('pilulas esconde a global enquanto a tela esta aberta', () {
    final pilulas = File('lib/pilulas_tela.dart').readAsStringSync();
    expect(pilulas, contains('OcultarMiniplayerEnquantoRotaAtualEstudos'));
    expect(pilulas, contains('ignorarOcultacaoGlobal: true'));
  });

  test('overlay global continua sendo a unica capsula fora dessas telas', () {
    final player = File('lib/player_global.dart').readAsStringSync();
    expect(player, contains('miniplayerGlobalOculto'));
    expect(player, contains('!ignorarOcultacaoGlobal'));
  });
}
