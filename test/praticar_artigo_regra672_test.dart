// Regra 672: praticar do artigo abre direto ali, so daquele
// artigo, artigo com letra 3-C nao mistura com o art. 3.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('folha Praticar nao redireciona para funcao geral', () {
    final fonte = File('lib/tela_artigo_aberto.dart').readAsStringSync();
    final inicio = fonte.indexOf('void _abrirPraticar()');
    final fim = fonte.indexOf('void _ouvir()', inicio);
    final trecho = fonte.substring(inicio, fim);
    expect(trecho.contains('TelaQuestoes(praticar: true)'), isFalse);
    expect(trecho.contains('const TelaFlashcards()'), isFalse);
    expect('TelaPraticarArtigo('.allMatches(trecho).length, 3);
    expect(trecho.contains('modo: 0'), isTrue);
    expect(trecho.contains('modo: 1'), isTrue);
    expect(trecho.contains('modo: 2'), isTrue);
  });

  test('tela propria filtra lei e artigo exato com letra', () {
    final fonte = File('lib/praticar_artigo.dart').readAsStringSync();
    expect(fonte.contains('artigoRotulo: widget.artigo.numero'), isTrue);
    expect(fonte.contains('quantidadeTodas: true'), isTrue);
    expect(fonte.contains('licaoLeiSecaInterativa'), isTrue);
    expect(fonte.contains('Voltar ao artigo'), isTrue);
    final dados =
        File('lib/questoes_flashcards_prime_dados.dart').readAsStringSync();
    expect(dados.contains('normalizarRotuloArtigoPrime'), isTrue);
    expect(dados.contains("contains('-')"), isTrue);
  });
}
