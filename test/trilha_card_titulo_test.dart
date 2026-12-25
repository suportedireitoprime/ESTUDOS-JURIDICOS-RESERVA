// Trava regra 574: card do artigo na trilha com altura
// responsiva unica, titulo completo quebrando de linha sem
// cortar, fonte ampliada e tela estreita, nas tres telas.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('regra 574 titulo do card sem corte e altura responsiva', () {
    final licoes = File('lib/licoes_estrutura.dart').readAsStringSync();
    final trilha = File('lib/trilha_praticar.dart').readAsStringSync();
    for (final trecho in [
      'static double alturaCard(BuildContext context)',
      'textScalerOf(context).scale(1).clamp(1.0, 1.6)',
      'linhasTitulo = largura < 380 ? 3 : 2',
      'maxLines: linhasTitulo',
      'height: alturaCard(context)',
    ]) {
      expect(licoes, contains(trecho), reason: trecho);
    }
    // Altura fixa antiga que cortava o titulo nao volta.
    expect(licoes, isNot(contains('static const altura = 96.0')));
    for (final trecho in [
      '154.0',
      '138.0',
      'softWrap: true',
    ]) {
      expect(trilha, contains(trecho), reason: trecho);
    }
    expect(trilha, isNot(contains('height: 118,')));
  });
}
