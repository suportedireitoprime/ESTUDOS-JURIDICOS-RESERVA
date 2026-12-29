import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:estudos_juridicos_flutter/conta_planos.dart';
import 'package:estudos_juridicos_flutter/funil_assinatura_estudos.dart';
import 'package:shared_preferences/shared_preferences.dart';

class GatewayFake extends ContaGateway {
  GatewayFake({
    this.assinaturaAtual = const AssinaturaVacatio.gratuita(),
    this.criadoEm,
  });

  AssinaturaVacatio assinaturaAtual;
  final DateTime? criadoEm;
  bool cancelou = false;

  @override
  Future<PerfilVacatio?> perfil() async => PerfilVacatio(
    id: 'u1',
    email: 'aluna@exemplo.com',
    nome: 'Aluna Teste',
    emailVerificado: true,
    criadoEm: criadoEm,
    perfilTipos: const ['oab'],
    perfilContexto: 'Rumo à OAB',
  );

  @override
  Future<AssinaturaVacatio> assinatura(PerfilVacatio? perfil) async =>
      assinaturaAtual;

  @override
  Future<void> salvarNome(String nome) async {}

  @override
  Future<void> salvarAtuacao(List<String> perfilTipos) async {}

  @override
  Future<void> sair() async {}

  @override
  Future<void> excluirConta() async {}

  @override
  Future<void> cancelarAssinatura(AssinaturaVacatio assinatura) async {
    cancelou = true;
    assinaturaAtual = const AssinaturaVacatio.gratuita();
  }

  @override
  Future<List<HistoricoAssinaturaVacatio>> historicoAssinatura() async => [
    HistoricoAssinaturaVacatio(
      plano: 'vade_mecum_anual',
      status: 'SUBSCRIPTION_STATE_ACTIVE',
      expiraEm: DateTime(2027, 1, 10),
    ),
  ];

  @override
  Future<EstatisticasCancelamentoVacatio> estatisticasCancelamento(
    AssinaturaVacatio assinatura,
    PerfilVacatio? perfil,
  ) async => const EstatisticasCancelamentoVacatio(
    diasAtivo: 40,
    artigosLidos: 120,
    funcoesUsadas: 30,
    anotacoes: 5,
    grifos: 4,
    favoritos: 7,
  );
}

class CheckoutFake extends CheckoutGateway {
  CheckoutFake({
    this.pixExpiraServidor,
    this.pixGeradoEm,
    this.estadosPix = const [],
  });

  final DateTime? pixExpiraServidor;
  final DateTime? pixGeradoEm;
  final List<EstadoPixVacatio> estadosPix;
  int consultasPix = 0;
  String? planoCartao;
  DadosCartaoVacatio? dadosCartao;
  String? planoPix;

  @override
  Future<void> pagarCartao({
    required String planoId,
    required String email,
    required DadosCartaoVacatio dados,
  }) async {
    planoCartao = planoId;
    dadosCartao = dados;
  }

  @override
  Future<ResultadoPixVacatio> gerarPix({
    required String planoId,
    required String email,
    required String cpf,
  }) async {
    planoPix = planoId;
    return ResultadoPixVacatio(
      qrBase64: base64Encode([0, 1, 2, 3]),
      copiaECola: 'pix-copia-e-cola',
      paymentId: 'pay1',
      expiraEm: pixExpiraServidor,
      geradoEm: pixGeradoEm,
    );
  }

  @override
  Future<EstadoPixVacatio> estadoPix(String paymentId) async {
    consultasPix++;
    if (estadosPix.isEmpty) return EstadoPixVacatio.aguardando;
    final indice = consultasPix - 1 < estadosPix.length
        ? consultasPix - 1
        : estadosPix.length - 1;
    return estadosPix[indice];
  }

  @override
  Future<bool> pixConfirmado(String paymentId) async => false;
}

void telaCelular(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.0;
  addTearDown(tester.view.reset);
}

Widget envolver(Widget tela) => MaterialApp(
  theme: ThemeData(brightness: Brightness.dark),
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(disableAnimations: true),
    child: child!,
  ),
  home: tela,
);

void main() {
  group('regras reais', () {
    test('mascaras iguais ao checkout real', () {
      expect(
        mascaraCartaoVacatio('1234567812345678999'),
        '1234 5678 1234 5678',
      );
      expect(mascaraCpfVacatio('12345678901'), '123.456.789-01');
      expect(mascaraCepVacatio('01310100'), '01310-100');
      expect(mascaraValidadeVacatio('1228'), '12/28');
      expect(mascaraTelefoneVacatio('11987654321'), '(11) 98765-4321');
      expect(valorPlanoVacatio('mensal'), 29.90);
      expect(valorPlanoVacatio('anual'), 99.90);
      expect(valorPlanoVacatio('vitalicio'), 149.90);
      expect(() => valorPlanoVacatio('anual_pix'), throwsArgumentError);
      expect(() => valorPlanoVacatio('desconhecido'), throwsArgumentError);
    });

    test('CPF com digito verificador e celular com DDD', () {
      expect(cpfValidoVacatio('529.982.247-25'), isTrue);
      expect(cpfValidoVacatio('12345678909'), isTrue);
      // Tamanho certo, digito errado: nao passa mais.
      expect(cpfValidoVacatio('529.982.247-24'), isFalse);
      expect(cpfValidoVacatio('12345678901'), isFalse);
      expect(cpfValidoVacatio('111.111.111-11'), isFalse);
      expect(cpfValidoVacatio('5299822472'), isFalse);
      expect(telefoneValidoVacatio('(11) 98765-4321'), isTrue);
      expect(telefoneValidoVacatio('(11) 3456-7890'), isTrue);
      expect(telefoneValidoVacatio('+55 11 98765-4321'), isTrue);
      expect(telefoneValidoVacatio('98765-4321'), isFalse);
      expect(telefoneValidoVacatio('(11) 88765-4321'), isFalse);
      expect(telefoneValidoVacatio('(11) 98765-432'), isFalse);
      expect(telefoneValidoVacatio('(01) 98765-4321'), isFalse);
      expect(telefoneValidoVacatio(''), isFalse);
      // Erro claro na tela, igual nos dois metodos.
      expect(validarCheckoutPixVacatio(cpf: '529.982.247-24'), contains('CPF'));
      // Pix mínimo: só CPF válido, sem telefone, CEP ou endereço.
      expect(validarCheckoutPixVacatio(cpf: '529.982.247-25'), isNull);
      expect(
        validarCheckoutCartaoVacatio(
          numero: '1234567812345678',
          nome: 'Aluna Teste',
          validade: '12/28',
          cvv: '123',
          cpf: '529.982.247-25',
          telefone: '1198765432',
          cep: '01310-100',
          numeroEndereco: '100',
          agora: DateTime(2026, 12, 23),
        ),
        contains('celular com DDD'),
      );
      // Cartão mínimo do Asaas: sem número do endereço não passa,
      // nada de inventar S/N e arriscar antifraude.
      expect(
        validarCheckoutCartaoVacatio(
          numero: '1234567812345678',
          nome: 'Aluna Teste',
          validade: '12/28',
          cvv: '123',
          cpf: '529.982.247-25',
          telefone: '(11) 98765-4321',
          cep: '01310-100',
          numeroEndereco: '',
          agora: DateTime(2026, 12, 23),
        ),
        contains('número do endereço'),
      );
    });

    test('parcelas no anual e no vitalicio, de 1 a 12', () {
      expect(parcelasCheckoutVacatio('vitalicio', 1), 1);
      expect(parcelasCheckoutVacatio('vitalicio', 12), 12);
      expect(parcelasCheckoutVacatio('vitalicio', 13), 12);
      expect(parcelasCheckoutVacatio('vitalicio', 0), 1);
      expect(parcelasCheckoutVacatio('anual', 1), 1);
      expect(parcelasCheckoutVacatio('anual', 10), 10);
      expect(parcelasCheckoutVacatio('anual', 12), 12);
      expect(parcelasCheckoutVacatio('anual', 13), 12);
      expect(parcelasCheckoutVacatio('mensal', 12), 1);
    });

    test('PIX expira em 10 minutos da geracao', () {
      final gerado = DateTime(2026, 12, 23, 12);
      expect(prazoPixVacatio, const Duration(minutes: 10));
      // Sem validade do servidor: 10 minutos.
      expect(
        expiracaoPixVacatio(geradoEm: gerado),
        DateTime(2026, 12, 23, 12, 10),
      );
      // Servidor mandando mais nao estica o prazo.
      expect(
        expiracaoPixVacatio(
          geradoEm: gerado,
          expiraServidor: DateTime(2026, 12, 23, 12, 30),
        ),
        DateTime(2026, 12, 23, 12, 10),
      );
      // Servidor mandando menos vale o menor.
      expect(
        expiracaoPixVacatio(
          geradoEm: gerado,
          expiraServidor: DateTime(2026, 12, 23, 12, 4),
        ),
        DateTime(2026, 12, 23, 12, 4),
      );
      final pix = ResultadoPixVacatio(
        paymentId: 'pay1',
        expiraEm: DateTime(2026, 12, 23, 13),
      ).comGeracao(gerado);
      expect(pix.expiraEm, DateTime(2026, 12, 23, 12, 10));
      expect(pix.restanteEm(gerado), const Duration(minutes: 10));
      expect(pix.expiradoEm(DateTime(2026, 12, 23, 12, 9, 59)), isFalse);
      expect(pix.expiradoEm(DateTime(2026, 12, 23, 12, 10)), isTrue);
      expect(formatarRestantePixVacatio(const Duration(minutes: 10)), '10:00');
      expect(
        formatarRestantePixVacatio(const Duration(minutes: 9, seconds: 59)),
        '09:59',
      );
      expect(formatarRestantePixVacatio(const Duration(seconds: -5)), '00:00');
    });

    test('confirmacao, idempotencia e cancelar ja cancelado', () async {
      expect(pagamentoConfirmadoVacatio({'confirmed': true}), isTrue);
      for (final status in ['CONFIRMED', 'RECEIVED', 'PAID']) {
        expect(pagamentoConfirmadoVacatio({'status': status}), isTrue);
      }
      expect(
        pagamentoConfirmadoVacatio({
          'status': 'concluida',
          'premiumAtivo': true,
          'installmentCount': 10,
        }),
        isTrue,
      );
      expect(pagamentoConfirmadoVacatio({'status': 'PENDING'}), isFalse);
      expect(pagamentoConfirmadoVacatio({}), isFalse);
      // Tentativa guardada fora da tela: outra instancia, como sair e
      // voltar ao checkout, reaproveita a mesma chave.
      SharedPreferences.setMockInitialValues({});
      final gateway = SupabaseCheckoutGateway();
      final chave = await gateway.chaveTentativaVacatio('anual', 'pix');
      expect(
        await SupabaseCheckoutGateway().chaveTentativaVacatio('anual', 'pix'),
        chave,
      );
      expect(
        await gateway.chaveTentativaVacatio('anual', 'cartao'),
        isNot(chave),
      );
      expect(
        await gateway.chaveTentativaVacatio('mensal', 'pix'),
        isNot(chave),
      );
      // Recusa definitiva ou PIX expirado renova a tentativa.
      expect(
        await gateway.chaveTentativaVacatio('anual', 'pix', renovar: true),
        isNot(chave),
      );
      expect(
        estadoPixVacatio({'status': 'OVERDUE'}),
        EstadoPixVacatio.expirado,
      );
      expect(
        estadoPixVacatio({'status': 'PENDING'}),
        EstadoPixVacatio.aguardando,
      );
      expect(
        estadoPixVacatio({'status': 'RECEIVED'}),
        EstadoPixVacatio.confirmado,
      );
      for (final status in ['cancel_at_period_end', 'canceled', 'cancelled']) {
        final assinatura = AssinaturaVacatio(
          premium: true,
          plano: 'anual',
          origem: OrigemAssinatura.asaas,
          status: status,
        );
        expect(assinatura.podeCancelarRenovacao, isFalse, reason: status);
      }
      const ativa = AssinaturaVacatio(
        premium: true,
        plano: 'anual',
        origem: OrigemAssinatura.asaas,
        status: 'active',
      );
      expect(ativa.podeCancelarRenovacao, isTrue);
      // Mensal Asaas tambem cancela renovacao, vitalicio nao tem.
      const mensalAtiva = AssinaturaVacatio(
        premium: true,
        plano: 'mensal',
        origem: OrigemAssinatura.asaas,
        status: 'active',
      );
      expect(mensalAtiva.podeCancelarRenovacao, isTrue);
      const vitalicia = AssinaturaVacatio(
        premium: true,
        plano: 'vitalicio',
        origem: OrigemAssinatura.vitalicio,
        status: 'active',
      );
      expect(vitalicia.podeCancelarRenovacao, isFalse);
    });

    test('admin, vitalicio e trial reconhecidos sem cobranca', () {
      const admin = AssinaturaVacatio(
        premium: true,
        plano: 'anual',
        origem: OrigemAssinatura.admin,
      );
      expect(admin.titulo, 'Premium Anual');
      expect(admin.tag, 'ANUAL');
      const vitalicio = AssinaturaVacatio(
        premium: true,
        plano: 'vitalicio',
        origem: OrigemAssinatura.vitalicio,
      );
      expect(vitalicio.titulo, 'Premium Vitalício');
      expect(vitalicio.tag, 'VITALÍCIO');
      expect(vitalicio.expiraEm, isNull);
      const trial = AssinaturaVacatio(
        premium: true,
        plano: 'trial_3_dias',
        origem: OrigemAssinatura.trial,
      );
      expect(trial.titulo, 'Premium (teste de 3 dias)');
      expect(trial.tag, 'TESTE');
    });

    test('casamento email perfil e planos Premium', () {
      expect(
        normalizarEmailVacatio('  WN7Corporation@Gmail.com '),
        'wn7corporation@gmail.com',
      );
      expect(ehEmailAdminVacatio(' WN7Corporation@Gmail.com '), isTrue);
      for (final plano in [
        'anual',
        'anual_pix',
        'vade_mecum_anual',
        'mensal',
        'vade_mecum_mensal',
        'vitalicio',
        'premium',
      ]) {
        expect(planoPerfilPremiumVacatio(plano), isTrue, reason: plano);
      }
      for (final plano in [
        null,
        '',
        'gratuito',
        'free',
        'basico',
        'premium_cancelado',
        'nao_premium',
        'mensal_expirado',
        'anual_cancelado',
        'nao_vitalicio',
      ]) {
        expect(planoPerfilPremiumVacatio(plano), isFalse, reason: '$plano');
      }
      expect(valorPremiumVacatio(true), isTrue);
      expect(valorPremiumVacatio(1), isTrue);
      expect(valorPremiumVacatio('true'), isTrue);
      expect(valorPremiumVacatio(false), isFalse);
      expect(valorPremiumVacatio('false'), isFalse);
    });
  });

  testWidgets('perfil igual ao real com hero e ASSINAR PREMIUM', (
    tester,
  ) async {
    await tester.pumpWidget(
      envolver(TelaPerfilVacatio(gateway: GatewayFake())),
    );
    await tester.pumpAndSettle();
    expect(find.text('Aluna Teste'), findsOneWidget);
    expect(find.text('Conectado via E-mail e senha'), findsOneWidget);
    expect(find.text('Gratuito'), findsOneWidget);
    expect(find.text('ASSINAR PREMIUM'), findsOneWidget);
    expect(find.text('Minha atuação'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Sair da conta'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Excluir minha conta'), findsOneWidget);
  });

  testWidgets('premium ve Minha Assinatura, nao a lista de planos', (
    tester,
  ) async {
    telaCelular(tester);
    final gateway = GatewayFake(
      assinaturaAtual: AssinaturaVacatio(
        premium: true,
        plano: 'anual',
        origem: OrigemAssinatura.asaas,
        status: 'active',
        iniciadoEm: DateTime(2026, 1, 10),
        expiraEm: DateTime(2027, 1, 10),
      ),
    );
    await tester.pumpWidget(envolver(TelaPlanosVacatio(gateway: gateway)));
    await tester.pumpAndSettle();
    expect(find.text('Estudos Jurídicos Premium'), findsOneWidget);
    expect(find.textContaining('Plano anual'), findsOneWidget);
    expect(find.textContaining('equivalente a R\$ 8,33/mês'), findsOneWidget);
    expect(find.text('Cancelar renovação'), findsOneWidget);
    expect(find.text('Benefícios'), findsOneWidget);
    expect(find.text('Assinar Mensal'), findsNothing);
    await tester.tap(find.text('Pagamento'));
    await tester.pumpAndSettle();
    expect(find.text('Cartão / PIX'), findsOneWidget);
    await tester.ensureVisible(find.text('Cancelar renovação').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancelar renovação').last);
    await tester.pumpAndSettle();
    expect(find.text('Sua jornada no Estudos Jurídicos'), findsOneWidget);
    expect(find.text('Continuar com Premium'), findsOneWidget);
    await tester.ensureVisible(find.text('Ainda quero cancelar a renovação'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ainda quero cancelar a renovação'));
    await tester.pumpAndSettle();
    expect(find.text('Cancelar a renovação?'), findsOneWidget);
    expect(find.textContaining('Nenhuma cobrança nova'), findsOneWidget);
    await tester.tap(find.text('Sim, cancelar renovação'));
    await tester.pumpAndSettle();
    expect(gateway.cancelou, isTrue);
    expect(find.text('ESTUDE SEM LIMITES'), findsOneWidget);
  });

  testWidgets('mensal Asaas com cancelar renovacao visivel', (tester) async {
    telaCelular(tester);
    final gateway = GatewayFake(
      assinaturaAtual: AssinaturaVacatio(
        premium: true,
        plano: 'mensal',
        origem: OrigemAssinatura.asaas,
        status: 'active',
        iniciadoEm: DateTime(2026, 12, 10),
        expiraEm: DateTime(2027, 1, 10),
      ),
    );
    await tester.pumpWidget(envolver(TelaPlanosVacatio(gateway: gateway)));
    await tester.pumpAndSettle();
    expect(find.textContaining('Plano mensal'), findsOneWidget);
    expect(find.textContaining('R\$ 29,90/mês'), findsOneWidget);
    expect(find.text('Cancelar renovação'), findsOneWidget);
  });

  testWidgets('vitalicio sem cancelar e sem renovacao', (tester) async {
    final gateway = GatewayFake(
      assinaturaAtual: const AssinaturaVacatio(
        premium: true,
        plano: 'vitalicio',
        origem: OrigemAssinatura.vitalicio,
        status: 'active',
      ),
    );
    await tester.pumpWidget(envolver(TelaPlanosVacatio(gateway: gateway)));
    await tester.pumpAndSettle();
    expect(find.text('Estudos Jurídicos Premium'), findsOneWidget);
    expect(find.textContaining('Plano vitalício'), findsOneWidget);
    expect(find.text('Cancelar renovação'), findsNothing);
    expect(find.text('Para sempre'), findsOneWidget);
    await tester.tap(find.text('Pagamento'));
    await tester.pumpAndSettle();
    expect(find.text('Sem renovação'), findsOneWidget);
    expect(find.text('Cancelar renovação'), findsNothing);
  });

  testWidgets('admin concedido com suporte e sem loja', (tester) async {
    final gateway = GatewayFake(
      assinaturaAtual: AssinaturaVacatio(
        premium: true,
        plano: 'anual',
        origem: OrigemAssinatura.admin,
        status: 'SUBSCRIPTION_STATE_ACTIVE',
        iniciadoEm: DateTime(2026, 12, 17),
        expiraEm: DateTime(2027, 12, 17),
      ),
    );
    await tester.pumpWidget(envolver(TelaPlanosVacatio(gateway: gateway)));
    await tester.pumpAndSettle();
    expect(find.text('CONCEDIDO'), findsOneWidget);
    expect(find.textContaining('Acesso administrativo'), findsOneWidget);
    expect(find.text('Sem cobrança'), findsOneWidget);
    expect(find.text('Cancelar renovação'), findsNothing);
    expect(find.text('Suporte'), findsOneWidget);
    final suporte = tester.widget<FilledButton>(
      find.byKey(const ValueKey('suporte-assinatura')),
    );
    expect(
      suporte.style?.backgroundColor?.resolve(<WidgetState>{}),
      corVermelhoAssinaturaSuave,
    );
    expect(
      suporte.style?.side?.resolve(<WidgetState>{})?.color,
      corBordaVermelhaAssinatura,
    );
    final abaBeneficios = tester.widget<AnimatedContainer>(
      find.byKey(const ValueKey('aba-assinatura-beneficios')),
    );
    expect(
      (abaBeneficios.decoration as BoxDecoration).color,
      corVermelhoAssinatura,
    );
    await tester.scrollUntilVisible(
      find.text('IA Jurídica Ilimitada'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    final iconeBeneficio = tester.widget<Container>(
      find.byKey(
        const ValueKey('beneficio-assinatura-icone-IA Jurídica Ilimitada'),
      ),
    );
    expect(
      (iconeBeneficio.decoration as BoxDecoration).color,
      corVermelhoAssinaturaSuave,
    );
    expect(find.text('Google Play'), findsNothing);
    await tester.ensureVisible(find.text('Histórico'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Histórico'));
    await tester.pumpAndSettle();
    expect(find.text('Plano concedido pela equipe'), findsOneWidget);
  });

  testWidgets('assinar anual abre checkout com cartao e PIX', (tester) async {
    telaCelular(tester);
    final checkout = CheckoutFake();
    await tester.pumpWidget(
      envolver(
        TelaPlanosVacatio(gateway: GatewayFake(), checkoutGateway: checkout),
      ),
    );
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).at(1), const Offset(-320, 0));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Assinar Anual'));
    await tester.pumpAndSettle();
    expect(find.text('Checkout'), findsOneWidget);
    expect(find.text('Cartão'), findsOneWidget);
    expect(find.text('PIX'), findsOneWidget);
    // Anual parcelado no cartao de 1 a 12, igual ao servidor.
    expect(find.text('Parcelas'), findsOneWidget);
    expect(find.text('Pagar R\$ 99,90'), findsOneWidget);
    await tester.tap(find.text('PIX'));
    await tester.pumpAndSettle();
    expect(find.text('Gerar PIX, R\$ 99,90'), findsOneWidget);
  });

  testWidgets('checkout mensal com PIX e pagamento pelo gateway', (
    tester,
  ) async {
    telaCelular(tester);
    final checkout = CheckoutFake();
    final mensal = planosOfertaVacatio.firstWhere((p) => p.id == 'mensal');
    await tester.pumpWidget(
      envolver(
        TelaCheckoutVacatio(
          plano: mensal,
          email: 'aluna@exemplo.com',
          gateway: checkout,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('PIX'), findsOneWidget);
    expect(find.text('Parcelas'), findsNothing);
    expect(find.text('Pagar R\$ 29,90'), findsOneWidget);
    final campos = find.byType(TextField);
    await tester.enterText(campos.at(0), '1234567812345678');
    await tester.enterText(campos.at(1), 'Aluna Teste');
    await tester.enterText(campos.at(2), '1228');
    await tester.enterText(campos.at(3), '123');
    await tester.enterText(campos.at(4), '12345678909');
    await tester.enterText(campos.at(5), '11987654321');
    await tester.enterText(campos.at(6), '01310100');
    await tester.enterText(campos.at(7), '100');
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Pagar R\$ 29,90'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pagar R\$ 29,90'));
    await tester.pumpAndSettle();
    expect(checkout.planoCartao, 'mensal');
    expect(checkout.dadosCartao?.numero, '1234 5678 1234 5678');
    expect(checkout.dadosCartao?.parcelas, 1);
  });

  testWidgets(
    'preencheu informacoes nasce com formulario valido antes de enviar',
    (tester) async {
      telaCelular(tester);
      final eventos = <String>[];
      enviarEventoFunilAssinaturaTesteEstudos =
          (evento, {plano, metodo, ocorridoEm}) async {
            eventos.add('$evento:$metodo:$plano');
          };
      addTearDown(() => enviarEventoFunilAssinaturaTesteEstudos = null);
      final checkout = CheckoutFake();
      final mensal = planosOfertaVacatio.firstWhere((p) => p.id == 'mensal');
      await tester.pumpWidget(
        envolver(
          TelaCheckoutVacatio(
            plano: mensal,
            email: 'aluna@exemplo.com',
            gateway: checkout,
            agora: () => DateTime(2026, 12, 23, 12),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(eventos, ['abriu_checkout:null:mensal']);
      final campos = find.byType(TextField);
      await tester.enterText(campos.at(0), '1234567812345678');
      await tester.enterText(campos.at(1), 'Aluna Teste');
      await tester.enterText(campos.at(2), '1228');
      await tester.enterText(campos.at(3), '123');
      await tester.enterText(campos.at(4), '12345678909');
      await tester.enterText(campos.at(5), '11987654321');
      await tester.enterText(campos.at(6), '01310100');
      // Ainda falta o numero do endereco: nao preencheu.
      expect(eventos, ['abriu_checkout:null:mensal']);
      await tester.enterText(campos.at(7), '100');
      await tester.pump();
      expect(eventos, [
        'abriu_checkout:null:mensal',
        'preencheu_informacoes:cartao:mensal',
      ]);
      expect(checkout.planoCartao, isNull);
      await tester.ensureVisible(find.text('Pagar R\$ 29,90'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pagar R\$ 29,90'));
      await tester.pumpAndSettle();
      expect(eventos, [
        'abriu_checkout:null:mensal',
        'preencheu_informacoes:cartao:mensal',
        'enviou_pagamento:cartao:mensal',
      ]);
    },
  );

  testWidgets('checkout vitalicio com parcelas e PIX', (tester) async {
    telaCelular(tester);
    final checkout = CheckoutFake();
    final vitalicio = planosOfertaVacatio.firstWhere(
      (p) => p.id == 'vitalicio',
    );
    await tester.pumpWidget(
      envolver(
        TelaCheckoutVacatio(
          plano: vitalicio,
          email: 'aluna@exemplo.com',
          gateway: checkout,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('PIX'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Parcelas'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Parcelas'), findsOneWidget);
    expect(find.text('Pagar R\$ 149,90'), findsOneWidget);
    await tester.tap(find.text('PIX'));
    await tester.pumpAndSettle();
    expect(find.text('Gerar PIX, R\$ 149,90'), findsOneWidget);
  });

  Future<void> gerarPixNaTela(
    WidgetTester tester,
    CheckoutFake checkout, {
    required DateTime Function() agora,
    required void Function() onConcluido,
  }) async {
    telaCelular(tester);
    final mensal = planosOfertaVacatio.firstWhere((p) => p.id == 'mensal');
    await tester.pumpWidget(
      envolver(
        TelaCheckoutVacatio(
          plano: mensal,
          email: 'aluna@exemplo.com',
          gateway: checkout,
          onConcluido: onConcluido,
          agora: agora,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('PIX'));
    await tester.pumpAndSettle();
    // Pix mínimo: um campo só, CPF. Sem telefone, CEP ou endereço.
    expect(find.byType(TextField), findsOneWidget);
    expect(find.text('Telefone'), findsNothing);
    expect(find.text('CEP do titular'), findsNothing);
    await tester.enterText(find.byType(TextField), '52998224725');
    expect(find.textContaining('10 minutos para pagar'), findsOneWidget);
    await tester.ensureVisible(find.text('Gerar PIX, R\$ 29,90'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Gerar PIX, R\$ 29,90'));
    await tester.pump();
    await tester.pump();
  }

  testWidgets('PIX conta 10 minutos, nao libera antes e expira conferindo', (
    tester,
  ) async {
    var agora = DateTime(2026, 12, 23, 12);
    var concluiu = 0;
    // Servidor mandando 30 minutos nao estica o prazo da tela.
    final checkout = CheckoutFake(
      pixExpiraServidor: agora.add(const Duration(minutes: 30)),
      estadosPix: const [EstadoPixVacatio.aguardando],
    );
    await gerarPixNaTela(
      tester,
      checkout,
      agora: () => agora,
      onConcluido: () => concluiu++,
    );
    expect(find.textContaining('Tempo restante: 10:00'), findsOneWidget);
    expect(find.textContaining('Premium só libera depois'), findsOneWidget);
    expect(concluiu, 0);
    expect(checkout.consultasPix, 0);
    agora = agora.add(const Duration(minutes: 9, seconds: 59));
    await tester.pump(const Duration(seconds: 1));
    expect(find.textContaining('Tempo restante: 00:01'), findsOneWidget);
    expect(concluiu, 0);
    agora = agora.add(const Duration(seconds: 2));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    // Conferencia final no servidor antes de expirar, uma so.
    expect(checkout.consultasPix, 1);
    expect(find.text('Este código PIX expirou'), findsOneWidget);
    expect(concluiu, 0);
    await tester.pumpWidget(envolver(const SizedBox()));
  });

  testWidgets('conferencia final do PIX confirma e so entao libera', (
    tester,
  ) async {
    var agora = DateTime(2026, 12, 23, 12);
    var concluiu = 0;
    final checkout = CheckoutFake(
      estadosPix: const [EstadoPixVacatio.confirmado],
    );
    await gerarPixNaTela(
      tester,
      checkout,
      agora: () => agora,
      onConcluido: () => concluiu++,
    );
    expect(find.textContaining('Tempo restante: 10:00'), findsOneWidget);
    expect(concluiu, 0);
    agora = agora.add(const Duration(minutes: 10, seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(checkout.consultasPix, 1);
    expect(find.text('Pagamento confirmado!'), findsOneWidget);
    expect(concluiu, 1);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpWidget(envolver(const SizedBox()));
  });

  test('servidor Asaas aceita id com underline e soma parcelas', () {
    final processar = File('supabase/functions/processar-pagamento/index.ts')
        .readAsStringSync();
    final compartilhado = File('supabase/functions/_shared/asaas.ts')
        .readAsStringSync();
    expect(processar, contains(r'/^pay_[A-Za-z0-9_-]+$/'));
    expect(
      compartilhado,
      contains(r'/installments/${pay.installment}/payments'),
    );
  });
}
