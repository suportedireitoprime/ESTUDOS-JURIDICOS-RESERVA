import 'package:estudos_juridicos_flutter/chat_juridico.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets(
      'Chat abre em tela toda dedicada da direita, sem rodapé, com buraco negro',
      (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: FilledButton(
                onPressed: () => abrirChatJuridico(context),
                child: const Text('Abrir Chat'),
              ),
            ),
          ),
          bottomNavigationBar: const SizedBox(
            height: 72,
            child: Center(child: Text('Rodapé principal')),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Abrir Chat'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));

    final tela = find.byKey(const Key('chat-juridico-tela-dedicada'));
    expect(tela, findsOneWidget);
    // Durante a entrada, a tela ainda está deslocada para a direita.
    expect(tester.getTopLeft(tela).dx, greaterThan(0));

    // Sem pumpAndSettle: o buraco negro anima em repetição.
    await tester.pump(const Duration(milliseconds: 520));

    expect(tester.getRect(tela), const Rect.fromLTWH(0, 0, 412, 915));
    expect(find.text('Rodapé principal').hitTestable(), findsNothing);
    expect(find.byKey(const Key('chat-juridico-buraco-negro')),
        findsOneWidget);
    expect(find.byKey(const Key('chat-juridico-horizonte-eventos')),
        findsOneWidget);
    expect(find.byIcon(Icons.psychology), findsNothing);
    expect(find.text('CONSTITUIÇÃO'), findsOneWidget);
    expect(find.text('Como posso ajudar hoje?'), findsOneWidget);
  });

  testWidgets('Chat desktop menu esquerdo de conversas estilo ChatGPT', (tester) async {
    tester.view.physicalSize = const Size(1366, 768);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const MaterialApp(home: TelaChatJuridico()));
    await tester.pump();
    expect(find.byKey(const Key('chat-menu-conversas')), findsOneWidget);
    expect(find.byKey(const Key('chat-nova-conversa')), findsOneWidget);
    expect(find.text('Conversas passadas'), findsOneWidget);
    expect(tester.getTopLeft(find.byKey(const Key('chat-menu-conversas'))).dx, 0);
  });
}
