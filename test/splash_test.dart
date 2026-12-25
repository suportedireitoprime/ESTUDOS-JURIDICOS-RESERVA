import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:estudos_juridicos_flutter/inicializacao.dart';
import 'package:estudos_juridicos_flutter/splash.dart';

void main() {
  testWidgets('splash impactante mostra logo, anel, particulas e transicao', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: SplashVacatio(child: Text('Inicio teste'))),
    );
    expect(find.byKey(const Key('splash-logo-themis')), findsOneWidget);
    // Primeiro quadro so da splash: a tela de baixo monta depois,
    // ainda coberta, para nao segurar a pintura da abertura.
    expect(find.text('Inicio teste'), findsNothing);
    expect(find.byKey(const Key('splash-aguardando-filho')), findsOneWidget);
    await tester.pump();
    expect(find.text('Inicio teste'), findsOneWidget);
    // Atras da splash a tela de baixo nao anima nem avanca
    // carrossel: ticker desligado ate a saida revelar.
    final tickerAtras = tester.widget<TickerMode>(
      find
          .ancestor(
            of: find.text('Inicio teste'),
            matching: find.byType(TickerMode),
          )
          .first,
    );
    expect(tickerAtras.enabled, isFalse,
        reason: 'Inicio animando atras da splash');
    expect(find.byKey(const Key('splash-anel-dourado')), findsOneWidget);
    expect(find.byKey(const Key('splash-particulas-douradas')), findsOneWidget);
    expect(find.byKey(const Key('splash-nome')), findsOneWidget);
    expect(find.text('Estudos Jurídicos'), findsOneWidget);
    expect(find.byKey(const Key('splash-uso-profissional')), findsOneWidget);
    expect(find.text('USO PROFISSIONAL'), findsOneWidget);
    expect(find.byKey(const Key('splash-fio-dourado')), findsOneWidget);
    final entrada = tester.widget<Opacity>(
      find.byKey(const Key('splash-transicao-entrada')),
    );
    expect(entrada.opacity, 0);
    // A saida comeca aos 2.400 ms e dura 600 ms, total cerca de 3 s,
    // ordem de Mason em 2026-12-23, 1,8 s era seco demais: avanca em passos
    // curtos ate a tela de baixo comecar a revelar, com teto, em
    // vez de depender de um quadro unico no instante exato.
    var revelando = entrada;
    for (var i = 0; i < 60 && revelando.opacity == 0; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      revelando = tester.widget<Opacity>(
        find.byKey(const Key('splash-transicao-entrada')),
      );
    }
    expect(tester.takeException(), isNull);
    expect(revelando.opacity, greaterThan(0));
    for (
      var i = 0;
      i < 30 && find.byKey(const Key('splash-nome')).evaluate().isNotEmpty;
      i++
    ) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byKey(const Key('splash-nome')), findsNothing);
    expect(find.text('Inicio teste'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('splash pinta na hora e so monta a tela apos a inicializacao', (
    tester,
  ) async {
    // Ordem de Mason em 2026-12-23: icone do sistema nao fica
    // segundos esperando Supabase e Firebase. O runApp e
    // imediato, a splash pinta e a tela de baixo, com o portao
    // que le Supabase.instance, so monta apos a inicializacao.
    InicializacaoEstudos.comecar();
    addTearDown(InicializacaoEstudos.concluir);
    await tester.pumpWidget(
      const MaterialApp(home: SplashVacatio(child: Text('Inicio teste'))),
    );
    expect(find.byKey(const Key('splash-logo-themis')), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Inicio teste'), findsNothing);
    expect(find.byKey(const Key('splash-aguardando-filho')), findsOneWidget);
    // Mesmo vencido o tempo da splash, ela nao revela vazio
    // enquanto a inicializacao nao conclui.
    await tester.pump(const Duration(milliseconds: 3000));
    expect(find.byKey(const Key('splash-nome')), findsOneWidget);
    expect(find.text('Inicio teste'), findsNothing);
    InicializacaoEstudos.concluir();
    await tester.pump();
    expect(find.text('Inicio teste'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byKey(const Key('splash-nome')), findsNothing);
    expect(find.text('Inicio teste'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('main nao espera Supabase nem Firebase antes do runApp', () {
    final main = File('lib/main.dart').readAsStringSync();
    final corpo = main.substring(
      main.indexOf('Future<void> main()'),
      main.indexOf('runApp(const VacatioApp())'),
    );
    // Nenhum await no nivel do main antes do runApp: Supabase e
    // Firebase sobem em futuros paralelos atras da splash.
    expect(corpo, isNot(contains('\n  await ')));
    expect(corpo, contains('final supabaseInicial'));
    expect(corpo, contains('final firebaseInicial'));
    expect(corpo, contains('InicializacaoEstudos.comecar();'));
    expect(corpo, contains('InicializacaoEstudos.concluir();'));
  });

  testWidgets('splash respeita reducao de movimento', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: child!,
        ),
        home: const SplashVacatio(child: Text('Login teste')),
      ),
    );
    expect(find.text('Estudos Jurídicos'), findsOneWidget);
    final entrada = tester.widget<Opacity>(
      find.byKey(const Key('splash-transicao-entrada')),
    );
    expect(entrada.opacity, 1);
    await tester.pump(const Duration(milliseconds: 3100));
    expect(find.byKey(const Key('splash-nome')), findsNothing);
    expect(find.text('Login teste'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('splash nao estoura em celular estreito com fonte ampliada', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 520);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: const TextScaler.linear(2)),
          child: child!,
        ),
        home: const SplashVacatio(child: Text('Inicio teste')),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byKey(const Key('splash-logo-themis')), findsOneWidget);
    expect(find.byKey(const Key('splash-nome')), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pump(const Duration(milliseconds: 700));
    expect(tester.takeException(), isNull);
  });

  testWidgets('splash nao estoura em paisagem baixa', (tester) async {
    tester.view.physicalSize = const Size(800, 360);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(home: SplashVacatio(child: Text('Inicio teste'))),
    );
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byKey(const Key('splash-logo-themis')), findsOneWidget);
    expect(find.byKey(const Key('splash-nome')), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pump(const Duration(milliseconds: 700));
    expect(tester.takeException(), isNull);
  });

  testWidgets('splash restaurada no desktop e sai revelando a tela', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1366, 768);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(home: SplashVacatio(child: Text('Inicio desktop'))),
    );
    expect(find.byKey(const Key('splash-logo-themis')), findsOneWidget);
    expect(find.byKey(const Key('splash-nome')), findsOneWidget);
    var entrada = tester.widget<Opacity>(
      find.byKey(const Key('splash-transicao-entrada')),
    );
    expect(entrada.opacity, 0);
    await tester.pump(const Duration(milliseconds: 2400));
    await tester.pump(const Duration(milliseconds: 300));
    entrada = tester.widget<Opacity>(
      find.byKey(const Key('splash-transicao-entrada')),
    );
    expect(entrada.opacity, greaterThan(0));
    expect(entrada.opacity, lessThan(1));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byKey(const Key('splash-nome')), findsNothing);
    entrada = tester.widget<Opacity>(
      find.byKey(const Key('splash-transicao-entrada')),
    );
    expect(entrada.opacity, 1);
    expect(find.text('Inicio desktop'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('splash em toda largura e timer vencido nunca deixa opacidade 0', () {
    // Ordem de Mason em 2026-12-21 depois do preview cinza:
    // splash de volta no desktop e no celular, sem pulo por
    // breakpoint, e saida sempre completando a revelacao.
    final splash = File('lib/splash.dart').readAsStringSync();
    expect(splash, isNot(contains('width >= 1024')));
    expect(splash, isNot(contains('kIsWeb ? 950')));
    expect(splash, contains('duration: const Duration(milliseconds: 1400)'));
    expect(splash, contains('duration: const Duration(milliseconds: 600)'));
    expect(
      splash,
      contains('Timer(const Duration(milliseconds: 2400), _pedirSaida)'),
    );
    expect(
      splash,
      contains('Timer(const Duration(milliseconds: 2700), _pedirSaida)'),
    );
    expect(splash, contains('_saida.value = 1;'));
    expect(
      splash,
      contains('opacity: (!_mostrando || _reduzirMovimento) ? 1 : t,'),
    );
    // Timer e animacao so depois do primeiro quadro pintado:
    // no debug o primeiro quadro demora e a splash saia sem
    // ninguem ver, erro de Mason no Galaxy em 2026-12-23.
    expect(splash, contains('addPostFrameCallback'));
    expect(splash, contains('_filhoMontado'));
    expect(splash, isNot(contains('precacheImage(')));
  });

  test('splash nativa logo redonda completa sem tela preta', () {
    String ler(String caminho) => File(caminho).readAsStringSync();
    const res = 'android/app/src/main/res';
    for (final caminho in [
      '$res/drawable/launch_background.xml',
      '$res/drawable-v21/launch_background.xml',
    ]) {
      final texto = ler(caminho);
      expect(texto, contains('@color/splash_background'), reason: caminho);
      // Fundo aprovado e logo completa redonda: nunca tela preta
      // chapada nem busto solto antes do primeiro quadro, ordem
      // de Mason no Galaxy em 2026-12-23.
      expect(texto, contains('@drawable/splash_fundo'), reason: caminho);
      expect(texto, contains('@drawable/splash_logo_redondo'), reason: caminho);
      expect(texto, contains('176dp'), reason: caminho);
      expect(texto, isNot(contains('@android:color/white')), reason: caminho);
      expect(
        texto,
        isNot(contains('?android:colorBackground')),
        reason: caminho,
      );
    }
    for (final caminho in [
      '$res/values-v31/styles.xml',
      '$res/values-night-v31/styles.xml',
    ]) {
      final texto = ler(caminho);
      expect(texto, contains('windowSplashScreenBackground'), reason: caminho);
      expect(
        texto,
        contains('windowSplashScreenAnimatedIcon'),
        reason: caminho,
      );
      expect(texto, contains('@drawable/splash_icon'), reason: caminho);
    }
    // Icone bola redonda aprovado por Mason em 2026-12-21:
    // manifesto so com @mipmap/ic_launcher nas 5 densidades,
    // sem adaptive, round ou monochrome inventados, e a splash
    // nativa apontando para o mesmo icone que existe de verdade.
    final manifesto = ler('android/app/src/main/AndroidManifest.xml');
    expect(manifesto, contains('android:icon="@mipmap/ic_launcher"'));
    expect(manifesto, isNot(contains('ic_launcher_round')));
    expect(manifesto, isNot(contains('ic_launcher_foreground')));
    final splashIcon = ler('$res/drawable/splash_icon.xml');
    // Splash do sistema Android 12 ou mais novo com a logo
    // completa redonda e respiro transparente, para o recorte
    // circular do sistema nunca cortar o anel dourado.
    expect(splashIcon, contains('@drawable/splash_icone_sistema'));
    expect(File('$res/drawable-nodpi/splash_fundo.jpg').existsSync(), isTrue);
    expect(
      File('$res/drawable-nodpi/splash_logo_redondo.png').existsSync(),
      isTrue,
    );
    expect(
      File('$res/drawable-nodpi/splash_icone_sistema.png').existsSync(),
      isTrue,
    );
    final cores = ler('$res/values/colors.xml');
    expect(cores, contains('#160306'));
    for (final caminho in [
      '$res/values-v31/styles.xml',
      '$res/values-night-v31/styles.xml',
    ]) {
      // Sem fundo de icone, a logo visivel nasce maior, 192 dp.
      expect(
        ler(caminho),
        isNot(contains('windowSplashScreenIconBackgroundColor')),
        reason: caminho,
      );
    }
    expect(splashIcon, isNot(contains('ic_launcher_foreground')));
    expect(Directory('$res/mipmap-anydpi-v26').existsSync(), isFalse);
    for (final densidade in ['mdpi', 'hdpi', 'xhdpi', 'xxhdpi', 'xxxhdpi']) {
      expect(
        File('$res/mipmap-$densidade/ic_launcher.png').existsSync(),
        isTrue,
        reason: densidade,
      );
    }
  });
}
