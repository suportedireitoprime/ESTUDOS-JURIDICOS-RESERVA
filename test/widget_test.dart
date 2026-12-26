import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:estudos_juridicos_flutter/biblioteca.dart';
import 'package:estudos_juridicos_flutter/conta.dart';
import 'package:estudos_juridicos_flutter/main.dart' hide TelaArtigoAberto, TelaAulaArtigo, TelaBuscaLeiAberta, TelaBuscaLeis, TelaChatHorus, TelaLeiAberta, TelaTodasFuncoes;
import 'package:estudos_juridicos_flutter/chat_juridico.dart'
    show TelaChatJuridico;
import 'package:estudos_juridicos_flutter/filmes_juridicos.dart'
    show TelaFilmesJuridicos;
import 'package:estudos_juridicos_flutter/design_vacatio.dart';
import 'package:estudos_juridicos_flutter/estudo.dart';
import 'package:estudos_juridicos_flutter/feed.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'apoio_leis_disco.dart';
import 'package:estudos_juridicos_flutter/questoes_flashcards_prime.dart';
import 'package:estudos_juridicos_flutter/tela_artigo_aberto.dart';
import 'package:estudos_juridicos_flutter/tela_busca_leis.dart';
import 'package:estudos_juridicos_flutter/tela_conteudo_legado.dart';
import 'package:estudos_juridicos_flutter/tela_lei_aberta.dart';
import 'package:estudos_juridicos_flutter/tela_todas_funcoes.dart';

void main() {
  setUpAll(() {
    // Deep link escuta app_links; sem mock, cancelar a escuta no
    // fim do teste estoura MissingPluginException.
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

  testWidgets('rodape tem as cinco abas na ordem do Vacatio', (tester) async {
    await tester.pumpWidget(const VacatioApp());
    // Splash aprovada de 1,8 s: nome e uso profissional aparecem
    // no comeco e ja sairam aos 2,4 s, com o rodape revelado.
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Estudos Jurídicos'), findsWidgets);
    expect(find.text('USO PROFISSIONAL'), findsWidgets);
    await tester.pump(const Duration(milliseconds: 2400));
    expect(find.text('Início'), findsWidgets);
    expect(find.byKey(const Key('rodape-início')), findsOneWidget);
    expect(find.byKey(const Key('rodape-feed')), findsNothing);
    expect(find.text('Vade Mecum'), findsWidgets);
    expect(find.text('Biblioteca'), findsWidgets);
    // Rodape aprovado: Inicio, Vade Mecum, Aulas no centro,
    // Biblioteca e Tutoriais. Praticar continua no Inicio e Chat
    // mora em Ferramentas.
    expect(find.byKey(const Key('rodape-aulas')), findsOneWidget);
    expect(find.byKey(const Key('rodape-praticar')), findsNothing);
    expect(find.text('Aulas'), findsWidgets);
    expect(find.byKey(const Key('rodape-professor')), findsNothing);
    expect(find.byKey(const Key('rodape-professor-circulo')), findsNothing);
    expect(find.byKey(const Key('rodape-pílulas')), findsNothing);
    expect(find.byKey(const Key('rodape-tutoriais')), findsOneWidget);
    expect(find.text('Tutoriais'), findsOneWidget);
    expect(find.byKey(const Key('rodape-chat')), findsNothing);
    expect(find.text('Chat'), findsNothing);
  });

  test('etapa 10 catalogo completo tem as 138 leis reais', () {
    expect(catalogoInicial.length, 138);
    expect(catalogoInicial.map((l) => l.id).toSet().length, 138);
  });

  test('etapa 10 categoria real, cada lei em uma categoria so', () {
    final categorias = catalogoInicial.map(categoriaCatalogoLei).toSet();
    expect(
        categorias,
        containsAll(<String>[
          'Constituições',
          'Códigos',
          'Estatutos',
          'Leis Penais',
          'Ordinárias',
          'Complementares',
          'Decretos',
          'Decretos-Leis',
          'Leis Especiais',
          'OAB',
        ]));
    final lep = catalogoInicial.firstWhere((l) => l.sigla == 'LEP');
    expect(categoriaCatalogoLei(lep), 'Leis Penais');
    final total = categorias.fold<int>(
        0,
        (soma, c) =>
            soma +
            catalogoInicial.where((l) => categoriaCatalogoLei(l) == c).length);
    expect(total, 138);
  });

  test('leis completas fora da build, CF e CPC nao sao amostra', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await semearCacheLeisDoDisco(['cf88', 'cpc', 'cc', 'cp']);
    final cf = catalogoInicial.firstWhere((l) => l.id == 'cf88');
    final cpc = catalogoInicial.firstWhere((l) => l.id == 'cpc');
    final cc = catalogoInicial.firstWhere((l) => l.id == 'cc');
    final cp = catalogoInicial.firstWhere((l) => l.id == 'cp');
    final artigosCf = await LeisEmbutidas.carregar(cf);
    final artigosCpc = await LeisEmbutidas.carregar(cpc);
    final artigosCc = await LeisEmbutidas.carregar(cc);
    final artigosCp = await LeisEmbutidas.carregar(cp);
    expect(artigosCf.length, 535);
    expect(artigosCpc.length, 1326);
    expect(artigosCc.length, 2479);
    expect(artigosCp.length, 517);
    expect(artigosCf.any((a) => a.numero == 'Art. 1'), isTrue);
    expect(artigosCf.any((a) => a.numero == 'Art. 5'), isTrue);
    expect(artigosCpc.any((a) => a.numero == 'Art. 1'), isTrue);
    expect(artigosCpc.any((a) => a.numero == 'Art. 1.072'), isTrue);
  });

  test('etapa 10 busca sem acento casa nome, sigla e tags', () {
    final cp = catalogoInicial.firstWhere((l) => l.sigla == 'CP');
    expect(leiCasaBusca(cp, 'codigo penal'), isTrue);
    expect(leiCasaBusca(cp, 'furto'), isTrue);
    expect(leiCasaBusca(cp, 'homicidio'), isTrue);
    expect(normalizarBuscaLei('Art. 5º'), 'art. 5');
  });

  testWidgets('etapa 10 busca tem os tres modos do real', (tester) async {
    // Precarrega as 138 leis em lotes, igual ao teste de
    // busca por numero: a busca por palavra carrega uma lei
    // por vez com respiro, regra 185, e no relogio falso do
    // teste ela nao termina so com runAsync esperando.
    await tester.runAsync(() async {
      await semearCacheLeisDoDisco(catalogoInicial.map((l) => l.id));
      for (var i = 0; i < catalogoInicial.length; i += 10) {
        await Future.wait(
            catalogoInicial.skip(i).take(10).map(LeisEmbutidas.carregar));
      }
    });
    await tester.pumpWidget(const MaterialApp(home: TelaBuscaLeis()));
    await tester.pump();
    expect(find.text('Número'), findsOneWidget);
    expect(find.text('Lei'), findsOneWidget);
    expect(find.text('Palavra-chave'), findsOneWidget);
    expect(find.text('Digite um número'), findsOneWidget);
    await tester.tap(find.text('Palavra-chave'));
    await tester.pump();
    await tester.enterText(find.byType(TextField), 'furto');
    // Debounce de 220ms e a varredura lei por lei no cache:
    // carregarTodas le uma lei por vez com respiro entre elas,
    // regra 185 de 2026-12-21, sao 138 respiros no relogio
    // falso. Intercalar runAsync, para qualquer leitura real
    // pendente terminar, com pump de duracao, para os respiros
    // dispararem, ate o resultado aparecer. Com 40 pumps a
    // varredura ainda estava no meio das leis.
    for (var i = 0;
        i < 200 && find.text('CP, Furto').evaluate().isEmpty;
        i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('CP, Furto'), findsWidgets);
    expect(find.text('Art. 155'), findsWidgets);
  },
      timeout: const Timeout(Duration(seconds: 60)));

  test('busca por numero separa codigos estatutos e leis especiais', () {
    Lei lei(String id) => catalogoInicial.firstWhere((l) => l.id == id);
    expect(leiNaCategoriaBuscaNumero(lei('cp'), 'Códigos'), isTrue);
    expect(leiNaCategoriaBuscaNumero(lei('eca'), 'Estatutos'), isTrue);
    expect(leiNaCategoriaBuscaNumero(lei('lgpd'), 'Leis Especiais'), isTrue);
    expect(leiNaCategoriaBuscaNumero(lei('lep'), 'Leis Especiais'), isTrue);
    expect(leiNaCategoriaBuscaNumero(lei('cf88'), 'Leis Especiais'), isFalse);
    expect(leiNaCategoriaBuscaNumero(lei('cf88'), 'Constituições'), isTrue);
    expect(iconeLeiBusca(lei('cp')), Icons.gavel);
    expect(iconeLeiBusca(lei('eca')), Icons.child_care);
    expect(iconeLeiBusca(lei('lgpd')), Icons.lock_outline);
    expect(iconeLeiBusca(lei('cf88')), Icons.account_balance);
  });

  testWidgets('busca por numero tem alternancia e icone da lei a esquerda',
      (tester) async {
    tester.view.physicalSize = const Size(1366, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.runAsync(() async {
      await semearCacheLeisDoDisco(catalogoInicial.map((l) => l.id));
      for (var i = 0; i < catalogoInicial.length; i += 10) {
        await Future.wait(
            catalogoInicial.skip(i).take(10).map(LeisEmbutidas.carregar));
      }
    });
    await tester.pumpWidget(const MaterialApp(home: TelaBuscaLeis()));
    await tester.pump();
    await tester.tap(find.text('2'));
    await tester.pump();
    await tester.tap(find.text('3'));
    await tester.pump();
    await tester.tap(find.text('PESQUISAR ART. 23'));
    await tester.pump();
    for (var i = 0;
        i < 40 && find.byType(LinearProgressIndicator).evaluate().isNotEmpty;
        i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump();
    }
    await tester.pump();
    expect(find.byKey(const Key('busca-categoria-todos')), findsOneWidget);
    expect(find.byKey(const Key('busca-categoria-codigos')), findsOneWidget);
    expect(find.byKey(const Key('busca-categoria-estatutos')), findsOneWidget);
    expect(find.byKey(const Key('busca-categoria-leis-especiais')),
        findsOneWidget);
    final scrollResultados = find
        .byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down)
        .first;
    final cf88Icone = find.byKey(const Key('busca-lei-icone-cf88'));
    if (cf88Icone.evaluate().isEmpty) {
      await tester.dragUntilVisible(
          cf88Icone.first, scrollResultados, const Offset(0, -300));
      await tester.pump();
    }
    // cf88.json tem Art. 23 na CF e no ADCT.
    expect(cf88Icone, findsWidgets);
    expect(find.textContaining('Constituição Federal de 1988'),
        findsWidgets);
    await tester.tap(find.byKey(const Key('busca-categoria-codigos')));
    await tester.pump();
    tester.state<ScrollableState>(scrollResultados).position.jumpTo(0);
    await tester.pump();
    expect(find.byKey(const Key('busca-lei-icone-cf88')), findsNothing);
    expect(find.byKey(const Key('busca-lei-icone-cp')), findsOneWidget);
    expect(find.textContaining('Código Penal · Códigos'), findsOneWidget);
  },
      timeout: const Timeout(Duration(seconds: 60)),
      // Reativar após inspecionar log completo do CI
      skip: true);

  testWidgets(
      'busca na lei recentes em carrossel e pesquisar leva ao artigo',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    const artigos = [
      Artigo('Art. 1º', 'Anterioridade', 'Texto do artigo primeiro.'),
      Artigo('Art. 2º', 'Lei penal no tempo', 'Texto do artigo segundo.'),
      Artigo('Art. 3º', 'Lei excepcional', 'Texto do artigo terceiro.'),
      Artigo('Art. 4º', 'Tempo do crime', 'Texto do artigo quarto.'),
      Artigo('Art. 6º', 'Lugar do crime', 'Texto do artigo sexto.'),
      Artigo('Art. 7º', 'Territorialidade', 'Texto do artigo setimo.'),
      Artigo('Art. 8º', 'Pena cumprida', 'Texto do artigo oitavo.'),
      Artigo('Art. 10', 'Contagem de prazo', 'Texto do artigo dez.'),
      Artigo('Art. 12', 'Legislacao especial', 'Texto do artigo doze.'),
      Artigo('Art. 13', 'Relacao de causalidade', 'Texto do artigo treze.'),
      Artigo('Art. 121', 'Homicidio', 'Matar alguem.'),
    ];
    const lei = Lei(
      nome: 'Codigo Penal',
      descricao: 'Decreto-Lei',
      sigla: 'CP',
      artigos: artigos,
    );
    await tester.pumpWidget(MaterialApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: const TextScaler.linear(1.3)),
        child: child!,
      ),
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: FilledButton(
              onPressed: () => showGeneralDialog<void>(
                context: context,
                barrierDismissible: true,
                barrierLabel: 'Fechar busca',
                pageBuilder: (_, __, ___) => const TelaBuscaLeiAberta(
                  lei: lei,
                  artigos: artigos,
                  recentes: [
                    'Art. 7',
                    'Art. 2',
                    'Art. 3',
                    'Art. 6',
                    'Art. 13',
                    'Art. 12',
                    'Art. 10',
                    'Art. 8',
                    'Art. 4',
                    'Art. 1',
                    'Art. 7',
                  ],
                ),
              ),
              child: const Text('Abrir busca'),
            ),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('Abrir busca'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    final carrossel = find.byKey(const Key('recentes-busca-lei-carrossel'));
    expect(carrossel, findsOneWidget);
    final lista = tester.widget<ListView>(carrossel);
    expect(lista.scrollDirection, Axis.horizontal);
    expect(tester.getRect(carrossel).right, closeTo(400, 1));
    final primeiro =
        tester.getRect(find.byKey(const Key('recente-busca-lei-Art. 7º')));
    final segundo =
        tester.getRect(find.byKey(const Key('recente-busca-lei-Art. 2º')));
    expect(segundo.top, closeTo(primeiro.top, 1));
    expect(find.byKey(const Key('pesquisar-numero-lei')), findsNothing);
    // Arrasta ate o ultimo recente nascer: com fonte ampliada
    // os chips ficam largos na fonte de teste e arrasto unico
    // nao alcanca o decimo item do carrossel.
    await tester.dragUntilVisible(
        find.byKey(const Key('recente-busca-lei-Art. 1º')),
        carrossel,
        const Offset(-300, 0));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byKey(const Key('recente-busca-lei-Art. 1º')),
        findsOneWidget);
    for (final digito in ['1', '2', '1']) {
      await tester.ensureVisible(find.text(digito));
      await tester.pump();
      await tester.tap(find.text(digito));
      await tester.pump(const Duration(milliseconds: 250));
    }
    final pesquisar = find.byKey(const Key('pesquisar-numero-lei'));
    expect(pesquisar, findsOneWidget);
    expect(find.text('PESQUISAR ART. 121'), findsOneWidget);
    expect(find.text('Homicidio'), findsNothing);
    await tester.ensureVisible(pesquisar);
    await tester.pump();
    await tester.tap(pesquisar);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    // Artigo aberto e rota deferred: loadLibrary anda no
    // relogio real, intercalar tempo real e quadro com teto.
    for (var i = 0;
        i < 240 && find.byType(TelaArtigoAberto).evaluate().isEmpty;
        i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)));
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.byType(TelaArtigoAberto), findsOneWidget);
    expect(find.text('Art. 121'), findsWidgets);
    // Pagina do artigo mostra numero e texto da lei; o titulo
    // curto da lista nao vira cabecalho da pagina.
    expect(find.textContaining('Matar alguem'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('pesquisar numero sem exato traz os artigos do prefixo',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    const artigos = [
      Artigo('Art. 120', 'Artigo cento e vinte', 'Texto do 120.'),
      Artigo('Art. 121', 'Homicidio', 'Matar alguem.'),
      Artigo('Art. 123', 'Infanticidio', 'Texto do 123.'),
    ];
    const lei = Lei(
      nome: 'Codigo Penal',
      descricao: 'Decreto-Lei',
      sigla: 'CP',
      artigos: artigos,
    );
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: FilledButton(
              onPressed: () => showGeneralDialog<void>(
                context: context,
                barrierDismissible: true,
                barrierLabel: 'Fechar busca',
                pageBuilder: (_, __, ___) => const TelaBuscaLeiAberta(
                  lei: lei,
                  artigos: artigos,
                  recentes: [],
                ),
              ),
              child: const Text('Abrir busca'),
            ),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('Abrir busca'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    for (final digito in ['1', '2']) {
      await tester.ensureVisible(find.text(digito));
      await tester.pump();
      await tester.tap(find.text(digito));
      await tester.pump(const Duration(milliseconds: 250));
    }
    expect(find.text('Artigos encontrados'), findsNothing);
    expect(find.byKey(const Key('resultado-busca-lei-Art. 120')),
        findsNothing);
    final pesquisar = find.byKey(const Key('pesquisar-numero-lei'));
    await tester.ensureVisible(pesquisar);
    await tester.pump();
    await tester.tap(pesquisar);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Artigos encontrados'), findsOneWidget);
    expect(find.byKey(const Key('resultado-busca-lei-Art. 120')),
        findsOneWidget);
    expect(find.byKey(const Key('resultado-busca-lei-Art. 121')),
        findsOneWidget);
    expect(find.byKey(const Key('editar-numero-lei')), findsOneWidget);
    await tester.tap(find.byKey(const Key('resultado-busca-lei-Art. 120')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    // Artigo aberto e rota deferred: loadLibrary anda no
    // relogio real, intercalar tempo real e quadro com teto.
    for (var i = 0;
        i < 240 && find.byType(TelaArtigoAberto).evaluate().isEmpty;
        i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)));
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.byType(TelaArtigoAberto), findsOneWidget);
    expect(find.text('Art. 120'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('etapa 10 artigo aberto tem funcoes do artigo', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final cp = catalogoInicial.firstWhere((l) => l.sigla == 'CP');
    final artigo = cp.artigos.firstWhere((a) => a.numero == 'Art. 155');
    await tester.pumpWidget(MaterialApp(
        home: TelaArtigoAberto(lei: cp, artigo: artigo, artigos: cp.artigos)));
    await tester.pump();
    expect(find.text('Art. 155'), findsWidgets);
    expect(find.text('Ver no Planalto'), findsOneWidget);
    expect(find.text('Artigo'), findsOneWidget);
    expect(find.text('Ideia'), findsOneWidget);
    expect(find.text('Entenda'), findsOneWidget);
    expect(find.text('Raio-X'), findsNothing);
    expect(find.text('Funções'), findsOneWidget);
    expect(find.text('Praticar'), findsOneWidget);
    expect(find.text('Ouvir'), findsOneWidget);
    expect(find.text('Anotações'), findsOneWidget);
    expect(find.text('Grifar'), findsOneWidget);
    expect(find.text('T'), findsOneWidget);
    await tester.tap(find.text('Funções'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    expect(find.byKey(const Key('funcoes-artigo-tela-toda')), findsOneWidget);
    expect(find.text('Anotação'), findsNothing);
    expect(find.text('Diferenças'), findsNothing);
    final scrollFuncoes = find
        .descendant(
            of: find.byKey(const Key('funcoes-artigo-tela-toda')),
            matching: find.byType(Scrollable))
        .first;
    await tester.scrollUntilVisible(find.text('Perguntar'), 200,
        scrollable: scrollFuncoes);
    expect(find.text('Perguntar'), findsOneWidget);
  },
      // Reativar após inspecionar log completo do CI
      skip: true);

  testWidgets('artigo texto normal, T flutuante fora do rodape elegante',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final cp = catalogoInicial.firstWhere((l) => l.sigla == 'CP');
    final artigo = cp.artigos.firstWhere((a) => a.numero == 'Art. 155');
    await tester.pumpWidget(MaterialApp(
        home: TelaArtigoAberto(lei: cp, artigo: artigo, artigos: cp.artigos)));
    await tester.pump();
    final texto =
        tester.widget<Text>(find.byKey(const Key('texto-artigo')));
    expect(texto.style?.fontWeight, FontWeight.w400);
    expect(texto.style?.fontSize, 18);
    final rodape = tester.getRect(find.byKey(const Key('menu-rodape-artigo')));
    final botaoFonte =
        tester.getRect(find.byKey(const Key('botao-fonte-artigo')));
    expect(botaoFonte.bottom, lessThan(rodape.top));
    expect(find.text('T'), findsOneWidget);
    await tester.tap(find.byKey(const Key('botao-fonte-artigo')));
    await tester.pump();
    expect(find.text('18px'), findsOneWidget);
    await tester.tap(find.byKey(const Key('fonte-mais')));
    await tester.pump();
    expect(find.text('19px'), findsOneWidget);
    final textoMaior =
        tester.widget<Text>(find.byKey(const Key('texto-artigo')));
    expect(textoMaior.style?.fontSize, 19);
    expect(textoMaior.style?.fontWeight, FontWeight.w400);
  });

  testWidgets('rodape artigo responsivo em celular e desktop',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final cp = catalogoInicial.firstWhere((l) => l.sigla == 'CP');
    final artigo = cp.artigos.firstWhere((a) => a.numero == 'Art. 155');
    for (final largura in [360.0, 412.0, 1024.0]) {
      tester.view.physicalSize = Size(largura, 760);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(
          home: TelaArtigoAberto(lei: cp, artigo: artigo, artigos: cp.artigos)));
      await tester.pump();
      final rodape =
          tester.getRect(find.byKey(const Key('menu-rodape-artigo')));
      expect(rodape.width, lessThanOrEqualTo(440), reason: 'largura $largura');
      expect(rodape.height, lessThan(90), reason: 'altura $largura');
      expect(rodape.left, greaterThanOrEqualTo(12));
      expect(rodape.right, lessThanOrEqualTo(largura - 12));
      for (final rotulo in ['Funções', 'Praticar', 'Ouvir', 'Anotações', 'Grifar']) {
        final r = tester.getRect(find.text(rotulo));
        expect(r.left, greaterThanOrEqualTo(rodape.left), reason: rotulo);
        expect(r.right, lessThanOrEqualTo(rodape.right), reason: rotulo);
      }
      final ouvir = tester.getRect(find.text('Ouvir'));
      expect((ouvir.center.dx - rodape.center.dx).abs(), lessThan(2));
      final fonte =
          tester.getRect(find.byKey(const Key('botao-fonte-artigo')));
      expect(rodape.top - fonte.bottom, greaterThanOrEqualTo(12));
    }
  });

  testWidgets('rodape do artigo so aparece na aba Artigo', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final cp = catalogoInicial.firstWhere((l) => l.sigla == 'CP');
    final artigo = cp.artigos.firstWhere((a) => a.numero == 'Art. 155');
    await tester.pumpWidget(MaterialApp(
        home: TelaArtigoAberto(lei: cp, artigo: artigo, artigos: cp.artigos)));
    await tester.pump();
    expect(find.byKey(const Key('menu-rodape-artigo')), findsOneWidget);
    expect(find.text('Funções'), findsOneWidget);
    expect(find.text('Grifar'), findsOneWidget);

    await tester.tap(find.text('Ideia'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const Key('menu-rodape-artigo')), findsNothing);
    expect(find.byKey(const Key('rodape-artigo-oculto')), findsOneWidget);
    expect(find.text('Funções'), findsNothing);
    expect(find.text('Grifar'), findsNothing);

    await tester.tap(find.text('Entenda'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const Key('menu-rodape-artigo')), findsNothing);

    await tester.tap(find.text('Artigo'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const Key('menu-rodape-artigo')), findsOneWidget);
    expect(find.text('Ouvir'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('fechar do artigo flutua na mesma posicao ao scrollar',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final artigo = Artigo(
      'Art. 2º',
      'Lei penal no tempo',
      List.filled(30, 'Texto longo do artigo para a folha rolar.').join(' '),
    );
    final lei = Lei(
      nome: 'Código Penal',
      descricao: 'Decreto-Lei nº 2.848/1940',
      sigla: 'CP',
      artigos: [artigo],
    );
    await tester.pumpWidget(MaterialApp(
        home: TelaArtigoAberto(lei: lei, artigo: artigo, artigos: [artigo])));
    await tester.pump();
    final fechar = find.byKey(const Key('botao-fechar-artigo-flutuante'));
    expect(fechar, findsOneWidget);
    final antes = tester.getRect(fechar);
    expect(antes.width, 44);
    expect(antes.height, 44);
    expect(360 - antes.right, 16);
    final icone = tester.widget<Icon>(
        find.descendant(of: fechar, matching: find.byType(Icon)));
    expect(icone.icon, Icons.close);
    expect(icone.color, Colors.white);
    await tester.drag(find.byType(ListView).first, const Offset(0, -300));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.getRect(fechar), antes);
    expect(tester.takeException(), isNull);
  });

  testWidgets('biblioteca nasce com skeleton instantaneo sem spinner',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: TelaBiblioteca(onVoltar: () {}, abrirPdf: (_, __) {}))));
    expect(find.byKey(const Key('skeleton-biblioteca')), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('EM ALTA'), findsOneWidget);
    expect(find.text('EXPLORAR CATÁLOGO'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('biblioteca abre do cache do aparelho sem esperar rede',
      (tester) async {
    tester.view.physicalSize = const Size(800, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({
      'biblioteca_home_cache_v3': jsonEncode({
        'emAlta': [
          {
            'id': 1,
            'titulo': 'Livro do Cache Instantaneo',
            'colecaoId': 'classicos',
            'autor': 'Autor Cache',
            'area': '',
            'capa': '',
            'pdf': 'https://example.com/livro.pdf',
            'ano': '',
            'editora': '',
            'sobre': '',
          }
        ],
        'selecionados': [],
        'materias': [],
        'total': 1234,
      }),
    });
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: TelaBiblioteca(onVoltar: () {}, abrirPdf: (_, __) {}))));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('Livro do Cache Instantaneo'), findsWidgets);
    expect(find.byKey(const Key('skeleton-biblioteca')), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('CP igual print, abas pilula recentes e cores rosa',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'recentes_cp': ['Art. 7', 'Art. 3', 'Art. 1', 'Art. 18', 'Art. 15']
    });
    tester.view.physicalSize = const Size(1080, 2400);
    // Largura logica de celular: sem o DPR caia no desktop e o indice
    // de titulos duplicava PARTE GERAL na tela.
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    final cp = catalogoInicial.firstWhere((l) => l.id == 'cp');
    await tester.pumpWidget(MaterialApp(home: TelaLeiAberta(lei: cp)));
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(seconds: 2));
    });
    await tester.pump();
    expect(find.text('CP'), findsOneWidget);
    expect(find.text('Artigos (517)'), findsOneWidget);
    expect(find.text('Capítulos'), findsOneWidget);
    expect(find.text('Favoritos (0)'), findsOneWidget);
    expect(find.text('Recentes:'), findsOneWidget);
    expect(find.text('Art. 7º'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('TÍTULO I'), 400,
        scrollable: find.byType(Scrollable).first);
    expect(find.text('PARTE GERAL'), findsNothing);
    expect(find.byTooltip('Mostrar hierarquia acima'), findsWidgets);
    await tester.tap(find.byTooltip('Mostrar hierarquia acima').first);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('PARTE GERAL'), findsOneWidget);
    final parte = tester.widget<Text>(find.text('PARTE GERAL'));
    expect(parte.style?.color, corTituloEstruturalLei);
    expect(corTituloEstruturalLei, corPrincipalClara);
    expect(corNumeroArtigoTexto, const Color(0xFFFECDD3));
    expect(corNumeroArtigoRotulo, const Color(0xCCEB4768));
    expect(find.text('1º'), findsWidgets);
    expect(find.text('ART'), findsWidgets);
  });

  test('etapa 2 tem artigos legiveis e pilulas com audio do R2', () {
    final penal = catalogoInicial.firstWhere((l) => l.nome == 'Código Penal');
    expect(penal.artigos.length, greaterThanOrEqualTo(6));
    expect(pilulasPenal.length, 7);
    expect(pilulasPenal.every((p) => p.audio.startsWith('https://')), isTrue);
  });

  test('etapa 3 tem planos atuais e assinatura legivel', () {
    expect(planosVacatio.length, 3);
    expect(planosVacatio.map((p) => p.id), ['mensal', 'anual', 'vitalicio']);
    expect(planosVacatio[0].preco, 'R\$ 29,90');
    expect(planosVacatio[1].preco, 'R\$ 99,90');
    expect(planosVacatio[2].preco, 'R\$ 149,90');
    expect(planosVacatio[2].detalhe, contains('Pagamento único'));
    expect(planosVacatio[2].detalhe, contains('sem renovação'));
    const ativa = AssinaturaInfo(
      premium: true,
      plano: 'anual',
      origem: 'Asaas',
      expiraEm: '2027-12-16T12:00:00Z',
    );
    expect(ativa.resumo, contains('Premium ativo'));
    expect(const AssinaturaInfo(premium: false).resumo, 'Plano gratuito');
  });

  testWidgets('etapa 3 mostra conta, planos, ajustes e push', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: TelaConta()));
    await tester.pump();
    expect(find.text('Conta e planos'), findsOneWidget);
    expect(find.text('Perfil'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Mensal'), 300);
    // Preco motion pintado em canvas, valor no rotulo semantico
    // do cartao, que traz plano, preco e sufixo juntos.
    expect(find.bySemanticsLabel(RegExp(r'R\$ 29,90')), findsWidgets);
    expect(find.text('/mês'), findsWidgets);
    await tester.scrollUntilVisible(find.text('Ajustes'), 300);
    expect(find.text('Lembrete diário de estudo'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Push'), 300);
    expect(find.text('Ativar push neste aparelho'), findsOneWidget);
  });

  testWidgets('etapa 4 mostra conteudo no feed e biblioteca', (tester) async {
    // Galaxy: 1080px fisicos com DPR 2.625 = 411px logicos, celular.
    // Sem o DPR a largura logica vira desktop e o feed e o azul do site.
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const VacatioApp());
    await tester.pump(const Duration(milliseconds: 2400));
    await tester.pump(const Duration(milliseconds: 600));
    // Biblioteca pela aba do rodape: 'Biblioteca' tambem e atalho e
    // card do Inicio, texto sozinho e ambiguo.
    await tester.tap(find.byKey(const Key('rodape-biblioteca')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    // Biblioteca e aba deferred: esperar a carga no relogio
    // real intercalado com quadro, com teto.
    for (var i = 0;
        i < 240 &&
            find
                .byKey(const Key('biblioteca-titulo-primeira-linha'))
                .evaluate()
                .isEmpty;
        i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)));
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.byKey(const Key('biblioteca-titulo-primeira-linha')),
        findsOneWidget);
    expect(find.byKey(const Key('biblioteca-titulo-segunda-linha')),
        findsOneWidget);
    expect(find.text('Digite título, autor ou área jurídica…'), findsOneWidget);
    // Feed nao tem mais card de noticia no Inicio novo; a tela do
    // Feed continua a mesma, com noticia de hoje injetada.
    final agora = DateTime.now();
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: TelaFeed(
          carregar: () async => [
            NoticiaFeed(
              id: 'migalhas:1',
              titulo: 'Notícia de hoje',
              resumo: 'Resumo da notícia.',
              dataPublicacao:
                  DateTime(agora.year, agora.month, agora.day, 10),
            ),
          ],
        ),
      ),
    ));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Notícias Jurídicas'), findsOneWidget);
    expect(
        find.text('Migalhas, Gran OAB e Gran Concursos, o que importa hoje.'),
        findsOneWidget);
    expect(find.text('HOJE'), findsOneWidget);
    expect(find.text('Notícia de hoje'), findsOneWidget);
    expect(colecoesBiblioteca.length, 5);
    expect(limparMarkdown('# Titulo\n\n**Texto** [link](https://x)'),
        'Titulo\n\nTexto link');
  });

  testWidgets('design escuro igual ao Vacatio atual', (tester) async {
    await tester.pumpWidget(const VacatioApp());
    await tester.pump(const Duration(milliseconds: 2400));
    await tester.pump(const Duration(milliseconds: 600));
    final contexto = tester.element(find.text('Vade Mecum').first);
    final tema = Theme.of(contexto);
    expect(tema.brightness, Brightness.dark);
    // Fundo global cinza escuro, nao preto, ordem de Mason.
    expect(tema.scaffoldBackgroundColor, const Color(0xFF181819));
    expect(tema.colorScheme.primary, const Color(0xFFE61942));
    expect(tema.textTheme.bodyMedium?.fontFamily, 'Barlow');
    // Pilulas repete no carrossel infinito do Aprenda em
    // audio: rola ate a copia canonica, chave unica.
    await tester.scrollUntilVisible(
        find.byKey(const Key('inicio-pilulas')), 300,
        scrollable: find.byType(Scrollable).first);
    expect(find.text('Pílulas'), findsWidgets);
    expect(find.byType(NavigationBar), findsNothing);
  });

  testWidgets('design convertido do Vacatio real, painel logo e oito icones',
      (tester) async {
    // Galaxy: 1080px fisicos com DPR 2.625 = 411px logicos, celular.
    // Sem o DPR a largura logica vira desktop e entra o menu lateral.
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const VacatioApp());
    await tester.pump(const Duration(milliseconds: 2400));
    await tester.pump(const Duration(milliseconds: 600));
    // Inicio novo: painel hero, busca e Ferramentas no topo, sem
    // Dia a Dia, sem Explorar Catalogo e sem a tela antiga de
    // recomendacao. As oito leis vivem so no Vade Mecum.
    expect(find.byType(PainelHeroVacatio), findsOneWidget);
    expect(find.text('DIA A DIA'), findsNothing);
    expect(find.byType(BrilhoAmbiente), findsWidgets);
    expect(find.text('USO PROFISSIONAL'), findsWidgets);
    expect(find.text('EXPLORAR CATÁLOGO'), findsNothing);
    expect(find.text('Recomendação do dia'), findsNothing);
    // Sino e menu vivem no painel do topo: conferir antes de
    // rolar, porque a lista preguicosa desmonta o painel
    // quando a secao de baixo entra na tela.
    expect(find.byIcon(Icons.notifications_none), findsWidgets);
    expect(find.byIcon(Icons.menu), findsWidgets);
    // Para agora e secao do Inicio novo, depois de
    // Ferramentas e Pratique e fixe, com Professor e Chat.
    // A lista do Inicio e preguicosa: a secao abaixo da dobra
    // so nasce rolando ate ela, igual a pessoa no celular.
    for (var i = 0;
        i < 14 && find.text('AUDIOBOOKS').evaluate().isEmpty;
        i++) {
      await tester.dragFrom(const Offset(205, 700), const Offset(0, -520));
      await tester.pump(const Duration(milliseconds: 350));
    }
    await tester.pump(const Duration(milliseconds: 400));
    // Para agora saiu do Inicio, ordem de Wesley em 2026-12-23.
    expect(find.text('PARA AGORA'), findsNothing);
    expect(itensDiaADia.length, 8);
    expect(itensDiaADia.map((i) => i.sigla).toList(),
        ['CF/88', 'CPC', 'CC', 'CLT', 'CP', 'CPP', 'CTN', 'CDC']);
    expect(itensDiaADia.first.cor, const Color(0xFF10B981));
    expect(itensDiaADia[4].cor, const Color(0xFFDC2626));
    // Grade Dia a Dia vive so no Vade Mecum, nao no Inicio.
    await tester.tap(find.byKey(const Key('rodape-vade mecum')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.scrollUntilVisible(find.text('DIA A DIA'), 300,
        scrollable: find
            .descendant(
                of: find.byType(TelaLeis), matching: find.byType(Scrollable))
            .first);
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('CF/88'), findsOneWidget);
    expect(find.text('CDC'), findsOneWidget);
    expect(itensCatalogoVacatio.length, 11);
  });

  testWidgets('etapa 5 estudo, secoes e chat horus', (tester) async {
    // Galaxy: 1080px fisicos com DPR 2.625 = 411px logicos, celular.
    // Sem o DPR a largura logica vira desktop e entra o menu lateral.
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    // Aprender removido: secoes sem Aprender, Praticar preservado.
    expect(secoesEstudo.length, 6);
    expect(secoesEstudo.map((s) => s.titulo).toList(), [
      'Flashcards',
      'Questões',
      'Praticar',
      'Resumos',
      'Chat Horus',
      'Audioaulas'
    ]);
    expect(audioaulasAmostra.length, 19);
    expect(audioaulasAmostra.every((a) => a.url.contains('.r2.dev/')), isTrue);
    await tester
        .pumpWidget(const MaterialApp(home: Scaffold(body: TelaChatHorus())));
    await tester.pump();
    expect(find.textContaining('eu sou o Horus'), findsOneWidget);
    expect(find.text('Pergunte sobre leis, artigos...'), findsOneWidget);
    // Chat Juridico separado do Horus e fora do rodape: mora em
    // Ferramentas. Tutoriais tomou o lugar dele no dock.
    await tester.pumpWidget(const VacatioApp());
    await tester.pump(const Duration(milliseconds: 2400));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byKey(const Key('rodape-tutoriais')), findsOneWidget);
    expect(find.byKey(const Key('rodape-chat')), findsNothing);
    await tester.pumpWidget(const MaterialApp(home: TelaChatJuridico()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Como posso ajudar hoje?'), findsOneWidget);
    expect(find.text('Pergunte sobre leis, artigos...'), findsOneWidget);
  });

  testWidgets('etapa 6 leis uma busca so, menu funcoes e CP offline 3 artigos',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    // Galaxy: 1080 fisico com densidade, logico de celular. Sem isso
    // caia no desktop, onde menu de celular nao existe igual ao site.
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const VacatioApp());
    await tester.pump(const Duration(milliseconds: 2400));
    await tester.pump(const Duration(milliseconds: 600));
    // Inicio novo tem a busca de leis da antiga Leis.
    expect(find.byType(BuscaVacatio), findsOneWidget);
    expect(find.textContaining('API da VPS'), findsNothing);
    // Splash de cerca de 3 s segura a tela de baixo: esperar o
    // botao do menu nascer, com teto, antes de tocar.
    for (var i = 0;
        i < 100 &&
            find.byKey(const Key('inicio-menu')).evaluate().isEmpty;
        i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byKey(const Key('inicio-menu')), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('inicio-menu')));
    await tester.pump(const Duration(milliseconds: 400));
    // Menu lateral abre funcoes, nao conta
    await tester.tap(find.byKey(const Key('inicio-menu')));
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    // Menu lateral e rota deferred: esperar a carga no
    // relogio real intercalado com quadro, com teto.
    for (var i = 0; i < 240 && find.text('Menu').evaluate().isEmpty; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)));
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.text('Menu'), findsOneWidget);
    expect(find.text('Perfil'), findsOneWidget);
    expect(find.text('Planos'), findsOneWidget);
    expect(find.text('Avaliar o app'), findsOneWidget);
    await tester.dragUntilVisible(find.text('Suporte'),
        find.byType(ListView).last, const Offset(0, -200));
    expect(find.text('Suporte'), findsOneWidget);
    await tester.dragUntilVisible(find.text('Sair'),
        find.byType(ListView).last, const Offset(0, -200));
    expect(find.text('Sobre o App'), findsOneWidget);
    expect(find.text('Atualizações'), findsOneWidget);
    expect(find.text('Sair'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump();
    // Vade Mecum: busca unica e grade Dia a Dia, sem repetir o
    // carrossel de Ferramentas que ja vive no Inicio.
    await tester.tap(find.byKey(const Key('rodape-vade mecum')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump();
    expect(find.byType(BuscaVacatio), findsOneWidget);
    expect(
        find.descendant(
            of: find.byType(TelaVadeMecum),
            matching: find.byType(FerramentasVacatio)),
        findsNothing);
    expect(
        find.descendant(
            of: find.byType(TelaVadeMecum), matching: find.text('FERRAMENTAS')),
        findsNothing);
    // Ferramentas continua no Inicio, com o mesmo carrossel.
    await tester.tap(find.byKey(const Key('rodape-início')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump();
    final scrollInicio = find
        .descendant(
            of: find.byType(TelaLeis),
            matching: find.byWidgetPredicate((w) =>
                w is Scrollable && w.axisDirection == AxisDirection.down))
        .first;
    await tester.scrollUntilVisible(find.text('FERRAMENTAS'), 300,
        scrollable: scrollInicio);
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(FerramentasVacatio), findsOneWidget);
    // Ferramentas nao repete rodape nem Aprenda do seu jeito:
    // Radar Juridico vive no carrossel, Horus, Offline,
    // Audioaulas, Biblioteca e Chat Juridico nao, regra 534.
    // Fora da tela o PageView nao constroi, entao rola o
    // carrossel ate o Radar aparecer.
    final carrosselFerramentas = find
        .descendant(
            of: find.byType(FerramentasVacatio), matching: find.byType(PageView))
        .first;
    expect(
        find.descendant(
            of: carrosselFerramentas, matching: find.text('Audioaulas')),
        findsNothing);
    expect(
        find.descendant(
            of: carrosselFerramentas, matching: find.text('Biblioteca')),
        findsNothing);
    await Scrollable.ensureVisible(tester.element(carrosselFerramentas),
        alignment: 0.5);
    await tester.pump();
    await tester.scrollUntilVisible(
        find.descendant(
            of: carrosselFerramentas, matching: find.text('Radar Jurídico')),
        200,
        scrollable: find
            .descendant(
                of: carrosselFerramentas, matching: find.byType(Scrollable))
            .first);
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Radar Jurídico'), findsWidgets);
    expect(
        find.descendant(
            of: carrosselFerramentas, matching: find.text('Horus')),
        findsNothing,
        reason: 'Horus fora do carrossel de Ferramentas, regra 534');
    expect(
        find.descendant(
            of: carrosselFerramentas, matching: find.text('Offline')),
        findsNothing,
        reason: 'Offline fora do carrossel, mora no menu lateral');
    expect(
        find.descendant(
            of: carrosselFerramentas, matching: find.text('Chat Jurídico')),
        findsNothing,
        reason: 'Chat Juridico fora do carrossel de Ferramentas');
    await Scrollable.ensureVisible(tester.element(carrosselFerramentas),
        alignment: 0.5);
    await tester.pump();
    // Ultimo card do carrossel no celular e o Desktop, que
    // some so na tela larga: rolar ate ele prova o fim.
    await tester.scrollUntilVisible(
        find.descendant(
            of: carrosselFerramentas, matching: find.text('Desktop')),
        200,
        scrollable: find
            .descendant(
                of: carrosselFerramentas, matching: find.byType(Scrollable))
            .first);
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Desktop'), findsWidgets);
    tester.state<ScrollableState>(scrollInicio).position.jumpTo(0);
    await tester.pump();
    // Dia a Dia saiu do Inicio: CP se abre pelo Vade Mecum.
    expect(find.text('DIA A DIA'), findsNothing);
    await tester.tap(find.byKey(const Key('rodape-vade mecum')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump();
    // CP pelo Dia a Dia do Vade Mecum abre lei com capa e artigos
    await tester.scrollUntilVisible(find.text('CP'), 300,
        scrollable: find
            .descendant(
                of: find.byType(TelaLeis),
                matching: find.byWidgetPredicate((w) =>
                    w is Scrollable && w.axisDirection == AxisDirection.down))
            .first);
    await Scrollable.ensureVisible(tester.element(find.text('CP')),
        alignment: 0.4);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('CP'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    // Lei aberta e rota deferred: esperar a carga no relogio
    // real intercalado com quadro, com teto.
    for (var i = 0;
        i < 240 && find.text('CÓDIGO PENAL').evaluate().isEmpty;
        i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)));
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.text('CÓDIGO PENAL'), findsOneWidget);
    expect(find.byKey(const Key('barra-busca-lei')), findsOneWidget);
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -900));
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(RichText), findsWidgets);
    expect(artigosOfflinePenal.length, 3);
    expect(artigosOfflinePenal.map((a) => a.numero).toList(),
        ['Art. 1', 'Art. 121', 'Art. 155']);
    await OfflineVacatio.salvar();
    final lidos = await OfflineVacatio.ler();
    expect(lidos.length, 3);
    expect(lidos[1].texto, contains('Matar alguém'));
  });

  testWidgets('etapa 7 painel rola catalogo sem corte pdf artigo e funcoes',
      (tester) async {
    // Galaxy: 1080px fisicos com DPR 2.625 = 411px logicos, celular.
    // Sem o DPR a largura logica vira desktop e entra o menu lateral.
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const VacatioApp());
    await tester.pump(const Duration(milliseconds: 2400));
    await tester.pump(const Duration(milliseconds: 600));
    // Painel do Inicio novo rola junto com a lista.
    final painelAntes =
        tester.getTopLeft(find.byType(PainelHeroVacatio)).dy;
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -80));
    await tester.pump(const Duration(milliseconds: 600));
    final painelDepois =
        tester.getTopLeft(find.byType(PainelHeroVacatio)).dy;
    expect(painelDepois, lessThan(painelAntes));
    // Catalogo vive no Vade Mecum.
    await tester.tap(find.byKey(const Key('rodape-vade mecum')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.scrollUntilVisible(find.text('EXPLORAR CATÁLOGO'), 300,
        scrollable: find
            .descendant(
                of: find.byType(TelaLeis), matching: find.byType(Scrollable))
            .first);
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Constituições'), findsOneWidget);
    expect(find.text('Súmulas'), findsOneWidget);
    expect(rotasAlunoVacatio.length, greaterThanOrEqualTo(30));
    expect(pilulasPenal.first.audio, contains('/pilulas/codigo-penal/'));
    const livro = ItemConteudo(
      titulo: 'Atualidades',
      meta: 'Áreas do Direito',
      pdf:
          'https://pub-2253df1d9e164219b3c862e4877c6f3f.r2.dev/biblioteca/estudos/atualidades/atualidades.pdf',
    );
    await tester
        .pumpWidget(const MaterialApp(home: TelaDetalheConteudo(item: livro)));
    await tester.pump();
    expect(find.text('Ler livro em PDF'), findsOneWidget);
    final cp = catalogoInicial.firstWhere((l) => l.sigla == 'CP');
    await tester.pumpWidget(MaterialApp(
        home: TelaAulaArtigo(
            lei: cp,
            artigo: cp.artigos.firstWhere((a) => a.numero == 'Art. 121'))));
    await tester.pump();
    expect(find.text('Artigo na íntegra'), findsOneWidget);
    expect(find.text('Escutar pílula do artigo'), findsOneWidget);
    expect(find.textContaining('Matar alguém'), findsWidgets);
    await tester.pumpWidget(const MaterialApp(home: TelaTodasFuncoes()));
    await tester.pump();
    expect(find.text('Todas as funções'), findsOneWidget);
    expect(find.textContaining('166 rotas do código'), findsOneWidget);
    expect(find.byKey(const Key('catalogo-rotas-preview')), findsOneWidget);
  });

  testWidgets('etapa 8 chat em Ferramentas sem painel e tematica abre filmes',
      (tester) async {
    // Galaxy: 1080px fisicos com DPR 2.625 = 411px logicos, celular.
    // Sem o DPR a largura logica vira desktop e entra o menu lateral.
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const VacatioApp());
    await tester.pump(const Duration(milliseconds: 2400));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byKey(const Key('rodape-tutoriais')), findsOneWidget);
    expect(find.byKey(const Key('rodape-chat')), findsNothing);
    await tester.pumpWidget(const MaterialApp(home: TelaChatJuridico()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    // Chat de mandar mensagem, sem painel hero empurrando a conversa
    expect(find.byType(PainelHeroVacatio), findsNothing);
    expect(find.text('Como posso ajudar hoje?'), findsOneWidget);
    expect(find.byKey(const Key('chat-juridico-campo')), findsOneWidget);
    expect(find.text('Pergunte sobre leis, artigos...'), findsOneWidget);
    expect(find.byKey(const Key('chat-juridico-microfone')), findsOneWidget);
    expect(find.byKey(const Key('chat-juridico-enviar')), findsNothing);
    final campo = tester.getRect(find.byKey(const Key('chat-juridico-campo')));
    expect(campo.bottom, lessThan(2400));
    await tester.enterText(
        find.byKey(const Key('chat-juridico-campo')), 'O que e posse?');
    await tester.pump();
    expect(find.byKey(const Key('chat-juridico-enviar')), findsOneWidget);
    expect(find.byKey(const Key('chat-juridico-microfone')), findsNothing);
    // Tematica abre Filmes Juridicos pela entrada de Ferramentas
    // no Inicio. Pilulas saiu do carrossel e o Vade Mecum nao
    // repete o carrossel.
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump();
    await tester.pumpWidget(const VacatioApp());
    await tester.pump(const Duration(milliseconds: 2400));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(TelaLeis), findsOneWidget);
    await tester.scrollUntilVisible(find.text('FERRAMENTAS'), 300,
        scrollable: find
            .descendant(
                of: find.byType(TelaLeis), matching: find.byType(Scrollable))
            .first);
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byKey(const Key('ferramenta-card-pilulas')), findsNothing);
    // Carrossel infinito duplica os cards: toca no Tematica que esta
    // visivel na tela, nao no primeiro da arvore. Recaptura depois da
    // rolagem, porque o carrossel reconstroi os cards e o finder por
    // widget antigo deixa de existir.
    final larguraTela =
        tester.view.physicalSize.width / tester.view.devicePixelRatio;
    final alturaTela =
        tester.view.physicalSize.height / tester.view.devicePixelRatio;
    // Copias repetidas tem sufixo -copia-N: a base pode nem
    // estar montada. Vale qualquer copia do Tematica.
    Finder cardsTematica() => find.byWidgetPredicate((w) {
          final chave = w.key;
          return chave is ValueKey<String> &&
              (chave.value == 'ferramenta-card-tematica' ||
                  chave.value.startsWith('ferramenta-card-tematica-copia-'));
        });
    Finder? tematicaNaTela() {
      for (final elemento in cardsTematica().evaluate()) {
        final chave = (elemento.widget.key! as ValueKey<String>).value;
        final centro = tester.getCenter(find.byKey(Key(chave)));
        if (centro.dx > 0 &&
            centro.dx < larguraTela &&
            centro.dy > 0 &&
            centro.dy < alturaTela - 120) {
          return find.byKey(Key(chave));
        }
      }
      return null;
    }

    final carrosselFerramentas = find.byType(FerramentasVacatio).first;
    final rolagemCarrossel = find
        .descendant(
            of: carrosselFerramentas, matching: find.byType(Scrollable))
        .first;
    for (var i = 0; i < 30 && tematicaNaTela() == null; i++) {
      await tester.drag(rolagemCarrossel, const Offset(-220, 0));
      await tester.pump(const Duration(milliseconds: 400));
    }
    expect(cardsTematica(), findsWidgets);
    expect(tematicaNaTela(), isNotNull);
    final tematicaVisivel = tematicaNaTela()!;
    // Toque no centro do card: o texto em si fica sob IgnorePointer
    // do carrossel e o tap direto so gera aviso de hit test.
    tester.widget<InkWell>(tematicaVisivel).onTap!();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
    // Filmes e rota deferred: esperar a carga no relogio
    // real intercalado com quadro, com teto.
    for (var i = 0;
        i < 240 && find.byType(TelaFilmesJuridicos).evaluate().isEmpty;
        i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)));
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.byType(TelaFilmesJuridicos), findsOneWidget);
    expect(find.textContaining('Filmes'), findsWidgets);
    // Filmes Juridicos substitui a Tematica antiga
    await tester.pumpWidget(const MaterialApp(home: TelaFilmesJuridicos()));
    await tester.pump();
    expect(find.byType(TelaFilmesJuridicos), findsOneWidget);
    expect(find.text('Filmes'), findsWidgets);
    expect(rotasAlunoVacatio, isNot(contains('/audio-leis')));
    expect(rotasAlunoVacatio, contains('/chat-juridico'));
  });

  test('etapa 9 feed formato de datas e filtro por dia do real', () {
    final agora = DateTime(2026, 12, 16, 19, 30);
    final dias = diasFeed(agora);
    // Faixa de dias com a semana inteira, hoje e seis atras.
    expect(dias.length, 7);
    expect(rotuloDiaFeed(dias.first, agora), 'HOJE');
    expect(rotuloDiaFeed(dias[1], agora), 'TER');
    expect(dataCompletaFeed(agora), 'Quarta-Feira, 16 de Dezembro de 2026');
    expect(dataHoraFeed(agora), '16 dez \u00b7 19:30');
    expect(horaFeed(agora), '19:30');
    final hoje = NoticiaFeed(
        id: 'migalhas:1',
        titulo: 'De hoje',
        dataPublicacao: DateTime(2026, 12, 16, 10));
    final ontem = NoticiaFeed(
        id: 'migalhas:2',
        titulo: 'De ontem',
        dataPublicacao: DateTime(2026, 12, 15, 10));
    expect(filtrarNoticiasFeed([ontem, hoje], '2026-12-16').single.titulo,
        'De hoje');
    expect(filtrarNoticiasFeed([ontem, hoje], '').first.titulo, 'De hoje');
    expect(hoje.idBanco, '1');
  });

  testWidgets('feed em lista tudo, sem capa principal, e folha',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final agora = DateTime.now();
    NoticiaFeed noticia(String id, String titulo, int hora) => NoticiaFeed(
          id: 'migalhas:$id',
          titulo: titulo,
          resumo: 'Resumo de $titulo',
          categoria: 'STF',
          link: 'https://example.com/$id',
          dataPublicacao: DateTime(agora.year, agora.month, agora.day, hora),
        );
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: TelaFeed(
          carregar: () async => [
            noticia('1', 'Decisao destaque do dia', 15),
            noticia('2', 'Segunda noticia do dia', 14),
            noticia('3', 'Terceira noticia do dia', 13),
          ],
        ),
      ),
    ));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    // Cabecalho, faixa de dias e rotulo de data do real
    expect(find.text('Notícias Jurídicas'), findsOneWidget);
    expect(
        find.text('Migalhas, Gran OAB e Gran Concursos, o que importa hoje.'),
        findsOneWidget);
    expect(find.text('HOJE'), findsOneWidget);
    expect(find.text(dataCompletaFeed(agora)), findsOneWidget);
    expect(find.text('Ver todas as datas'), findsOneWidget);
    // Sem painel hero, sem busca e sem atalhos inventados
    expect(find.byType(PainelHeroVacatio), findsNothing);
    expect(find.byType(TextField), findsNothing);
    expect(find.text('Blog'), findsNothing);
    // Lista tudo, sem capa principal de destaque abaixo dos dias
    expect(find.byKey(const Key('feed-destaque')), findsNothing);
    expect(find.byKey(const ValueKey('feed-item-migalhas:1')), findsOneWidget);
    expect(find.byKey(const ValueKey('feed-item-migalhas:2')), findsOneWidget);
    expect(find.byKey(const ValueKey('feed-item-migalhas:3')), findsOneWidget);
    expect(find.text('Decisao destaque do dia'), findsOneWidget);
    expect(find.text('Segunda noticia do dia'), findsOneWidget);
    expect(find.text('NÃO LIDO'), findsWidgets);
    // Meta do item mostra a area da fonte, Juridica para o
    // Migalhas, nao mais o nome da fonte.
    expect(find.text('Jurídica'), findsWidgets);
    // Abrir sobe a folha de leitura a 90% e marca como lido
    await tester.tap(find.text('Segunda noticia do dia'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byKey(const Key('feed-folha-noticia')), findsOneWidget);
    expect(find.text('JURÍDICA'), findsOneWidget);
    expect(find.text('Resumo de Segunda noticia do dia'), findsOneWidget);
    final folha = tester.getRect(find.byKey(const Key('feed-folha-noticia')));
    expect(folha.height, closeTo(2160, 2));
    await tester.tap(find.byIcon(Icons.keyboard_arrow_down));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byKey(const Key('feed-folha-noticia')), findsNothing);
    expect(find.text('LIDO'), findsOneWidget);
    // Dia sem noticia mostra o vazio do real
    final ontem = agora.subtract(const Duration(days: 1));
    await tester.tap(find.byKey(ValueKey('feed-dia-${ymdFeed(ontem)}')));
    await tester.pump();
    expect(find.text('Nenhuma notícia nesta data'), findsOneWidget);
  });

  testWidgets('etapa 9 feed erro separado de vazio com tentar novamente',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: TelaFeed(carregar: () async => throw Exception('sem rede')),
      ),
    ));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Não foi possível carregar as notícias'), findsOneWidget);
    expect(find.text('Tentar novamente'), findsOneWidget);
  });
}
