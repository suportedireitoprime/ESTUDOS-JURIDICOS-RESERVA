import 'dart:async';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:estudos_juridicos_flutter/artigo_lista_animacao_vacatio.dart';
import 'package:estudos_juridicos_flutter/design_vacatio.dart';
import 'package:estudos_juridicos_flutter/ferramentas_carrossel.dart';
import 'package:estudos_juridicos_flutter/horus_personagem.dart';
import 'package:estudos_juridicos_flutter/professor_personagem.dart';
import 'package:estudos_juridicos_flutter/zoom_entrada_capa.dart';

void _tela(WidgetTester tester, Size tamanho) {
  tester.view.physicalSize = tamanho;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Widget _app(Widget filho,
        {bool reduzir = false, double escalaFonte = 1}) =>
    MaterialApp(
      home: Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            disableAnimations: reduzir,
            textScaler: TextScaler.linear(escalaFonte),
          ),
          child: Scaffold(body: filho),
        ),
      ),
    );

double _paginaCarrossel(WidgetTester tester) =>
    tester.widget<PageView>(find.byType(PageView).first).controller!.page!;

class _FotoPainelAtrasada extends ImageProvider<_FotoPainelAtrasada> {
  _FotoPainelAtrasada(this.chegada);
  final Completer<ImageInfo> chegada;
  @override
  Future<_FotoPainelAtrasada> obtainKey(
          ImageConfiguration configuration) async =>
      this;
  @override
  ImageStreamCompleter loadImage(
          _FotoPainelAtrasada key, ImageDecoderCallback decode) =>
      OneFrameImageStreamCompleter(chegada.future);
}

void main() {
  test('tokens de design padronizam margem, canto, toque e busca', () {
    expect(DesignVacatioTokens.margemTela, 16);
    expect(DesignVacatioTokens.raioCard, 16);
    expect(DesignVacatioTokens.raioPainel, 32);
    expect(DesignVacatioTokens.toqueMinimo, 48);
    expect(DesignVacatioTokens.alturaBusca, 60);
    expect(shadeVacatio(corPrincipalVacatio, 0), corPrincipalVacatio);
  });

  testWidgets('zoom de entrada da capa nasce maior e diminui ate 1',
      (tester) async {
    double escala() => tester
        .widget<Transform>(
            find.byKey(const Key('zoom-entrada-capa-escala')))
        .transform
        .storage[0];
    await tester.pumpWidget(_app(const SizedBox(
      width: 390,
      height: 250,
      child: ZoomEntradaCapa(child: ColoredBox(color: Colors.red)),
    )));
    expect(escala(), closeTo(ZoomEntradaCapa.escalaInicial, .001));
    await tester.pump(const Duration(milliseconds: 700));
    expect(escala(), lessThan(ZoomEntradaCapa.escalaInicial));
    expect(escala(), greaterThan(1));
    await tester.pump(const Duration(milliseconds: 800));
    expect(escala(), closeTo(1, .001));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(_app(
      const SizedBox(
        width: 390,
        height: 250,
        child: ZoomEntradaCapa(child: ColoredBox(color: Colors.red)),
      ),
      reduzir: true,
    ));
    expect(escala(), closeTo(1, .001));
  });

  testWidgets('zoom da capa repete toda vez que a pagina volta',
      (tester) async {
    double escala() => tester
        .widget<Transform>(
            find.byKey(const Key('zoom-entrada-capa-escala')))
        .transform
        .storage[0];
    // Alternar de aba do rodape e o TickerMode ligando e
    // desligando com a tela montada, ordem de Mason em 2026-12-19:
    // nao e so uma vez, toda entrada nasce grande e assenta.
    Widget aba(bool escolhida) => _app(TickerMode(
          enabled: escolhida,
          child: const SizedBox(
            width: 390,
            height: 250,
            child: ZoomEntradaCapa(child: ColoredBox(color: Colors.red)),
          ),
        ));
    await tester.pumpWidget(aba(false));
    for (var entrada = 1; entrada <= 3; entrada++) {
      await tester.pumpWidget(aba(true));
      expect(escala(), closeTo(ZoomEntradaCapa.escalaInicial, .001),
          reason: 'entrada $entrada nasce grande de novo');
      await tester.pump(const Duration(milliseconds: 1500));
      expect(escala(), closeTo(1, .001),
          reason: 'entrada $entrada assenta no tamanho correto');
      // Rebuild com a pagina ja na frente nao reinicia o zoom.
      await tester.pumpWidget(aba(true));
      expect(escala(), closeTo(1, .001),
          reason: 'rebuild na mesma pagina nao refaz o zoom');
      await tester.pumpWidget(aba(false));
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('zoom da capa pre-armado no deslize, sem piscada',
      (tester) async {
    double escala() => tester
        .widget<Transform>(
            find.byKey(const Key('zoom-entrada-capa-escala')))
        .transform
        .storage[0];
    // Piscada de Mason em 2026-12-21 no Inicio e em Aulas, a aba
    // do meio: a aba desliza 420 ms com o ticker segurado e o zoom
    // so disparava depois, pulando de escala 1 para 1,10 com
    // opacidade 0,55 na tela ja assentada. Com o sinal de pagina
    // na frente, a capa ja nasce grande e solida no deslize, com o
    // ticker ainda desligado, e assenta quando ele liga.
    Widget aba({required bool naFrente, required bool ticker}) =>
        _app(CapaNaFrenteEstudos(
          naFrente: naFrente,
          child: TickerMode(
            enabled: ticker,
            child: const SizedBox(
              width: 390,
              height: 250,
              child:
                  ZoomEntradaCapa(child: ColoredBox(color: Colors.red)),
            ),
          ),
        ));
    await tester.pumpWidget(aba(naFrente: false, ticker: false));
    await tester.pumpWidget(aba(naFrente: true, ticker: false));
    expect(escala(), closeTo(ZoomEntradaCapa.escalaInicial, .001),
        reason: 'capa ja grande no primeiro quadro do deslize');
    expect(
        find.ancestor(
            of: find.byKey(const Key('zoom-entrada-capa-escala')),
            matching: find.byType(Opacity)),
        findsNothing,
        reason: 'capa solida, sem opacidade caindo na entrada');
    // Deslize inteiro com o ticker segurado: nada pula no meio.
    await tester.pump(const Duration(milliseconds: 420));
    expect(escala(), closeTo(ZoomEntradaCapa.escalaInicial, .001));
    await tester.pumpWidget(aba(naFrente: true, ticker: true));
    await tester.pump(const Duration(milliseconds: 1500));
    expect(escala(), closeTo(1, .001),
        reason: 'assenta no tamanho correto sem salto');
    expect(tester.takeException(), isNull);
  });

  test('fotos dos paineis pre-carregadas sem piscada no clique', () {
    // Piscada de Mason em 2026-12-21 ao clicar numa funcao: a
    // foto do painel aparecia de repente e so depois o zoom
    // andava. Todas as fotos de painel entram no
    // pre-carregamento da abertura, sem cacheWidth diferente do
    // provedor da tela, e com gaplessPlayback na troca.
    // 27 fotos: 19 paineis e 8 capas mini das leis do Dia a Dia, regra 486. Entrou o painel novo dos Audiobooks,
    // audiobooks-hero, junto do Ver todos de 2026-12-21.
    expect(assetsPaineisEstudos, hasLength(27));
    expect(assetsPaineisEstudos.toSet(), hasLength(27));
    expect(assetsPaineisEstudos,
        contains('assets/images/audiobooks-hero.webp'));
    for (final asset in assetsPaineisEstudos) {
      expect(asset, startsWith('assets/'));
    }
  });

  testWidgets('zoom do painel espera a foto sem piscar no meio',
      (tester) async {
    double escala() => tester
        .widget<Transform>(
            find.byKey(const Key('zoom-entrada-capa-escala')))
        .transform
        .storage[0];
    final chegada = Completer<ImageInfo>();
    await tester.pumpWidget(_app(SizedBox(
      width: 390,
      height: 250,
      child: ZoomEntradaCapa(
        child: Image(
          image: _FotoPainelAtrasada(chegada),
          fit: BoxFit.cover,
          gaplessPlayback: true,
        ),
      ),
    )));
    // Foto ainda decodificando: escala congelada na inicial,
    // zoom nao anda em painel vazio.
    await tester.pump(const Duration(milliseconds: 700));
    expect(escala(), closeTo(ZoomEntradaCapa.escalaInicial, .001));
    final gravador = ui.PictureRecorder();
    Canvas(gravador).drawRect(
        const Rect.fromLTWH(0, 0, 4, 4), Paint()..color = Colors.red);
    final imagem = await gravador.endRecording().toImage(4, 4);
    chegada.complete(ImageInfo(image: imagem));
    await tester.pump();
    // O ticker do zoom nasce no primeiro quadro depois de a
    // foto chegar: sem este quadro curto, o pump de 700 ms e
    // o quadro de partida e a escala ainda mede a inicial.
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump(const Duration(milliseconds: 700));
    expect(escala(), lessThan(ZoomEntradaCapa.escalaInicial),
        reason: 'foto chegou uma vez so, ja grande, e assenta');
    await tester.pump(const Duration(milliseconds: 800));
    expect(escala(), closeTo(1, .001));
    expect(tester.takeException(), isNull);
  });

  testWidgets('zoom da capa repete ao voltar de pagina empurrada',
      (tester) async {
    double escala() => tester
        .widget<Transform>(
            find.byKey(const Key('zoom-entrada-capa-escala')))
        .transform
        .storage[0];
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: Column(children: [
            const SizedBox(
              width: 390,
              height: 250,
              child: ZoomEntradaCapa(child: ColoredBox(color: Colors.red)),
            ),
            TextButton(
              key: const Key('abrir-pagina-capa'),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (context) => Scaffold(
                    body: TextButton(
                      key: const Key('voltar-pagina-capa'),
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Voltar'),
                    ),
                  ),
                ),
              ),
              child: const Text('Abrir'),
            ),
          ]),
        ),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 1500));
    expect(escala(), closeTo(1, .001));
    await tester.tap(find.byKey(const Key('abrir-pagina-capa')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('voltar-pagina-capa')));
    await tester.pump();
    expect(escala(), closeTo(ZoomEntradaCapa.escalaInicial, .001),
        reason: 'voltar para a pagina refaz o zoom da capa');
    await tester.pump(const Duration(milliseconds: 1500));
    expect(escala(), closeTo(1, .001));
    expect(tester.takeException(), isNull);
  });

  testWidgets('voltar padrao fecha rota, respeita callback e cai no Inicio',
      (tester) async {
    var callbacks = 0;
    await tester.pumpWidget(MaterialApp(
      onGenerateRoute: (settings) => MaterialPageRoute(
        settings: settings,
        builder: (context) => Scaffold(
          body: Column(children: [
            Text(settings.name == '/' ? 'Inicio teste' : 'Pagina teste'),
            TextButton(
              key: const Key('abrir-pagina-teste'),
              onPressed: () => Navigator.of(context).pushNamed('/pagina'),
              child: const Text('Abrir'),
            ),
            TextButton(
              key: const Key('voltar-teste'),
              onPressed: () => voltarEstudos(context),
              child: const Text('Voltar'),
            ),
            TextButton(
              key: const Key('voltar-callback-teste'),
              onPressed: () =>
                  voltarEstudos(context, onVoltar: () => callbacks++),
              child: const Text('Callback'),
            ),
          ]),
        ),
      ),
    ));
    await tester.tap(find.byKey(const Key('abrir-pagina-teste')));
    await tester.pumpAndSettle();
    expect(find.text('Pagina teste'), findsOneWidget);
    await tester.tap(find.byKey(const Key('voltar-callback-teste')));
    await tester.pump();
    expect(callbacks, 1);
    expect(find.text('Pagina teste'), findsOneWidget);
    await tester.tap(find.byKey(const Key('voltar-teste')));
    await tester.pumpAndSettle();
    expect(find.text('Inicio teste'), findsOneWidget);
    await tester.tap(find.byKey(const Key('voltar-teste')));
    await tester.pumpAndSettle();
    expect(find.text('Inicio teste'), findsOneWidget);
  });

  test('titulo de card tem sombra sutil para leitura', () {
    expect(sombrasContornoTituloCardEstudos, hasLength(1));
    expect(sombrasContornoTituloCardEstudos.first.offset, const Offset(0, 2));
  });

  testWidgets('botao do painel e busca com rotulo, toque e acao',
      (tester) async {
    _tela(tester, const Size(390, 844));
    var toques = 0;
    final semantica = tester.ensureSemantics();
    await tester.pumpWidget(_app(Column(children: [
      BotaoPainel(
          icone: Icons.notifications_none,
          rotulo: 'Notificações',
          badge: 3,
          onTap: () => toques++),
      BuscaVacatio(onTap: () => toques++),
    ])));
    await tester.pump();
    expect(find.bySemanticsLabel('Notificações, 3 não lidas'), findsOneWidget);
    expect(
        find.bySemanticsLabel('Buscar. Digite lei, artigo ou tema...'),
        findsOneWidget);
    expect(tester.getSize(find.byType(BotaoPainel)),
        const Size(48, 48));
    expect(tester.getSize(find.byType(BuscaVacatio)).height,
        greaterThanOrEqualTo(60));
    await tester.tap(find.byType(BotaoPainel));
    await tester.tap(find.bySemanticsLabel('Buscar. Digite lei, artigo ou tema...'));
    expect(toques, 2);
    semantica.dispose();
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('ver todos e indicadores do catalogo com toque de verdade',
      (tester) async {
    _tela(tester, const Size(390, 844));
    final semantica = tester.ensureSemantics();
    await tester.pumpWidget(_app(
      const SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 16),
          child: ExplorarCatalogoVacatio(),
        ),
      ),
      reduzir: true,
    ));
    await tester.pump();
    expect(
        tester.getSize(find.widgetWithText(FilledButton, 'Ver todos')).height,
        greaterThanOrEqualTo(44));
    expect(find.bySemanticsLabel('Página 2 de 2 do catálogo'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Página 2 de 2 do catálogo'));
    await tester.pump();
    expect(find.text('Leis Especiais'), findsOneWidget);
    expect(tester.takeException(), isNull);
    semantica.dispose();
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('catalogo do Vade igual ao da Biblioteca, icone e descricao',
      (tester) async {
    _tela(tester, const Size(360, 844));
    final semantica = tester.ensureSemantics();
    await tester.pumpWidget(_app(
      const SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 16),
          child: ExplorarCatalogoVacatio(contagens: {
            'Constituições': 8,
            'Códigos': 17,
            'Estatutos': 19,
            'Leis Penais': 23,
            'Súmulas': 9,
            'OAB': 9,
          }),
        ),
      ),
      reduzir: true,
      escalaFonte: 1.3,
    ));
    await tester.pump();
    // Icone da categoria, titulo e descricao so com a quantidade,
    // ordem de Mason em 2026-12-19: nada de titulo de tema depois
    // do numero cortando no card, como 17 leis e Grandes codigos.
    // Sumulas conta colecoes de jurisprudencia, nunca 0 leis.
    expect(find.byIcon(Icons.account_balance), findsOneWidget);
    expect(find.byIcon(Icons.menu_book), findsOneWidget);
    expect(find.text('8 leis'), findsOneWidget);
    expect(find.text('17 leis'), findsOneWidget);
    expect(find.text('19 leis'), findsOneWidget);
    expect(find.text('23 leis'), findsOneWidget);
    expect(find.text('9 coleções'), findsOneWidget);
    expect(find.text('9 leis'), findsOneWidget);
    expect(find.textContaining('Grandes'), findsNothing);
    expect(find.textContaining('históricas'), findsNothing);
    expect(find.textContaining('Proteção'), findsNothing);
    expect(find.text('STF e STJ'), findsNothing);
    expect(find.bySemanticsLabel('Constituições, 8 leis'), findsOneWidget);
    expect(find.bySemanticsLabel('Súmulas, 9 coleções'), findsOneWidget);
    final card =
        tester.getRect(find.byKey(const Key('catalogo-vade-Constituições')));
    expect(card.height, DesignVacatioTokens.alturaCardCatalogo);
    expect(DesignVacatioTokens.alturaCardCatalogo, 68);
    final titulo = tester.getRect(find.text('Constituições'));
    expect(titulo.right, lessThanOrEqualTo(card.right));
    expect(titulo.bottom, lessThanOrEqualTo(card.bottom));
    expect(tester.takeException(), isNull);
    semantica.dispose();
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('reflexo liga quando ativo vira verdadeiro depois',
      (tester) async {
    Widget reflexo(bool ativo) => _app(ReflexoArtigoVacatio(
          ativo: ativo,
          child: const SizedBox(width: 300, height: 84, child: Text('Art. 1')),
        ));
    await tester.pumpWidget(reflexo(false));
    expect(find.byKey(const Key('reflexo-artigo-vacatio')), findsNothing);
    await tester.pumpWidget(reflexo(true));
    expect(find.byKey(const Key('reflexo-artigo-vacatio')), findsOneWidget);
    await tester.pump(const Duration(seconds: 4));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('carrossel avanca visivel e para com reducao de movimento',
      (tester) async {
    _tela(tester, const Size(390, 844));
    await tester.pumpWidget(_app(
        FerramentasCarrosselVacatio(onAbrir: (_) {})));
    await tester.pump();
    final inicial = _paginaCarrossel(tester);
    await tester.pump(const Duration(milliseconds: 3600));
    await tester.pump(const Duration(milliseconds: 600));
    expect(_paginaCarrossel(tester), greaterThan(inicial));
    await tester.pumpWidget(const SizedBox.shrink());

    await tester.pumpWidget(_app(
      FerramentasCarrosselVacatio(onAbrir: (_) {}),
      reduzir: true,
    ));
    await tester.pump();
    final parado = _paginaCarrossel(tester);
    await tester.pump(const Duration(seconds: 8));
    expect(_paginaCarrossel(tester), parado);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('carrossel nao avanca fora da tela nem em aba vizinha',
      (tester) async {
    _tela(tester, const Size(390, 844));
    await tester.pumpWidget(_app(SingleChildScrollView(
      child: Column(children: [
        const SizedBox(height: 1200),
        FerramentasCarrosselVacatio(onAbrir: (_) {}),
      ]),
    )));
    await tester.pump();
    await tester.pump();
    final inicial = _paginaCarrossel(tester);
    await tester.pump(const Duration(seconds: 8));
    expect(_paginaCarrossel(tester), inicial);
    await tester.pumpWidget(const SizedBox.shrink());

    await tester.pumpWidget(_app(TickerMode(
      enabled: false,
      child: FerramentasCarrosselVacatio(onAbrir: (_) {}),
    )));
    await tester.pump();
    final abaVizinha = _paginaCarrossel(tester);
    await tester.pump(const Duration(seconds: 8));
    expect(_paginaCarrossel(tester), abaVizinha);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
      'carrossel para sem ofuscar ao rolar e volta ao retornar',
      (tester) async {
    _tela(tester, const Size(390, 844));
    final rolagem = ScrollController();
    await tester.pumpWidget(_app(SingleChildScrollView(
      controller: rolagem,
      child: Column(children: [
        FerramentasCarrosselVacatio(onAbrir: (_) {}),
        const SizedBox(height: 1600),
      ]),
    )));
    await tester.pump();
    expect(find.byKey(const Key('ferramentas-carrossel-sem-ofuscar')),
        findsOneWidget);
    expect(find.byKey(const Key('ferramentas-carrossel-saida')), findsNothing);
    final topoInicial = tester.getTopLeft(find.text('FERRAMENTAS')).dy;
    final inicial = _paginaCarrossel(tester);
    // Rolou a tela: Ferramentas apenas para, sem opacidade,
    // parallax, encolhimento ou ir por debaixo. O titulo sobe
    // exatamente os 240 rolados, nem um pixel a menos.
    rolagem.jumpTo(240);
    await tester.pump();
    expect(find.byKey(const Key('ferramentas-carrossel-saida')), findsNothing);
    expect(tester.getTopLeft(find.text('FERRAMENTAS')).dy,
        closeTo(topoInicial - 240, .01));
    await tester.pump(const Duration(seconds: 8));
    expect(_paginaCarrossel(tester), inicial);
    // Voltou para o carrossel e a rolagem parou: o foco volta
    // e ele comeca a se mexer de novo sozinho.
    rolagem.jumpTo(0);
    await tester.pump();
    expect(tester.getTopLeft(find.text('FERRAMENTAS')).dy,
        closeTo(topoInicial, .01));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 3600));
    await tester.pump(const Duration(milliseconds: 600));
    expect(_paginaCarrossel(tester), greaterThan(inicial));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    rolagem.dispose();
  });

  testWidgets('zoom do carrossel de Ferramentas fica no card do meio',
      (tester) async {
    _tela(tester, const Size(390, 844));
    await tester.pumpWidget(_app(
      FerramentasCarrosselVacatio(onAbrir: (_) {}, sementeAleatoria: 251),
      reduzir: true,
    ));
    await tester.pump();
    // Ordem aleatoria a cada abertura e Horus fora de
    // Ferramentas: vale qualquer trio visivel, o card do meio
    // e o maior dos tres, nunca o da esquerda, ordem de
    // Mason em 2026-12-19.
    final cards = find
        .byWidgetPredicate((w) =>
            w.key is ValueKey<String> &&
            (w.key! as ValueKey<String>)
                .value
                .startsWith('ferramenta-card-'))
        .evaluate()
        .map((e) => tester.getRect(find.byWidget(e.widget)))
        .where((r) => r.center.dx > 0 && r.center.dx < 390)
        .toList()
      ..sort((a, b) => a.center.dx.compareTo(b.center.dx));
    expect(cards.length, greaterThanOrEqualTo(3));
    final esquerda = cards.first;
    final meio = cards[1];
    final direita = cards[2];
    expect(esquerda.center.dx, lessThan(meio.center.dx));
    expect(meio.center.dx, lessThan(direita.center.dx));
    expect(meio.width, greaterThan(esquerda.width));
    expect(meio.width, greaterThan(direita.width));
    expect(esquerda.width, closeTo(direita.width, .01));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('setas do carrossel desktop com rotulo e toque de 48',
      (tester) async {
    _tela(tester, const Size(1280, 800));
    final semantica = tester.ensureSemantics();
    await tester.pumpWidget(_app(
      FerramentasCarrosselVacatio(onAbrir: (_) {}),
      reduzir: true,
    ));
    await tester.pump();
    expect(find.bySemanticsLabel('Próxima ferramenta'), findsOneWidget);
    expect(find.bySemanticsLabel('Ferramenta anterior'), findsOneWidget);
    final tamanho =
        tester.getSize(find.bySemanticsLabel('Próxima ferramenta'));
    expect(tamanho.width, greaterThanOrEqualTo(48));
    expect(tamanho.height, greaterThanOrEqualTo(48));
    expect(find.bySemanticsLabel('Dicionário'), findsWidgets);
    expect(find.bySemanticsLabel('Professor, Falar ao vivo'), findsNothing);
    expect(find.bySemanticsLabel('Biblioteca, Livros'), findsNothing);
    semantica.dispose();
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('professor e horus parados com reducao, com rotulo',
      (tester) async {
    final semantica = tester.ensureSemantics();
    await tester.pumpWidget(_app(
      const Row(children: [
        PersonagemProfessor2D(falando: true, ouvindo: false, tamanho: 120),
        PersonagemHorus2D(tamanho: 120),
      ]),
      reduzir: true,
    ));
    await tester.pump(const Duration(seconds: 2));
    expect(find.bySemanticsLabel('Professor Jurídico de toga, falando'),
        findsOneWidget);
    expect(
        find.bySemanticsLabel(
            'Horus, coruja de paletó e gravata vermelha'),
        findsOneWidget);
    expect(tester.takeException(), isNull);
    semantica.dispose();
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('brilho, grade e logo parados com reducao de movimento',
      (tester) async {
    _tela(tester, const Size(390, 844));
    await tester.pumpWidget(_app(
      const SingleChildScrollView(
        child: Column(children: [
          SizedBox(height: 250, child: BrilhoAmbiente()),
          SizedBox(height: 80, child: BrilhoDiscretoVacatio()),
          LogoVacatio(tamanho: 64),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: GradeDiaADia(),
          ),
        ]),
      ),
      reduzir: true,
    ));
    await tester.pump(const Duration(seconds: 3));
    expect(find.byType(LogoVacatio), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('fonte dobrada nao estoura painel, busca, grade e carrossel',
      (tester) async {
    _tela(tester, const Size(360, 844));
    await tester.pumpWidget(_app(
      SingleChildScrollView(
        child: Column(children: [
          const PainelHeroVacatio(titulo: 'Biblioteca Jurídica'),
          const BuscaVacatio(),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: GradeDiaADia(),
          ),
          FerramentasCarrosselVacatio(onAbrir: (_) {}),
        ]),
      ),
      reduzir: true,
      escalaFonte: 2,
    ));
    await tester.pump();
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
      'Vade Comentado igual as Aulas em tamanho posicao e descricao',
      (tester) async {
    _tela(tester, const Size(390, 844));
    // Dentro da rolagem, igual ao aplicativo real: solto no
    // Scaffold o painel esticava a tela toda e o titulo descia
    // sozinho, escondendo o erro do print com o titulo no topo.
    await tester.pumpWidget(_app(
      const SingleChildScrollView(
        child: PainelHeroVacatio(capaVadeMecum: true),
      ),
      reduzir: true,
    ));
    await tester.pump();

    final primeira = tester.widget<Text>(
        find.byKey(const Key('vade-titulo-primeira-linha')));
    final segunda = tester.widget<Text>(
        find.byKey(const Key('vade-titulo-segunda-linha')));
    final descricao =
        tester.widget<Text>(find.byKey(const Key('vade-titulo-descricao')));
    expect(primeira.data, 'Vade');
    expect(segunda.data, 'Comentado');
    expect(find.text('Vade Mecum'), findsNothing);
    expect(primeira.style?.fontFamily, 'PlayfairDisplay');
    expect(primeira.style?.fontSize, 28);
    expect(primeira.style?.fontWeight, FontWeight.w400);
    expect(primeira.style?.fontStyle, isNot(FontStyle.italic));
    expect(primeira.style?.color, Colors.white);
    expect(segunda.style?.fontFamily, 'PlayfairDisplay');
    expect(segunda.style?.fontSize, 30);
    expect(segunda.style?.fontWeight, FontWeight.w400);
    expect(segunda.style?.fontStyle, FontStyle.italic);
    // Mesmo verde do icone CF/88 do Dia a Dia, nunca outro verde.
    expect(segunda.style?.color, const Color(0xFF10B981));
    expect(itensDiaADia.first.cor, const Color(0xFF10B981));
    expect(descricao.data, 'As leis, artigo por artigo.');
    expect(descricao.style?.fontSize, 12.5);
    // Sem icone Desktop e sem coracao no painel do Vade, so o sino:
    // Favoritos virou funcao da fileira abaixo da busca.
    expect(find.byIcon(Icons.monitor_outlined), findsNothing);
    expect(find.byIcon(Icons.notifications_none), findsOneWidget);
    expect(find.byIcon(Icons.favorite_border), findsNothing);

    final painel = tester.getRect(find.byType(PainelHeroVacatio));
    final blocoDescricao =
        tester.getRect(find.byKey(const Key('vade-titulo-descricao')));
    // Altura fechada igual as Aulas e titulo ancorado embaixo,
    // ordem de Mason em 2026-12-20, nunca nascendo no topo.
    expect(painel.height, 250);
    expect(painel.bottom - blocoDescricao.bottom, closeTo(24, 1));
    expect(blocoDescricao.left - painel.left, closeTo(16, 1));
    expect(tester.getTopLeft(find.text('Vade')).dx - painel.left,
        closeTo(16, 1));
    expect(tester.getTopLeft(find.text('Vade')).dy,
        greaterThan(painel.top + painel.height / 2));
    expect(tester.getTopLeft(find.text('Comentado')).dy,
        greaterThan(tester.getTopLeft(find.text('Vade')).dy));
    expect(blocoDescricao.top,
        greaterThan(tester.getTopLeft(find.text('Comentado')).dy));
    expect(tester.takeException(), isNull);
    // Regra 678: Desktop fora do painel tambem fora do Vade,
    // como no Inicio, sino intacto.
    await tester.pumpWidget(_app(
      const PainelHeroVacatio(mostrarLogo: true),
      reduzir: true,
    ));
    await tester.pump();
    expect(find.byIcon(Icons.monitor_outlined), findsNothing);
    expect(find.byIcon(Icons.notifications_none), findsOneWidget);
    // Juridicos elegante em Cormorant Garamond, regra 440.
    final juridicos = tester.widget<Text>(
        find.byKey(const Key('marca-juridicos')));
    expect(juridicos.data, 'Jurídicos');
    expect(juridicos.style?.fontFamily, 'CormorantGaramond');
    expect(juridicos.style?.fontStyle, FontStyle.italic);
    expect(juridicos.style?.fontWeight, FontWeight.w600);
    expect(juridicos.style?.fontSize, 31);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('onda da Biblioteca nos paineis Inicio e Vade na cor da capa',
      (tester) async {
    _tela(tester, const Size(390, 844));
    // Inicio: onda vermelha igual a da Biblioteca, na base.
    await tester.pumpWidget(_app(
      const PainelHeroVacatio(mostrarLogo: true),
      reduzir: true,
    ));
    await tester.pump();
    final ondaInicio = tester.widget<OndaPainelVacatio>(
        find.byKey(const Key('painel-onda-inicio')));
    expect(ondaInicio.cor, corPrincipalVacatio);
    expect(ondaInicio.corClara, const Color(0xFFFF4D6D));
    final painelInicio = tester.getRect(find.byType(PainelHeroVacatio));
    final ondaInicioRect =
        tester.getRect(find.byKey(const Key('painel-onda-inicio')));
    expect(ondaInicioRect.height, 46);
    expect(ondaInicioRect.bottom, painelInicio.bottom);
    expect(ondaInicioRect.width, painelInicio.width);
    // Vade: mesma onda, verde do CF/88 combinando com a capa.
    await tester.pumpWidget(_app(
      const PainelHeroVacatio(capaVadeMecum: true),
      reduzir: true,
    ));
    await tester.pump();
    final ondaVade = tester.widget<OndaPainelVacatio>(
        find.byKey(const Key('painel-onda-vade')));
    expect(ondaVade.cor, const Color(0xFF10B981));
    expect(find.byKey(const Key('painel-onda-inicio')), findsNothing);
    final painelVade = tester.getRect(find.byType(PainelHeroVacatio));
    expect(
        tester.getRect(find.byKey(const Key('painel-onda-vade'))).bottom,
        painelVade.bottom);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Vade tem Favoritos Em Alta Recentes e Radar abaixo da busca',
      (tester) async {
    _tela(tester, const Size(360, 844));
    final tocados = <String>[];
    await tester.pumpWidget(_app(
      AcoesVadeMecumVacatio(
        onFavoritos: () => tocados.add('favoritos'),
        onEmAlta: () => tocados.add('em-alta'),
        onRecentes: () => tocados.add('recentes'),
        onRadar: () => tocados.add('radar'),
      ),
      reduzir: true,
      escalaFonte: 1.3,
    ));
    await tester.pump();
    for (final rotulo in ['Favoritos', 'Em Alta', 'Recentes', 'Radar']) {
      expect(find.text(rotulo), findsOneWidget);
      expect(tester.widget<Text>(find.text(rotulo)).style?.fontWeight,
          FontWeight.w400,
          reason: 'titulo de funcao do Vade sem negrito');
      await tester.tap(find.text(rotulo));
      await tester.pump();
    }
    expect(tocados, ['favoritos', 'em-alta', 'recentes', 'radar']);
    expect(find.byIcon(Icons.bookmark_border), findsOneWidget);
    expect(find.byIcon(Icons.local_fire_department_outlined), findsOneWidget);
    expect(find.byIcon(Icons.history), findsOneWidget);
    expect(find.byIcon(Icons.radar_outlined), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Vade usa verde do CF/88 na busca e nos risquinhos',
      (tester) async {
    _tela(tester, const Size(390, 844));
    await tester.pumpWidget(_app(
      const Column(children: [
        BuscaVacatio(corDestaque: Color(0xFF10B981)),
        TituloSecaoVacatio('Dia a Dia',
            corRisquinho: Color(0xFF10B981)),
        TituloSecaoVacatio('Explorar Catálogo',
            corRisquinho: Color(0xFF10B981)),
        TituloSecaoVacatio('Áreas do Direito',
            corRisquinho: Color(0xFF10B981)),
      ]),
      reduzir: true,
    ));
    await tester.pump();
    Color corContainer(Key chave) => (tester
            .widget<Container>(find.byKey(chave))
            .decoration! as BoxDecoration)
        .color!;
    expect(corContainer(const Key('busca-vacatio-circulo')),
        const Color(0xFF10B981));
    expect(corContainer(const Key('busca-vacatio-pilula-preta')),
        const Color(0xFF0A0A0C),
        reason: 'fundo preto nas cinco abas do rodape, correcao de Mason');
    // Pilula com 62: minimo de 60 do token, mas o circulo de
    // 42 com respiro de 10 em cima e embaixo fecha em 62.
    expect(tester.getSize(find.byKey(const Key('busca-vacatio-pilula-preta'))).height,
        62);
    final risquinhos = tester
        .widgetList<Container>(
            find.byKey(const Key('titulo-secao-risquinho')))
        .toList();
    expect(risquinhos, hasLength(3));
    for (final risquinho in risquinhos) {
      expect((risquinho.decoration! as BoxDecoration).color,
          const Color(0xFF10B981));
    }
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
