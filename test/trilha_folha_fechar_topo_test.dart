// Trava regra 572: folha da trilha sem redundancia, rolando
// inteira ate o topo, fechar vermelho flutuante fixo e voltar
// ao topo depois de rolar muito, nas tres telas.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('regra 572 redundancia fora e botoes flutuantes', () {
    final licoes = File('lib/licoes_estrutura.dart').readAsStringSync();
    final trilha = File('lib/trilha_praticar.dart').readAsStringSync();
    final padrao =
        File('lib/praticar_padrao_estudos.dart').readAsStringSync();
    // Uma contagem so no cabecalho da folha.
    expect(licoes, isNot(contains("lições · \${_concluidasTrilha")));
    expect(
      licoes,
      contains('lições concluídas nesta trilha'),
    );
    for (final trecho in [
      'BotaoFecharVermelhoFlutuanteEstudos',
      'BotaoVoltarTopoFlutuanteEstudos',
      'limiteVoltarTopoTrilhaEstudos = 900',
      '0xFFE11D48',
    ]) {
      expect(padrao, contains(trecho), reason: trecho);
    }
    // Regra 650 substitui a folha da trilha: lei em tela
    // inteira com voltar, sem fechar flutuante de folha.
    for (final trecho in ['licoes-titulos', 'BotaoVoltarEstudos']) {
      expect(licoes, contains(trecho), reason: trecho);
    }
    expect(licoes, isNot(contains('licoes-fechar-trilha')));
    // Regra 637 substitui o fechar da Trilhas: so o voltar.
    for (final trecho in ['trilha-praticar-voltar-topo', '_aoRolar']) {
      expect(trilha, contains(trecho), reason: trecho);
    }
    expect(trilha, isNot(contains('trilha-praticar-fechar')));
  });
}
