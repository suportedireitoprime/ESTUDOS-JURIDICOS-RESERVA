import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:estudos_juridicos_flutter/conta_planos.dart';
import 'package:estudos_juridicos_flutter/estudar.dart';
import 'package:estudos_juridicos_flutter/offline.dart';

class GatewayFake extends ContaGateway {
  GatewayFake({this.assinaturaAtual = const AssinaturaVacatio.gratuita()});

  final AssinaturaVacatio assinaturaAtual;
  bool excluiu = false;
  bool cancelou = false;
  List<String>? atuacaoSalva;

  @override
  Future<PerfilVacatio?> perfil() async => const PerfilVacatio(
        id: 'u1',
        email: 'aluna@exemplo.com',
        nome: 'Aluna Teste',
        emailVerificado: true,
        perfilTipos: ['oab'],
        perfilContexto: 'Rumo à OAB',
      );

  @override
  Future<AssinaturaVacatio> assinatura(PerfilVacatio? perfil) async =>
      assinaturaAtual;

  @override
  Future<void> salvarNome(String nome) async {}

  @override
  Future<void> salvarAtuacao(List<String> perfilTipos) async =>
      atuacaoSalva = perfilTipos;

  @override
  Future<void> sair() async {}

  @override
  Future<void> excluirConta() async => excluiu = true;

  @override
  Future<void> cancelarAssinatura(AssinaturaVacatio assinatura) async =>
      cancelou = true;
}

Widget envolver(Widget tela) => MaterialApp(
      theme: ThemeData(brightness: Brightness.dark),
      home: tela,
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('planos reais', () {
    test('tres ofertas com precos publicos unicos', () {
      // Mensal, Anual e Vitalicio. Anual em 1 vez recorrente e
      // parcelado no cartao sem renovacao automatica, vitalicio
      // pagamento unico sem renovacao. O teste de 3 dias e
      // o trial local, nao oferta do card.
      expect(planosOfertaVacatio.map((p) => p.id),
          ['mensal', 'anual', 'vitalicio']);
      final mensal = planosOfertaVacatio.firstWhere((p) => p.id == 'mensal');
      final anual = planosOfertaVacatio.firstWhere((p) => p.id == 'anual');
      final vitalicio =
          planosOfertaVacatio.firstWhere((p) => p.id == 'vitalicio');
      expect(mensal.preco, 'R\$ 29,90');
      expect(mensal.subtitulo, 'Cobrado mensalmente');
      expect(anual.preco, 'R\$ 99,90');
      expect(anual.subtitulo,
          'Equivalente a R\$ 8,33/mês, em até 12x no cartão');
      expect(anual.badge, '-72%');
      expect(vitalicio.preco, 'R\$ 149,90');
      expect(vitalicio.subtitulo, 'Pagamento único, sem renovação');
      expect(vitalicio.badge, 'SEM RENOVAÇÃO');
      expect(mensal.temTeste, isFalse);
      expect(anual.temTeste, isFalse);
      expect(vitalicio.temTeste, isFalse);
    });

    test('admin reconhecido pela lista real e vitalicio sem expiracao', () {
      expect(ehEmailAdminVacatio('wn7corporation@gmail.com'), isTrue);
      expect(ehEmailAdminVacatio('aluna@exemplo.com'), isFalse);
      const vitalicio = AssinaturaVacatio(
        premium: true,
        plano: 'vitalicio',
        origem: OrigemAssinatura.vitalicio,
      );
      expect(vitalicio.titulo, 'Premium Vitalício');
      expect(vitalicio.expiraEm, isNull);
    });
  });

  testWidgets('perfil separado mostra plano, atuacao e excluir',
      (tester) async {
    await tester.pumpWidget(envolver(TelaPerfilVacatio(
      gateway: GatewayFake(
        assinaturaAtual: const AssinaturaVacatio(
          premium: true,
          plano: 'vade_mecum_anual',
          origem: OrigemAssinatura.play,
        ),
      ),
    )));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Meu Perfil'), findsOneWidget);
    expect(find.text('Premium Anual'), findsWidgets);
    expect(find.text('Minha atuação'), findsOneWidget);
    expect(find.text('Rumo à OAB'), findsWidgets);
    await tester.scrollUntilVisible(find.text('Excluir minha conta'), 200,
        scrollable: find.byType(Scrollable).first);
    expect(find.text('Excluir minha conta'), findsOneWidget);
  });

  testWidgets('planos mostram cards reais e faq', (tester) async {
    // Tela alta de celular: nos 600 padrao a fileira de cards
    // fica abaixo da dobra e a lista preguicosa nao monta o preco.
    tester.view.physicalSize = const Size(412, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(envolver(TelaPlanosVacatio(gateway: GatewayFake())));
    await tester.pumpAndSettle();
    expect(find.text('ESTUDE SEM LIMITES'), findsOneWidget);
    // Preco do card e pintado em canvas pelo motion: o valor
    // real mora no rotulo de acessibilidade do preco.
    expect(find.bySemanticsLabel(RegExp(r'29,90')), findsWidgets);
    expect(find.text('Assinar Mensal'), findsOneWidget);
    // Sem restaurar compras: billing nativo congelado no real.
    expect(find.text('Restaurar compras'), findsNothing);
    await tester.scrollUntilVisible(
        find.text('Posso cancelar quando quiser?'), 200,
        scrollable: find.byType(Scrollable).first);
    expect(find.text('Posso cancelar quando quiser?'), findsOneWidget);
  });

  testWidgets('configuracoes separada lista itens reais', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester
        .pumpWidget(envolver(TelaConfiguracoesVacatio(gateway: GatewayFake())));
    await tester.pumpAndSettle();
    expect(find.text('Configurações'), findsOneWidget);
    expect(find.text('Horus no WhatsApp'), findsOneWidget);
    expect(find.text('Segurança'), findsOneWidget);
    expect(find.text('Lembretes e boletins'), findsOneWidget);
    expect(find.text('Excluir minha conta'), findsOneWidget);
  });

  testWidgets('estudar sem aprender e sem praticar para nao admin',
      (tester) async {
    var questoes = 0;
    await tester.pumpWidget(envolver(TelaEstudarVacatio(
      verificarAdmin: () async => false,
      onQuestoes: () => questoes++,
      onFlashcards: () {},
      onMapaMental: () {},
    )));
    await tester.pumpAndSettle();
    expect(find.text('Questões'), findsOneWidget);
    expect(find.text('Flashcards'), findsOneWidget);
    expect(find.text('Mapa Mental'), findsOneWidget);
    expect(find.text('Aprender'), findsNothing);
    expect(find.text('Praticar'), findsNothing);
    await tester.tap(find.text('Questões'));
    expect(questoes, 1);
  });

  testWidgets('praticar bloqueado para nao admin e aberto para admin',
      (tester) async {
    await tester.pumpWidget(envolver(TelaPraticarVacatio(
      verificarAdmin: () async => false,
      leisInjetadas: const [
        LeiPraticarVacatio(id: 'cp', nome: 'Código Penal', slug: 'cp'),
      ],
    )));
    await tester.pumpAndSettle();
    expect(find.textContaining('teste interno'), findsOneWidget);
    expect(find.text('Código Penal'), findsNothing);

    await tester.pumpWidget(envolver(TelaPraticarVacatio(
      key: const ValueKey('praticar-admin'),
      verificarAdmin: () async => true,
      leisInjetadas: const [
        LeiPraticarVacatio(id: 'cp', nome: 'Código Penal', slug: 'cp'),
        LeiPraticarVacatio(id: 'cc', nome: 'Código Civil', slug: 'cc'),
      ],
    )));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Direito Penal'), 200,
        scrollable: find.byType(Scrollable).first);
    expect(find.text('Direito Penal'), findsOneWidget);
    expect(find.text('Direito Civil'), findsOneWidget);
    expect(areaDaLeiPraticar(
        const LeiPraticarVacatio(id: 'cpp', nome: 'Código de Processo Penal')),
        'processo-penal');
  });

  group('offline central', () {
    test('formatar bytes igual ao formatBytes real', () {
      expect(formatarBytesOffline(0), '0 MB');
      expect(formatarBytesOffline(2048), '2 KB');
      expect(formatarBytesOffline(1536 * 1024), '1,5 MB');
    });

    test('catalogo offline tem as 138 leis com tabela_nome real', () {
      expect(leisOfflineVacatio, hasLength(138));
      final cp = leisOfflineVacatio.firstWhere((l) => l.id == 'cp');
      expect(cp.nome, 'Código Penal');
      expect(cp.tabelaNome, 'CP_CODIGO_PENAL');
      expect(recursosOnlineVacatio, hasLength(8));
    });
  });
}

