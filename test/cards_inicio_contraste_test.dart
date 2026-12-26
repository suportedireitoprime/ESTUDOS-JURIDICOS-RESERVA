import 'dart:io';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart' show Color;
import 'package:flutter_test/flutter_test.dart';
import 'package:estudos_juridicos_flutter/catalogo_ferramentas.dart';
import 'package:estudos_juridicos_flutter/design_vacatio.dart'
    show shadeVacatio;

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
      for (final cor in [shadeVacatio(f.cor, .22), f.cor]) {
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
    // Cores claras que confundiam com o titulo branco no print.
    const proibidas = [
      '0xFFB388FF', '0xFFFFB300', '0xFFFF7A00', '0xFF00E5C3',
      '0xFF00BFA6', '0xFFFF5252', '0xFF60A5FA', '0xFF10B981',
      '0xFF65A30D', '0xFFFF3355', '0xFF00B8D9',
      '0xFFF43F5E', '0xFF38BDF8', '0xFF0EA5E9', '0xFF9D6BFF',
      '0xFF00E676', '0xFF00C853', '0xFF00C2FF', '0xFF00A3FF',
      '0xFFFF2E88', '0xFFFF9500', '0xFFF97316',
    ];
    for (final e in fontes.entries) {
      // So a parte dos cards: explorar tem cena desenhada depois.
      final trecho = e.key.endsWith('secoes_inicio.dart')
          ? e.value.substring(0, e.value.indexOf('class _Cena'))
          : e.value;
      for (final cor in proibidas) {
        expect(trecho.contains(cor), isFalse,
            reason: '${e.key} ainda usa $cor atras de titulo branco');
      }
    }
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
