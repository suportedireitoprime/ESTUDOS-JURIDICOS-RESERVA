import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:estudos_juridicos_flutter/sumulas_audio.dart';

void main() {
  testWidgets('categorias 2 capas por linha sem tag Peso na capa', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: TelaSumulasAudioEstudos()));
    await tester.pump(const Duration(milliseconds: 200));
    final vinculantes = tester.getTopLeft(
      find.byKey(const Key('sumulas-audio-categoria-vinculantes')),
    );
    final stf = tester.getTopLeft(
      find.byKey(const Key('sumulas-audio-categoria-stf')),
    );
    // Duas capas na mesma linha, STF a direita das Vinculantes.
    expect(stf.dy, vinculantes.dy);
    expect(stf.dx, greaterThan(vinculantes.dx));
    expect(
      find.byKey(const Key('sumulas-audio-progresso-vinculantes')),
      findsOneWidget,
    );
    expect(find.byType(CircularProgressIndicator), findsWidgets);
    expect(find.text('Peso alto'), findsNothing);
    expect(find.text('Peso médio'), findsNothing);
    expect(find.text('0 de 64 concluídas'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('clicar abre tela toda com fechar, peso so dentro, regra 659', () {
    final fonte = File('lib/sumulas_audio.dart').readAsStringSync();
    expect(fonte, contains('_abrirCategoriaTelaToda'));
    expect(fonte, isNot(contains('_abrirFolhaCategoria')));
    expect(fonte, isNot(contains('FolhaEstruturaEstudos')));
    expect(fonte, contains("Key('sumulas-audio-fechar')"));
    expect(fonte, contains("tooltip: 'Fechar'"));
    expect(fonte, contains('_CardMetasSumulasAudio'));
    expect(fonte, contains('sumulas-audio-colecao-'));
    expect(fonte, contains('TagPesoCobranca(nivel: item.peso)'));
    expect(fonte, isNot(contains('TagPesoCobranca(nivel: categoria.peso)')));
    expect(fonte, contains('alturaMinima: 64'));
  });
}
