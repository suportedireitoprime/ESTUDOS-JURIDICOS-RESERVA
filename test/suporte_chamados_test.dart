import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:estudos_juridicos_flutter/suporte_chamados.dart';

class GatewayFake implements SuporteChamadosGateway {
  final chamados = <ChamadoSuporteEstudos>[
    ChamadoSuporteEstudos(
      id: 'chamado-1',
      numero: 7,
      userId: 'usuario-1',
      email: 'aluno@example.com',
      nome: 'Aluno Teste',
      assunto: 'Lei nao abre',
      status: 'aberto',
      ultimaMensagemEm: DateTime(2026, 12, 23, 20),
      ultimaMensagemResumo: 'A lei nao abre.',
      naoLidasUsuario: 1,
      naoLidasAdmin: 2,
      criadoEm: DateTime(2026, 12, 23, 19),
      telefone: '(11) 99999-0000',
      plano: 'Premium anual',
    ),
  ];

  final mensagensLista = <MensagemSuporteEstudos>[
    MensagemSuporteEstudos(
      id: 'msg-1',
      chamadoId: 'chamado-1',
      autorTipo: 'usuario',
      mensagem: 'A lei nao abre.',
      criadaEm: DateTime(2026, 12, 23, 20),
    ),
  ];

  String? statusAlterado;
  bool marcouLido = false;

  @override
  Future<List<ChamadoSuporteEstudos>> listar({required bool admin}) async => chamados;

  @override
  Future<List<MensagemSuporteEstudos>> mensagens(String chamadoId) async => mensagensLista;

  @override
  Future<ChamadoSuporteEstudos> abrir({required String assunto, required String mensagem}) async {
    final chamado = ChamadoSuporteEstudos(
      id: 'chamado-2',
      numero: 8,
      userId: 'usuario-1',
      email: 'aluno@example.com',
      nome: 'Aluno Teste',
      assunto: assunto,
      status: 'aberto',
      ultimaMensagemEm: DateTime(2026, 12, 23, 20, 5),
      ultimaMensagemResumo: mensagem,
      naoLidasUsuario: 0,
      naoLidasAdmin: 1,
      criadoEm: DateTime(2026, 12, 23, 20, 5),
    );
    chamados.insert(0, chamado);
    return chamado;
  }

  @override
  Future<MensagemSuporteEstudos> enviar({required String chamadoId, required String mensagem}) async {
    final enviada = MensagemSuporteEstudos(
      id: 'msg-${mensagensLista.length + 1}',
      chamadoId: chamadoId,
      autorTipo: 'admin',
      mensagem: mensagem,
      criadaEm: DateTime(2026, 12, 23, 20, 10),
    );
    mensagensLista.add(enviada);
    return enviada;
  }

  @override
  Future<void> marcarLido(String chamadoId) async => marcouLido = true;

  @override
  Future<ChamadoSuporteEstudos> alterarStatus({required String chamadoId, required String status}) async {
    statusAlterado = status;
    final antigo = chamados.first;
    final novo = ChamadoSuporteEstudos(
      id: antigo.id,
      numero: antigo.numero,
      userId: antigo.userId,
      email: antigo.email,
      nome: antigo.nome,
      assunto: antigo.assunto,
      status: status,
      ultimaMensagemEm: antigo.ultimaMensagemEm,
      ultimaMensagemResumo: antigo.ultimaMensagemResumo,
      naoLidasUsuario: antigo.naoLidasUsuario,
      naoLidasAdmin: 0,
      criadoEm: antigo.criadoEm,
    );
    chamados[0] = novo;
    return novo;
  }

  @override
  void ouvirChamados(void Function() aoMudar) {}

  @override
  void ouvirConversa(String chamadoId, void Function() aoMudar) {}

  @override
  void pararOuvir() {}
}

Widget app(Widget tela) => MaterialApp(home: tela);

void main() {
  testWidgets('regra 516 usuario ve chamados e abre novo', (tester) async {
    final gateway = GatewayFake();
    await tester.pumpWidget(app(TelaSuporteChamadosEstudos(gateway: gateway)));
    await tester.pumpAndSettle();

    expect(find.text('Fale com o Suporte'), findsOneWidget);
    expect(find.text('#7 Lei nao abre'), findsWidgets);
    expect(find.text('Aberto'), findsWidgets);
    expect(find.text('Novo chamado'), findsOneWidget);

    await tester.tap(find.byKey(const Key('suporte-novo-chamado')));
    await tester.pumpAndSettle();
    expect(find.text('Abrir chamado'), findsOneWidget);
    expect(find.textContaining('e-mail confirmando o chamado'), findsOneWidget);
  });

  testWidgets('regra 516 admin ve pessoa, responde e muda status', (tester) async {
    final gateway = GatewayFake();
    await tester.pumpWidget(app(TelaSuporteChamadosEstudos(admin: true, gateway: gateway)));
    // Motion de presenca em loop nao assenta.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Suporte'), findsOneWidget);
    expect(find.textContaining('Aluno Teste'), findsWidgets);
    expect(find.text('aluno@example.com'), findsOneWidget);
    expect(find.text('(11) 99999-0000'), findsOneWidget);
    expect(find.text('Erro no aplicativo'), findsOneWidget);
    expect(find.textContaining('Prioridade'), findsOneWidget);
    expect(find.text('Premium anual'), findsOneWidget);
    expect(find.textContaining('Aberto em'), findsOneWidget);
    expect(find.byKey(const Key('suporte-triagem-aberto')), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byKey(const Key('suporte-triagem-resolvido')),
      120,
      // O primeiro Scrollable e o do campo de busca; a lista
      // horizontal dos chips e a ancestral do chip visivel.
      scrollable: find.ancestor(
        of: find.byKey(const Key('suporte-triagem-aberto')),
        matching: find.byType(Scrollable),
      ),
    );
    expect(find.byKey(const Key('suporte-triagem-resolvido')), findsOneWidget);
    await tester.enterText(find.byKey(const Key('suporte-busca')), '99999');
    // Motion de presenca em loop nao assenta.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('#7 Lei nao abre'), findsWidgets);
    await tester.enterText(find.byKey(const Key('suporte-busca')), 'nada-aqui');
    // Motion de presenca em loop nao assenta.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('#7 Lei nao abre'), findsNothing);
    await tester.enterText(find.byKey(const Key('suporte-busca')), '');
    // Motion de presenca em loop nao assenta.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Novo chamado'), findsNothing);

    await tester.tap(find.text('#7 Lei nao abre').first);
    // Motion de presenca em loop nao assenta.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('A lei nao abre.'), findsOneWidget);
    expect(gateway.marcouLido, isTrue);

    await tester.enterText(
      find.byKey(const Key('suporte-campo-mensagem')),
      'Ja estamos verificando.',
    );
    await tester.tap(find.byKey(const Key('suporte-enviar-mensagem')));
    // Motion de presenca em loop nao assenta.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Ja estamos verificando.'), findsOneWidget);
    expect(find.text('Equipe Estudos Jurídicos'), findsOneWidget);

    await tester.tap(find.byTooltip('Status do chamado'));
    // Motion de presenca em loop nao assenta.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.text('Resolvido').last);
    // Motion de presenca em loop nao assenta.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(gateway.statusAlterado, 'resolvido');
  });

  test('regra 516 banco, realtime, email e rotas ligados', () {
    final sql = File('supabase/suporte-chamados-2026-12-23.sql').readAsStringSync();
    final funcao = File('supabase/functions/suporte-email/index.ts').readAsStringSync();
    final admin = File('lib/admin_funcoes.dart').readAsStringSync();
    final rotas = File('lib/rotas_deferred.dart').readAsStringSync();
    final main = File('lib/main.dart').readAsStringSync();
    final central = File('lib/notificacoes_central.dart').readAsStringSync();

    expect(sql, contains('create table if not exists public.suporte_chamados'));
    expect(sql, contains('create table if not exists public.suporte_mensagens'));
    expect(sql, contains('create table if not exists public.suporte_email_fila'));
    expect(sql, contains('is_admin_user_estudos()'));
    expect(sql, contains('alter publication supabase_realtime add table public.suporte_chamados'));
    expect(sql, contains("'recebido'"));
    expect(sql, contains("'resposta'"));
    expect(funcao, contains('SMTP_HOST'));
    expect(funcao, contains('Chamado #'));
    expect(funcao, isNot(contains('SMTP_PASS =')));
    // Regra 526: remetente visivel do suporte falando pela equipe,
    // SMTP de exemplo nao reivindica a fila, erro permanente para
    // na hora e a tentativa leva chave contra duplicar e-mail.
    expect(funcao, contains('suporte@direitoprime.com.br'));
    expect(funcao, contains('Equipe Estudos Jurídicos'));
    expect(funcao, contains('supabase-mail'));
    expect(funcao, contains('permanente:'));
    expect(funcao, contains('Resend-Idempotency-Key'));
    expect(File('supabase/SMTP-SUPORTE.md').existsSync(), isTrue);
    expect(admin, contains("'/admin-suporte'"));
    expect(rotas, contains('TelaAdminSuporteEstudosDeferred'));
    expect(main, contains("'/admin-feedbacks': TelaAdminSuporteEstudosDeferred.new"));
    expect(central, contains("tipo: 'suporte'"));
    expect(central, contains("table: 'suporte_chamados'"));
  });

  test('regra 579 tag, prioridade, tempo e menu sem Configuracoes', () {
    expect(tagAssuntoSuporteEstudos('Pagamento Pix nao liberou'), 'Pagamento e plano');
    expect(tagAssuntoSuporteEstudos('Nao consigo entrar'), 'Login e conta');
    expect(
        tempoRelativoSuporteEstudos(DateTime(2026, 12, 23, 10),
            agora: DateTime(2026, 12, 23, 13)),
        'há 3 h');
    expect(iniciaisSuporteEstudos('Aluno Teste', ''), 'AT');
    final admin = File('lib/admin_funcoes.dart').readAsStringSync();
    final todas = File('lib/tela_todas_funcoes.dart').readAsStringSync();
    expect(admin, isNot(contains("_CategoriaAdmin('Configurações'")));
    expect(admin, isNot(contains("'Paleta de Cores'")));
    expect(todas, contains("'/configuracoes'"));
    final suporte = File('lib/suporte_chamados.dart').readAsStringSync();
    expect(suporte, contains('Triagem interna'));
    expect(suporte, contains("from('profiles')"));
  });
}
