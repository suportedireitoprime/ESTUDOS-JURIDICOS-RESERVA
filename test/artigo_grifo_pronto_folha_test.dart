import 'package:estudos_juridicos_flutter/main.dart' hide TelaArtigoAberto;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:estudos_juridicos_flutter/tela_artigo_aberto.dart';

void main() {
  testWidgets(
      'folha do art. 1: interruptor no lugar do Planalto, sem painel embaixo e selo no Grifar',
      (tester) async {
    SharedPreferences.setMockInitialValues({'grifo_pronto_ativo': true});
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    const artigo = Artigo(
      'Art. 1º',
      'Anterioridade da lei',
      'Não há crime sem lei anterior que o defina. Não há pena sem prévia cominação legal.',
    );
    const lei = Lei(
      nome: 'Código Penal',
      descricao: 'Decreto-Lei nº 2.848/1940',
      artigos: [artigo],
      id: 'cp',
      sigla: 'CP',
      tabela: 'cp',
      urlPlanalto: 'https://www.planalto.gov.br/',
    );
    await tester.pumpWidget(const MaterialApp(
      home: TelaArtigoAberto(lei: lei, artigo: artigo, artigos: [artigo]),
    ));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.byKey(const Key('interruptor-grifo-pronto')), findsOneWidget);
    expect(find.text('Ver no Planalto'), findsNothing,
        reason: 'no piloto o interruptor ocupa o lugar do Planalto');
    expect(find.byKey(const Key('painel-grifo-pronto')), findsNothing);
    expect(find.byKey(const Key('lista-grifo-pronto')), findsNothing,
        reason: 'a lista nao fica embaixo do texto, mora no Grifar');
    expect(find.byKey(const Key('selo-grifar-quantidade')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('selo-grifar-quantidade')),
        matching: find.text('5'),
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Grifar'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    expect(find.byKey(const Key('lista-grifo-pronto')), findsOneWidget);
    expect(find.text('Grifo pronto (5)'), findsOneWidget);
    expect(find.text('lei anterior'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
