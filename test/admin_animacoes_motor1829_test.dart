import 'package:estudos_juridicos_flutter/admin_animacoes_motor1829.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('admin Animações pratica questão OAB e revisa alternativas', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(home: TelaAdminAnimacoesMotor1829()),
    );
    expect(find.text('Animações'), findsOneWidget);
    expect(find.byKey(const Key('animacao-opcao-questoes')), findsOneWidget);
    expect(find.byKey(const Key('animacao-opcao-definicoes')), findsOneWidget);
    expect(find.text('Questões'), findsOneWidget);
    expect(find.text('Definições'), findsOneWidget);
    expect(find.text('Balança da Feira'), findsOneWidget);
    expect(find.text('OAB XIX Q47'), findsOneWidget);
    expect(find.text('João e a Bicicleta Idêntica'), findsOneWidget);
    expect(find.text('OAB XLIII Q60'), findsOneWidget);
    expect(find.text('13 cenas'), findsOneWidget);
    // Contagem na abertura e as duas questoes juntas na primeira
    // tela, Joao ao lado da Balanca sem rolar para cacar.
    expect(find.text('2 questões animadas'), findsOneWidget);
    expect(find.text('Todas aqui, sem rolar'), findsOneWidget);
    for (final chave in [
      'animacao-assistir-praticar',
      'animacao-assistir-joao',
    ]) {
      final retangulo = tester.getRect(find.byKey(Key(chave)));
      expect(retangulo.top, greaterThanOrEqualTo(0), reason: chave);
      expect(retangulo.bottom, lessThanOrEqualTo(915), reason: chave);
    }
    expect(
      tester.getRect(find.text('João e a Bicicleta Idêntica')).bottom,
      lessThanOrEqualTo(915),
    );

    await tester.tap(find.byKey(const Key('animacao-assistir-praticar')));
    await tester.pump();
    expect(find.text('A feira acorda'), findsOneWidget);

    for (var i = 0; i < 5; i++) {
      await tester.ensureVisible(
        find.byKey(const Key('animacao-proxima-cena')),
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('animacao-proxima-cena')));
      await tester.pump();
    }
    expect(find.text('A pegadinha'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('animacao-responder')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('animacao-responder')));
    await tester.pump();
    expect(find.textContaining('Maria buscou ser ressarcida'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('animacao-alternativa-C')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('animacao-alternativa-C')));
    await tester.pump();
    await tester.ensureVisible(find.byKey(const Key('animacao-conferir')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('animacao-conferir')));
    await tester.pump();
    expect(find.text('Você acertou.'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('animacao-ver-revisao')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('animacao-ver-revisao')));
    await tester.pump();
    expect(find.text('Revisão 1 de 4'), findsOneWidget);
    expect(find.text('Base legal: CDC, art. 19, § 2º'), findsOneWidget);
  });

  testWidgets('admin Animações definições explica um termo passo a passo', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(home: TelaAdminAnimacoesMotor1829()),
    );
    await tester.tap(find.byKey(const Key('animacao-opcao-definicoes')));
    await tester.pump();
    expect(find.text('Habeas corpus'), findsWidgets);
    expect(find.text('O que é'), findsWidgets);
    expect(find.textContaining('liberdade de ir e vir'), findsWidgets);

    await tester.ensureVisible(
      find.byKey(const Key('animacao-definicao-play-pause')),
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('animacao-definicao-play-pause')));
    await tester.pump();

    await tester.ensureVisible(
      find.byKey(const Key('animacao-definicao-proximo')),
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('animacao-definicao-proximo')));
    await tester.pump();
    expect(find.text('Passo 2 de 4'), findsOneWidget);
    expect(find.text('Exemplo'), findsWidgets);

    await tester.ensureVisible(find.byKey(const Key('animacao-termo-1')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('animacao-termo-1')));
    await tester.pump();
    expect(find.text('Fornecedor imediato'), findsWidgets);
    expect(find.text('Passo 1 de 4'), findsOneWidget);

    await tester.ensureVisible(
      find.byKey(const Key('animacao-definicao-passo-3')),
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('animacao-definicao-passo-3')));
    await tester.pump();
    expect(find.text('Base legal'), findsWidgets);
    expect(find.text('CDC, art. 19, § 2º.'), findsWidgets);

    await tester.ensureVisible(
      find.byKey(const Key('animacao-opcao-questoes')),
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('animacao-opcao-questoes')));
    await tester.pump();
    expect(find.text('Balança da Feira'), findsOneWidget);
    expect(find.byKey(const Key('animacao-assistir-praticar')), findsOneWidget);
  });

  testWidgets('admin Animações João Bicicleta 13 cenas gabarito A revisão 7', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      const MaterialApp(home: TelaAdminAnimacoesMotor1829(audioAtivo: false)),
    );
    await tester.ensureVisible(find.byKey(const Key('animacao-assistir-joao')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('animacao-assistir-joao')));
    await tester.pump();
    expect(find.text('Ele levou a bicicleta dela'), findsOneWidget);
    expect(find.text('Cena 1 de 13'), findsOneWidget);
    await tester.drag(find.byType(ListView), const Offset(0, -700));
    await tester.pump();
    expect(find.byKey(const Key('animacao-velocidade-1.05')), findsOneWidget);
    expect(find.byKey(const Key('animacao-mudo')), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('animacao-transcricao')));
    await tester.tap(find.byKey(const Key('animacao-transcricao')));
    await tester.pump();
    expect(find.textContaining('Você é o advogado'), findsWidgets);
    await tester.tap(find.byKey(const Key('animacao-transcricao')));
    await tester.pump();
    for (var i = 0; i < 12; i++) {
      await tester.ensureVisible(
        find.byKey(const Key('animacao-proxima-cena')),
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('animacao-proxima-cena')));
      await tester.pump();
    }
    expect(find.text('Você é o advogado'), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('animacao-responder')));
    await tester.tap(find.byKey(const Key('animacao-responder')));
    await tester.pump();
    expect(find.textContaining('erro de tipo essencial'), findsOneWidget);
    await tester.drag(find.byType(ListView), const Offset(0, -900));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('animacao-alternativa-A')));
    await tester.pump();
    await tester.drag(find.byType(ListView), const Offset(0, -700));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('animacao-conferir')));
    await tester.pump();
    expect(find.text('Você acertou.'), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('animacao-ver-revisao')));
    await tester.tap(find.byKey(const Key('animacao-ver-revisao')));
    await tester.pump();
    expect(find.text('Revisão 1 de 7'), findsOneWidget);
    expect(find.textContaining('CP, art. 20'), findsOneWidget);
  });

  testWidgets('catalogo Questoes 2 visiveis sem rolar em 360', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      const MaterialApp(
        home: TelaAdminAnimacoesMotor1829(audioAtivo: false),
      ),
    );
    expect(find.text('2 questões animadas'), findsOneWidget);
    expect(find.text('Balança da Feira'), findsOneWidget);
    expect(find.text('João e a Bicicleta Idêntica'), findsOneWidget);
    for (final chave in [
      'animacao-assistir-praticar',
      'animacao-assistir-joao',
    ]) {
      final retangulo = tester.getRect(find.byKey(Key(chave)));
      expect(retangulo.bottom, lessThanOrEqualTo(915), reason: chave);
    }
    expect(tester.takeException(), isNull);
  });
}
