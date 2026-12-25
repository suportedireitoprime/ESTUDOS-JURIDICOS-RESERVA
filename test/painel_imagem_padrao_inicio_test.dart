import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:estudos_juridicos_flutter/design_vacatio.dart';

void main() {
  test('regra 472 tokens do painel com imagem igual ao Inicio', () {
    expect(DesignVacatioTokens.alturaPainelCelular, 250);
    expect(DesignVacatioTokens.alturaPainelDesktop, 225);
    expect(DesignVacatioTokens.encaixeBuscaPainel, 32);
    expect(DesignVacatioTokens.raioPainel, 32);
    expect(DesignVacatioTokens.alturaBusca, 60);
    final raio = decoracaoFaixaBuscaPainelEstudos.borderRadius
        as BorderRadius;
    expect(raio.bottomLeft, const Radius.circular(32));
    expect(raio.bottomRight, const Radius.circular(32));
  });

  testWidgets('regra 472 altura e encaixe celular e desktop',
      (tester) async {
    Future<(double, double)> medir(Size tamanho, double inset) async {
      tester.view.physicalSize = tamanho;
      tester.view.devicePixelRatio = 1;
      late double altura;
      late double topo;
      await tester.pumpWidget(MaterialApp(
        home: Builder(builder: (context) {
          final mq = MediaQuery.of(context);
          return MediaQuery(
            data: mq.copyWith(padding: EdgeInsets.only(top: inset)),
            child: Builder(builder: (contexto) {
              altura = alturaPainelImagemEstudos(contexto);
              topo = topoBuscaEncaixadaPainelEstudos(contexto);
              return const SizedBox();
            }),
          );
        }),
      ));
      return (altura, topo);
    }

    expect(await medir(const Size(390, 844), 47), (297, 265));
    expect(await medir(const Size(1366, 768), 0), (225, 225));
    addTearDown(tester.view.reset);
  });

  test('regra 472 divergencias antigas nao voltam', () {
    String fonte(String arquivo) => File(arquivo).readAsStringSync();
    expect(fonte('lib/biblioteca.dart'),
        contains('topoBuscaEncaixadaPainelEstudos(context)'));
    expect(fonte('lib/tutoriais.dart'),
        contains('topoBuscaEncaixadaPainelEstudos(context)'));
    expect(fonte('lib/mapas_mentais_prime.dart'),
        isNot(contains('margin: const EdgeInsets.only(bottom: 4)')));
    expect(
        fonte('lib/audioaulas.dart'),
        anyOf(contains('decoracaoFaixaBuscaPainelEstudos'),
            contains('PainelAprendaAudioEstudos')));
    for (final arquivo in [
      'lib/flashcards_prime_pagina.dart',
      'lib/questoes_prime_pagina.dart',
      'lib/simulados_prime_pagina.dart',
    ]) {
      expect(fonte(arquivo),
          isNot(contains(
              'BorderRadius.vertical(bottom: Radius.circular(24))')),
          reason: arquivo);
    }
  });
}
