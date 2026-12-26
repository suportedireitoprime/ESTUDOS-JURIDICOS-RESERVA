import 'dart:io';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart' show Color;
import 'package:flutter_test/flutter_test.dart';
import 'package:estudos_juridicos_flutter/catalogo_ferramentas.dart';
import 'package:estudos_juridicos_flutter/design_vacatio.dart'
    show corFundoBrancoEstudos, shadeVacatio;

// Regra 606: card do Inicio com titulo branco usa paleta escura,
// contraste de pelo menos 4,5 para 1 contra branco em toda parada
// do gradiente, incluindo o clareamento de 22 por cento do topo.
double _contrasteBranco(int rgb) {
  double canal(int v) {
    final c = v / 255;
    return c <= 0.04045 ? c / 12.92 : math.pow((c + 0.055) / 1.055, 2.4).toDouble();
  }

  final lum = 0.2126 * canal((rgb >> 16) & 0xFF) +
      0.7152 * canal((rgb >> 8) & 0xFF) +
      0.0722 * canal(rgb & 0xFF);
  return 1.05 / (lum + 0.05);
}

void main() {
  test('ferramentas do Inicio com contraste para titulo branco', () {
    for (final f in catalogoFerramentas) {
      // Regra 634: o fundo escurece na renderizacao, a cor viva
      // fica no acento. O contraste vale para o fundo real.
      for (final cor in [
        corFundoBrancoEstudos(shadeVacatio(f.cor, .22)),
        corFundoBrancoEstudos(f.cor),
      ]) {
        expect(_contrasteBranco(cor.toARGB32() & 0xFFFFFF),
            greaterThanOrEqualTo(4.5),
            reason: '${f.id} sem contraste para titulo branco');
      }
    }
  });

  test('paletas dos cards do Inicio sem cor clara atras do titulo', () {
    final fontes = {
      'lib/inicio.dart': File('lib/inicio.dart').readAsStringSync(),
      'lib/secoes_inicio.dart': File('lib/secoes_inicio.dart').readAsStringSync(),
    };
    // Cor clara pode ser acento e cena, nunca fundo cru atras
    // do titulo branco: todo gradiente de card do Inicio passa
    // por corFundoBrancoEstudos, regra 634.
    for (final e in fontes.entries) {
      expect(e.value, contains('corFundoBrancoEstudos(shadeVacatio(cor, .22))'),
          reason: e.key);
      expect(e.value, isNot(contains('shadeVacatio(cor, .22),\n                  cor,')),
          reason: e.key);
    }
    final ferramentas =
        File('lib/ferramentas_carrossel.dart').readAsStringSync();
    expect(ferramentas, contains('corFundoBrancoEstudos('));
    // Aprenda em audio e Resumos: base escura, topo clareado 22
    // por cento ainda com contraste de 4,5 para 1.
    const bases = [
      0x5B21B6, 0x9A3412, 0x134E4A, 0x9F1239, 0x1E40AF,
      0x065F46, 0x78350F, 0x9D174D, 0x365314,
    ];
    for (final base in bases) {
      final topo = shadeVacatio(
          Color.fromARGB(255, (base >> 16) & 0xFF, (base >> 8) & 0xFF,
              base & 0xFF),
          .22);
      expect(_contrasteBranco(topo.toARGB32() & 0xFFFFFF),
          greaterThanOrEqualTo(4.5),
          reason: 'base ${base.toRadixString(16)} clara demais');
    }
  });
}
