import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:estudos_juridicos_flutter/audioaulas.dart';

AulaAudioVacatio _aula(int id, String area, String tema, String titulo) =>
    AulaAudioVacatio(
      id: id,
      area: area,
      tema: tema,
      sequencia: id,
      titulo: titulo,
      descricao: '',
      urlAudio: 'https://exemplo.invalid/$id.mp3',
    );

void main() {
  test('catalogo convertido tem o acervo real de 2234 aulas com audio',
      () async {
    final bruto = await File('assets/audioaulas/catalogo.ndjson').readAsString();
    final catalogo = CatalogoAudioaulasVacatio.parse(bruto);
    expect(catalogo.total, 2234);
    expect(
        catalogo.aulas.every((a) => a.urlAudio.startsWith('https://')), isTrue);
    expect(catalogo.areas.where((a) => a.total > 0).length, 19);
    // 27 areas no catalogo: 19 com aulas no acervo e 8 em breve
    // (Civil, Tributario, Processual Civil, Consumidor, Eleitoral,
    // Crianca e Adolescente, Militar e Internacional).
    expect(catalogo.areas.length, 27);
    expect(catalogo.daArea('Direito Penal').length, 439);
    expect(catalogo.daArea('Teoria e Filosofia do Direito').length, 133);
    expect(catalogo.buscar('filosofia antiga').isNotEmpty, isTrue);
    expect(formatarNumeroVacatio(2234), '2.234');
  });

  testWidgets('materias painel comum, atalhos folha, busca e fila', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final aulas = [
      _aula(1, 'Direito Penal', '01. Crimes', 'Crimes contra a pessoa'),
      _aula(2, 'Direito Penal', '01. Crimes', 'Homicídio simples'),
      _aula(3, 'Filosofia do Direito', '01. Filosofia', 'Começando'),
    ];
    AulaAudioVacatio? tocada;
    List<AulaAudioVacatio> filaTocada = const [];
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: TelaAudioaulasAcervo(
          carregarCatalogo: () async => CatalogoAudioaulasVacatio(aulas),
          onTocarAula: (aula, fila) {
            tocada = aula;
            filaTocada = fila;
          },
        ),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 100));
    // Painel comum do Aprenda em audio, igual Pilulas, Lei
    // Seca e Sumulas: capa, busca encaixada e atalhos Em Alta,
    // Favoritos, Recentes e Desempenho abrindo folha.
    expect(find.text('Matérias'), findsOneWidget);
    expect(find.text('em áudio'), findsOneWidget);
    expect(find.byKey(const Key('materias-painel-padrao-aulas')),
        findsOneWidget);
    expect(
        find.byKey(const Key('materias-busca-preta-padrao')), findsOneWidget);
    for (final atalho in ['Em Alta', 'Desempenho']) {
      expect(find.text(atalho), findsOneWidget, reason: atalho);
    }
    expect(find.byType(CapaNormalAudioaula), findsWidgets);
    // Em Alta real: sem abertura registrada, texto honesto.
    expect(find.textContaining('Ainda sem aulas ouvidas registradas'),
        findsOneWidget);
    expect(find.text('EM ALTA'), findsOneWidget);
    expect(find.text('ÁREAS DO DIREITO'), findsOneWidget);
    expect(find.text('EXPLORAR CATÁLOGO'), findsOneWidget);
    // Sem animacao dentro das capas normais. AnimatedSwitcher de
    // chip/checkmark do Material fora da capa nao conta.
    expect(
        find.descendant(
            of: find.byType(CapaNormalAudioaula),
            matching: find.byType(AnimatedSwitcher)),
        findsNothing);
    // Cor do card Materias no Aprenda em audio, regra 383.
    expect(corAudioaulasVacatio, const Color(0xFFFF7A00));
    expect(corAudioaulasClaraVacatio, const Color(0xFFFFB300));
    // Sem rodape: Pesquisar do menu antigo nao existe mais, as
    // funcoes moram nos botoes do painel e nas pilulas de atalho.
    expect(find.text('Pesquisar'), findsNothing);
    expect(find.text('Explorar'), findsOneWidget);
    // Playlist e a quinta pilula da fileira horizontal que
    // encosta na direita: nasce fora da tela e so aparece
    // arrastando a fileira, como no aparelho. Arrastar ate ela
    // aparecer, em vez de um arrasto unico de 320 que o fling
    // da fisica elastica passava do ponto e ela nem nascia na
    // arvore visivel (build 162.4).
    await tester.dragUntilVisible(
      find.text('Playlist'),
      // Ancora na primeira rolagem horizontal da tela, a
      // fileira de atalhos. Ancorar no atalho Explorar quebrava
      // na segunda rodada do arrasto: ele sai da arvore ao rolar
      // para a esquerda, o buscador ancestral volta vazio e o
      // drag nem comeca (build 162.7). Passo curto para a fisica
      // elastica nao passar do Playlist e jogar ele para fora
      // do outro lado.
      // Sem controller proprio: a primeira rolagem horizontal
      // solta e a fileira de atalhos. A do campo de busca e do
      // EditableText, tem controller, e arrastar nela nao anda
      // a fileira nem faz o Playlist nascer.
      find
          .byWidgetPredicate((widget) =>
              widget is Scrollable &&
              widget.axisDirection == AxisDirection.right &&
              widget.controller == null)
          .first,
      const Offset(-100, 0),
      duration: const Duration(milliseconds: 350),
    );
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('Playlist'), findsOneWidget);

    // O dragUntilVisible termina com Scrollable.ensureVisible
    // no Playlist, e o ensureVisible rola TODOS os ancestrais
    // rolaveis, inclusive a pagina vertical, alinhando a
    // fileira de atalhos no topo da tela. A faixa de busca
    // sai por cima, centro em y -91,5 numa tela de 844, e o
    // toque nela se perde fora da tela (build 162.8). Voltar
    // a pagina vertical ao topo, estado inicial da tela,
    // antes de tocar no campo de busca.
    tester
        .state<ScrollableState>(find.ancestor(
            of: find.byKey(const Key('materias-busca-preta-padrao')),
            matching: find.byType(Scrollable)))
        .position
        .jumpTo(0);
    await tester.pump();

    await tester.enterText(
        find.byKey(const Key('materias-busca-preta-padrao')), 'homicidio');
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('Homicídio simples'), findsOneWidget);
    expect(find.text('Favoritas'), findsOneWidget);
    // Passo curto e assentamento entre rodadas, igual a
    // fileira de atalhos: passo de 300 com a fisica elastica
    // passava do Ordenar e ele saia pelo outro lado.
    await tester.dragUntilVisible(find.text('Ordenar'),
        find.byKey(const Key('audioaulas-filtros-busca')),
        const Offset(-100, 0),
        duration: const Duration(milliseconds: 350));
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('Ordenar'), findsOneWidget);
    await tester.tap(find.text('Homicídio simples'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(tocada?.titulo, 'Homicídio simples');
    expect(filaTocada.length, 1);
    expect(find.byKey(const Key('mini-player-audio')), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  test('buscas recentes audioaulas sem duplicar', () {
    final local = AudioaulasLocalVacatio();
    local.registrarBusca('Direito Penal');
    local.registrarBusca('direito penal');
    local.registrarBusca('Constitucional');
    expect(local.buscasRecentes, ['Constitucional', 'direito penal']);
  });

  test('audioaulas leve, capas normais, chunk 20 e painel do Inicio', () {
    final tela = File('lib/audioaulas.dart').readAsStringSync();
    expect(tela, isNot(contains('BarraAudioVacatio')));
    expect(tela, isNot(contains('BrilhoAmbiente')));
    expect(tela, isNot(contains('Animated')));
    // Capas normais WebP, sem cena 2D desenhada por card.
    expect(tela, isNot(contains('CenaTemaAudioaula')));
    expect(tela, isNot(contains('audioaulas_temas_2d')));
    expect(tela, contains('class CapaNormalAudioaula'));
    expect(tela, contains('cacheWidth: larguraCache'));
    expect(tamanhoChunkAudioaulas, 20);
    expect(tela, contains('_limite += tamanhoChunkAudioaulas'));
    expect(tela, isNot(contains('_limite += 60')));
    // Scroll leve: sem keepAlive fora da tela, cache curto e
    // catalogo calculado uma vez, nao a cada item do scroll.
    expect(tela, contains('addAutomaticKeepAlives: false'));
    expect(tela, contains('cacheExtent: cacheCarrosselEstudos'));
    expect(tela, contains('physics: fisicaCarrosselEstudos'));
    expect(tela, contains('Expando<_CacheCatalogoAudioaulas>'));
    // Painel comum do Aprenda em audio e estrutura na conta.
    expect(tela, contains('assets/images/materias-painel.webp'));
    expect(tela, contains('PainelAprendaAudioEstudos'));
    expect(tela, contains('FolhaEstruturaEstudos'));
    expect(tela, contains("ServicoEstruturaProgressoEstudos.ler('materias')"));
    expect(tela, contains("ServicoEstruturaProgressoEstudos.emAlta('materias')"));
    expect(tela, contains('Explorar Catálogo'));
  });

  testWidgets('folha da area com barra, filtros e progresso da conta',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'estruturas_progresso_materias':
          '{"audioaula-1":{"percentual":100,"concluida":true,"favorito":true,"aberturas":2}}',
    });
    tester.view.physicalSize = const Size(500, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final aulas = [
      _aula(1, 'Direito Penal', '01. Crimes', 'Crimes contra a pessoa'),
      _aula(2, 'Direito Penal', '01. Crimes', 'Homicídio simples'),
    ];
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: TelaAudioaulasAcervo(
          carregarCatalogo: () async => CatalogoAudioaulasVacatio(aulas),
          onTocarAula: (_, __) {},
        ),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 200));
    final cardArea = find.byKey(const Key('area-audioaulas-Direito Penal'));
    await tester.scrollUntilVisible(cardArea, 160,
        scrollable: find.byType(Scrollable).first);
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(cardArea.first);
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byKey(const Key('estrutura-folha-materias')), findsOneWidget);
    for (final rotulo in ['Todos', 'Concluídos', 'Favoritos']) {
      expect(find.text(rotulo), findsOneWidget, reason: rotulo);
    }
    expect(find.text('1 de 2 concluídos'), findsOneWidget);
    await tester.tap(find.byKey(const Key('estrutura-filtro-favoritos')));
    await tester.pump(const Duration(milliseconds: 200));
    final folha = find.byKey(const Key('estrutura-folha-materias'));
    expect(
      find.descendant(of: folha, matching: find.text('Crimes contra a pessoa')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: folha, matching: find.text('Homicídio simples')),
      findsNothing,
    );
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
