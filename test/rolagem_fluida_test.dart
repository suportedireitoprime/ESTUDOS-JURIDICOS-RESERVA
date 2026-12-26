import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:estudos_juridicos_flutter/rolagem_fluida.dart';
import 'package:estudos_juridicos_flutter/design_vacatio.dart'
    show SomenteVisivelEstudos;
import 'package:estudos_juridicos_flutter/transicoes_pagina.dart';

void main() {
  testWidgets('desktop roda desliza suave e fisica sem barra', (tester) async {
    tester.view.physicalSize = const Size(1366, 768);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final controle = ControleRolagemFluida()..desktop = true;
    await tester.pumpWidget(MaterialApp(
      scrollBehavior: const ComportamentoRolagemVacatio(),
      home: Scaffold(
        body: ListView.builder(
          controller: controle,
          itemCount: 100,
          itemBuilder: (_, i) => SizedBox(height: 80, child: Text('item $i')),
        ),
      ),
    ));
    final contexto = tester.element(find.byType(ListView));
    // Build 155, fim do elastico: pagina e lista comum param no
    // limite, sem voltar como borracha.
    expect(
      const ComportamentoRolagemVacatio().getScrollPhysics(contexto),
      isA<ClampingScrollPhysics>(),
    );
    expect(find.byType(Scrollbar), findsNothing);
    controle.positions.single.pointerScroll(240);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    final meio = controle.offset;
    expect(meio, greaterThan(0));
    expect(meio, lessThan(240));
    await tester.pumpAndSettle();
    expect(controle.offset, closeTo(240, .5));
    expect(tester.takeException(), isNull);
  });

  // Ordem de Mason: todo carrossel fluido igual Ferramentas,
  // sem excecao, com a fisica unica rapida declarada no proprio
  // carrossel. Pagina comum segue sem elastico desde a build 155.
  testWidgets('celular carrossel usa fisica unica rapida', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final controle = ScrollController();
    addTearDown(controle.dispose);
    await tester.pumpWidget(MaterialApp(
      scrollBehavior: const ComportamentoRolagemVacatio(),
      home: Scaffold(
        body: SizedBox(
          height: 160,
          child: ListView.separated(
            controller: controle,
            physics: fisicaCarrosselEstudos,
            scrollDirection: Axis.horizontal,
            scrollCacheExtent:
                const ScrollCacheExtent.pixels(cacheCarrosselEstudos),
            itemCount: 30,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (_, i) =>
                SizedBox(width: 132, child: Text('card $i')),
          ),
        ),
      ),
    ));
    final contexto = tester.element(find.byType(ListView));
    // Global sem elastico, carrossel com a fisica unica rapida.
    expect(
      const ComportamentoRolagemVacatio().getScrollPhysics(contexto),
      isA<ClampingScrollPhysics>(),
    );
    final lista = tester.widget<ListView>(find.byType(ListView));
    expect(lista.physics, same(fisicaCarrosselEstudos));
    expect(fisicaCarrosselEstudos, isA<BouncingScrollPhysics>());
    expect(fisicaCarrosselEstudos.decelerationRate,
        ScrollDecelerationRate.fast);
    await tester.fling(find.byType(ListView), const Offset(-300, 0), 1200);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    expect(controle.offset, greaterThan(0));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('celular roda continua direta', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final controle = ControleRolagemFluida();
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: ListView.builder(
          controller: controle,
          itemCount: 100,
          itemBuilder: (_, i) => SizedBox(height: 80, child: Text('item $i')),
        ),
      ),
    ));
    controle.positions.single.pointerScroll(240);
    await tester.pump();
    expect(controle.offset, closeTo(240, .5));
  });

  // Regra de Mason: troca de pagina comeca no topo e voltar para
  // pagina comum tambem. So lista de artigos e de livros guarda
  // o meio ao retornar do detalhe.
  Widget pagina(
    Map<String, ScrollController> controles,
    String nome, {
    void Function(BuildContext)? acao,
    String rotulo = 'abrir',
  }) =>
      Builder(
        builder: (context) {
          controles[nome] = PrimaryScrollController.of(context);
          return Scaffold(
            body: Stack(children: [
              ListView.builder(
                itemCount: 60,
                itemBuilder: (_, i) =>
                    SizedBox(height: 80, child: Text('$nome $i')),
              ),
              if (acao != null)
                Positioned(
                  top: 8,
                  right: 8,
                  child: ElevatedButton(
                    onPressed: () => acao(context),
                    child: Text(rotulo),
                  ),
                ),
            ]),
          );
        },
      );

  ThemeData tema() => ThemeData(
        pageTransitionsTheme: const PageTransitionsTheme(builders: {
          TargetPlatform.android: TransicaoPaginaPadraoEstudos(),
        }),
      );

  testWidgets('pagina nova comeca no topo e voltar recomeca no topo',
      (tester) async {
    final controles = <String, ScrollController>{};
    await tester.pumpWidget(MaterialApp(
      theme: tema(),
      home: pagina(
        controles,
        'Inicio',
        acao: (context) => Navigator.push(
          context,
          MaterialPageRoute<void>(
            builder: (_) => pagina(
              controles,
              'Destino',
              rotulo: 'voltar',
              acao: (contextoDestino) => Navigator.pop(contextoDestino),
            ),
          ),
        ),
      ),
    ));
    controles['Inicio']!.jumpTo(600);
    await tester.pump();
    expect(controles['Inicio']!.offset, 600);

    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    expect(controles['Destino']!.offset, 0);

    controles['Destino']!.jumpTo(500);
    await tester.pump();
    await tester.tap(find.text('voltar'));
    // Primeiro quadro da volta, correcao de Mason em
    // 2026-12-21: o Inicio ja nasce no topo, sem aparecer no
    // meio e pular depois que a transicao assenta.
    await tester.pump();
    expect(controles['Inicio']!.offset, 0,
        reason: 'Inicio no meio no primeiro quadro da volta');
    await tester.pumpAndSettle();
    expect(controles['Inicio']!.offset, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('lista de livros preserva o meio ao voltar do detalhe',
      (tester) async {
    final controles = <String, ScrollController>{};
    await tester.pumpWidget(MaterialApp(
      theme: tema(),
      home: RolagemPaginaEstudos(
        preservarAoVoltar: true,
        child: pagina(
          controles,
          'Livros',
          acao: (context) => Navigator.push(
            context,
            MaterialPageRoute<void>(
              builder: (_) => pagina(
                controles,
                'Detalhe',
                rotulo: 'voltar',
                acao: (contextoDetalhe) =>
                    Navigator.pop(contextoDetalhe),
              ),
            ),
          ),
        ),
      ),
    ));
    controles['Livros']!.jumpTo(600);
    await tester.pump();
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    expect(controles['Detalhe']!.offset, 0);
    await tester.tap(find.text('voltar'));
    await tester.pumpAndSettle();
    expect(controles['Livros']!.offset, 600);
    expect(tester.takeException(), isNull);
  });

  // Regra global de Mason em 2026-12-19, print de Filmes
  // Juridicos: voltar entrega o Inicio no topo, nunca no meio.
  // No desktop a lista sem controller nao gruda no controle
  // herdado, entao a trava roda como Windows, igual ao preview
  // do PC, e rola a lista de verdade, sem controller capturado.
  testWidgets(
      'desktop voltar entrega no topo e barra flutuante desce ao rolar',
      (tester) async {
    tester.view.physicalSize = const Size(1366, 768);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    Widget lista(String nome, {VoidCallback? acao, String rotulo = 'abrir'}) =>
        Scaffold(
          body: Stack(children: [
            // Filmes tem painel e busca no topo: marca que
            // libera a barra flutuante ao rolar.
            const MarcaBarraFlutuanteEstudos.buscaOuPainelImagem(),
            ListView.builder(
              key: Key('lista-$nome'),
              itemCount: 60,
              itemBuilder: (_, i) =>
                  SizedBox(height: 80, child: Text('$nome $i')),
            ),
            if (acao != null)
              Positioned(
                top: 8,
                right: 8,
                child: Builder(
                  builder: (context) => ElevatedButton(
                    onPressed: () => acao(),
                    child: Text(rotulo),
                  ),
                ),
              ),
          ]),
        );

    late BuildContext contextoInicio;
    await tester.pumpWidget(MaterialApp(
      theme: ThemeData(
        platform: TargetPlatform.windows,
        pageTransitionsTheme: const PageTransitionsTheme(builders: {
          TargetPlatform.windows: TransicaoPaginaPadraoEstudos(),
        }),
      ),
      home: Builder(builder: (context) {
        contextoInicio = context;
        return lista('Inicio',
            acao: () => Navigator.push(
                  contextoInicio,
                  MaterialPageRoute<void>(
                    // Rolagem aninhada de proposito, igual a tela que
                    // declara a propria: a barra flutuante e uma so.
                    builder: (_) => RolagemPaginaEstudos(
                      child: lista('Filmes'),
                    ),
                  ),
                ));
      }),
    ));

    ScrollPosition posicaoDe(String nome) => tester
        .state<ScrollableState>(find
            .descendant(
                of: find.byKey(Key('lista-$nome')),
                matching: find.byType(Scrollable))
            .first)
        .position;

    // Inicio rolado ate o meio, igual a pessoa descendo a tela
    // antes de abrir Filmes pelo carrossel de Ferramentas.
    posicaoDe('Inicio').jumpTo(600);
    await tester.pump();
    expect(posicaoDe('Inicio').pixels, 600);
    // Raiz nao tem para onde voltar, barra flutuante escondida.
    expect(find.byKey(const Key('voltar-flutuante-global')), findsNothing);

    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    expect(posicaoDe('Filmes').pixels, 0);
    expect(find.byKey(const Key('voltar-flutuante-global')), findsNothing);

    // Rolou Filmes: a barra desce do topo com Voltar e Pesquisar
    // juntos, uma so mesmo com rolagem aninhada.
    // Quadro a quadro ate a barra assentar: pump unico de 300ms
    // nao avanca o deslize dela e o toque em Pesquisar acertava
    // o vazio acima da tela, sem subir a lista.
    Future<void> assentarBarra() async {
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    posicaoDe('Filmes').jumpTo(600);
    await assentarBarra();
    expect(find.byKey(const Key('barra-voltar-pesquisa-flutuante')),
        findsOneWidget);
    expect(find.byKey(const Key('voltar-flutuante-global')), findsOneWidget);
    expect(
        find.byKey(const Key('pesquisa-flutuante-global')), findsOneWidget);

    // Pesquisar sobe para a barra de pesquisa no topo e a barra
    // flutuante some de novo.
    await tester.tap(find.byKey(const Key('pesquisa-flutuante-global')));
    // Subida animada de 320ms quadro a quadro: pumpAndSettle
    // voltava antes de a animacao andar quando o ticker estava
    // segurado e a lista ficava nos 600 (build 162.4).
    await tester.pump();
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(posicaoDe('Filmes').pixels, closeTo(0, .5));
    expect(find.byKey(const Key('voltar-flutuante-global')), findsNothing);

    // Rolou de novo e voltou pela barra flutuante, sem subir a
    // tela atras do botao do painel: o Inicio nasce no topo.
    posicaoDe('Filmes').jumpTo(600);
    await assentarBarra();
    await tester.tap(find.byKey(const Key('voltar-flutuante-global')));
    await tester.pumpAndSettle();
    // O voltar ao topo agenda um post-frame no fim da transicao:
    // um quadro a mais para ele rodar antes de conferir.
    await tester.pump();
    await tester.pump();
    expect(find.byKey(const Key('lista-Inicio')), findsOneWidget);
    expect(posicaoDe('Inicio').pixels, 0);
    expect(tester.takeException(), isNull);
  });

  // Correcao de Mason em 2026-12-19, print das Funcoes Admin:
  // cabecalho fixo com voltar proprio nunca ganha a barra
  // flutuante, e pagina sem busca nem painel com imagem tambem
  // nao. So busca ou painel com imagem libera.
  testWidgets('barra flutuante so com busca ou painel, nunca com '
      'cabecalho fixo', (tester) async {
    Widget paginaCom(MarcaBarraFlutuanteEstudos? marca) => Scaffold(
          body: Stack(children: [
            if (marca != null) marca,
            ListView.builder(
              itemCount: 60,
              itemBuilder: (_, i) =>
                  SizedBox(height: 80, child: Text('item $i')),
            ),
          ]),
        );

    Future<void> abrirERolar(MarcaBarraFlutuanteEstudos? marca) async {
      late BuildContext contexto;
      // UniqueKey: sem ela o pumpWidget reaproveita o Navigator
      // da rodada anterior, com a pagina empurrada ainda por
      // cima, e o botao abrir some da arvore visivel.
      await tester.pumpWidget(MaterialApp(
        key: UniqueKey(),
        theme: ThemeData(
          pageTransitionsTheme: const PageTransitionsTheme(builders: {
            TargetPlatform.android: TransicaoPaginaPadraoEstudos(),
          }),
        ),
        home: Builder(builder: (context) {
          contexto = context;
          return Scaffold(
            body: ElevatedButton(
              onPressed: () => Navigator.push(
                contexto,
                MaterialPageRoute<void>(
                    builder: (_) => paginaCom(marca)),
              ),
              child: const Text('abrir'),
            ),
          );
        }),
      ));
      await tester.tap(find.text('abrir'));
      await tester.pumpAndSettle();
      tester
          .state<ScrollableState>(find.byType(Scrollable).last)
          .position
          .jumpTo(600);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
    }

    // Cabecalho fixo, igual as Funcoes Admin: sem barra.
    await abrirERolar(
        const MarcaBarraFlutuanteEstudos.cabecalhoFixo());
    expect(find.byKey(const Key('barra-voltar-pesquisa-flutuante')),
        findsNothing);
    expect(tester.takeException(), isNull);

    // Sem marca nenhuma, sem busca e sem painel: sem barra.
    await abrirERolar(null);
    expect(find.byKey(const Key('barra-voltar-pesquisa-flutuante')),
        findsNothing);
    expect(tester.takeException(), isNull);

    // Com busca ou painel com imagem: barra desce ao rolar.
    await abrirERolar(
        const MarcaBarraFlutuanteEstudos.buscaOuPainelImagem());
    expect(find.byKey(const Key('barra-voltar-pesquisa-flutuante')),
        findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  // Regressao 2026-12-23, Galaxy: assertion _dependents.isEmpty
  // e tela vermelha na abertura. Pratique e Aprenda reutilizavam
  // a mesma instancia de card nas copias do carrossel infinito,
  // repetindo as chaves internas. Cada copia nasce construida
  // com sufixo proprio e a chave canonica aparece uma vez so.
  testWidgets('carrossel infinito copia com chave unica sem assertion',
      (tester) async {
    tester.view.physicalSize = const Size(392, 872);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    Widget Function(String) card(String nome) => (String sufixo) => Material(
          color: Colors.transparent,
          child: InkWell(
            key: Key('$nome$sufixo'),
            onTap: () {},
            child: MediaQuery.withClampedTextScaling(
              minScaleFactor: 1,
              maxScaleFactor: 1.3,
              child: Text(nome, key: Key('$nome-descricao$sufixo')),
            ),
          ),
        );
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: CarrosselAutomaticoInicioEstudos(
          chaveLista: const Key('carrossel-teste-copias'),
          foco: CarrosselInicioEstudos.pratique,
          construtores: [card('um'), card('dois'), card('tres')],
          larguraCard: 128,
          larguraTotal: 392,
          alturaCard: 106,
          respiro: 14,
          destaqueCentral: true,
        ),
      ),
    ));
    await tester.pump();
    expect(tester.takeException(), isNull);
    // Base 810: canonicas uma vez, copias com sufixo ao redor.
    expect(find.byKey(const Key('um')), findsOneWidget);
    expect(find.byKey(const Key('dois')), findsOneWidget);
    // O terceiro card canonico nasce no cache do carrossel,
    // fora do viewport centralizado: existe uma vez so na
    // arvore, mas o finder comum so ve o que esta em cena.
    expect(find.byKey(const Key('tres'), skipOffstage: false),
        findsOneWidget);
    // A copia a esquerda da base 810 e o terceiro card: 809 % 3 = 2.
    expect(find.byKey(const Key('tres-copia-809')), findsOneWidget);
    // Abertura centralizada, ordem de Mason em 2026-12-23:
    // card da base no meio da tela, com zoom central nele.
    expect(
        tester.getCenter(find.byKey(const Key('um'))).dx, closeTo(196, 1));
    final zoom = tester.widget<Transform>(
        find.byKey(const Key('carrossel-zoom-central-810')));
    expect(zoom.transform.storage[0], closeTo(1.06, .001));
    // So o card central anima, regra 419: vizinho e copia do
    // cache com TickerMode desligado, um ligado so no carrossel.
    bool anima(int i) => tester
        .widget<TickerMode>(
            find.byKey(Key('carrossel-central-animacao-$i'),
                skipOffstage: false))
        .enabled;
    expect(anima(810), isTrue);
    expect(anima(809), isFalse);
    expect(anima(811), isFalse);
    expect([808, 809, 810, 811, 812].where(anima).length, 1);
    // Regra 422: card isolado em fronteira de repintura, zoom
    // e transparencia compoem sem repintar o conteudo ao rolar.
    expect(
        find.byKey(const Key('carrossel-card-isolado-810'),
            skipOffstage: false),
        findsOneWidget);
    // Rolar varias voltas nao pode disparar a assertion.
    await tester.fling(
        find.byKey(const Key('carrossel-teste-copias')),
        const Offset(-600, 0),
        1600);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.fling(
        find.byKey(const Key('carrossel-teste-copias')),
        const Offset(600, 0),
        1600);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('botao voltar ao topo aparece ao rolar e sobe', (tester) async {
    final controle = ScrollController();
    addTearDown(controle.dispose);
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Stack(children: [
          ListView.builder(
            controller: controle,
            itemCount: 100,
            itemBuilder: (_, i) => SizedBox(height: 80, child: Text('item $i')),
          ),
          BotaoVoltarTopoEstudos(
            rolagem: controle,
            cor: Colors.red,
            chaveBotao: const Key('voltar-topo-teste'),
          ),
        ]),
      ),
    ));
    expect(find.byKey(const Key('voltar-topo-teste')), findsOneWidget);
    controle.jumpTo(900);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('voltar-topo-teste')));
    await tester.pumpAndSettle();
    expect(controle.offset, closeTo(0, .5));
  });

  testWidgets('voltar e pesquisar flutuantes aparecem ao descer',
      (tester) async {
    final controle = ScrollController();
    final foco = FocusNode();
    addTearDown(controle.dispose);
    addTearDown(foco.dispose);
    var voltas = 0;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Stack(children: [
          ListView(
            controller: controle,
            children: [
              TextField(focusNode: foco),
              for (var i = 0; i < 40; i++)
                SizedBox(height: 80, child: Text('item $i')),
            ],
          ),
          AcoesFlutuantesVoltarPesquisarEstudos(
            rolagem: controle,
            cor: Colors.red,
            placeholder: 'Buscar tema',
            chavePrefixo: 'teste',
            onVoltar: () => voltas++,
            onPesquisar: () => subirEFocarBuscaEstudos(controle, foco),
          ),
        ]),
      ),
    ));
    final pesquisar = find.byKey(const Key('teste-pesquisar-flutuante'));
    expect(tester.widget<IgnorePointer>(
      find.ancestor(of: pesquisar, matching: find.byType(IgnorePointer)).first,
    ).ignoring, isTrue);
    controle.jumpTo(700);
    await tester.pumpAndSettle();
    expect(tester.widget<IgnorePointer>(
      find.ancestor(of: pesquisar, matching: find.byType(IgnorePointer)).first,
    ).ignoring, isFalse);
    await tester.tap(find.byKey(const Key('teste-voltar-flutuante')));
    expect(voltas, 1);
    await tester.tap(pesquisar);
    await tester.pumpAndSettle();
    expect(controle.offset, closeTo(0, .5));
    expect(foco.hasFocus, isTrue);
  });

  // Regra 421, ordem de Mason em 2026-12-23: animacao do
  // Inicio so com a pessoa no Inicio. Aba vizinha desliga o
  // TickerMode de cima e o aviso de visivel tem que ser falso,
  // mesmo com o retangulo ainda sobre a tela no Offstage.
  testWidgets('aba vizinha aviso visivel falso zero animacao',
      (tester) async {
    final avisos = <bool>[];
    Widget tela(bool tickerLigado) => MaterialApp(
          home: Scaffold(
            body: TickerMode(
              enabled: tickerLigado,
              child: SomenteVisivelEstudos(
                aoMudar: avisos.add,
                child: const SizedBox(width: 100, height: 100),
              ),
            ),
          ),
        );
    await tester.pumpWidget(tela(true));
    await tester.pump();
    await tester.pump();
    expect(avisos.last, isTrue);
    await tester.pumpWidget(tela(false));
    await tester.pump();
    await tester.pump();
    expect(avisos.last, isFalse,
        reason: 'aba vizinha nao pode avisar visivel');
    await tester.pumpWidget(tela(true));
    await tester.pump();
    await tester.pump();
    expect(avisos.last, isTrue, reason: 'voltar ao Inicio retoma');
  });

  // Auditoria area 4: trecho que ja nasce abaixo da dobra
  // recebe o aviso falso inicial. Sem ele, dono que nasce
  // achando que esta na tela repetia a animacao fora da tela
  // ate entrar e sair uma vez.
  testWidgets('abaixo da dobra aviso falso inicial', (tester) async {
    final avisos = <bool>[];
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: Column(children: [
            const SizedBox(height: 2000),
            SomenteVisivelEstudos(
              aoMudar: avisos.add,
              child: const SizedBox(width: 100, height: 100),
            ),
          ]),
        ),
      ),
    ));
    await tester.pump();
    await tester.pump();
    expect(avisos, isNotEmpty,
        reason: 'dono nao recebeu o aviso inicial');
    expect(avisos.last, isFalse,
        reason: 'abaixo da dobra nao pode animar');
  });

  // Regra 419 em Ferramentas era so o central flutuando.
  // Regra 584 substituiu: cena e icone parados na pose pronta
  // de 0,55, sem flutuar nem balancar, em todos os cards.
  test('ferramentas so card central flutua', () {
    final fonte =
        File('lib/ferramentas_carrossel.dart').readAsStringSync();
    expect(fonte, contains('const faseIcone = .55;'));
    expect(fonte, contains('const sobe = 0.0;'));
    expect(fonte, isNot(contains('math.sin(math.pi * faseIcone)')));
  });

  // Regra 421: folha por cima para o autoavanco do carrossel
  // do Inicio e fechar retoma sem salto.
  testWidgets('folha por cima para autoavanco do carrossel',
      (tester) async {
    tester.view.physicalSize = const Size(392, 872);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Column(children: [
          Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => showModalBottomSheet<void>(
                context: context,
                builder: (_) => const SizedBox(
                    height: 200, child: Text('folha')),
              ),
              child: const Text('abrir folha'),
            ),
          ),
          CarrosselAutomaticoInicioEstudos(
            chaveLista: const Key('carrossel-teste-folha'),
            foco: CarrosselInicioEstudos.pratique,
            construtores: [
              for (var i = 0; i < 4; i++)
                (String sufixo) => Text('card $i$sufixo'),
            ],
            larguraCard: 128,
            larguraTotal: 392,
            alturaCard: 106,
            respiro: 14,
            destaqueCentral: true,
          ),
        ]),
      ),
    ));
    await tester.pump();
    double offset() => tester
        .state<ScrollableState>(find
            .descendant(
                of: find.byKey(const Key('carrossel-teste-folha')),
                matching: find.byType(Scrollable))
            .first)
        .position
        .pixels;
    final antes = offset();
    await tester.tap(find.text('abrir folha'));
    await tester.pumpAndSettle();
    // Dois ciclos de autoavanco atras da folha: nada anda.
    await tester.pump(const Duration(seconds: 9));
    await tester.pump();
    expect(offset(), antes,
        reason: 'carrossel avancou atras da folha');
    // Fecha a folha: retoma e avanca um card, sem salto.
    await tester.tapAt(const Offset(196, 100));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(offset(), greaterThan(antes));
    expect(offset() - antes, closeTo(142, 2));
  });
}
