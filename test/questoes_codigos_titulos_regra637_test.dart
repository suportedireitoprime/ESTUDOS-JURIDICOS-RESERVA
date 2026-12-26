// Trava regra 637: categorias do Praticar com botao Acessar,
// lei abrindo nos titulos em menu de alternancia igual ao
// das Pilulas sem folha a mais, e Trilhas so com voltar.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('regra 637 acessar titulos e so voltar', () {
    final questoes =
        File('lib/questoes_prime_pagina_tela.dart').readAsStringSync();
    final trilha = File('lib/trilha_praticar.dart').readAsStringSync();
    expect(questoes, contains('acessarTitulos: true'));
    expect(questoes, contains("'Acessar'"));
    expect(trilha, contains('trilha-praticar-titulos'));
    expect(trilha, contains('_menuTitulosTrilha'));
    expect(trilha, contains('_grupoSelecionado'));
    expect(trilha, isNot(contains('trilha-praticar-fechar')));
    expect(trilha, isNot(contains('BotaoFecharVermelhoFlutuanteEstudos')));
    expect(trilha, isNot(contains('_abrirGrupo')));
    expect(trilha, contains('leadingBotaoVoltarEstudos'));
  });
}
