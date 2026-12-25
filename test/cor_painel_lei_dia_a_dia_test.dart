import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:estudos_juridicos_flutter/design_vacatio.dart';
import 'package:estudos_juridicos_flutter/main.dart';
import 'package:estudos_juridicos_flutter/offline.dart';

void main() {
  test('painel da lei aberta usa a cor exata do icone do Dia a Dia', () {
    expect(itensDiaADia.length, 8);
    for (final item in itensDiaADia) {
      final lei = catalogoInicial.firstWhere((l) => l.sigla == item.sigla);
      expect(lei.cor, item.cor, reason: item.sigla);
      final completa =
          catalogoCompleto.firstWhere((l) => l.sigla == item.sigla);
      expect(completa.cor, item.cor, reason: item.sigla);
      final offline = leisOfflineVacatio.firstWhere((l) => l.id == lei.id);
      expect(offline.corValor, item.cor.toARGB32(), reason: item.sigla);
      // Texto branco legivel sobre a cor escurecida do veu do painel.
      expect(shadeVacatio(item.cor, -.58).computeLuminance(),
          lessThan(0.18),
          reason: item.sigla);
    }
    final fonte = File('lib/tela_lei_aberta.dart').readAsStringSync();
    expect(fonte, contains('shadeVacatio(widget.lei.cor, -.58)'));
    expect(fonte, contains('BrilhoAmbiente(corDestaque: widget.lei.cor'));
  });
}
