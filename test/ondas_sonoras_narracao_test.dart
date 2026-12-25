import 'package:estudos_juridicos_flutter/artigo_micro_animacao.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget _montar({required bool ativa, bool reduzirMovimento = false}) {
  return MaterialApp(
    home: MediaQuery(
      data: MediaQueryData(disableAnimations: reduzirMovimento),
      child: Scaffold(
        body: Center(
          child: OndasSonorasNarracao(
            ativa: ativa,
            cor: const Color(0xFFE61942),
            tamanho: 72,
            child: Container(
              width: 72,
              height: 72,
              decoration: const BoxDecoration(
                color: Color(0xFFE61942),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.volume_up, color: Colors.white),
            ),
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('narrando, tres aneis saem do circulo vermelho',
      (tester) async {
    await tester.pumpWidget(_montar(ativa: true));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const Key('ondas-sonoras-narracao')), findsOneWidget);
    expect(find.byKey(const Key('anel-onda-sonora')), findsNWidgets(3));
    final tamanhos = tester
        .widgetList<Container>(find.byKey(const Key('anel-onda-sonora')))
        .map((anel) => anel.constraints?.maxWidth ?? 0)
        .toList();
    expect(tamanhos.toSet().length, 3,
        reason: 'aneis em fases diferentes, um atras do outro');
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('pausado, nenhuma onda e botao parado', (tester) async {
    await tester.pumpWidget(_montar(ativa: false));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const Key('ondas-sonoras-narracao')), findsNothing);
    expect(find.byKey(const Key('anel-onda-sonora')), findsNothing);
    expect(find.byIcon(Icons.volume_up), findsOneWidget);
  });

  testWidgets('reducao de movimento, um anel parado discreto',
      (tester) async {
    await tester.pumpWidget(_montar(ativa: true, reduzirMovimento: true));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const Key('anel-onda-sonora')), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
