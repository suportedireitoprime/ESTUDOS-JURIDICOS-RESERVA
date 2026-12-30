import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:estudos_juridicos_flutter/chat_juridico.dart';
import 'package:estudos_juridicos_flutter/horus.dart';

class _ServicoHorusFake implements ServicoHorus {
  _ServicoHorusFake(this.status);

  StatusHorus status;
  String? telefoneCodigo;
  String? codigoConfirmado;
  Map<String, bool>? alertasSalvos;
  final optIns = <String, bool>{};
  bool desvinculou = false;
  String? nomeVerificacao;
  String? nomeOnboarding;
  bool concluiuOnboarding = false;

  @override
  Future<StatusHorus> carregar() async => status;

  @override
  Future<void> enviarCodigo(String telefoneDigitos) async {
    telefoneCodigo = telefoneDigitos;
  }

  @override
  Future<bool> confirmarCodigo(String telefoneDigitos, String codigo) async {
    codigoConfirmado = codigo;
    status = StatusHorus(
      logado: true,
      nomePerfil: status.nomePerfil,
      telefone: '+$telefoneDigitos',
      verificadoEm: '2026-12-17T00:00:00Z',
    );
    return false;
  }

  @override
  Future<void> desvincular() async {
    desvinculou = true;
    status = const StatusHorus(logado: true);
  }

  @override
  Future<void> salvarAlertas(Map<String, bool> alertas) async {
    alertasSalvos = alertas;
  }

  @override
  Future<void> salvarOptIn(String chave, bool valor) async {
    optIns[chave] = valor;
  }

  @override
  Future<void> salvarNome(String nome, String? telefoneE164) async {}

  @override
  Future<void> salvarApelido(String apelido, bool ativo) async {}

  @override
  Future<void> salvarNomeVerificacao(String nome, String telefoneE164) async {
    nomeVerificacao = nome;
  }

  @override
  Future<void> concluirOnboarding(String? nome) async {
    concluiuOnboarding = true;
    nomeOnboarding = nome;
    status = status.copiarCom(onboardingConcluido: true);
  }
}

void _telaCelular(WidgetTester tester) {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('markdown simples e modelos do chat', () {
    final conversa = ConversaChatJuridico.deJson({
      'id': 'a',
      'title': 'Dolo',
      'updatedAt': 10,
      'messages': [
        {'id': '1', 'role': 'user', 'content': 'O que é dolo?', 'createdAt': 1},
        {
          'id': '2',
          'role': 'assistant',
          'content': '**Dolo** é vontade.',
          'createdAt': 2,
          'sources': [
            {'title': 'Código Penal', 'url': 'https://example.com/cp'}
          ],
        },
      ],
    });
    expect(conversa, isNotNull);
    expect(conversa!.mensagens.last.fontes.single.rotulo, 'Código Penal');
    expect(sugestoesChatJuridico, contains('O que é habeas corpus?'));
    // Admin e vitalicio sao Premium no chat, igual ao real. Sem isso o
    // dono caia na trava da propria tela e o chat nao respondia.
    expect(
        ehPremiumPerfilChatJuridico(email: 'wn7corporation@gmail.com'), isTrue);
    expect(ehPremiumPerfilChatJuridico(plano: 'vitalicio'), isTrue);
    expect(ehPremiumPerfilChatJuridico(isPremium: true), isTrue);
    expect(
        ehPremiumPerfilChatJuridico(
            email: 'aluno@example.com', isPremium: false, plano: 'gratuito'),
        isFalse);
    expect(mascaraTelefoneBr('11999998888'), '(11) 99999-8888');
    expect(normalizarTelefoneBr('(11) 99999-8888'), '11999998888');
  });

  testWidgets('chat juridico vazio, sugestao preenche e envio responde',
      (tester) async {
    _telaCelular(tester);
    final recebidas = <String>[];
    final travaResposta = Completer<void>();
    await tester.pumpWidget(MaterialApp(
      home: TelaChatJuridico(
        verificarAcesso: () async =>
            const AcessoChatJuridico(logado: true, premium: true),
        enviarMensagem: (historico, analise) async {
          recebidas.add(historico.last.texto);
          expect(analise, isTrue);
          await travaResposta.future;
          return const RespostaChatJuridico(
            '**Habeas corpus** protege a liberdade.\n- Art. 5º da CF\n- Veja [Planalto](https://www.planalto.gov.br)',
            fontes: [FonteChatJuridico('CF, art. 5º')],
          );
        },
      ),
    ));
    await tester.pump();
    expect(find.text('Como posso ajudar hoje?'), findsOneWidget);
    expect(find.text('Análise em tempo real'), findsOneWidget);
    expect(find.text('Falar com Horus'), findsNothing);

    await tester.enterText(
        find.byKey(const Key('chat-juridico-campo')), 'O que é habeas corpus?');
    await tester.pump();
    await tester.tap(find.byKey(const Key('chat-juridico-enviar')));
    await tester.pump();
    // Regra 674: espera honesta, etapa real sem ciclar por
    // relogio. O rotulo antigo Consultando e fundamentando
    // saiu junto com as etapas inventadas.
    expect(find.textContaining('Preparando a resposta'), findsWidgets);
    travaResposta.complete();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump();
    expect(recebidas, ['O que é habeas corpus?']);
    expect(find.textContaining('protege a liberdade', findRichText: true),
        findsOneWidget);
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    await tester.scrollUntilVisible(
      find.textContaining('Fontes usadas'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pump();
    expect(find.textContaining('Fontes usadas'), findsOneWidget);

    final prefs = await SharedPreferences.getInstance();
    final bruto = prefs.getString(chaveHistoricoChatJuridico);
    expect(bruto, isNotNull);
    final historico = jsonDecode(bruto!) as List;
    expect(historico.single['title'], 'O que é habeas corpus?');

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('chat juridico trava sem premium e erro tem retry',
      (tester) async {
    _telaCelular(tester);
    var abriuPremium = false;
    await tester.pumpWidget(MaterialApp(
      home: TelaChatJuridico(
        onAbrirPremium: () => abriuPremium = true,
        verificarAcesso: () async =>
            const AcessoChatJuridico(logado: true, premium: false),
        enviarMensagem: (historico, analise) async =>
            const RespostaChatJuridico('não devia enviar'),
      ),
    ));
    await tester.pump();
    expect(find.text('O Chat Jurídico faz parte de Estudos Jurídicos Premium.'),
        findsOneWidget);
    await tester.enterText(
        find.byKey(const Key('chat-juridico-campo')), 'Pergunta');
    await tester.pump();
    await tester.tap(find.byKey(const Key('chat-juridico-enviar')));
    await tester.pump();
    expect(abriuPremium, isTrue);
    expect(find.text('não devia enviar'), findsNothing);
    // Faixa Premium uma vez so, sem aviso repetido cobrindo o campo.
    expect(find.text('O Chat Jurídico faz parte de Estudos Jurídicos Premium.'),
        findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());

    var tentativas = 0;
    await tester.pumpWidget(MaterialApp(
      home: TelaChatJuridico(
        verificarAcesso: () async =>
            const AcessoChatJuridico(logado: true, premium: true),
        enviarMensagem: (historico, analise) async {
          tentativas++;
          if (tentativas == 1) {
            throw const ChatJuridicoException(
                'Não consegui responder agora. Tente de novo em instantes.');
          }
          return const RespostaChatJuridico('Resposta no retry.');
        },
      ),
    ));
    await tester.pump();
    await tester.enterText(
        find.byKey(const Key('chat-juridico-campo')), 'Pergunta difícil');
    await tester.pump();
    await tester.tap(find.byKey(const Key('chat-juridico-enviar')));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump();
    expect(find.text('Tentar de novo'), findsOneWidget);
    await tester.tap(find.text('Tentar de novo'));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump();
    expect(find.textContaining('Resposta no retry', findRichText: true),
        findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('horus inicio verificado, abas e alertas', (tester) async {
    _telaCelular(tester);
    final servico = _ServicoHorusFake(const StatusHorus(
      logado: true,
      nomePerfil: 'Mason Silva',
      telefone: '+5511999998888',
      verificadoEm: '2026-12-17T00:00:00Z',
      premium: true,
      totalQuestoes: 42,
      diasStreak: 3,
    ));
    await tester.pumpWidget(MaterialApp(home: TelaHorus(servico: servico)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Olá, Mason!'), findsOneWidget);
    expect(find.text('Falar com Horus'), findsOneWidget);
    expect(find.text('Verificado •••• 8888'), findsOneWidget);
    expect(find.text('LIGAR PARA O HORUS'), findsOneWidget);
    expect(find.text('O HORUS PODE RECEBER'), findsOneWidget);
    expect(find.text('Texto'), findsOneWidget);
    expect(find.text('Áudio'), findsOneWidget);
    expect(find.text('Como posso ajudar hoje?'), findsNothing);

    await tester.tap(find.byIcon(Icons.settings_outlined).first);
    await tester.pumpAndSettle();
    expect(find.text('Ajustes do Horus'), findsWidgets);
    await tester.tap(find.text('Funções').last);
    await tester.pumpAndSettle();
    await tester.pump();
    expect(find.text('Funções do assistente'), findsOneWidget);
    expect(find.text('Ler PDF'), findsOneWidget);

    await tester.tap(find.text('Alertas').first);
    // Espera a troca de aba terminar: com a aba anterior ainda
    // saindo, o primeiro Switch da arvore e o das Funcoes.
    await tester.pumpAndSettle();
    expect(find.text('Notificações no WhatsApp'), findsOneWidget);
    await tester.tap(find.byType(Switch).first);
    await tester.pumpAndSettle();
    expect(servico.alertasSalvos?['radar_leis'], isFalse);

    await tester.tap(find.text('Ajustes').first);
    await tester.pumpAndSettle();
    expect(find.text('Ajustes do Horus'), findsOneWidget);
    expect(find.text('+5511999998888'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('horus verificacao por codigo tolerante', (tester) async {
    _telaCelular(tester);
    final servico =
        _ServicoHorusFake(const StatusHorus(logado: true, nomePerfil: 'Mason'));
    await tester.pumpWidget(MaterialApp(home: TelaHorus(servico: servico)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Vincular WhatsApp'), findsOneWidget);
    await tester.tap(find.text('Vincular WhatsApp'));
    await tester.pumpAndSettle();
    expect(find.text('Verificar WhatsApp'), findsOneWidget);
    await tester.enterText(
        find.byKey(const Key('horus-telefone')), '11999998888');
    // Um quadro para o botao sair do estado desabilitado, igual
    // ao dedo da pessoa depois de digitar.
    await tester.pump();
    await tester.tap(find.byKey(const Key('horus-enviar-codigo')));
    await tester.pumpAndSettle();
    expect(servico.telefoneCodigo, '5511999998888');
    expect(find.text('Digite o código'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('horus-codigo-0')), '123456');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('horus-confirmar-codigo')));
    await tester.pumpAndSettle();
    expect(servico.codigoConfirmado, '123456');
    expect(find.text('WhatsApp Verificado!'), findsOneWidget);
    await tester.tap(find.text('Começar a Estudar'));
    await tester.pumpAndSettle();
    expect(servico.nomeVerificacao, 'Mason');
    expect(find.text('Verificado •••• 8888'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('horus onboarding pergunta nome e conclui', (tester) async {
    _telaCelular(tester);
    final servico = _ServicoHorusFake(const StatusHorus(
      logado: true,
      nomePerfil: 'Mason',
      onboardingConcluido: false,
    ));
    await tester.pumpWidget(MaterialApp(home: TelaHorus(servico: servico)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Olá! Eu sou o Horus'), findsOneWidget);
    for (var i = 0; i < 7; i++) {
      await tester.tap(find.byKey(const Key('horus-onboarding-avancar')));
      await tester.pump(const Duration(milliseconds: 500));
    }
    expect(find.text('Como posso te chamar?'), findsOneWidget);
    await tester.enterText(
        find.byKey(const Key('horus-onboarding-nome')), 'Mason');
    await tester.tap(find.byKey(const Key('horus-onboarding-continuar')));
    await tester.pump(const Duration(milliseconds: 1600));
    await tester.pump();
    expect(servico.concluiuOnboarding, isTrue);
    expect(servico.nomeOnboarding, 'Mason');
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('horus capacidade premium abre folha e planos', (tester) async {
    _telaCelular(tester);
    var abriuPremium = false;
    final servico = _ServicoHorusFake(const StatusHorus(
      logado: true,
      nomePerfil: 'Mason',
      telefone: '+5511999998888',
      verificadoEm: '2026-12-17T00:00:00Z',
      premium: false,
    ));
    await tester.pumpWidget(MaterialApp(
      home: TelaHorus(
        servico: servico,
        onAbrirPremium: () => abriuPremium = true,
      ),
    ));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.ensureVisible(
        find.byKey(const Key('horus-capacidade-audio')));
    await tester.tap(find.byKey(const Key('horus-capacidade-audio')));
    await tester.pumpAndSettle();
    expect(find.text('Áudio é do Premium'), findsOneWidget);
    await tester.tap(find.byKey(const Key('horus-ver-planos')));
    await tester.pumpAndSettle();
    expect(abriuPremium, isTrue);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
