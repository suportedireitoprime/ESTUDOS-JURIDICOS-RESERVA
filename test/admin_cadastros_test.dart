import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:estudos_juridicos_flutter/admin_cadastros.dart';
import 'package:estudos_juridicos_flutter/admin_clientes.dart';

Map<String, dynamic> pessoaTeste() => {
  'id': '00000000-0000-4000-8000-000000000001',
  'nome': 'Ana Souza',
  'email': 'ana@exemplo.com',
  'provider': 'google',
  'criado_em': '2026-12-19T12:00:00-03:00',
  'ultimo_sinal_em': DateTime.now().toIso8601String(),
  'online_agora': true,
  'rota_atual': '/biblioteca',
  'funcao_atual': 'Biblioteca',
  'acessos_hoje': 3,
  'segundos_hoje': 900,
  'premium': true,
  'plano': 'anual',
  'categoria': 'concurso',
  'persona_label': 'Concurseira',
  'genero': 'f',
  'faixa_etaria': '25 a 34 anos',
  'dor_label': 'Lei difícil de entender',
  'areas_interesse': ['Direito Penal', 'Direito Civil'],
  'interesses': ['dificil'],
  'celular': '+55 11 99999-0000',
  'avatar_url': 'https://exemplo.com/ana.png',
  'triagem_em': '2026-12-19T12:01:00-03:00',
  'admin': false,
};

// Assenta rota, folha e dialogo com pumps limitados. O ponto
// online pulsa sem parar, entao pumpAndSettle nunca volta com
// ele na tela; 450 ms cobrem a transicao mais longa daqui.
Future<void> _assentar(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 450));
  await tester.pump();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    RastreadorPresencaEstudos.rotaAtual.value = '/';
  });

  test('online é sinal dos últimos cinco minutos com tolerância', () {
    final agora = DateTime(2026, 12, 19, 12);
    expect(
      onlineAgoraAdminEstudos(
        agora.subtract(const Duration(minutes: 5)),
        agora,
      ),
      isTrue,
    );
    expect(
      onlineAgoraAdminEstudos(
        agora.subtract(const Duration(minutes: 5, seconds: 1)),
        agora,
      ),
      isFalse,
    );
    expect(
      onlineAgoraAdminEstudos(agora.add(const Duration(seconds: 60)), agora),
      isTrue,
    );
    expect(rotuloRotaPresencaEstudos('/admin-cadastros'), 'Admin, Cadastro');
    expect(rotuloRotaPresencaEstudos('/vade-mecum'), 'Vade Mecum');
    expect(formatarTempoPresencaEstudos(3660), '1h 1min');
  });

  test('busca local de trava aceita nome sem acento e e-mail', () {
    final pessoa = pessoaTeste();
    expect(cadastroCorrespondeBuscaAdminEstudos(pessoa, 'ana souza'), isTrue);
    expect(
      cadastroCorrespondeBuscaAdminEstudos(pessoa, 'ANA@EXEMPLO.COM'),
      isTrue,
    );
    expect(cadastroCorrespondeBuscaAdminEstudos(pessoa, 'maria'), isFalse);
  });

  test('número do funil zero branco e positivo na cor do ícone', () {
    const azulViuPlanos = Color(0xFF38BDF8);
    expect(corNumeroVisaoGeralAdminEstudos(0, azulViuPlanos), Colors.white);
    expect(corNumeroVisaoGeralAdminEstudos(1, azulViuPlanos), azulViuPlanos);
    expect(
      corNumeroVisaoGeralAdminEstudos(25, const Color(0xFFFB923C)),
      const Color(0xFFFB923C),
    );
  });

  test('cards da visão geral sem três pontinhos regra 519', () {
    final admin = File('lib/admin_cadastros.dart').readAsStringSync();
    expect(admin, isNot(contains("? '...'")));
    expect(admin, contains('Regra 519: numero real entra na tela'));
  });

  testWidgets('visão geral separa presença e triagem regras 514 e 517', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        // Ponto online parado com reducao de movimento, para rota
        // e dialogo assentarem (build 162 erro 1).
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: child!,
        ),
        home: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: VisaoGeralAdminEstudos(
              tempoReal: false,
              carregarMetricas: () async => {
                'online_5min': 4,
                'online_30min': 11,
                'online_hoje': 37,
                'cadastrados_hoje': 9,
                'viu_planos_hoje': 7,
                'abriu_checkout_hoje': 5,
                'preencheu_informacoes_hoje': 6,
                'enviou_pagamento_hoje': 3,
                'assinou_ou_teste_hoje': 2,
                'iniciou_plano': 2,
                'fonte': 'supabase-estudos-vps',
                'presenca_nao_admin_total': 0,
              },
              carregarLista: (tipo, dia) async => [pessoaTeste()],
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(
      tester.widget<Text>(find.text('Visão geral')).style?.fontWeight,
      FontWeight.w700,
    );
    expect(
      tester.widget<Text>(find.text('Online 5 min')).style?.fontWeight,
      FontWeight.w400,
    );
    expect(find.text('PRESENÇA E CADASTRO'), findsOneWidget);
    expect(find.text('TRIAGEM DA ASSINATURA'), findsOneWidget);
    expect(find.text('Online 5 min'), findsOneWidget);
    expect(find.text('Online 30 min'), findsOneWidget);
    expect(find.text('Online hoje'), findsOneWidget);
    expect(find.text('Cadastrados hoje'), findsOneWidget);
    expect(find.text('Viu planos'), findsOneWidget);
    expect(find.text('Abriu checkout'), findsOneWidget);
    expect(find.text('Preencheu informações'), findsOneWidget);
    expect(find.text('Enviou pagamento'), findsOneWidget);
    expect(find.text('Assinou ou teste'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('admin-visao-funil-separado')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('admin-visao-presenca-cadastro')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('admin-visao-triagem-assinatura')),
      findsOneWidget,
    );
    // Fonte em linha discreta, sem caixa âmbar parecendo erro, e
    // diagnóstico dizendo que nenhum usuário comum mandou sinal.
    expect(find.byKey(const ValueKey('admin-visao-fonte')), findsOneWidget);
    expect(
      find.byKey(const ValueKey('admin-visao-fonte-alerta')),
      findsNothing,
    );
    expect(find.textContaining('Fonte: VPS, aplicativo novo'), findsOneWidget);
    expect(find.textContaining('sem contar admin'), findsWidgets);
    expect(
      find.byKey(const ValueKey('admin-visao-diagnostico-presenca')),
      findsOneWidget,
    );
    expect(
      find.textContaining('Nenhum sinal de usuário comum'),
      findsOneWidget,
    );
    expect(
      diagnosticoPresencaAdminEstudos({
        'presenca_nao_admin_total': 3,
        'ultimo_sinal_presenca_em': '2026-12-19T19:40:00-03:00',
      }),
      contains('Presença registrada de 3 pessoas sem admin'),
    );
    expect(find.text('4'), findsOneWidget);
    expect(find.text('11'), findsOneWidget);
    expect(find.text('37'), findsOneWidget);
    expect(find.text('9'), findsOneWidget);
    expect(find.text('7'), findsOneWidget);
    expect(find.text('5'), findsOneWidget);
    expect(find.text('6'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    // De 1 para cima, cada número usa a cor do próprio ícone.
    final coresNumeros = {
      'online_5min': const Color(0xFF22C55E),
      'online_30min': const Color(0xFF22C55E),
      'online_hoje': const Color(0xFF38BDF8),
      'cadastrados': const Color(0xFFEB4768),
      'viu_planos': const Color(0xFF38BDF8),
      'abriu_checkout': const Color(0xFFA78BFA),
      'preencheu_informacoes': const Color(0xFF34D399),
      'enviou_pagamento': const Color(0xFFFB923C),
      'plano': const Color(0xFFF59E0B),
    };
    for (final entrada in coresNumeros.entries) {
      expect(
        tester
            .widget<Text>(
              find.byKey(ValueKey('admin-visao-numero-${entrada.key}')),
            )
            .style
            ?.color,
        entrada.value,
      );
    }
    Rect card(String tipo) =>
        tester.getRect(find.byKey(ValueKey('admin-visao-$tipo')));
    final presenca = [
      card('online_5min'),
      card('online_30min'),
      card('online_hoje'),
      card('cadastrados'),
    ];
    final triagem = [
      card('viu_planos'),
      card('abriu_checkout'),
      card('preencheu_informacoes'),
      card('enviou_pagamento'),
      card('plano'),
    ];
    for (final retangulo in [...presenca, ...triagem]) {
      expect(retangulo.height, 96);
    }
    // Regra 517: presenca e cadastro sao 4 cards na mesma fileira
    // no celular, sem descricao dentro do card.
    for (final retangulo in presenca) {
      expect(retangulo.top, closeTo(presenca.first.top, .01));
      expect(retangulo.width, closeTo(presenca.first.width, .01));
    }
    // Triagem sao 5 cards na mesma fileira, abaixo da presenca e
    // sem misturar as duas perguntas.
    expect(triagem.first.top, greaterThan(presenca.first.bottom));
    for (final retangulo in triagem) {
      expect(retangulo.top, closeTo(triagem.first.top, .01));
      expect(retangulo.width, closeTo(triagem.first.width, .01));
    }
    for (final descricao in const [
      'Sinal nos últimos 5 minutos',
      'Sinal nos últimos 30 minutos',
      'Entraram no aplicativo hoje',
      'Contas criadas hoje',
      'Abriu a tela de assinatura hoje',
      'Chegou ao formulário hoje',
      'Formulário válido hoje',
      'Tentou pagar hoje',
      'Premium ou teste iniciado hoje',
    ]) {
      expect(find.text(descricao), findsNothing);
    }
    expect(tester.takeException(), isNull);

    await tester.tap(find.byKey(const ValueKey('admin-visao-online_5min')));
    await _assentar(tester);
    expect(find.text('Ana Souza'), findsOneWidget);
    expect(find.textContaining('Online, Biblioteca'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'cards compactos em uma fileira com fonte ampliada regra 517',
    (tester) async {
      tester.view.physicalSize = const Size(320, 760);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              disableAnimations: true,
              textScaler: const TextScaler.linear(1.6),
            ),
            child: child!,
          ),
          home: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(12),
              child: VisaoGeralAdminEstudos(
                tempoReal: false,
                carregarMetricas: () async => {
                  'online_5min': 0,
                  'online_30min': 0,
                  'online_hoje': 0,
                  'cadastrados_hoje': 0,
                  'viu_planos_hoje': 0,
                  'abriu_checkout_hoje': 0,
                  'preencheu_informacoes_hoje': 0,
                  'enviou_pagamento_hoje': 0,
                  'assinou_ou_teste_hoje': 0,
                  'fonte': 'supabase-estudos-vps',
                  'presenca_nao_admin_total': 0,
                },
                carregarLista: (tipo, dia) async => [pessoaTeste()],
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      Rect card(String tipo) =>
          tester.getRect(find.byKey(ValueKey('admin-visao-$tipo')));
      final presenca = [
        card('online_5min'),
        card('online_30min'),
        card('online_hoje'),
        card('cadastrados'),
      ];
      final triagem = [
        card('viu_planos'),
        card('abriu_checkout'),
        card('preencheu_informacoes'),
        card('enviou_pagamento'),
        card('plano'),
      ];
      for (final retangulo in presenca) {
        expect(retangulo.top, closeTo(presenca.first.top, .01));
        expect(retangulo.height, 96);
      }
      for (final retangulo in triagem) {
        expect(retangulo.top, closeTo(triagem.first.top, .01));
        expect(retangulo.height, 96);
      }
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey('admin-visao-numero-viu_planos')),
            )
            .style
            ?.color,
        Colors.white,
      );
      expect(find.text('Formulário válido hoje'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'todos os cards abrem folha de pessoas regra 515',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final pedidos = <String>[];
      const cards = <String, String>{
        'online_5min': 'Online 5 min',
        'online_30min': 'Online 30 min',
        'online_hoje': 'Online hoje',
        'cadastrados': 'Cadastrados hoje',
        'viu_planos': 'Viu planos',
        'abriu_checkout': 'Abriu checkout',
        'preencheu_informacoes': 'Preencheu informações',
        'enviou_pagamento': 'Enviou pagamento',
        'plano': 'Assinou ou teste',
      };

      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: true),
            child: child!,
          ),
          home: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: VisaoGeralAdminEstudos(
                tempoReal: false,
                carregarMetricas: () async => {
                  'online_5min': 4,
                  'online_30min': 11,
                  'online_hoje': 37,
                  'cadastrados_hoje': 9,
                  'viu_planos_hoje': 7,
                  'abriu_checkout_hoje': 5,
                  'preencheu_informacoes_hoje': 6,
                  'enviou_pagamento_hoje': 3,
                  'assinou_ou_teste_hoje': 2,
                  'fonte': 'supabase-estudos-vps',
                  'presenca_nao_admin_total': 0,
                },
                carregarLista: (tipo, dia) async {
                  pedidos.add(tipo);
                  return [
                    {
                      ...pessoaTeste(),
                      'evento_rotulo': 'Etapa conferida',
                      'evento_em': '2026-12-23T20:14:00-03:00',
                    },
                  ];
                },
                carregarDossie: (id) async => {
                  'usuario': pessoaTeste(),
                  'metricas': <String, dynamic>{},
                },
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      for (final card in cards.entries) {
        final finder = find.byKey(ValueKey('admin-visao-${card.key}'));
        await tester.ensureVisible(finder);
        await tester.pump();
        await tester.tap(finder);
        await _assentar(tester);
        final folha = find.byKey(ValueKey('admin-visao-folha-${card.key}'));
        expect(folha, findsOneWidget, reason: card.key);
        expect(
          find.descendant(of: folha, matching: find.text(card.value)),
          findsOneWidget,
          reason: card.key,
        );
        expect(
          find.descendant(of: folha, matching: find.text('Ana Souza')),
          findsOneWidget,
          reason: card.key,
        );
        expect(
          find.descendant(
            of: folha,
            matching: find.textContaining('Etapa conferida'),
          ),
          findsOneWidget,
          reason: card.key,
        );
        // Hora no fuso do aparelho: o runner da CI e UTC, entao
        // o esperado sai da mesma conversao local da tela.
        final eventoLocal =
            DateTime.parse('2026-12-23T20:14:00-03:00').toLocal();
        final horaEsperada =
            '${eventoLocal.hour.toString().padLeft(2, '0')}:'
            '${eventoLocal.minute.toString().padLeft(2, '0')}';
        expect(
          find.descendant(of: folha, matching: find.text(horaEsperada)),
          findsOneWidget,
          reason: card.key,
        );
        expect(tester.takeException(), isNull, reason: card.key);
        await tester.tap(find.byTooltip('Fechar'));
        await _assentar(tester);
        expect(folha, findsNothing, reason: card.key);
      }
      expect(pedidos, cards.keys.toList());

      final primeiro = find.byKey(const ValueKey('admin-visao-online_5min'));
      await tester.ensureVisible(primeiro);
      await tester.pump();
      await tester.tap(primeiro);
      await _assentar(tester);
      await tester.tap(
        find.byKey(
          const ValueKey(
            'admin-visao-pessoa-00000000-0000-4000-8000-000000000001',
          ),
        ),
      );
      await _assentar(tester);
      expect(find.text('ONLINE AGORA'), findsOneWidget);
      expect(find.text('Usuário'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'cadastro abre tela nova, procura, mostra escolhas e dossiê com banir e excluir',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final buscas = <String>[];
      final acoes = <String>[];

      await tester.pumpWidget(
        MaterialApp(
          // Ponto online parado com reducao de movimento, para rota
          // e dialogo assentarem (build 162 erro 1).
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: true),
            child: child!,
          ),
          home: TelaAdminCadastrosEstudos(
            tempoReal: false,
            carregarMetricas: () async => {
              'online_5min': 1,
              'online_hoje': 8,
              'cadastrados_hoje': 3,
              'iniciou_plano': 1,
            },
            carregarLista: (tipo, dia) async => [pessoaTeste()],
            carregarCadastros: (busca, limite, deslocamento) async {
              buscas.add(busca);
              return {
                'total': 1,
                'itens': [pessoaTeste()],
                'distribuicao': {
                  'categoria': [
                    {'rotulo': 'Concurseira', 'total': 12},
                  ],
                  'faixa_etaria': [
                    {'rotulo': '25 a 34 anos', 'total': 7},
                  ],
                  'dor': [
                    {'rotulo': 'Lei difícil de entender', 'total': 5},
                  ],
                },
              };
            },
            carregarDossie: (id) async => {
              'usuario': pessoaTeste(),
              'metricas': {
                'segundos_hoje': 900,
                'acessos_hoje': 3,
                'segundos_30d': 7200,
                'dias_ativos_30d': 6,
                'questoes_respondidas': 40,
                'questoes_acertos': 31,
                'flashcards_revisados': 18,
                'sessoes_estudo': 4,
                'favoritos': 9,
                'grifos': 2,
                'anotacoes': 1,
                'mapas_favoritos': 3,
              },
              'funcoes': [
                {
                  'rotulo': 'Biblioteca',
                  'acessos': 12,
                  'ultimo_em': '2026-12-19T12:30:00-03:00',
                },
              ],
              'eventos': const [],
              'assinatura': {
                'plano': 'anual',
                'status': 'active',
                'origem': 'asaas',
              },
              'fontes_indisponiveis': const [],
            },
            gerenciarUsuario: (id, acao) async {
              acoes.add(acao);
              return {'ok': true, 'mensagem': 'Conta banida.'};
            },
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));

      expect(find.text('Cadastros'), findsOneWidget);
      expect(find.text('Visão geral'), findsNothing);
      expect(find.text('Pessoas cadastradas'), findsNothing);
      expect(
        tester.widget<Text>(find.text('Cadastros')).style?.fontWeight,
        FontWeight.w700,
      );
      expect(
        find.byKey(const ValueKey('admin-cadastro-filtro-google')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('admin-cadastro-filtro-apple')),
        findsOneWidget,
      );
      expect(find.text('Escolhas da triagem'), findsOneWidget);
      expect(
        tester.widget<Text>(find.text('Escolhas da triagem')).style?.fontWeight,
        FontWeight.w400,
      );
      expect(
        tester
            .getTopLeft(find.byKey(const ValueKey('admin-cadastro-busca')))
            .dy,
        lessThan(
          tester
              .getTopLeft(
                find.byKey(const ValueKey('admin-cadastro-filtro-todos')),
              )
              .dy,
        ),
      );
      expect(
        tester
            .getTopLeft(
              find.byKey(const ValueKey('admin-cadastro-filtro-todos')),
            )
            .dy,
        lessThan(tester.getTopLeft(find.text('Escolhas da triagem')).dy),
      );
      await tester.enterText(
        find.byKey(const ValueKey('admin-cadastro-busca')),
        'ana@exemplo.com',
      );
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump();
      expect(buscas, contains('ana@exemplo.com'));

      expect(find.text('Ana Souza'), findsOneWidget);
      // Nome na lista sem negrito, regra do negrito so em
      // titulo ou destaque real (640 a 657).
      expect(
        tester.widget<Text>(find.text('Ana Souza')).style?.fontWeight,
        FontWeight.w400,
      );
      expect(
        tester.getTopLeft(find.text('Escolhas da triagem')).dy,
        lessThan(tester.getTopLeft(find.text('Ana Souza')).dy),
      );
      final cartaoCadastro = tester.getRect(
        find.byKey(
          const ValueKey(
            'admin-cadastro-card-00000000-0000-4000-8000-000000000001',
          ),
        ),
      );
      expect(cartaoCadastro.height, 112);
      final avatarCadastro = tester.widget<CircleAvatar>(
        find.byKey(
          const ValueKey(
            'admin-cadastro-avatar-00000000-0000-4000-8000-000000000001',
          ),
        ),
      );
      expect(avatarCadastro.foregroundImage, isA<NetworkImage>());
      expect(find.textContaining('Google'), findsWidgets);
      expect(find.textContaining('25 a 34 anos'), findsWidgets);
      // O celular aparece nas duas linhas do card, a de cadastro
      // com provedor e a das escolhas da triagem: uma em cada.
      expect(
        find.textContaining('Google · Celular +55 11 99999-0000'),
        findsOneWidget,
      );
      expect(
        find.textContaining(
          'Lei difícil de entender · Celular +55 11 99999-0000',
        ),
        findsOneWidget,
      );
      expect(find.textContaining('Lei difícil de entender'), findsWidgets);
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Ana Souza'));
      await _assentar(tester);
      expect(find.text('Cadastro e triagem'), findsOneWidget);
      expect(find.text('Questões respondidas'), findsOneWidget);
      // Dossie aberto sobre a lista: rola a rolagem de cima, a
      // ultima, nao a lista atras. O texto ja nasce na arvore
      // fora da tela, entao scrollUntilVisible sozinho nao rolava
      // e o toque caia fora da tela (build 162.4): ensureVisible
      // pela chave do botao, alinhado no meio, antes de tocar.
      await tester.scrollUntilVisible(
        find.text('Banir conta'),
        300,
        scrollable: find.byType(Scrollable).last,
      );
      Scrollable.ensureVisible(
        tester.element(find.byKey(const ValueKey('admin-usuario-banir'))),
        alignment: .5,
      );
      await _assentar(tester);
      expect(find.text('Excluir conta'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('admin-usuario-banir')));
      await _assentar(tester);
      expect(find.text('Banir esta conta?'), findsOneWidget);
      await tester.tap(find.text('Cancelar'));
      await _assentar(tester);
      expect(acoes, isEmpty);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('clientes mostra assinante e clique abre estatísticas', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final cliente = {
      ...pessoaTeste(),
      'cliente_plano': 'anual',
      'cliente_status': 'active',
      'cliente_origem': 'asaas',
      'cliente_inicio_em': '2026-01-19T12:00:00-03:00',
      'cliente_fim_em': '2027-01-19T12:00:00-03:00',
      'cliente_renovacao_em': '2027-01-19T12:00:00-03:00',
      'cliente_ativo': true,
    };

    await tester.pumpWidget(
      MaterialApp(
        // Ponto online parado com reducao de movimento, para rota
        // e dialogo assentarem (build 162 erro 1).
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: child!,
        ),
        home: TelaAdminClientesEstudos(
          carregarClientes: (busca, limite, deslocamento) async => {
            'total': 1,
            'resumo': {
              'total': 1,
              'ativos': 1,
              'vitalicios': 0,
              'renovam_30d': 0,
              'sem_telefone': 0,
            },
            'itens': [cliente],
          },
          carregarDossie: (id) async => {
            'usuario': cliente,
            'metricas': {
              'segundos_hoje': 900,
              'acessos_hoje': 3,
              'segundos_30d': 7200,
              'dias_ativos_30d': 6,
              'questoes_respondidas': 40,
              'questoes_acertos': 31,
              'flashcards_revisados': 18,
              'sessoes_estudo': 4,
              'favoritos': 9,
              'grifos': 2,
              'anotacoes': 1,
              'mapas_favoritos': 3,
            },
            'funcoes': [
              {'rotulo': 'Biblioteca', 'acessos': 12},
            ],
            'eventos': const [],
            'assinatura': const {},
            'fontes_indisponiveis': const [],
          },
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));

    expect(find.text('Clientes'), findsWidgets);
    expect(
      find.byKey(const ValueKey('admin-clientes-filtro-ativos')),
      findsOneWidget,
    );
    await tester.tap(
      find.byKey(const ValueKey('admin-clientes-filtro-ativos')),
    );
    await tester.pump();
    expect(find.text('Ana Souza'), findsOneWidget);
    final cartaoCliente = tester.getRect(
      find.byKey(
        const ValueKey(
          'admin-cliente-card-00000000-0000-4000-8000-000000000001',
        ),
      ),
    );
    expect(cartaoCliente.height, 112);
    final avatarCliente = tester.widget<CircleAvatar>(
      find.byKey(
        const ValueKey(
          'admin-cliente-avatar-00000000-0000-4000-8000-000000000001',
        ),
      ),
    );
    expect(avatarCliente.foregroundImage, isA<NetworkImage>());
    expect(find.text('ana@exemplo.com'), findsOneWidget);
    // Telefone vai na linha combinada com provedor, origem e acessos.
    expect(find.textContaining('+55 11 99999-0000'), findsOneWidget);
    expect(find.textContaining('Plano Anual'), findsOneWidget);
    expect(find.textContaining('Renova em 19/01/2027'), findsOneWidget);
    expect(find.textContaining('3 acessos hoje'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Ana Souza'));
    await _assentar(tester);
    expect(find.text('Entradas hoje'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Função mais acessada'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.textContaining('Biblioteca, 12 acessos'), findsWidgets);
    expect(find.text('Renovação'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('fonte trava presença, RPC admin e item Cadastro ligado', () {
    final admin = File('lib/admin_cadastros.dart').readAsStringSync();
    final funcoes = File('lib/admin_funcoes.dart').readAsStringSync();
    final main = File('lib/main.dart').readAsStringSync();

    expect(admin, contains('registrar_presenca_estudos'));
    expect(admin, contains('admin_cadastros_estudos'));
    expect(admin, contains('admin_gerenciar_usuario_estudos'));
    expect(
      admin,
      contains('intervaloPresencaAdminEstudos = Duration(seconds: 30)'),
    );
    expect(
      admin,
      contains('intervaloVisaoGeralAdminEstudos = Duration(seconds: 10)'),
    );
    expect(admin, contains('admin-visao-tempo-real'));
    expect(admin, contains('admin-visao-funil-separado'));
    expect(admin, contains('admin-visao-presenca-cadastro'));
    expect(admin, contains('admin-visao-triagem-assinatura'));
    expect(admin, contains("'online_30min'"));
    expect(admin, contains("'preencheu_informacoes'"));
    expect(admin, contains("'viu_planos'"));
    expect(admin, contains("'abriu_checkout'"));
    expect(admin, contains("'enviou_pagamento'"));
    expect(admin, contains('Assinou ou teste'));
    final funil = File('lib/funil_assinatura_estudos.dart').readAsStringSync();
    expect(funil, contains('registrar_evento_funil_assinatura_estudos'));
    final conta = File('lib/conta_planos.dart').readAsStringSync();
    final checkout = File('lib/checkout_vacatio.dart').readAsStringSync();
    expect(conta, contains('eventoViuPlanosEstudos'));
    expect(conta, contains('eventoIniciouTesteEstudos'));
    expect(checkout, contains('eventoAbriuCheckoutEstudos'));
    expect(checkout, contains('eventoPreencheuInformacoesEstudos'));
    expect(checkout, contains('_conferirPreencheuInformacoes'));
    expect(checkout, contains('eventoEnviouPagamentoEstudos'));
    final sqlFunil = File('supabase/admin-funil-assinatura-2026-12-23.sql')
        .readAsStringSync();
    expect(sqlFunil, contains('funil_assinatura_eventos'));
    expect(sqlFunil, contains('conta_teste_admin_estudos'));
    expect(sqlFunil, contains('asaas_checkout_intencoes'));
    expect(sqlFunil, contains('preencheu_informacoes'));
    expect(sqlFunil, contains('online_30min'));
    expect(admin, contains('RealtimeSubscribeStatus.subscribed'));
    expect(admin, contains('_agendarReconexaoRealtime'));
    expect(admin, contains("table: 'user_daily_activity'"));
    expect(admin, contains('_relogioLista'));
    expect(admin, isNot(contains('if (filtradas.isEmpty)')));
    expect(admin, contains('Duration(minutes: 5)'));
    expect(admin, isNot(contains(".from('profiles')")));
    expect(funcoes, contains('VisaoGeralAdminEstudos'));
    expect(funcoes, contains('TelaAdminClientesEstudos'));
    expect(funcoes, contains('TelaAdminCadastrosEstudos'));
    expect(funcoes, contains('_abrirItemAdmin'));
    expect(funcoes, contains("categoria.titulo == 'Clientes'"));
    final clientes = File('lib/admin_clientes.dart').readAsStringSync();
    expect(clientes, contains('admin-clientes-filtro-'));
    expect(admin, contains('admin-cadastro-filtro-'));
    expect(clientes, contains('height: 112'));
    expect(admin, contains('height: 112'));
    expect(
      funcoes.indexOf("_CategoriaAdmin('Clientes'"),
      lessThan(funcoes.indexOf("_CategoriaAdmin('Cadastros'")),
    );
    expect(
      funcoes.indexOf("_CategoriaAdmin('Cadastros'"),
      lessThan(funcoes.indexOf("_CategoriaAdmin('Google e Firebase'")),
    );
    expect(main, contains('RastreadorPresencaEstudos'));
    expect(main, contains('sincronizarUrlEpresencaEstudos'));
  });
}
