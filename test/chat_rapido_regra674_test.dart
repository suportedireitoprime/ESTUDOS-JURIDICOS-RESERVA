import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:estudos_juridicos_flutter/chat_juridico.dart';

// Regra 674: Chat Juridico rapido. A demora era raciocinio oculto
// padrao no servidor, corrigido la com reasoning minimal, e no
// cliente prompt pedindo ate 7 blocos, historico de 12 mensagens
// sem teto, base64 de anexo reenviado, primeiro texto esperando o
// freio de 90 ms e etapas avancando por relogio com check inventado.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  MensagemChatJuridico msg(
    String id,
    String papel,
    String texto, {
    AnexoChatJuridico? anexo,
  }) => MensagemChatJuridico(
    id: id,
    papel: papel,
    texto: texto,
    criadaEm: 0,
    anexo: anexo,
  );

  test('historico vai com no maximo 6 mensagens e teto de caracteres', () {
    final historico = [
      for (var i = 0; i < 10; i++)
        msg('$i', i.isEven ? 'user' : 'assistant', 'x' * 3000),
    ];
    final enxuto = historicoEnxutoChatJuridico(historico);
    expect(enxuto.length, lessThanOrEqualTo(6));
    // Teto total de 12000: 4 mensagens de 3000, sempre as mais novas.
    expect(enxuto.length, 4);
    expect(enxuto.last.id, '9');
  });

  test('anexo antigo nao reenvia base64, so o nome do arquivo', () {
    const anexo = AnexoChatJuridico(
      mime: 'image/png',
      dadosBase64: 'QUJD',
      nome: 'foto.png',
    );
    final mensagens = mensagensEnvioChatJuridico([
      msg('1', 'user', 'Olha esta foto', anexo: anexo),
      msg('2', 'assistant', 'Vi a foto.'),
      msg('3', 'user', 'E agora?'),
    ], analiseTempoReal: true);
    final antiga = mensagens[1]['content'] as String;
    expect(antiga, contains('[Arquivo Anexado: foto.png]'));
    expect(antiga, isNot(contains('QUJD')));
  });

  test('anexo da pergunta atual continua indo com base64', () {
    const anexo = AnexoChatJuridico(
      mime: 'image/png',
      dadosBase64: 'QUJD',
      nome: 'foto.png',
    );
    final mensagens = mensagensEnvioChatJuridico([
      msg('1', 'user', 'Olha esta foto', anexo: anexo),
    ], analiseTempoReal: true);
    expect(mensagens[1]['content'], isA<List>());
  });

  test(
    'prompt enxuto pede resposta direta, alvo curto e produto essencial',
    () {
      final mensagens = mensagensEnvioChatJuridico([
        msg('1', 'user', 'O que e dolo?'),
      ], analiseTempoReal: true);
      final sistema = mensagens.first['content'] as String;
      expect(sistema, contains('250 a 350 palavras'));
      expect(sistema, contains('Resposta direta'));
      expect(sistema, contains('produto essencial'));
      expect(sistema, contains('art. 18, parágrafo 3º'));
      expect(sistema, isNot(contains('Resumo para guardar')));
    },
  );

  testWidgets('etapas honestas nao ciclam nem marcam check por relogio', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final trava = Completer<void>();
    await tester.pumpWidget(
      MaterialApp(
        home: TelaChatJuridico(
          verificarAcesso: () async =>
              const AcessoChatJuridico(logado: true, premium: true),
          enviarMensagem: (historico, analise) async {
            await trava.future;
            return const RespostaChatJuridico('Resposta pronta.');
          },
        ),
      ),
    );
    await tester.pump();
    await tester.enterText(
      find.byKey(const Key('chat-juridico-campo')),
      'O que e dolo?',
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('chat-juridico-enviar')));
    await tester.pump();

    expect(find.textContaining('Pergunta enviada'), findsOneWidget);
    expect(find.textContaining('Preparando a resposta'), findsNWidgets(2));
    expect(find.textContaining('Texto surgindo na tela'), findsOneWidget);

    // Passa do tempo em que antes ciclavam as etapas, 6,6 s, e nada
    // muda de etapa: so os segundos decorridos aparecem.
    await tester.pump(const Duration(seconds: 8));
    expect(find.textContaining('Pergunta enviada'), findsOneWidget);
    expect(find.textContaining('Preparando a resposta'), findsNWidgets(2));
    expect(find.textContaining('Esperando há 8 s'), findsOneWidget);

    trava.complete();
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump();
    expect(
      find.textContaining('Resposta pronta', findRichText: true),
      findsOneWidget,
    );
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
