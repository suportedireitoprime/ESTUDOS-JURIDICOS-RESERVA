import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:estudos_juridicos_flutter/tutoriais.dart';

void main() {
  test('tutorial Vade Mecum completo tem 9 fases narradas', () {
    final fonte = File('lib/tutoriais.dart').readAsStringSync();
    for (var i = 1; i <= 9; i++) {
      expect(
          fonte, contains("assets/tutoriais/vade/narracao-0$i.mp3"));
      expect(File('assets/tutoriais/vade/narracao-0$i.mp3').existsSync(),
          isTrue);
    }
    for (final fase in [
      'Abrir o Vade Mecum',
      'Pesquisar lei e artigo',
      'Lei aberta e progresso',
      'Artigo completo',
      'Grifar o trecho',
      'Favoritar, compartilhar e copiar',
      'Lei Seca do artigo',
      'Mapa, questões e flashcards',
      'Voltar e achar de novo',
    ]) {
      expect(fonte, contains(fase));
    }
    expect(fonte, contains('tutorial-capitulos'));
    expect(fonte, contains('tutorial-vade-mecum-capa'));
  });

  test('regra 601 cada capitulo Vade tem tela real distinta', () {
    final tutoriais = File('lib/tutoriais.dart').readAsStringSync();
    final main = File('lib/main.dart').readAsStringSync();
    final deferred = File('lib/rotas_deferred.dart').readAsStringSync();
    final todas = File('lib/tela_todas_funcoes.dart').readAsStringSync();
    // Erro de Wesley em 2026-12-24: List.filled repetia a
    // casca do Vade nos 9 capitulos e so a primeira tela
    // aparecia. Repetir tela em capitulo fica proibido.
    expect(tutoriais, isNot(contains('List<Widget>.filled')));
    expect(tutoriais, contains('widget.telasTutorialVade'));
    expect(deferred, contains('telasTutorialVade: telasTutorialVade'));
    // 9 capitulos, 9 telas reais com chave propria.
    for (var i = 0; i <= 8; i++) {
      expect(main, contains('tutorial-vade-capitulo-$i'));
    }
    for (final tela in [
      'TelaVadeMecum',
      'TelaLeiAberta',
      'TelaArtigoAberto',
      'TelaLeiSecaAudioDeferred',
      'TelaBuscaUniversal',
    ]) {
      expect(main, contains(tela));
    }
    // Artigo, grifo, favoritar e mapa sao instancias
    // separadas da tela do artigo, nunca a mesma repetida.
    expect('TelaArtigoAberto('.allMatches(main).length,
        greaterThanOrEqualTo(4));
    // Toda entrada de Tutoriais entrega as telas do Vade:
    // 3 na casca e 2 em Todas as funcoes.
    expect('telasTutorialVade: telasTutorialVadeMecum()'
        .allMatches(main)
        .length, 3);
    expect('telasTutorialVade: telasTutorialVadeMecum()'
        .allMatches(todas)
        .length, 2);
  });

  test('introducao refeita sem caminho antigo', () {
    final fonte = File('lib/tutoriais.dart').readAsStringSync();
    for (var i = 1; i <= 8; i++) {
      expect(fonte,
          contains('assets/tutoriais/introducao/narracao-2026-0$i.mp3'));
    }
    expect(fonte, contains('Busca universal limpa'));
    expect(fonte, contains('três boletins'));
    expect(fonte, contains('Offline'));
    // A frase antiga so sobrou em comentario das acoes, nao
    // como texto narrado nem titulo de capitulo.
    expect(fonte, isNot(contains("'Para agora, Aprenda e Mergulhe'")));
  });

  testWidgets('Vade completo fica logo depois da Introducao regra 591',
      (tester) async {
    tester.view.physicalSize = const Size(390, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const MaterialApp(home: TelaTutoriais()));
    await tester.pump();
    expect(find.byKey(const Key('tutorial-introducao-abrir')),
        findsOneWidget);
    expect(find.byKey(const Key('tutorial-vade-mecum-abrir')),
        findsOneWidget);
    expect(find.text('Vade Mecum completo'), findsOneWidget);
    expect(find.textContaining('9 capítulos tocáveis, 1 min 49'),
        findsOneWidget);
    expect(find.textContaining('8 capítulos tocáveis, 1 min 38'),
        findsOneWidget);
    final yIntroducao = tester
        .getTopLeft(find.byKey(const Key('tutorial-introducao-abrir')))
        .dy;
    final yVade = tester
        .getTopLeft(find.byKey(const Key('tutorial-vade-mecum-abrir')))
        .dy;
    final yInicio = tester.getTopLeft(find.text('Começando pelo Início')).dy;
    expect(yIntroducao, lessThan(yVade));
    expect(yVade, lessThan(yInicio));
    await tester.enterText(
        find.byKey(const Key('tutoriais-busca')), 'vade mecum completo');
    await tester.pump();
    expect(find.byKey(const Key('tutorial-vade-mecum-abrir')),
        findsOneWidget);
    expect(find.byKey(const Key('tutorial-introducao-abrir')), findsNothing);
  });

  test('regra 621 ponta do dedo no alvo real medido', () {
    final fonte = File('lib/tutoriais.dart').readAsStringSync();
    // Erro de Wesley em 2026-12-25: a partir da segunda
    // etapa a ponta nao estava no botao nem no lado certo.
    // Causa: centro do icone no alvo, rotacao de -0,35 e
    // coordenada chutada sem medir o elemento real.
    expect(fonte, contains('_medirAlvos'));
    expect(fonte, contains('textoAlvo'));
    expect(fonte, contains('iconeAlvo'));
    expect(fonte, isNot(contains('angle: -0.35')));
    expect(fonte, contains('Ancora na ponta, regra 621'));
    // As 9 etapas do Vade tem alvo real nomeado.
    for (final alvo in [
      "textoAlvo: 'Vade Mecum'",
      'iconeAlvo: Icons.search',
      "textoAlvo: 'Favoritos'",
      "textoAlvo: 'Ideia'",
      "textoAlvo: 'Não há crime'",
      'iconeAlvo: Icons.favorite_border',
      "textoAlvo: 'Funções'",
      'iconeAlvo: Icons.play_arrow',
      "textoAlvo: 'Praticar'",
      'iconeAlvo: Icons.arrow_back',
    ]) {
      expect(fonte, contains(alvo));
    }
  });
}
