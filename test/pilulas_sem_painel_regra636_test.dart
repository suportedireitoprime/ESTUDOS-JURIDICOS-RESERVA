import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Trava da regra 636, correcao de Wesley em 2026-12-25 as
/// 18:11: Constituicao piloto SEM painel verde no topo, tela
/// comeca no progresso de metas e nos titulos, animacao verde
/// subindo dentro do card do titulo selecionado e busca
/// encaixada no layout. Outras leis como estao.
void main() {
  test('constituicao sem painel, brilho no titulo selecionado', () {
    final tela = File('lib/pilulas_tela.dart').readAsStringSync();
    final design = File('lib/design_vacatio.dart').readAsStringSync();
    expect(tela, contains('SEM'));
    expect(tela, contains("brilhoAtivo: lei.id == 'cf88'"));
    expect(tela, contains('BuscaListaAudioEstudos('));
    expect(tela, isNot(contains("semCapa: lei?.id == 'cf88'")));
    expect(design, contains('this.brilhoAtivo = false'));
    expect(design, contains('if (brilhoAtivo && item.ativo)'));
    // Progresso de metas antes dos titulos na lei aberta.
    expect(
      tela.indexOf('ProgressoListaAudioEstudos('),
      lessThan(tela.indexOf('TitulosCapitulosAudioEstudos(')),
    );
  });
}
