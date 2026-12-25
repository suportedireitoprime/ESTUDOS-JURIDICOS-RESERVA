import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:estudos_juridicos_flutter/admin_horus.dart';

Map<String, dynamic> _respostaFake() => <String, dynamic>{
      'config': configPadraoHorusAdmin(),
      'tabela_existe': true,
      'stats': <String, dynamic>{
        'total_usuarios': 2,
        'verificados': 1,
        'mensagens_total': 37,
        'ativos_7d': 1,
        'ativos_30d': 2,
        'novos_7d': 1,
        'bloqueados': 0,
        'com_opt_in': 1,
      },
      'usuarios': <Map<String, dynamic>>[
        <String, dynamic>{
          'id': 'u1',
          'display_name': 'Maria Teste',
          'phone_e164': '5511999998888',
          'email': 'maria@exemplo.com',
          'msg_count': 30,
          'blocked': false,
          'verified_at': '2026-12-19T10:00:00Z',
          'first_seen_at': '2026-12-18T10:00:00Z',
          'last_seen_at': '2026-12-20T10:00:00Z',
        },
        <String, dynamic>{
          'id': 'u2',
          'display_name': 'João Teste',
          'phone_e164': '5511988887777',
          'msg_count': 7,
          'blocked': false,
          'first_seen_at': '2026-12-10T10:00:00Z',
          'last_seen_at': '2026-12-15T10:00:00Z',
        },
      ],
      'total_usuarios': 2,
    };

Widget _app({
  required Future<Map<String, dynamic>> Function(String) carregar,
  Future<Map<String, dynamic>> Function(Map<String, dynamic>)? salvar,
}) {
  return MaterialApp(
    home: TelaAdminHorusEstudos(
      carregarHorus: carregar,
      salvarConfig: salvar,
    ),
  );
}

void main() {
  testWidgets('mostra estatísticas, configurações, funções e usuários',
      (tester) async {
    tester.view.physicalSize = const Size(360, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_app(carregar: (_) async => _respostaFake()));
    await tester.pumpAndSettle();

    expect(find.text('Horus'), findsOneWidget);
    expect(find.text('Estatísticas'), findsOneWidget);
    expect(find.text('37'), findsOneWidget);
    expect(find.text('Mensagens recebidas'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('admin-horus-salvar')),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Configurações'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('admin-horus-config-capacidade-audio')),
      findsOneWidget,
    );

    await tester.scrollUntilVisible(
      find.text('Funções disponíveis'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Enviar mensagem'), findsOneWidget);
    expect(find.text('Ler PDF'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Maria Teste'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Usuários cadastrados no Horus'), findsOneWidget);
    expect(find.text('Maria Teste'), findsOneWidget);
    expect(find.textContaining('30 mensagens'), findsOneWidget);
  });

  testWidgets('salvar manda a configuração e confere de volta',
      (tester) async {
    tester.view.physicalSize = const Size(360, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    Map<String, dynamic>? enviada;
    await tester.pumpWidget(_app(
      carregar: (_) async => _respostaFake(),
      salvar: (config) async {
        enviada = config;
        return <String, dynamic>{'ok': true, 'config': config};
      },
    ));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('admin-horus-config-onboarding')),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(
      find.byKey(const ValueKey('admin-horus-config-onboarding')),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey('admin-horus-config-onboarding')),
    );
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('admin-horus-salvar')),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(
      find.byKey(const ValueKey('admin-horus-salvar')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('admin-horus-salvar')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(enviada, isNotNull);
    expect(enviada!['onboarding_ligado'], isFalse);
    expect(enviada!['numero_whatsapp'], '5511914910906');
    expect(
      find.text('Configurações do Horus salvas e conferidas de volta.'),
      findsOneWidget,
    );
  });

  testWidgets('banco sem responder mostra aviso honesto e padrão do código',
      (tester) async {
    tester.view.physicalSize = const Size(360, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_app(
      carregar: (_) async => throw Exception('PGRST202 admin_horus'),
    ));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('admin-horus-aviso-banco')),
      findsOneWidget,
    );
    expect(find.textContaining('migration 048'), findsWidgets);

    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('admin-horus-salvar')),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    final botao = tester.widget<FilledButton>(
      find.byKey(const ValueKey('admin-horus-salvar')),
    );
    expect(botao.onPressed, isNull);
  });
}
