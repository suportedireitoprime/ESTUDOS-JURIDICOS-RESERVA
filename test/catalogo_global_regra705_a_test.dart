// Trava da regra 705, Frente A: catalogos sem montar tudo,
// busca com espera de 200 ms, cache primeiro na Biblioteca e
// imagem decodificando perto do tamanho exibido.
import 'dart:async';
import 'dart:io';

import 'package:estudos_juridicos_flutter/audiobooks_secao_inicio.dart';
import 'package:estudos_juridicos_flutter/biblioteca_modelo.dart';
import 'package:estudos_juridicos_flutter/filmes_juridicos.dart';
import 'package:estudos_juridicos_flutter/player_global.dart';
import 'package:estudos_juridicos_flutter/tela_catalogo_completo.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MotorFalso extends MotorAudioVacatio {
  final _posicao = StreamController<Duration>.broadcast();
  final _duracao = StreamController<Duration?>.broadcast();
  final _tocando = StreamController<bool>.broadcast();
  final _terminou = StreamController<void>.broadcast();
  @override
  Stream<Duration> get posicao => _posicao.stream;
  @override
  Stream<Duration?> get duracao => _duracao.stream;
  @override
  Stream<bool> get tocando => _tocando.stream;
  @override
  Stream<void> get terminou => _terminou.stream;
  @override
  Future<void> carregar(String url,
      {Duration posicaoInicial = Duration.zero}) async {
    _duracao.add(const Duration(minutes: 10));
    _posicao.add(posicaoInicial);
  }

  @override
  Future<void> tocar() async => _tocando.add(true);
  @override
  Future<void> pausar() async => _tocando.add(false);
  @override
  Future<void> buscar(Duration destino) async => _posicao.add(destino);
  @override
  Future<void> definirVelocidade(double velocidade) async {}
  @override
  Future<void> parar() async => _tocando.add(false);
  @override
  Future<void> dispose() async {}
}

Future<void> _esperarDeferred(WidgetTester tester, Finder alvo) async {
  for (var i = 0; i < 100 && alvo.evaluate().isEmpty; i++) {
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)));
    await tester.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    BibliotecaCache.colecoes.clear();
  });
  tearDown(() => BibliotecaCache.colecoes.clear());

  test('fonte da Frente A sem os gargalos da auditoria', () {
    String fonte(String caminho) => File(caminho).readAsStringSync();
    final filmes = fonte('lib/filmes_juridicos.dart');
    expect(filmes.contains('shrinkWrap: true'), isFalse);
    expect(filmes.contains('SliverGrid.builder'), isTrue);
    expect(filmes.contains('_secoesMemo'), isTrue);
    expect(
      'Duration(milliseconds: 200)'.allMatches(filmes).length,
      greaterThanOrEqualTo(2),
    );
    expect(filmes.contains('cacheWidth:'), isTrue);

    final modelo = fonte('lib/biblioteca_modelo.dart');
    expect(modelo.contains('_livrosColecaoCachePrimeiro'), isTrue);
    expect(modelo.contains('colecaoFresca'), isTrue);
    expect(modelo.contains('cacheWidth: 420'), isFalse);
    expect(modelo.contains('larguraCacheCapaBiblioteca'), isTrue);

    final audiobooks = fonte('lib/audiobooks_secao_inicio.dart');
    expect(audiobooks.contains('_TelaAudiobooksTodosCarregando'), isTrue);
    expect(audiobooks.contains('livrosBibliotecaCacheMemoria()'), isTrue);

    final biblioteca = fonte('lib/biblioteca.dart');
    expect(biblioteca.contains('_montarIndiceLivros()'), isTrue);
    expect(biblioteca.contains("assets/images/biblioteca-hero"), isTrue);
    expect(biblioteca.contains('.clamp(720, 1600)'), isTrue);

    final blog = fonte('lib/blog.dart');
    expect(blog.contains('cacheWidth: 312'), isTrue);
    final videoaulas = fonte('lib/videoaulas.dart');
    expect(videoaulas.contains('.clamp(720, 1600)'), isTrue);
    expect('cacheWidth: 336'.allMatches(videoaulas).length,
        greaterThanOrEqualTo(2));

    final catalogo = fonte('lib/tela_catalogo_completo.dart');
    expect(catalogo.contains('late final _contagens'), isTrue);
    expect(catalogo.contains('alvo: normalizarBuscaLei'), isTrue);
    expect(catalogo.contains('Duration(milliseconds: 200)'), isTrue);
    expect(catalogo.contains('leiCasaBusca(lei, _busca)'), isFalse);
  });

  test('capa decodifica pelo tamanho exibido', () {
    expect(larguraCacheCapaBiblioteca(36, 3), 120);
    expect(larguraCacheCapaBiblioteca(52, 3), 180);
    expect(larguraCacheCapaBiblioteca(82, 3), 270);
    expect(larguraCacheCapaBiblioteca(132, 3), 420);
    expect(larguraCacheCapaBiblioteca(double.infinity, 3), 420);
    expect(larguraCacheCapaBiblioteca(500, 3), 900);
  });

  test('cache da memoria junta colecoes sem repetir livro', () {
    const livro = LivroBiblioteca(
      id: 1,
      titulo: 'Dos Delitos e das Penas',
      colecaoId: 'classicos',
      pdf: 'https://exemplo.invalid/delitos.pdf',
    );
    const outro = LivroBiblioteca(
      id: 2,
      titulo: 'Alfa Penal',
      colecaoId: 'areas',
      pdf: 'https://exemplo.invalid/alfa.pdf',
    );
    BibliotecaCache.colecoes['classicos'] = [livro];
    BibliotecaCache.colecoes['areas'] = [livro, outro];
    expect(
      livrosBibliotecaCacheMemoria().map((l) => l.titulo),
      ['Dos Delitos e das Penas', 'Alfa Penal'],
    );
  });

  testWidgets('catalogo completo espera 200 ms para filtrar',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
        const MaterialApp(home: TelaCatalogoCompleto()));
    await tester.pump();
    expect(find.byKey(const Key('catalogo-lei-cf88')), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'codigo penal');
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byKey(const Key('catalogo-lei-cf88')), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 150));
    await tester.pump();
    expect(find.byKey(const Key('catalogo-lei-cp')), findsOneWidget);
    expect(find.byKey(const Key('catalogo-lei-cf88')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('grade de filmes monta so a janela visivel', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: TelaFilmesJuridicos()));
    await tester.pump();
    await tester.ensureVisible(find.byKey(const Key('filmes-acao-descobrir')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('filmes-acao-descobrir')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    final tela = find.byKey(const Key('filmes-atalho-tela-descobrir'));
    expect(tela, findsOneWidget);
    await tester.enterText(
      find.byKey(const Key('filmes-atalho-busca-descobrir')),
      'a',
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(
      find.descendant(of: tela, matching: find.byType(SliverGrid)),
      findsNothing,
    );
    await tester.pump(const Duration(milliseconds: 150));
    await tester.pump();
    expect(
      find.descendant(of: tela, matching: find.byType(SliverGrid)),
      findsOneWidget,
    );
    expect(
      find.descendant(of: tela, matching: find.byType(GridView)),
      findsNothing,
    );
    final cards = find.descendant(
      of: tela,
      matching: find.byWidgetPredicate(
        (w) => w.key.toString().contains('filmes-card-'),
      ),
    );
    expect(cards.evaluate().length, lessThan(reservaFilmesJuridicos.length));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Ver todos abre sem esperar a carga dos livros',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final carga = Completer<List<LivroBiblioteca>>();
    final player = PlayerGlobalVacatio(motor: _MotorFalso());
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SecaoAudiobooksInicio(
              margem: 16,
              abrirBiblioteca: (_) {},
              player: player,
              sementeAleatoria: 3,
              carregarLivros: () => carga.future,
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('inicio-audiobooks-ver-todos')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await _esperarDeferred(
        tester, find.byKey(const Key('tela-audiobooks-todos-inicio')));
    expect(carga.isCompleted, isFalse);
    expect(
      find.byKey(const Key('tela-audiobooks-todos-inicio')),
      findsOneWidget,
    );
    carga.complete(const [
      LivroBiblioteca(
        id: 1,
        titulo: 'Dos Delitos e das Penas',
        colecaoId: 'classicos',
        pdf: 'https://exemplo.invalid/delitos.pdf',
      ),
    ]);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(
      find.byKey(const Key('tela-audiobooks-todos-inicio')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
}
