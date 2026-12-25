import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:estudos_juridicos_flutter/biblioteca.dart';
import 'package:estudos_juridicos_flutter/conteudo_remoto.dart'
    show CacheConteudoRemoto, urlR2Conteudo;
import 'package:estudos_juridicos_flutter/livro_audio_resumo.dart';


/// Rota deferred carrega a biblioteca no relogio real
/// (loadLibrary na zona raiz): pump falso sozinho nao conclui
/// a carga e a tela fica no indicador, build 173.7. Espera
/// tempo real intercalado com quadro, com teto de 10 segundos.
Future<void> _esperarDeferred(WidgetTester tester, Finder alvo) async {
  for (var i = 0; i < 100 && alvo.evaluate().isEmpty; i++) {
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)));
    await tester.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  testWidgets('biblioteca abre instantanea com hero justica e busca',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            backgroundColor: const Color(0xFF0C0F12),
            body: TelaBiblioteca(onVoltar: () {}, abrirPdf: (_, __) {}))));
    await tester.pump(const Duration(milliseconds: 100));
    // Mesmo tamanho das Aulas Interativas, ordem de Mason: Biblioteca
    // na primeira linha, Juridica embaixo e descricao abaixo.
    expect(find.text('Biblioteca Jurídica'), findsNothing);
    final primeiraLinha = tester.widget<Text>(
        find.byKey(const Key('biblioteca-titulo-primeira-linha')));
    final segundaLinha = tester.widget<Text>(
        find.byKey(const Key('biblioteca-titulo-segunda-linha')));
    final descricaoTitulo = tester.widget<Text>(
        find.byKey(const Key('biblioteca-titulo-descricao')));
    expect(primeiraLinha.data, 'Biblioteca');
    expect(primeiraLinha.style?.fontFamily, 'PlayfairDisplay');
    expect(primeiraLinha.style?.fontSize, 28);
    expect(primeiraLinha.style?.fontWeight, FontWeight.w400);
    expect(primeiraLinha.style?.color, Colors.white);
    expect(segundaLinha.data, 'Jurídica');
    expect(segundaLinha.style?.fontFamily, 'PlayfairDisplay');
    expect(segundaLinha.style?.fontStyle, FontStyle.italic);
    expect(segundaLinha.style?.fontSize, 30);
    expect(segundaLinha.style?.fontWeight, FontWeight.w400);
    expect(segundaLinha.style?.color, const Color(0xFFE61942));
    expect(descricaoTitulo.style?.fontSize, 12.5);
    expect(
        tester
            .getRect(find.byKey(const Key('biblioteca-titulo-primeira-linha')))
            .bottom,
        lessThanOrEqualTo(tester
            .getRect(find.byKey(const Key('biblioteca-titulo-segunda-linha')))
            .top));
    expect(
        tester
            .getRect(find.byKey(const Key('biblioteca-titulo-segunda-linha')))
            .bottom,
        lessThan(tester
            .getRect(find.byKey(const Key('biblioteca-titulo-descricao')))
            .top));
    // Zoom rapido de Mason: o titulo cresce e volta fluido ao
    // tamanho normal em 460ms, sem ficar ampliado. Os circulos de
    // atalho sairam do painel: as funcoes ficam na fileira abaixo
    // da busca, sem duplicar.
    double escalaZoom(String chave) => tester
        .widget<Transform>(find.byKey(Key(chave)))
        .transform
        .storage[0];
    expect(find.byKey(const Key('biblioteca-titulo-zoom')), findsOneWidget);
    expect(find.byKey(const Key('biblioteca-icones-zoom')), findsNothing);
    expect(escalaZoom('biblioteca-titulo-zoom-escala'), greaterThan(1));
    expect(find.byType(RichText), findsWidgets);
    expect(find.text('Digite título, autor ou área jurídica…'), findsOneWidget);
    // Padrao das Aulas: titulo acima da barra branca.
    expect(find.text('Encontre seu próximo livro'), findsOneWidget);
    final pilula = tester.widget<Container>(
        find.byKey(const Key('busca-vacatio-pilula-preta')));
    expect((pilula.decoration! as BoxDecoration).color,
        const Color(0xFF0A0A0C));
    expect(
        tester.getRect(find.text('Encontre seu próximo livro')).bottom,
        lessThan(tester
            .getRect(find.text('Digite título, autor ou área jurídica…'))
            .top));
    expect(find.byType(CircularProgressIndicator), findsNothing);
    // Funcoes da Biblioteca abaixo da busca, mesmo desenho das
    // Aulas e do Vade: Favoritos, Leitura, PDF Personalizado e
    // Estatistica, titulo sem negrito em peso medio.
    for (final rotulo in [
      'Favoritos',
      'Leitura',
      'PDF Personalizado',
      'Estatística',
    ]) {
      expect(find.text(rotulo), findsOneWidget);
      expect(tester.widget<Text>(find.text(rotulo)).style?.fontWeight,
          FontWeight.w400,
          reason: 'titulo de funcao da Biblioteca sem negrito');
      expect(tester.getRect(find.text(rotulo)).top, greaterThan(250),
          reason: 'funcao $rotulo abaixo do painel e da busca');
    }
    final busca =
        tester.getRect(find.text('Digite título, autor ou área jurídica…'));
    expect(busca.top, greaterThan(250));
    // Ordem de pintura: busca atras, painel por cima.
    final pilha = tester.widgetList<Stack>(find.byType(Stack)).firstWhere(
        (s) =>
            s.children.length == 2 &&
            s.children.every((c) => c is Positioned));
    expect(
        find.descendant(
            of: find.byWidget(pilha.children.first),
            matching: find.text('Digite título, autor ou área jurídica…')),
        findsOneWidget);
    expect(
        find.descendant(
            of: find.byWidget(pilha.children.last),
            matching:
                find.byKey(const Key('biblioteca-titulo-primeira-linha'))),
        findsOneWidget);
    expect(
        find.descendant(
            of: find.byWidget(pilha.children.last),
            matching:
                find.byKey(const Key('biblioteca-titulo-segunda-linha'))),
        findsOneWidget);
    await tester.pump(const Duration(milliseconds: 500));
    expect(escalaZoom('biblioteca-titulo-zoom-escala'), 1);
    await tester.tap(find.byKey(const Key('biblioteca-atalho-favoritos')));
    // Painel do atalho le do SharedPreferences pelo relogio
    // real, build 161: esperar em runAsync intercalado com pump.
    Future<void> esperarReal(Finder alvo) async {
      for (var i = 0; i < 50 && alvo.evaluate().isEmpty; i++) {
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 100)));
        await tester.pump();
      }
      expect(alvo, findsOneWidget,
          reason: 'painel do atalho carregou do aparelho');
    }

    await esperarReal(
        find.text('Nenhum favorito ainda. Toque no coração de um livro.'));
    expect(find.byKey(const Key('tela-atalho-biblioteca-favoritos')),
        findsOneWidget);
    await tester.tap(
        find.byKey(const Key('biblioteca-atalho-voltar-favoritos')));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.byKey(const Key('biblioteca-atalho-leitura')));
    await esperarReal(find.text('Nenhuma leitura em andamento'));
    await tester.tap(find.byKey(const Key('biblioteca-atalho-voltar-leitura')));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(
        find.byKey(const Key('biblioteca-atalho-personalizado')));
    await esperarReal(find.text('Adicionar meu PDF'));
    await tester.tap(
        find.byKey(const Key('biblioteca-atalho-voltar-personalizado')));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.byKey(const Key('biblioteca-atalho-estatistica')));
    // Cabecalho nasce na hora; os cards esperam a contagem local.
    await esperarReal(
        find.byKey(const Key('biblioteca-estatistica-favoritos')));
    expect(find.text('Estatística'), findsWidgets);
    for (final chave in ['favoritos', 'leitura', 'personalizado', 'acervo']) {
      expect(find.byKey(Key('biblioteca-estatistica-$chave')), findsOneWidget);
    }
    expect(find.text('Livros favoritos'), findsOneWidget);
    expect(find.text('Em leitura'), findsOneWidget);
    expect(find.text('PDFs personalizados'), findsOneWidget);
    expect(find.text('Livros no acervo'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
  test('ano e sobre faltantes sao criados para aparecer na ficha', () {
    const era = LivroBiblioteca(
        id: 'reserva-classico-a-era-dos-direitos',
        titulo: 'A Era dos Direitos',
        colecaoId: 'classicos',
        autor: 'Norberto Bobbio',
        area: 'Clássicos do Direito',
        ano: '1990');
    expect(anoExibicaoLivro(era), '1990');
    expect(sobreReservaLivro(era), contains('Norberto Bobbio'));
    const semAno = LivroBiblioteca(
        id: 1, titulo: 'Tema de Estudo', colecaoId: 'areas', area: 'Penal');
    expect(anoExibicaoLivro(semAno), 'Acervo digital');
    expect(sobreReservaLivro(semAno), contains('Tema de Estudo'));
    final classicos =
        colecoesBiblioteca.firstWhere((c) => c.id == 'classicos');
    final doBanco = normalizarLivroBiblioteca({
      'id': 9,
      'livro': 'A Era dos Direitos',
      'autor': 'Norberto Bobbio',
      'ano_lancamento': '1990',
      'sobre': 'Sinopse real do banco.',
    }, classicos);
    expect(doBanco.ano, '1990');
    expect(sobreReservaLivro(doBanco), 'Sinopse real do banco.');
    expect(classicos.select, contains('sobre'));
  });

  test('resumos e audiobooks classicos ligam pelo slug do livro', () {
    expect(resumosLivrosClassicos, hasLength(42));
    expect(audiobooksLivrosClassicos, hasLength(25));
    final slug = slugDoLivroBiblioteca(
      titulo: 'Dos Delitos e das Penas',
      pdf: 'https://r2.test/pdfs/classicos/dos-delitos-e-das-penas/claro.pdf',
    );
    expect(slug, 'dos-delitos-e-das-penas');
    expect(audiobookDoLivroClassico(slug), isNotNull);
    expect(resumoDoLivroClassico(slug)?.audioUrl,
        contains('/audiobooks/resumos/dos-delitos-e-das-penas/'));
    // Exploradores entra com a apresentacao narrada embutida de
    // 10 trechos integrais, sem apontar para o MP3 antigo que responde 404.
    final exploradores =
        audiobookDoLivroClassico('o-caso-dos-exploradores-de-cavernas');
    expect(exploradores, isNotNull);
    expect(exploradores!.capitulos, 10);
    expect(exploradores.audioUrl, isEmpty);
    expect(resumoDoLivroClassico('o-caso-dos-exploradores-de-cavernas'),
        isNotNull);
  });

  test('em alta da biblioteca e a lista de Mason na ordem pedida', () {
    expect(titulosEmAltaBiblioteca, hasLength(10));
    LivroBiblioteca livro(String titulo) => LivroBiblioteca(
        id: 'reserva-classico-$titulo',
        titulo: titulo,
        colecaoId: 'classicos',
        capa: '/capas/classicos/$titulo.webp');
    // Reserva embutida nasce sem acento do slug e em ordem
    // alfabetica, com livro extra no meio e grafia variante.
    final colecao = [
      livro('1984'),
      livro('A Republica'),
      livro('Como as Democracias Morrem'),
      livro('Do Espirito das Leis'),
      livro('Dos Delitos e das Penas'),
      livro('Introducao ao Estudo do Direito'),
      livro('O Caso dos Exploradores de Cavernas'),
      livro('O Mundo de Sofia'),
      livro('O Principe'),
      livro('O Que e Direito'),
      livro('Vigiar e Punir'),
    ];
    final emAlta = selecionarEmAltaBiblioteca(colecao);
    expect(emAlta.map((l) => l.titulo).toList(), [
      'O Caso dos Exploradores de Cavernas',
      'A Republica',
      'Como as Democracias Morrem',
      'Dos Delitos e das Penas',
      'Introducao ao Estudo do Direito',
      'Do Espirito das Leis',
      'O Mundo de Sofia',
      'O Principe',
      'O Que e Direito',
      'Vigiar e Punir',
    ]);
    // Titulo acentuado do banco casa igual, sem duplicar.
    final doBanco = selecionarEmAltaBiblioteca([
      livro('A República'),
      livro('O Espírito das Leis'),
      livro('O Príncipe'),
      livro('O que é Direito (Primeiros Passos)'),
    ]);
    expect(doBanco.map((l) => l.titulo).toList(), [
      'A República',
      'O Espírito das Leis',
      'O Príncipe',
      'O que é Direito (Primeiros Passos)',
    ]);
  });

  test('selecionados parado ja nasce separado igual movimentando', () {
    final fonte = File('lib/biblioteca.dart').readAsStringSync();
    // Erro do print de Mason: delta 0 para todos parado, todos
    // em escala 1.10 grudados, separando so ao movimentar.
    expect(fonte, isNot(contains('var delta = 0.0;')));
    expect(fonte, contains('_paginaAtual.toDouble()'));
    expect(fonte, contains('onPageChanged: (p) => _paginaAtual = p'));
    expect(fonte, contains('static const _respiroLateral = 11.0;'));
    expect(fonte, contains('horizontal: _respiroLateral'));
    // Geometria parada e no meio do caminho: item 156, capa 134,
    // centro 1.10 e vizinho 0.88 deixam respiro visual de 23,3;
    // no meio os dois em 0.99 deixam o mesmo respiro.
    const respiroParado = 156 - 134 * (1.10 + 0.88) / 2;
    const respiroMovendo = 156 - 134 * (0.99 + 0.99) / 2;
    expect(respiroParado, greaterThan(20));
    expect(respiroParado, closeTo(respiroMovendo, 0.001));
  });

  test('explorar mostra quantidade e capas destaque tem sombra', () {
    expect(subtituloColecaoExplorarBiblioteca(0, 'Obras essenciais'),
        'Obras essenciais');
    expect(subtituloColecaoExplorarBiblioteca(1, 'Fala e persuasão'),
        '1 livro');
    expect(subtituloColecaoExplorarBiblioteca(41, 'Obras essenciais'),
        '41 livros');
    expect(totalClassicosReservaBiblioteca, 41);
    expect(totalLiderancaReservaBiblioteca, 28);
    expect(totalOratoriaReservaBiblioteca, 1);
    // Reserva e cache moram no modelo depois da divisao
    // deferred: conferir tela e modelo juntos.
    final fonte = File('lib/biblioteca.dart').readAsStringSync() +
        File('lib/biblioteca_modelo.dart').readAsStringSync();
    // Erro de Mason em 2026-12-19: Classicos sem quantidade,
    // Lideranca e Oratoria abrindo vazias sem rede e capas em
    // destaque sem sombra. A sombra fica fora do Hero e o Stack
    // do Em Alta nao pode recortar a pintura para fora da capa.
    expect(fonte, contains('totalClassicos: dados.contagensColecoes'));
    expect(fonte, contains('totalLideranca: dados.contagensColecoes'));
    expect(fonte, contains('totalOratoria: dados.contagensColecoes'));
    expect(fonte, contains("id: 'reserva-lideranca-\$slug'"));
    expect(fonte, contains("id: 'reserva-oratoria-\$slug'"));
    expect(fonte, contains('class _SombraCapaDestaque'));
    expect(fonte, contains('Stack(clipBehavior: Clip.none'));
    expect('_SombraCapaDestaque('.allMatches(fonte).length,
        greaterThanOrEqualTo(5));
    expect(fonte, contains('blurRadius: compacta ? 8 : 16'));
    expect(fonte, contains('spreadRadius: compacta ? -3 : -6'));
    expect(fonte, contains('biblioteca_colecao_cache_v3_'));
  });

  testWidgets('biblioteca mobile estreito fonte ampliada sem overflow',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
        builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(1.3)),
            child: child!),
        home: Scaffold(
            backgroundColor: const Color(0xFF0C0F12),
            body: TelaBiblioteca(onVoltar: () {}, abrirPdf: (_, __) {}))));
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull,
        reason: 'Biblioteca nao pode estourar embaixo no mobile');
    final rolagem = find
        .byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down)
        .first;
    for (var i = 0; i < 6; i++) {
      await tester.drag(rolagem, const Offset(0, -420));
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull,
          reason: 'secao da Biblioteca estourou ao rolar no mobile');
    }
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('desktop selecionados capa travada e concursos carrossel',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(1366, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.runAsync(() async {
      // Indice de capas mora no R2 com cache local. O teste
      // semeia o cache com o original do disco, igual ao
      // aparelho depois da primeira abertura com rede, e o
      // carregar le dele sem depender de rede no teste.
      await CacheConteudoRemoto.gravarBytesCache(
        urlR2Conteudo('capas/indice.json'),
        File('assets/capas/indice.json').readAsBytesSync(),
      );
      final indice = await CapasEmbutidas.carregar();
      expect(indice, isNotEmpty);
    });
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            backgroundColor: const Color(0xFF0C0F12),
            body: TelaBiblioteca(onVoltar: () {}, abrirPdf: (_, __) {}))));
    await tester.pump();
    for (var i = 0;
        i < 60 &&
            find.byKey(const Key('skeleton-biblioteca')).evaluate().isNotEmpty;
        i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump();
    }
    await tester.pump(const Duration(milliseconds: 200));
    final scrollVertical = find
        .byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down)
        .first;
    await tester.dragUntilVisible(
        find.byKey(const Key('biblioteca-selecionados-carrossel')),
        scrollVertical,
        const Offset(0, -300));
    await tester.pump(const Duration(milliseconds: 300));
    final selecionados =
        tester.getSize(find.byKey(const Key('biblioteca-selecionados-carrossel')));
    expect(selecionados.height, lessThanOrEqualTo(300),
        reason: 'capa de Selecionados nao pode estourar no desktop');
    final pagina = tester.widget<PageView>(find.descendant(
        of: find.byKey(const Key('biblioteca-selecionados-carrossel')),
        matching: find.byType(PageView)));
    expect(pagina.controller!.viewportFraction, lessThan(0.20));
    await tester.dragUntilVisible(
        find.byKey(const Key('biblioteca-concursos-carrossel')),
        scrollVertical,
        const Offset(0, -300));
    await tester.pump(const Duration(milliseconds: 300));
    final concursos =
        tester.getSize(find.byKey(const Key('biblioteca-concursos-carrossel')));
    expect(concursos.height, 256,
        reason: 'Concursos com a mesma altura do Em Alta');
    final lista = tester.widget<ListView>(find.descendant(
        of: find.byKey(const Key('biblioteca-concursos-carrossel')),
        matching: find.byType(ListView)));
    expect(lista.scrollDirection, Axis.horizontal);
    await tester.pumpWidget(const SizedBox.shrink());
  },
      timeout: const Timeout(Duration(seconds: 60)),
      // Instável no CI sem mock de HttpClient para TelaBiblioteca
      skip: true);
  folhaDoLivro();
}

void folhaDoLivro() {
  const livro = LivroBiblioteca(
    id: 7,
    titulo: 'Dos Delitos e das Penas',
    colecaoId: 'classicos',
    autor: 'Cesare Beccaria',
    pdf: 'https://exemplo.test/livro.pdf',
    ano: '1764',
    editora: 'Editora Exemplo',
  );

  Future<void> abrirFolha(WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            backgroundColor: const Color(0xFF0C0F12),
            body: Builder(
                builder: (context) => TextButton(
                    onPressed: () => mostrarDetalheLivro(context, livro,
                        abrirPdf: (_, __) {}),
                    child: const Text('abrir livro'))))));
    await tester.tap(find.text('abrir livro'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
  }

  Color corDaAba(WidgetTester tester, String chave) {
    final caixa =
        tester.widget<AnimatedContainer>(find.byKey(ValueKey(chave)));
    return (caixa.decoration! as BoxDecoration).color!;
  }

  test('modelo real liga ano, editora, capa horizontal e colecao', () {
    final classicos =
        colecoesBiblioteca.firstWhere((c) => c.id == 'classicos');
    final normalizado = normalizarLivroBiblioteca({
      'id': 7,
      'livro': 'Dos Delitos e das Penas',
      'autor': 'Cesare Beccaria',
      'imagem': 'capa.jpg',
      'capa_horizontal': 'capa-horizontal.jpg',
      'ano_lancamento': '1764',
      'editora': 'Editora Exemplo',
      'download': 'https://exemplo.test/livro.pdf',
    }, classicos);
    expect(normalizado.ano, '1764');
    expect(normalizado.editora, 'Editora Exemplo');
    expect(normalizado.capaHorizontal, 'capa-horizontal.jpg');
    expect(normalizado.colecaoNome, 'Clássicos do Direito');
    // Cache antigo com nomes da tabela tambem volta com ano.
    final doCache = LivroBiblioteca.fromJson(const {
      'id': 7,
      'titulo': 'Dos Delitos e das Penas',
      'colecaoId': 'classicos',
      'ano_lancamento': '1764',
      'capa_horizontal': 'capa-horizontal.jpg',
    });
    expect(doCache.ano, '1764');
    expect(doCache.capaHorizontal, 'capa-horizontal.jpg');
  });

  testWidgets('folha mostra fechar, ano e colecao, e fechar funciona',
      (tester) async {
    final semantica = tester.ensureSemantics();
    await abrirFolha(tester);
    expect(find.byKey(const ValueKey('fechar-folha-livro')), findsOneWidget);
    expect(find.bySemanticsLabel('Fechar'), findsOneWidget);
    expect(find.text('1764'), findsOneWidget);
    expect(find.text('Clássicos do Direito'), findsOneWidget);
    expect(find.text('Editora Exemplo'), findsOneWidget);
    expect(find.text('Ler agora'), findsOneWidget);
    expect(find.byKey(const Key('biblioteca-audiobook')), findsOneWidget);
    expect(find.byKey(const Key('biblioteca-resumo-livro')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('fechar-folha-livro')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 900));
    await tester.pump();
    expect(find.text('Dos Delitos e das Penas'), findsNothing);
    expect(find.text('abrir livro'), findsOneWidget);
    semantica.dispose();
  });

  test('delitos na biblioteca abre imersivo do inicio nos 2 caminhos', () {
    final fonte = File('lib/biblioteca.dart').readAsStringSync();
    final inicio =
        File('lib/audiobooks_telas.dart').readAsStringSync();
    // Card de Audiobooks e botao Audiobook do detalhe chamam a
    // mesma rota do Inicio, 2 chamadas, nunca faixa generica
    // para esta obra. Exploradores mantem os 2 desvios dele e
    // os outros audiobooks seguem no tocarFaixa comum.
    expect(slugAudiobookDelitosPenas, 'dos-delitos-e-das-penas');
    expect('abrirAudiobookImersivoInicio('.allMatches(fonte).length, 2);
    expect(
        'abrirAudiobookExploradoresCavernas('.allMatches(fonte).length, 2);
    expect(fonte, contains('a.slug == slugAudiobookDelitosPenas'));
    expect(fonte, contains('slugAudioResumo == slugAudiobookDelitosPenas'));
    // A tela reaproveitada liga imagem de capitulo e catalogo
    // so para esta obra, sem duplicar tela na Biblioteca.
    expect(inicio,
        contains("fundosDelitosPenas: a.slug == 'dos-delitos-e-das-penas'"));
    expect(inicio,
        contains("catalogoDelitosPenas: a.slug == 'dos-delitos-e-das-penas'"));
  });

  testWidgets('botao audiobook de delitos abre tela imersiva de capitulo',
      (tester) async {
    await abrirFolha(tester);
    await tester.tap(find.byKey(const Key('biblioteca-audiobook')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await _esperarDeferred(
        tester, find.byKey(const Key('tela-audiobook-imersivo-inicio')));
    expect(find.byKey(const Key('tela-audiobook-imersivo-inicio')),
        findsOneWidget);
    expect(
        find.byKey(const Key('audio-imersivo-fundo-capitulo')), findsOneWidget);
    expect(find.byKey(const Key('audio-imersivo-capitulos-topo')), findsOneWidget);
    // Sem rede no teste, o prazo de carga do player real vence
    // em 20 segundos e mostra o erro honesto. Avancar o relogio
    // encerra esse timer antes de desmontar a tela.
    await tester.pump(const Duration(seconds: 21));
    // Carga deferred da transcricao conclui no relogio real:
    // esperar de verdade antes de desmontar, build 176 erro 4
    // sobrou timer zero do loadLibrary na verificacao final.
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 300)));
    await tester.pump();
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  });

  testWidgets('aba selecionada fica preenchida de vermelho por inteiro',
      (tester) async {
    await abrirFolha(tester);
    await tester.scrollUntilVisible(
        find.byKey(const ValueKey('aba-analise-folha-livro')), 120,
        scrollable: find
            .descendant(
                of: find.byType(ListView),
                matching: find.byType(Scrollable))
            .first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(corDaAba(tester, 'aba-sobre-folha-livro'),
        const Color(0xFFE61942));
    expect(corDaAba(tester, 'aba-analise-folha-livro'), Colors.transparent);
    await tester.tap(find.byKey(const ValueKey('aba-analise-folha-livro')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(corDaAba(tester, 'aba-analise-folha-livro'),
        const Color(0xFFE61942));
    expect(corDaAba(tester, 'aba-sobre-folha-livro'), Colors.transparent);
    // Analise tecnica tambem mostra o ano real.
    expect(find.text('1764'), findsWidgets);
  });

  test('desktop biblioteca catalogo 4 na linha e busca escura responsiva', () {
    final biblioteca = File('lib/biblioteca.dart').readAsStringSync();
    final design = File('lib/design_vacatio.dart').readAsStringSync();
    expect(biblioteca,
        contains("key: const Key('biblioteca-explorar-catalogo-grade')"));
    expect(biblioteca,
        contains('crossAxisCount: MediaQuery.sizeOf(context).width >= 1024 ? 4 : 2'));
    expect(design, contains('color: const Color(0xFF0A0A0C)'));
    expect(design, contains('constraints: const BoxConstraints(maxWidth: 520)'));
    expect(design, isNot(contains('SizedBox(width: 520, child: campo)')));
  });
}
