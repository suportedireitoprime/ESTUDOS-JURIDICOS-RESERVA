import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:estudos_juridicos_flutter/main.dart' hide TelaLeiAberta;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:estudos_juridicos_flutter/tela_lei_aberta.dart';

void main() {
  testWidgets('aba Favoritos da lei mostra so o artigo favoritado',
      (tester) async {
    // Favorito gravado na gaveta com dono, mesma chave do coracao
    // da folha: nome da lei e numero do artigo.
    SharedPreferences.setMockInitialValues({
      'u:sem-conta:favoritos': ['Lei Teste-Art. 2'],
      'migracao_dono_v1:sem-conta:favoritos': true,
    });
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    const lei = Lei(
      nome: 'Lei Teste',
      descricao: 'Lei de teste',
      sigla: 'LT',
      artigos: [
        Artigo('Art. 1', 'Primeiro', 'Texto do primeiro artigo.'),
        Artigo('Art. 2', 'Segundo', 'Texto do segundo artigo.'),
        Artigo('Art. 3', 'Terceiro', 'Texto do terceiro artigo.'),
      ],
    );
    await tester.pumpWidget(
        const MaterialApp(home: TelaLeiAberta(lei: lei)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Favoritos (1)'), findsOneWidget);
    await tester.tap(find.text('Favoritos (1)'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    // So o favoritado aparece, sem o aviso vazio e sem os outros.
    // A linha da lei mostra numero e texto num RichText unico:
    // sem findRichText o finder nao enxerga o texto do artigo.
    expect(
        find.textContaining('Texto do segundo artigo', findRichText: true),
        findsWidgets);
    expect(
        find.textContaining('Texto do primeiro artigo', findRichText: true),
        findsNothing);
    expect(
        find.textContaining('Texto do terceiro artigo', findRichText: true),
        findsNothing);
    expect(find.textContaining('aparecem aqui'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
