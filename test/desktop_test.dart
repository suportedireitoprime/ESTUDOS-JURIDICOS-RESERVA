import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:estudos_juridicos_flutter/desktop_vacatio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:estudos_juridicos_flutter/main.dart';
import 'package:estudos_juridicos_flutter/flashcards_prime_pagina.dart'
    show TelaFlashcardsPrimePagina;
import 'package:estudos_juridicos_flutter/simulados_prime_pagina.dart';
import 'package:estudos_juridicos_flutter/indice_lei_desktop.dart'
    show PainelTitulosLei;

import 'apoio_leis_disco.dart';

void main() {
  setUpAll(() {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    for (final canal in [
      'com.llfbandit.app_links/events',
      'com.llfbandit.app_links/messages',
    ]) {
      messenger.setMockMethodCallHandler(
          MethodChannel(canal), (call) async => null);
    }
  });

  testWidgets('desktop igual ao site: menu lateral e flutuante, sem dock, dia a dia 74',
      (tester) async {
    tester.view.physicalSize = const Size(1366, 768);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const VacatioApp());
    await tester.pump(const Duration(milliseconds: 2400));
    await tester.pump(const Duration(milliseconds: 600));

    // Menu lateral esquerdo do site, grupos e itens reais.
    expect(find.byType(MenuLateralDesktopVacatio), findsOneWidget);
    expect(find.text('NAVEGAÇÃO'), findsOneWidget);
    expect(find.text('Início'), findsOneWidget);
    expect(find.text('Tutoriais'), findsOneWidget);
    // Chat Juridico nao e item do menu lateral, mas o card do
    // Inicio mostra esse texto, trava antiga fora de escopo.
    expect(
        find.descendant(
            of: find.byType(MenuLateralDesktopVacatio),
            matching: find.text('Chat Jurídico')),
        findsNothing);
    expect(find.text('Blog Jurídico'), findsOneWidget);
    expect(find.text('Meu Perfil'), findsOneWidget);
    // USO PROFISSIONAL tambem esta no topo do Inicio e no splash:
    // no menu lateral e um so.
    expect(
        find.descendant(
            of: find.byType(MenuLateralDesktopVacatio),
            matching: find.text('USO PROFISSIONAL')),
        findsOneWidget);
    expect(find.text('Ctrl + K'), findsWidgets);
    // Menu flutuante de rodape desktop igual ao Vacatio, ordem
    // de Mason em 2026-12-21: Questoes, Flashcards, Professor
    // que fala elevado no centro, Chat e Simulados. Dock de
    // cinco abas do celular continua fora do desktop.
    expect(find.byType(MenuFlutuanteDesktopVacatio), findsOneWidget);
    final fundoMenu = tester.widget<Container>(
        find.byKey(const Key('menu-flutuante-desktop')));
    expect((fundoMenu.decoration! as BoxDecoration).color,
        Colors.transparent,
        reason: 'rodape desktop vazado, sem fundo cinza');
    for (final id in [
      'questoes',
      'flashcards',
      'professor',
      'chat',
      'simulados'
    ]) {
      expect(find.byKey(Key('menu-flutuante-desktop-$id')), findsOneWidget);
    }
    for (final rotulo in [
      'Questões',
      'Flashcards',
      'Professor',
      'Chat',
      'Simulados'
    ]) {
      expect(
          find.descendant(
              of: find.byType(MenuFlutuanteDesktopVacatio),
              matching: find.text(rotulo)),
          findsOneWidget);
    }
    final centroProfessor = tester
        .getCenter(find.byKey(const Key('menu-flutuante-desktop-professor')));
    final centroMenu =
        tester.getCenter(find.byKey(const Key('menu-flutuante-desktop')));
    expect((centroProfessor.dx - centroMenu.dx).abs(), lessThan(2));
    expect(find.byKey(const Key('rodape-início')), findsNothing);
    expect(find.byKey(const Key('rodape-praticar')), findsNothing);
    expect(find.byKey(const Key('rodape-chat')), findsNothing);
    expect(find.byKey(const Key('rodape-tutoriais')), findsNothing);

    // Inicio desktop sem Dia a Dia, Ferramentas no topo. Dia a
    // Dia vive so no Vade Mecum.
    expect(find.text('DIA A DIA'), findsNothing);
    await tester.tap(find.descendant(
        of: find.byType(MenuLateralDesktopVacatio),
        matching: find.text('Vade Mecum')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(MenuFlutuanteDesktopVacatio), findsNothing,
        reason: 'rodape flutuante desktop so no Inicio');

    // Dia a Dia no tamanho do site: cartao de no maximo 74px de largura.
    final cf = find.text('CF/88');
    expect(cf, findsOneWidget);
    final cartao = find.ancestor(of: cf, matching: find.byType(Container));
    final tamanhos = tester
        .widgetList<Container>(cartao)
        .map((c) => tester.getSize(find.byWidget(c)))
        .where((t) => t.width > 40 && t.height > 40)
        .toList();
    expect(tamanhos, isNotEmpty);
    expect(tamanhos.first.width, lessThanOrEqualTo(74));
    expect(tamanhos.first.height, lessThanOrEqualTo(78));
  });

  testWidgets('desktop: lei aberta mostra titulos a esquerda igual ao site',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(1366, 768);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    // Lei fora da build: cache semeado com o original do disco.
    await tester.runAsync(() => semearCacheLeisDoDisco(['cp']));
    await tester.pumpWidget(const VacatioApp());
    await tester.pump(const Duration(milliseconds: 2400));
    await tester.pump(const Duration(milliseconds: 600));
    // CP do Dia a Dia fica so no Vade Mecum, nao no Inicio.
    await tester.tap(find.descendant(
        of: find.byType(MenuLateralDesktopVacatio),
        matching: find.text('Vade Mecum')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.tap(find.text('CP').first);
    await tester.pump();
    // Lei aberta e rota deferred: loadLibrary anda no relogio
    // real, intercalar tempo real e quadro ate o indice
    // nascer, com teto, igual ao padrao das Aulas.
    for (var i = 0;
        i < 240 &&
            find.textContaining('CAPÍTULOS (').evaluate().isEmpty;
        i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)));
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pump(const Duration(milliseconds: 600));
    // Igual ao Vacatio real: navegacao padrao some e a esquerda inteira
    // vira o indice de titulos e capitulos, com filtro e faixa.
    expect(find.byType(MenuLateralDesktopVacatio), findsNothing);
    expect(find.byType(MenuFlutuanteDesktopVacatio), findsNothing);
    expect(find.text('NAVEGAÇÃO'), findsNothing);
    expect(find.textContaining('CAPÍTULOS ('), findsOneWidget);
    expect(find.text('Filtrar título ou capítulo...'), findsOneWidget);
    await tester.scrollUntilVisible(
        find.textContaining('TÍTULO I').first, 200,
        // O campo de filtro tambem tem Scrollable proprio; a
        // lista de titulos e o ultimo do painel.
        scrollable: find
            .descendant(
                of: find.byType(PainelTitulosLei),
                matching: find.byType(Scrollable))
            .last);
    expect(find.textContaining('TÍTULO I'), findsWidgets);
    expect(find.text('CÓDIGO PENAL'), findsWidgets);
    expect(find.text('Voltar para o início'), findsOneWidget);
  });

  testWidgets(
      'desktop: menu lateral fecha tela empurrada e abre a funcao clicada',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(1366, 768);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const VacatioApp());
    await tester.pump(const Duration(milliseconds: 2400));
    await tester.pump(const Duration(milliseconds: 600));

    // Carrossel infinito: a copia canonica sai do cache ao
    // avancar e as copias tem sufixo proprio. Vale qualquer
    // copia tocavel do card, nao a chave repetida de antes.
    Finder cardsAudioaulas() => find.byWidgetPredicate((w) {
          final chave = w.key;
          return chave is ValueKey<String> &&
              (chave.value == 'inicio-audioaulas' ||
                  chave.value.startsWith('inicio-audioaulas-copia-'));
        });
    Future<void> abrirAudioaulasPeloCardDoInicio() async {
      for (var i = 0; i < 8 && cardsAudioaulas().evaluate().isEmpty; i++) {
        await tester.dragFrom(const Offset(900, 620), const Offset(0, -520));
        await tester.pump(const Duration(milliseconds: 350));
      }
      expect(cardsAudioaulas(), findsWidgets);
      // Copia montada no cache nao e tocavel: escolhe a copia
      // com centro dentro da tela, fora do menu lateral.
      Finder copiaVisivel() {
        for (final elemento in cardsAudioaulas().evaluate()) {
          final chave = (elemento.widget.key! as ValueKey<String>).value;
          final retangulo = tester.getRect(find.byKey(Key(chave)));
          if (retangulo.center.dx > 280 &&
              retangulo.center.dx < 1366 &&
              retangulo.center.dy > 0 &&
              retangulo.center.dy < 620) {
            return find.byKey(Key(chave));
          }
        }
        return cardsAudioaulas().first;
      }

      await tester.ensureVisible(copiaVisivel());
      await tester.pump(const Duration(milliseconds: 350));
      await tester.tap(copiaVisivel());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));
      // Catalogo das Audioaulas e asset ndjson: carrega no
      // relogio real e o titulo so nasce depois dele. Pump
      // falso sozinho fica no indicador para sempre.
      for (var i = 0;
          i < 240 &&
              find.textContaining('Audioaulas').evaluate().isEmpty;
          i++) {
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 100)));
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(find.textContaining('Audioaulas'), findsWidgets);
    }

    Finder itemMenu(String rotulo) => find.descendant(
        of: find.byType(MenuLateralDesktopVacatio),
        matching: find.text(rotulo));

    // Print de Mason: Mapas aberto pelo card, Início ativo no
    // menu, clicar nas funções não abria nada porque a rota
    // empurrada ficava por cima da área da direita.
    await abrirAudioaulasPeloCardDoInicio();
    await tester.tap(itemMenu('Início'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
    for (var i = 0;
        i < 10 &&
            cardsAudioaulas().evaluate().isEmpty;
        i++) {
      await tester.dragFrom(const Offset(900, 620), const Offset(0, -520));
      await tester.pump(const Duration(milliseconds: 350));
    }
    expect(cardsAudioaulas(), findsWidgets);

    await abrirAudioaulasPeloCardDoInicio();
    await tester.tap(itemMenu('Blog Jurídico'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
    // Blog e rota deferred: esperar a carga no relogio real
    // intercalado com quadro, com teto, igual Audioaulas.
    for (var i = 0;
        i < 240 && find.text('Casos Jurídicos').evaluate().isEmpty;
        i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)));
      await tester.pump(const Duration(milliseconds: 50));
    }
    // Blog aberto por cima: card do Inicio nao precisa estar
    // montado na lista preguicosa atras da rota empurrada.
    // Blog aberto: Casos Juridicos abre a tela e Em Alta fica
    // abaixo dos carrosseis, fora da primeira dobra desktop.
    expect(find.text('Casos Jurídicos'), findsWidgets);
  });

  testWidgets('celular mantem dock de cinco abas', (tester) async {
    tester.view.physicalSize = const Size(390, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const VacatioApp());
    await tester.pump(const Duration(milliseconds: 2400));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(MenuLateralDesktopVacatio), findsNothing);
    expect(find.byType(MenuFlutuanteDesktopVacatio), findsNothing);
    expect(find.text('Tutoriais'), findsOneWidget);
    expect(find.text('Chat'), findsNothing);
    expect(find.text('Vade Mecum'), findsWidgets);
  });
  testWidgets('desktop: menu flutuante abre Flashcards e Simulados',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(1366, 768);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const VacatioApp());
    await tester.pump(const Duration(milliseconds: 2400));
    await tester.pump(const Duration(milliseconds: 600));
    // Flashcards e Simulados sao rotas deferred: esperar a
    // carga no relogio real intercalado com quadro, com teto.
    Future<void> esperarTela(Finder tela) async {
      for (var i = 0; i < 240 && tela.evaluate().isEmpty; i++) {
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 100)));
        await tester.pump(const Duration(milliseconds: 50));
      }
      await tester.pump(const Duration(milliseconds: 700));
    }

    await tester.tap(
        find.byKey(const Key('menu-flutuante-desktop-flashcards')));
    await tester.pump();
    await esperarTela(find.byType(TelaFlashcardsPrimePagina));
    expect(find.byType(TelaFlashcardsPrimePagina), findsOneWidget);
    expect(find.byType(MenuFlutuanteDesktopVacatio), findsNothing);
    await tester.tap(find.descendant(
        of: find.byType(MenuLateralDesktopVacatio),
        matching: find.text('Início')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.byType(MenuFlutuanteDesktopVacatio), findsOneWidget);
    await tester.tap(
        find.byKey(const Key('menu-flutuante-desktop-simulados')));
    await tester.pump();
    await esperarTela(find.byType(TelaSimuladosPrimePagina));
    expect(find.byType(TelaSimuladosPrimePagina), findsOneWidget);
    expect(find.byType(TelaFlashcardsPrimePagina), findsNothing);
    expect(find.byType(MenuFlutuanteDesktopVacatio), findsNothing);
  });
}
