import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:estudos_juridicos_flutter/chat_juridico.dart';
import 'package:estudos_juridicos_flutter/motion_estudo_estudos.dart';

// Regra 662: indicador de etapas unico por mensagem em andamento.
// Antes, etapas e balao digitando ficavam dentro do laco das 3
// barrinhas de esqueleto e nasciam 3 copias empilhadas, print de
// Wesley em 2026-12-29, com travamento ao mandar mensagem.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  void telaCelular(WidgetTester tester) {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  testWidgets('envio mostra uma animacao de etapas so, sem duplicar',
      (tester) async {
    telaCelular(tester);
    final trava = Completer<void>();
    await tester.pumpWidget(MaterialApp(
      home: TelaChatJuridico(
        verificarAcesso: () async =>
            const AcessoChatJuridico(logado: true, premium: true),
        enviarMensagem: (historico, analise) async {
          await trava.future;
          return const RespostaChatJuridico('Resposta pronta.');
        },
      ),
    ));
    await tester.pump();
    await tester.enterText(
        find.byKey(const Key('chat-juridico-campo')), 'O que e dolo?');
    await tester.pump();
    await tester.tap(find.byKey(const Key('chat-juridico-enviar')));
    await tester.pump();

    // Uma animacao so: etapas uma vez, balao digitando uma vez.
    expect(find.byType(EtapasAssistenteMotion), findsOneWidget);
    expect(find.byType(BalaoDigitandoMotion), findsOneWidget);
    // Cada fase aparece no maximo 2 vezes, cabecalho da fase atual
    // mais a lista de etapas. Antes eram 4, cabecalho mais 3 copias.
    expect(find.textContaining('Consultando e fundamentando'),
        findsNWidgets(2));
    expect(
        find.textContaining('Analisando normas e jurisprudência'),
        findsOneWidget);
    expect(find.textContaining('Sintetizando explicação jurídica'),
        findsOneWidget);

    trava.complete();
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump();
    // Resposta chegou: indicador some inteiro, sem sobra empilhada.
    expect(find.byType(EtapasAssistenteMotion), findsNothing);
    expect(find.byType(BalaoDigitandoMotion), findsNothing);
    expect(find.textContaining('Resposta pronta', findRichText: true),
        findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('erro e retry nao empilham animacao nem resposta',
      (tester) async {
    telaCelular(tester);
    var tentativas = 0;
    final travaRetry = Completer<void>();
    await tester.pumpWidget(MaterialApp(
      home: TelaChatJuridico(
        verificarAcesso: () async =>
            const AcessoChatJuridico(logado: true, premium: true),
        enviarMensagem: (historico, analise) async {
          tentativas++;
          if (tentativas == 1) {
            throw const ChatJuridicoException('Falhou agora.');
          }
          await travaRetry.future;
          return const RespostaChatJuridico('Agora foi.');
        },
      ),
    ));
    await tester.pump();
    await tester.enterText(
        find.byKey(const Key('chat-juridico-campo')), 'O que e culpa?');
    await tester.pump();
    await tester.tap(find.byKey(const Key('chat-juridico-enviar')));
    await tester.pump();
    await tester.pump();
    expect(find.textContaining('Falhou agora'), findsOneWidget);
    expect(find.byType(EtapasAssistenteMotion), findsNothing);

    await tester.tap(find.text('Tentar de novo'));
    await tester.pump();
    // No retry, de novo uma animacao so.
    expect(find.byType(EtapasAssistenteMotion), findsOneWidget);
    expect(find.byType(BalaoDigitandoMotion), findsOneWidget);

    travaRetry.complete();
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump();
    expect(find.byType(EtapasAssistenteMotion), findsNothing);
    expect(find.textContaining('Agora foi', findRichText: true),
        findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
