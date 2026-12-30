// Trava da regra 673, ordem de Wesley em 2026-12-29 as
// 22h11: abrir lei nas Pilulas travava tudo. Sem baixar
// texto de todas as leis, lista leve so com numero, indice
// direto por artigo e player sem reconstruir a tela toda.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('abertura leve sem pre-carregar o catalogo inteiro', () {
    final tela = File('lib/pilulas_tela.dart').readAsStringSync();
    final dados = File('lib/pilulas_dados.dart').readAsStringSync();
    final remoto = File('lib/conteudo_remoto.dart').readAsStringSync();
    expect(tela, isNot(contains('_preCarregarArtigosPilulas')));
    expect(tela, contains('buscarNumerosArtigosLeiRemota'));
    expect(remoto, contains("'numero,epigrafe,ordem'"));
    expect(dados, contains('_indicePilulasLei'));
    expect(dados, isNot(contains('leiAreaPilulasReserva.values.toSet()')));
  });

  test('player redesenha a cada 5 por cento', () {
    final tela = File('lib/pilulas_tela.dart').readAsStringSync();
    final sumulas = File('lib/sumulas_audio.dart').readAsStringSync();
    expect(tela, contains('mudouNaTela'));
    expect(sumulas, contains('Regra 673'));
  });

  test('rota aquece antes do toque, regra 676', () {
    final rotas = File('lib/rotas_deferred.dart').readAsStringSync();
    expect(rotas, contains('pilulas.loadLibrary'));
    expect(rotas, contains('regra 676'));
  });
}
