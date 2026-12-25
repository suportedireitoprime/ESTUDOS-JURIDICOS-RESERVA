import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:estudos_juridicos_flutter/auth_config.dart';
import 'package:estudos_juridicos_flutter/login.dart';
import 'package:google_sign_in/google_sign_in.dart';

void main() {
  test('Supabase Estudos separado e Client ID Web do Estudos', () {
    expect(supabaseUrlVacatio, 'https://api-estudos.direitoprime.com.br');
    expect(googleWebClientIdVacatio,
        '1099228641135-ercuuds9lvrgel1ilgne82fssucltacv.apps.googleusercontent.com');
    expect(authRedirectVacatio, 'br.com.vacatio.flutter://auth-callback');
    expect(authRedirectParaPacoteVacatio('br.com.app.oficial'),
        'br.com.vacatio.flutter://auth-callback');
    expect(authRedirectParaPacoteVacatio('br.com.app.oficial.teste'),
        'br.com.vacatio.flutter.teste://auth-callback');
  });

  test('Google cancelado por configuracao usa reserva OAuth', () {
    GoogleSignInException erro(
            GoogleSignInExceptionCode code, String? description) =>
        GoogleSignInException(code: code, description: description);

    expect(
        googleNativoDeveUsarReservaVacatio(erro(
            GoogleSignInExceptionCode.canceled,
            '[16] Account reauth failed.')),
        isTrue);
    expect(
        googleNativoDeveUsarReservaVacatio(
            erro(GoogleSignInExceptionCode.canceled, null)),
        isTrue);
    expect(
        googleNativoDeveUsarReservaVacatio(erro(
            GoogleSignInExceptionCode.clientConfigurationError,
            'serverClientId must be provided on Android')),
        isTrue);
    expect(
        googleNativoDeveUsarReservaVacatio(erro(
            GoogleSignInExceptionCode.unknownError,
            '[28444] Developer console is not set up correctly.')),
        isTrue);
    expect(
        googleNativoDeveUsarReservaVacatio(erro(
            GoogleSignInExceptionCode.canceled,
            '[16] Cancelled by user.')),
        isFalse);
    expect(
        googleNativoDeveUsarReservaVacatio(
            erro(GoogleSignInExceptionCode.interrupted, 'interrupted')),
        isFalse);
  });

  test('erros de auth traduzidos igual ao real', () {
    expect(traduzirErroAuthVacatio('Invalid login credentials'),
        'E-mail ou senha incorretos. Verifique seus dados e tente novamente.');
    expect(traduzirErroAuthVacatio('Email not confirmed'),
        'Confirme seu e-mail antes de entrar. Verifique sua caixa de entrada.');
    expect(traduzirErroAuthVacatio('network failed'),
        'Sem conexão. Verifique sua internet e tente novamente.');
  });

  testWidgets('login mobile igual ao real, folha com Google e e-mail',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: TelaLogin()));
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('ESTUDOS JURÍDICOS'), findsOneWidget);
    expect(find.text('VACATIO'), findsNothing);
    expect(find.textContaining('O Direito inteiro'), findsOneWidget);
    expect(find.text('Cadastrar'), findsOneWidget);
    expect(find.text('Entrar'), findsOneWidget);

    final fundo = find.byKey(const ValueKey('imagem-fixa-login'));
    expect(fundo, findsOneWidget);
    final imagem = tester.widget<Image>(fundo);
    // Super leve: fundo com cacheWidth vira ResizeImage sobre o
    // AssetImage, o asset continua o mesmo.
    expect(imagem.image, isA<ResizeImage>());
    expect(
        ((imagem.image as ResizeImage).imageProvider as AssetImage).assetName,
        'assets/images/auth/capa-3.webp');
    expect(imagem.fit, BoxFit.cover);
    expect(tester.getSize(fundo), const Size(390, 844));
    await tester.pump(const Duration(seconds: 4));
    expect(fundo, findsOneWidget);
    expect(tester.widget<Image>(fundo).fit, BoxFit.cover);

    final cadastrar = tester.widget<FilledButton>(find.ancestor(
        of: find.text('Cadastrar'), matching: find.byType(FilledButton)));
    final entrar = tester.widget<OutlinedButton>(find.ancestor(
        of: find.text('Entrar'), matching: find.byType(OutlinedButton)));
    expect(cadastrar.style?.shape?.resolve({}), isA<StadiumBorder>());
    expect(entrar.style?.shape?.resolve({}), isA<StadiumBorder>());

    await tester.tap(find.text('Entrar'));
    await tester.pump(const Duration(milliseconds: 900));
    expect(find.text('Acesse sua conta'), findsOneWidget);
    expect(find.text('Continuar com o Google'), findsOneWidget);
    expect(find.text('OU COM E-MAIL'), findsOneWidget);
    expect(find.byType(TextField), findsNWidgets(2));

    await tester.ensureVisible(find.text('Criar conta'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.text('Criar conta'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Criar sua conta'), findsOneWidget);
    expect(find.textContaining('Termos de Uso'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('apertar Entrar sem chave mostra carregamento e aviso na folha',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: TelaLogin()));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.text('Entrar'));
    await tester.pump(const Duration(milliseconds: 900));
    await tester.enterText(find.byType(TextField).first, 'a@b.com');
    await tester.enterText(find.byType(TextField).last, '123456');
    await tester.ensureVisible(find.text('Entrar').last);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Entrar').last);
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byKey(const ValueKey('aviso-login')), findsOneWidget);
    expect(find.textContaining('sem a chave pública'), findsWidgets);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('login desktop com imagem fixa em tela toda', (tester) async {
    tester.view.physicalSize = const Size(1366, 768);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: TelaLogin()));
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Estudos Jurídicos'), findsWidgets);
    expect(find.text('USO PROFISSIONAL'), findsWidgets);
    expect(find.textContaining('legislação brasileira'), findsWidgets);
    expect(find.text('Cadastrar'), findsOneWidget);
    final fundo = find.byKey(const ValueKey('imagem-fixa-login'));
    expect(fundo, findsOneWidget);
    expect(tester.widget<Image>(fundo).fit, BoxFit.cover);
    expect(tester.getSize(fundo), const Size(1366, 768));
    expect(find.text('Acesse sua conta'), findsOneWidget);
    expect(find.text('Continuar com o Google'), findsOneWidget);

    await tester.tap(find.text('Cadastrar'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Criar sua conta'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });
}
