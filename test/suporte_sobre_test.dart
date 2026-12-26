import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:estudos_juridicos_flutter/suporte_sobre.dart';

class GatewayFake implements SuporteGateway {
  String? assunto;
  String? mensagem;
  bool falhar = false;

  @override
  Future<void> enviar(
      {required String assunto, required String mensagem}) async {
    if (falhar) throw Exception('falha');
    this.assunto = assunto;
    this.mensagem = mensagem;
  }
}

Widget app(Widget tela, {Size tamanho = const Size(390, 844)}) => MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(size: tamanho),
        child: tela,
      ),
    );

void main() {
  testWidgets('Suporte igual ao real: campos, dicas e rodape', (tester) async {
    await tester.pumpWidget(app(TelaSuporteVacatio(gateway: GatewayFake())));
    expect(find.text('Fale com o Suporte'), findsOneWidget);
    expect(find.text('Assunto'), findsOneWidget);
    expect(find.text('Mensagem'), findsOneWidget);
    expect(find.text('Ex: Problema ao carregar artigos'), findsOneWidget);
    expect(find.text('Descreva seu problema ou sugestão...'), findsOneWidget);
    expect(find.text('Enviar mensagem'), findsOneWidget);
    expect(
        find.text('Sua mensagem será enviada para a equipe de Estudos Jurídicos'),
        findsOneWidget);
  });

  testWidgets('Suporte vazio avisa para preencher todos os campos',
      (tester) async {
    final gateway = GatewayFake();
    await tester.pumpWidget(app(TelaSuporteVacatio(gateway: gateway)));
    await tester.tap(find.text('Enviar mensagem'));
    await tester.pump();
    expect(find.text('Preencha todos os campos'), findsOneWidget);
    expect(gateway.assunto, isNull);
  });

  testWidgets('Suporte envia aparado, avisa sucesso e volta', (tester) async {
    final gateway = GatewayFake();
    var voltou = false;
    await tester.pumpWidget(app(TelaSuporteVacatio(
      gateway: gateway,
      onVoltar: () => voltou = true,
    )));
    await tester.enterText(
        find.byType(TextField).first, '  Problema ao carregar artigos  ');
    await tester.enterText(find.byType(TextField).last, '  A lei nao abre.  ');
    await tester.tap(find.text('Enviar mensagem'));
    await tester.pumpAndSettle();
    expect(gateway.assunto, 'Problema ao carregar artigos');
    expect(gateway.mensagem, 'A lei nao abre.');
    expect(
        find.text('Mensagem enviada! Responderemos em breve.'), findsOneWidget);
    expect(voltou, isTrue);
  });

  testWidgets('Suporte com falha avisa erro e nao volta', (tester) async {
    final gateway = GatewayFake()..falhar = true;
    var voltou = false;
    await tester.pumpWidget(app(TelaSuporteVacatio(
      gateway: gateway,
      onVoltar: () => voltou = true,
    )));
    await tester.enterText(find.byType(TextField).first, 'Assunto');
    await tester.enterText(find.byType(TextField).last, 'Mensagem');
    await tester.tap(find.text('Enviar mensagem'));
    await tester.pumpAndSettle();
    expect(find.text('Erro ao enviar mensagem'), findsOneWidget);
    expect(voltou, isFalse);
  });

  testWidgets('Sobre igual ao real: logo, acoes, secoes e creditos',
      (tester) async {
    await tester.pumpWidget(app(const TelaSobreVacatio()));
    expect(find.text('Sobre o App'), findsOneWidget);
    expect(find.byKey(const Key('logo-redondo-sobre')), findsOneWidget);
    expect(find.text('Estudos Jurídicos'), findsOneWidget);
    expect(find.text('USO PROFISSIONAL • Versão 1.58'),
        findsOneWidget);
    expect(find.text('Reportar problema'), findsOneWidget);
    expect(find.text('Verificar atualização'), findsOneWidget);
    expect(find.text('Privacidade'), findsOneWidget);
    expect(find.text('Termos de uso'), findsOneWidget);
    expect(find.text('O que é Estudos Jurídicos?'), findsOneWidget);
    await tester.dragUntilVisible(find.text('Principais funcionalidades'),
        find.byType(ListView).first, const Offset(0, -300));
    expect(find.text('Legislação Completa'), findsOneWidget);
    expect(find.text('Estudo com IA'), findsOneWidget);
    await tester.dragUntilVisible(find.textContaining('todos os direitos'),
        find.byType(ListView).first, const Offset(0, -300));
    expect(
        find.textContaining('comunidade jurídica brasileira'), findsOneWidget);
  });

  testWidgets('Sobre: acoes chamam feedback, atualizacao e legais',
      (tester) async {
    var feedback = 0;
    var atualizacao = 0;
    final legais = <String>[];
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(app(TelaSobreVacatio(
      abrirFeedback: () async => feedback++,
      verificarAtualizacao: () async => atualizacao++,
      abrirLegal: (kind) async => legais.add(kind),
    )));
    await tester.tap(find.text('Reportar problema'));
    await tester.tap(find.text('Privacidade'));
    await tester.tap(find.text('Termos de uso'));
    await tester.tap(find.text('Verificar atualização'));
    await tester.pumpAndSettle();
    expect(feedback, 1);
    expect(atualizacao, 1);
    expect(legais, ['privacidade', 'termos']);
    expect(
        find.text(
            'Verificação concluída. Se houver atualização, será baixada em segundo plano.'),
        findsOneWidget);
  });

  test('e-mail de feedback igual ao abrirFeedback do real', () {
    final uri = uriFeedbackSobreVacatio(plataforma: 'android');
    expect(uri.scheme, 'mailto');
    expect(uri.path, 'suporte@direitoprime.com.br');
    expect(Uri.decodeComponent(uri.query),
        contains('[Estudos Jurídicos v1.58] Feedback / Problema'));
    expect(Uri.decodeComponent(uri.query), contains('Plataforma: android'));
  });
}
