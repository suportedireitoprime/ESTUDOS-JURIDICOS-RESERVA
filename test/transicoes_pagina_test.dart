import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:estudos_juridicos_flutter/biblioteca.dart';
import 'package:estudos_juridicos_flutter/rolagem_fluida.dart';
import 'package:estudos_juridicos_flutter/transicoes_pagina.dart';

void main() {
  testWidgets('pagina solida desliza da direita, sem Hero nem fade',
      (tester) async {
    // A rota e MaterialPageRoute de verdade, sem voo de capa. A
    // pagina nova nasce sem Scaffold de proposito: o fundo solido
    // tem que vir da transicao global, nao de cada tela lembrar.
    final rota = RotaPaginaEstudos<void>(
        builder: (_) => const Center(child: Text('pagina nova')));
    expect(rota, isA<MaterialPageRoute<void>>());
    expect(rota.opaque, isTrue);
    // A duracao so existe com a rota instalada no Navigator: o
    // material_ui le o builder do tema pelo contexto do Navigator
    // e antes do push esse contexto ainda e nulo.

    await tester.pumpWidget(MaterialApp(
      theme: ThemeData(
        scaffoldBackgroundColor: const Color(0xFF0C0F12),
        pageTransitionsTheme: const PageTransitionsTheme(builders: {
          TargetPlatform.android: TransicaoPaginaPadraoEstudos(),
          TargetPlatform.windows: TransicaoPaginaPadraoEstudos(),
        }),
      ),
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => Navigator.push(context, rota),
            child: const Text('abrir'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('abrir'));
    await tester.pump();
    expect(rota.transitionDuration, const Duration(milliseconds: 240));
    expect(
        rota.reverseTransitionDuration, const Duration(milliseconds: 200));
    await tester.pump(const Duration(milliseconds: 120));
    expect(find.text('pagina nova'), findsOneWidget);
    // Deslize horizontal padrao do Flutter, fundo solido do tema
    // atras da pagina inteira e nenhum fade mostrando a anterior
    // atraves da nova.
    expect(
      find.ancestor(
          of: find.text('pagina nova'),
          matching: find.byType(SlideTransition)),
      findsWidgets,
    );
    expect(
      find.ancestor(
        of: find.text('pagina nova'),
        matching: find.byWidgetPredicate(
          (w) => w is ColoredBox && w.color == const Color(0xFF0C0F12),
        ),
      ),
      findsWidgets,
    );
    // Sem fade na pagina que desliza. A barra flutuante de
    // voltar e pesquisar tem fade proprio, fora da pagina, e
    // nao conta: o que nao pode e a pagina nova nascer
    // transparente mostrando a anterior atraves dela.
    expect(
      find.ancestor(
          of: find.text('pagina nova'),
          matching: find.byType(FadeTransition)),
      findsNothing,
    );
    expect(find.byType(Hero), findsNothing);
    await tester.pumpAndSettle();
    expect(find.text('pagina nova'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  // Trava da correcao de Wesley em 2026-12-23: tema global em
  // todas as plataformas, voltar desliza ao contrario e reduzir
  // movimento troca seco sem deslize.
  testWidgets('global desliza volta ao contrario e reduzir e seco',
      (tester) async {
    const tema = PageTransitionsTheme(builders: {
      TargetPlatform.android: TransicaoPaginaPadraoEstudos(),
      TargetPlatform.iOS: TransicaoPaginaPadraoEstudos(),
      TargetPlatform.linux: TransicaoPaginaPadraoEstudos(),
      TargetPlatform.macOS: TransicaoPaginaPadraoEstudos(),
      TargetPlatform.windows: TransicaoPaginaPadraoEstudos(),
      TargetPlatform.fuchsia: TransicaoPaginaPadraoEstudos(),
    });
    expect(tema.builders.length, TargetPlatform.values.length);
    expect(TransicaoPaginaPadraoEstudos.duracaoEntrada,
        const Duration(milliseconds: 240));
    expect(TransicaoPaginaPadraoEstudos.duracaoVolta,
        const Duration(milliseconds: 200));

    Widget app({required bool reduzir}) => MaterialApp(
          theme: ThemeData(pageTransitionsTheme: tema),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(disableAnimations: reduzir),
            child: child!,
          ),
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => Scaffold(
                      body: TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('voltar pagina'),
                      ),
                    ),
                  ),
                ),
                child: const Text('abrir pagina'),
              ),
            ),
          ),
        );

    await tester.pumpWidget(app(reduzir: false));
    await tester.tap(find.text('abrir pagina'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    // Dois SlideTransition empilhados: o de dentro e a pagina
    // coberta, o de fora, ultimo ancestral, e a entrada.
    final entrada = tester.widget<SlideTransition>(find
        .ancestor(
            of: find.text('voltar pagina'),
            matching: find.byType(SlideTransition))
        .last);
    expect(entrada.position.value.dx, greaterThan(0));
    await tester.pumpAndSettle();
    await tester.tap(find.text('voltar pagina'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    final volta = tester.widget<SlideTransition>(find
        .ancestor(
            of: find.text('voltar pagina'),
            matching: find.byType(SlideTransition))
        .last);
    expect(volta.position.value.dx, greaterThan(0));
    await tester.pumpAndSettle();
    expect(find.text('abrir pagina'), findsOneWidget);

    await tester.pumpWidget(app(reduzir: true));
    await tester.tap(find.text('abrir pagina'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('voltar pagina'), findsOneWidget);
    expect(
      find.ancestor(
          of: find.text('voltar pagina'),
          matching: find.byType(SlideTransition)),
      findsNothing,
    );
    expect(tester.takeException(), isNull);
  });

  // Trava da excecao de Mason em 2026-12-19: pagina generica
  // continua sem Hero no teste acima, so a capa de livro da
  // Biblioteca voa com o Hero padrao do Flutter, lista para
  // detalhe e detalhe para leitor, e volta voando.
  testWidgets('so a capa do livro voa lista detalhe e leitor',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    const livro = LivroBiblioteca(
      id: 7,
      titulo: 'Dos Delitos e das Penas',
      colecaoId: 'classicos',
      autor: 'Cesare Beccaria',
      pdf: 'https://exemplo.test/livro.pdf',
      ano: '1764',
      editora: 'Editora Exemplo',
    );
    LivroBiblioteca? livroLeitor;
    Object? tagLeitor;
    final tagCapa = tagHeroCapaBiblioteca('teste-0', livro);
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        backgroundColor: const Color(0xFF0C0F12),
        body: Builder(
          builder: (context) => GestureDetector(
            onTap: () => mostrarDetalheLivro(
              context,
              livro,
              abrirPdf: (_, __) {},
              heroTagCapa: tagCapa,
              abrirPdfLivro: (titulo, url, livroAberto, {heroTagCapa}) {
                livroLeitor = livroAberto;
                tagLeitor = heroTagCapa;
                Navigator.of(context).push(
                  RotaPaginaEstudos(
                    builder: (_) => Scaffold(
                      appBar: AppBar(title: const Text('leitor aberto')),
                      body: SizedBox(
                        width: 28,
                        height: 40,
                        child: CapaHeroBiblioteca(livroAberto,
                            tag: heroTagCapa!, raio: 4),
                      ),
                    ),
                  ),
                );
              },
            ),
            child: SizedBox(
              width: 120,
              height: 180,
              child: CapaLivroBiblioteca(livro, heroTag: tagCapa),
            ),
          ),
        ),
      ),
    ));
    await tester.tap(find.byType(GestureDetector).first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    // No meio do voo existem a capa de origem e a do detalhe
    // com a mesma tag, e nenhuma outra Hero na tela.
    expect(find.byType(Hero), findsNWidgets(2));
    await tester.pumpAndSettle();
    // Consulta adiada da apresentacao do livro, 1100 ms.
    await tester.pump(const Duration(milliseconds: 1200));
    expect(find.text('Ler agora'), findsOneWidget);
    expect(find.byKey(const ValueKey('fechar-folha-livro')), findsOneWidget);
    expect(find.byType(Hero), findsOneWidget);

    await tester.tap(find.text('Ler agora'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    expect(find.byType(Hero), findsNWidgets(2));
    await tester.pumpAndSettle();
    expect(livroLeitor, livro);
    expect(tagLeitor, tagCapa);
    expect(find.text('leitor aberto'), findsOneWidget);
    // Detalhe continua embaixo do leitor, fora da tela, para a
    // capa voar de volta ao voltar.
    expect(find.text('Ler agora'), findsNothing);
    expect(find.byType(Hero), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Ler agora'), findsOneWidget);
    expect(find.byType(Hero), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('abas deslizam da direita para a esquerda e preservam estado',
      (tester) async {
    Widget montar(int aba, {bool reduzir = false}) => MaterialApp(
          builder: reduzir
              ? (context, child) => MediaQuery(
                    data: MediaQuery.of(context)
                        .copyWith(disableAnimations: true),
                    child: child!,
                  )
              : null,
          home: Scaffold(
            body: TransicaoAbasEstudos(
              index: aba,
              children: const [
                _AbaContador('Inicio'),
                Text('Vade Mecum'),
                Text('Praticar'),
                _AbaContador('Biblioteca'),
                Text('Chat'),
              ],
            ),
          ),
        );
    double deslocamento(String texto) => tester
        .widget<FractionalTranslation>(find
            .ancestor(
                of: find.text(texto),
                matching: find.byType(FractionalTranslation))
            .first)
        .translation
        .dx;
    double opacidade(String texto) => tester
        .widget<Opacity>(find
            .ancestor(of: find.text(texto), matching: find.byType(Opacity))
            .first)
        .opacity;
    // Ordem de pintura do Stack das abas: o ultimo filho e o de
    // cima. A aba escolhida tem que ser sempre esse ultimo,
    // inclusive voltando para indice menor, senao a pagina nova
    // entra por baixo da anterior, erro de Mason em 2026-12-19.
    List<Object?> ordemPintura() => tester
        .widget<Stack>(find.byType(Stack).first)
        .children
        .map((w) => (w.key as ValueKey<String>?)?.value)
        .toList();

    await tester.pumpWidget(montar(0));
    await tester.tap(find.text('Inicio 0'));
    await tester.pump();
    expect(find.text('Inicio 1'), findsOneWidget);

    // Para frente no rodape: Biblioteca entra da direita e o
    // Inicio recua para a esquerda.
    await tester.pumpWidget(montar(3));
    // 30 ms: ainda entrando da direita, sem passar do ponto
    // final nem balancar, regra 585.
    await tester.pump(const Duration(milliseconds: 30));
    expect(deslocamento('Biblioteca 0'), greaterThan(0));
    expect(deslocamento('Inicio 1'), lessThan(0));
    // Solida, sem fade: as duas abas em opacidade cheia durante a
    // troca, a nova cobrindo a anterior pelo deslize.
    expect(opacidade('Biblioteca 0'), 1);
    expect(opacidade('Inicio 1'), 1);
    expect(ordemPintura().last, 'aba-posicao-3');
    expect(ordemPintura().indexOf('aba-posicao-3'),
        greaterThan(ordemPintura().indexOf('aba-posicao-0')));
    await tester.pumpAndSettle();
    expect(find.text('Biblioteca 0'), findsOneWidget);
    expect(find.text('Inicio 1'), findsNothing);

    // Para tras inverte o sentido e entra da esquerda para a
    // direita, regra 585, e o contador continua onde estava.
    await tester.pumpWidget(montar(0));
    await tester.pump(const Duration(milliseconds: 30));
    expect(deslocamento('Inicio 1'), lessThan(0));
    expect(deslocamento('Biblioteca 0'), greaterThan(0));
    // Voltando para indice menor a escolhida continua por cima:
    // ultimo filho do Stack, acima da Biblioteca que esta saindo.
    expect(ordemPintura().last, 'aba-posicao-0');
    expect(ordemPintura().indexOf('aba-posicao-0'),
        greaterThan(ordemPintura().indexOf('aba-posicao-3')));
    await tester.pumpAndSettle();
    expect(find.text('Inicio 1'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Reducao de movimento: troca seca, sem deslocamento.
    await tester.pumpWidget(montar(4, reduzir: true));
    await tester.pump();
    expect(find.text('Chat'), findsOneWidget);
    expect(deslocamento('Chat'), 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('trocar de aba comeca no topo, inclusive Biblioteca',
      (tester) async {
    final controles = <String, ScrollController>{};
    Widget pagina(String nome) => Builder(
          builder: (context) {
            controles[nome] = PrimaryScrollController.of(context);
            return ListView.builder(
              itemCount: 60,
              itemBuilder: (_, i) =>
                  SizedBox(height: 80, child: Text('$nome $i')),
            );
          },
        );
    Widget montar(int aba, {int geracaoTopo = 0}) => MaterialApp(
          home: Scaffold(
            body: TransicaoAbasEstudos(
              index: aba,
              preservarIndices: const {3},
              geracaoTopo: geracaoTopo,
              children: [
                pagina('Inicio'),
                const Text('Vade Mecum'),
                pagina('Aulas'),
                pagina('Biblioteca'),
                const Text('Tutoriais'),
              ],
            ),
          ),
        );

    await tester.pumpWidget(montar(0));
    controles['Inicio']!.jumpTo(600);
    await tester.pump();
    expect(controles['Inicio']!.offset, 600);

    // Volta rapida pelo rodape antes de o deslize terminar,
    // correcao de Mason em 2026-12-21: o Inicio ja entra no
    // topo no primeiro quadro, sem mostrar o meio e pular.
    await tester.pumpWidget(montar(2));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpWidget(montar(0));
    await tester.pump();
    expect(controles['Inicio']!.offset, 0,
        reason: 'Inicio no meio no primeiro quadro da volta rapida');
    await tester.pumpAndSettle();
    controles['Inicio']!.jumpTo(600);
    await tester.pump();

    await tester.pumpWidget(montar(3));
    await tester.pumpAndSettle();
    expect(controles['Biblioteca']!.offset, 0);
    controles['Biblioteca']!.jumpTo(600);
    await tester.pump();

    // Erro de Mason em 2026-12-19: em Aulas no topo, alternar
    // para Biblioteca jogava no meio guardado dela. A aba que
    // saiu agora reseta escondida ao fim do deslize, entao a
    // Biblioteca ja esta no topo antes de ser escolhida de novo.
    await tester.pumpWidget(montar(2));
    await tester.pumpAndSettle();
    expect(controles['Aulas']!.offset, 0);
    expect(controles['Biblioteca']!.offset, 0);
    controles['Aulas']!.jumpTo(600);
    await tester.pump();

    // Ja no primeiro quadro da volta, sem esperar o deslize
    // terminar, Biblioteca entra no topo, nunca no meio.
    await tester.pumpWidget(montar(3));
    await tester.pump();
    expect(controles['Biblioteca']!.offset, 0);
    await tester.pumpAndSettle();
    expect(controles['Aulas']!.offset, 0);

    controles['Biblioteca']!.jumpTo(600);
    await tester.pump();
    await tester.pumpWidget(montar(0));
    await tester.pumpAndSettle();
    expect(controles['Inicio']!.offset, 0);
    expect(controles['Biblioteca']!.offset, 0);

    // Biblioteca so preserva o meio voltando de um livro. Trocar
    // de aba para ela e troca de pagina e comeca no topo.
    await tester.pumpWidget(montar(3));
    await tester.pump();
    expect(controles['Biblioteca']!.offset, 0);
    await tester.pumpAndSettle();
    expect(controles['Biblioteca']!.offset, 0);

    controles['Biblioteca']!.jumpTo(400);
    await tester.pump();
    await tester.pumpWidget(montar(3, geracaoTopo: 1));
    await tester.pumpAndSettle();
    expect(controles['Biblioteca']!.offset, 0);
    expect(tester.takeException(), isNull);
  });

  // Trava do erro de Mason em 2026-12-19 no preview: clique nao
  // abria nada e a tela nao rolava. A aba escolhida ficava com
  // IgnorePointer ligado enquanto _animando fosse verdade, entao
  // animacao que nao completa no preview matava toque e rolagem
  // da tela visivel. A escolhida recebe toque e arrasto ja no
  // meio do deslize, antes dos 420 ms terminarem.
  testWidgets('aba escolhida clica e rola ja durante a troca',
      (tester) async {
    ScrollController? controle;
    var cliques = 0;
    Widget montar(int aba) => MaterialApp(
          home: Scaffold(
            body: TransicaoAbasEstudos(
              index: aba,
              children: [
                const Text('Inicio'),
                Builder(
                  builder: (context) {
                    controle = PrimaryScrollController.of(context);
                    return Column(children: [
                      TextButton(
                        onPressed: () => cliques++,
                        child: const Text('abrir item'),
                      ),
                      Expanded(
                        child: ListView.builder(
                          itemCount: 60,
                          itemBuilder: (_, i) =>
                              SizedBox(height: 80, child: Text('item $i')),
                        ),
                      ),
                    ]);
                  },
                ),
              ],
            ),
          ),
        );

    await tester.pumpWidget(montar(0));
    await tester.pumpWidget(montar(1));
    // Meio do deslize de 240 ms: ainda animando.
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.text('abrir item'));
    await tester.pump();
    expect(cliques, 1,
        reason: 'clique na aba escolhida durante a troca nao chegou');
    await tester.drag(find.text('item 2'), const Offset(0, -300));
    await tester.pump();
    expect(controle!.offset, greaterThan(0),
        reason: 'rolagem da aba escolhida durante a troca nao andou');
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'animacao do destino espera a transicao assentar e rolagem nao duplica',
      (tester) async {
    // Auditoria de todas as rotas em 2026-12-19: brilho, onda,
    // zoom de capa e cascata comecavam no primeiro quadro do
    // deslize. O ticker da pagina nova fica segurado ate ela
    // assentar, e RotaPaginaEstudos tem uma camada so de
    // RolagemPaginaEstudos, nao duas ouvindo a mesma rolagem.
    await tester.pumpWidget(MaterialApp(
      theme: ThemeData(
        pageTransitionsTheme: const PageTransitionsTheme(builders: {
          TargetPlatform.android: TransicaoPaginaPadraoEstudos(),
          TargetPlatform.windows: TransicaoPaginaPadraoEstudos(),
        }),
      ),
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () => Navigator.push(
                context,
                RotaPaginaEstudos<void>(
                    builder: (_) => const _SondaTicker()),
              ),
              child: const Text('abrir destino'),
            ),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('abrir destino'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('ticker desligado'), findsOneWidget,
        reason: 'animacao decorativa comecou durante o deslize');
    // Uma camada so em volta do destino. A rota de baixo tambem
    // tem a dela pelo tema, entao a contagem e so nos ancestrais
    // da pagina empurrada.
    expect(
        find.ancestor(
            of: find.text('ticker desligado'),
            matching: find.byType(RolagemPaginaEstudos)),
        findsOneWidget,
        reason: 'camada de rolagem duplicada na rota');
    await tester.pumpAndSettle();
    expect(find.text('ticker ligado'), findsOneWidget,
        reason: 'animacao decorativa nao ligou depois de assentar');
    expect(tester.takeException(), isNull);
  });
  // Trava regra 585: transicao responsiva sem elastico, 240 ms
  // de entrada e 160 ms de saida, curva sem passar de 1, folha
  // de baixo em 240 e 200 ms, reduzir movimento troca seco.
  testWidgets('responsiva troca conteudo e respeita reduzir',
      (tester) async {
    expect(TransicaoConteudoResponsivaEstudos.curvaEntrada,
        const Cubic(.2, 0, 0, 1));
    expect(TransicaoConteudoResponsivaEstudos.duracao,
        const Duration(milliseconds: 240));
    expect(TransicaoConteudoResponsivaEstudos.duracaoSaida,
        const Duration(milliseconds: 160));
    expect(TransicaoAbasEstudos.duracao,
        const Duration(milliseconds: 240));
    for (var i = 0; i <= 10; i++) {
      expect(
          TransicaoConteudoResponsivaEstudos.curvaEntrada
              .transform(i / 10),
          inInclusiveRange(0, 1));
    }
    Widget app(bool reduzir, int n) => MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(disableAnimations: reduzir),
            child: Scaffold(
              body: TransicaoConteudoResponsivaEstudos(
                child: Text('card $n', key: ValueKey(n)),
              ),
            ),
          ),
        );
    await tester.pumpWidget(app(false, 1));
    await tester.pumpWidget(app(false, 2));
    // Quadro a quadro: curva e opacidade nunca passam de 1.
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      expect(tester.takeException(), isNull,
          reason: 'opacidade estourou no quadro $i');
      for (final fade in tester.widgetList<FadeTransition>(
          find.byType(FadeTransition))) {
        expect(fade.opacity.value, inInclusiveRange(0, 1));
      }
    }
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('card 2'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('card 1'), findsNothing);
    AnimationStyle? estiloFolha;
    await tester.pumpWidget(MaterialApp(
      home: Builder(builder: (context) {
        estiloFolha = estiloFolhaResponsivaEstudos(context);
        return const SizedBox();
      }),
    ));
    expect(estiloFolha!.duration, const Duration(milliseconds: 240));
    expect(estiloFolha!.reverseDuration,
        const Duration(milliseconds: 200));
    expect(estiloFolha!.curve, const Cubic(.2, 0, 0, 1));
    await tester.pumpWidget(app(true, 3));
    await tester.pumpAndSettle();
    expect(find.text('card 3'), findsOneWidget);
    expect(find.text('card 2'), findsNothing);
    expect(tester.takeException(), isNull);
  });

}

class _AbaContador extends StatefulWidget {
  const _AbaContador(this.nome);
  final String nome;
  @override
  State<_AbaContador> createState() => _AbaContadorState();
}

class _AbaContadorState extends State<_AbaContador> {
  int _vezes = 0;
  @override
  Widget build(BuildContext context) => Center(
        child: TextButton(
          onPressed: () => setState(() => _vezes++),
          child: Text('${widget.nome} $_vezes'),
        ),
      );
}

class _SondaTicker extends StatelessWidget {
  const _SondaTicker();
  @override
  Widget build(BuildContext context) => Scaffold(
        body: Center(
          child: Text(TickerMode.valuesOf(context).enabled
              ? 'ticker ligado'
              : 'ticker desligado'),
        ),
      );
}
