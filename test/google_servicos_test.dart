import 'package:estudos_juridicos_flutter/google_servicos.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('avaliar abre a ficha oficial na loja Android', () {
    expect(pacotePlayEstudos,
        'br.com.app.gpu2675756.gpu0e7509bfb7bde52aef412888bb17a456');
    expect(urlLojaAndroidEstudos,
        'https://play.google.com/store/apps/details?id=$pacotePlayEstudos');
    expect(urlLojaAndroidDiretaEstudos, 'market://details?id=$pacotePlayEstudos');
  });

  test('avaliacao pede a partir da quarta entrada, uma vez por versao', () {
    expect(
        devePedirAvaliacaoGoogle(
            entradas: 3, versaoAtual: '1.40.0', versaoJaPedida: null),
        isFalse);
    expect(
        devePedirAvaliacaoGoogle(
            entradas: 4, versaoAtual: '1.40.0', versaoJaPedida: null),
        isTrue);
    expect(
        devePedirAvaliacaoGoogle(
            entradas: 9,
            versaoAtual: '1.40.0',
            versaoJaPedida: '1.40.0'),
        isFalse);
    expect(
        devePedirAvaliacaoGoogle(
            entradas: 9,
            versaoAtual: '1.41.0',
            versaoJaPedida: '1.40.0'),
        isTrue);
  });

  test('versao compara numero, nao texto', () {
    expect(compararVersaoGoogle('1.40.0', '1.9.9'), greaterThan(0));
    expect(compararVersaoGoogle('1.40.0', '1.40.0'), 0);
    expect(compararVersaoGoogle('1.39.0', '1.40.0'), lessThan(0));
  });

  test('remote config bloqueia versao antiga e desliga funcao', () {
    const config = ConfigGoogleEstudos(
      versaoMinima: '1.40.0',
      versaoMaisNova: '1.41.0',
      atualizacaoObrigatoria: true,
      funcoes: {'videoaulas': false},
    );
    expect(config.bloqueiaVersao('1.39.0'), isTrue);
    expect(config.bloqueiaVersao('1.40.0'), isTrue);
    expect(config.bloqueiaVersao('1.41.0'), isFalse);
    expect(config.funcaoAtiva('videoaulas'), isFalse);
    expect(config.funcaoAtiva('questoes'), isTrue);
  });

  testWidgets('central Google mostra lugares, foto, Drive e acessibilidade',
      (tester) async {
    await tester.pumpWidget(
        const MaterialApp(home: TelaGoogleEstudos()));
    await tester.pump();
    expect(find.text('Fóruns, bibliotecas e delegacias perto'),
        findsOneWidget);
    expect(find.text('Ler foto e traduzir'), findsOneWidget);
    expect(find.text('Salvar backup no Google Drive'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Acessibilidade'), 300);
    expect(find.text('Acessibilidade'), findsOneWidget);
  });

  testWidgets('admin Google mostra Analytics, Crashlytics e Remote Config',
      (tester) async {
    await tester.pumpWidget(
        const MaterialApp(home: TelaAdminGoogleEstudos()));
    await tester.pump();
    expect(find.text('Admin Google e Firebase'), findsOneWidget);
    expect(find.text('Funções pelo Remote Config'), findsOneWidget);
    await tester.scrollUntilVisible(
        find.text('Enviar evento de teste ao Analytics'), 300);
    expect(find.text('Enviar evento de teste ao Analytics'), findsOneWidget);
    expect(find.text('Enviar erro de teste ao Crashlytics'), findsOneWidget);
  });
}
