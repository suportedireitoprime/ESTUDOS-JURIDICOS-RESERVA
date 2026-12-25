import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:estudos_juridicos_flutter/conteudo_remoto.dart'
    show CacheConteudoRemoto;
import 'package:estudos_juridicos_flutter/pilulas.dart';
import 'package:estudos_juridicos_flutter/player_global.dart';

import 'apoio_leis_disco.dart';

/// Motor falso: registra o que foi carregado e emite os fluxos na mão,
/// sem rede nem plataforma.
class MotorFalso extends MotorAudioVacatio {
  final _posicao = StreamController<Duration>.broadcast();
  final _duracao = StreamController<Duration?>.broadcast();
  final _tocando = StreamController<bool>.broadcast();
  final _terminou = StreamController<void>.broadcast();

  final carregadas = <String>[];
  var velocidadeAtual = 1.0;
  var estaTocando = false;
  var falharCarregar = false;
  var segurarPlay = false;
  var pausas = 0;

  @override
  Stream<Duration> get posicao => _posicao.stream;
  @override
  Stream<Duration?> get duracao => _duracao.stream;
  @override
  Stream<bool> get tocando => _tocando.stream;
  @override
  Stream<void> get terminou => _terminou.stream;

  @override
  Future<void> carregar(
    String url, {
    Duration posicaoInicial = Duration.zero,
  }) async {
    if (falharCarregar) throw StateError('sem rede');
    carregadas.add(url);
    _posicao.add(Duration.zero);
    _duracao.add(const Duration(minutes: 2, seconds: 16));
  }

  @override
  Future<void> tocar() async {
    if (segurarPlay) return;
    estaTocando = true;
    _tocando.add(true);
  }

  void liberarPlay() {
    estaTocando = true;
    _tocando.add(true);
  }

  @override
  Future<void> pausar() async {
    pausas++;
    estaTocando = false;
    _tocando.add(false);
  }

  @override
  Future<void> buscar(Duration destino) async => _posicao.add(destino);

  @override
  Future<void> definirVelocidade(double velocidade) async =>
      velocidadeAtual = velocidade;

  @override
  Future<void> parar() async {
    estaTocando = false;
    _tocando.add(false);
  }

  @override
  Future<void> dispose() async {}

  void avancarPara(Duration posicao) => _posicao.add(posicao);
  void terminarFaixa() => _terminou.add(null);
}

FaixaPlayerGlobal faixa(String id) => FaixaPlayerGlobal(
  id: id,
  titulo: 'Faixa $id',
  subtitulo: 'Pílulas',
  url: 'https://exemplo.invalid/$id.mp3',
);

/// O apoio semeia a chave antiga vade_mecum_artigos/<id>, mas a
/// leitura atual usa vade_mecum_artigos_v2/<slugBanco>. Copiar
/// para a chave nova, senao a tela nao acha artigo nenhum.
Future<void> _semearCpNaChaveAtual() async {
  await semearCacheLeisDoDisco(['cp']);
  final artigos =
      await CacheConteudoRemoto.lerJsonCache('vade_mecum_artigos/cp');
  if (artigos != null) {
    await CacheConteudoRemoto.gravarJsonCache(
      'vade_mecum_artigos_v2/cp',
      artigos,
    );
  }
}

void main() {
  group('player global', () {
    late MotorFalso motor;
    late PlayerGlobalVacatio player;

    setUp(() {
      motor = MotorFalso();
      player = PlayerGlobalVacatio(motor: motor, fonteAleatoria: Random(7));
    });
    tearDown(() => player.dispose());

    test(
      'tocar fila abre no indice pedido e proxima e anterior andam',
      () async {
        await player.tocarFila([faixa('a'), faixa('b'), faixa('c')], indice: 1);
        await pumpEventQueue();
        expect(player.faixaAtual?.id, 'b');
        expect(player.tocando, isTrue);
        expect(motor.carregadas, ['https://exemplo.invalid/b.mp3']);

        await player.proxima();
        await pumpEventQueue();
        expect(player.faixaAtual?.id, 'c');
        expect(player.temProxima, isFalse);

        await player.anterior();
        await pumpEventQueue();
        expect(player.faixaAtual?.id, 'b');
      },
    );

    test('carregando fica ate o audio comecar e pausar vale no meio', () async {
      motor.segurarPlay = true;
      await player.tocarFila([faixa('a')]);
      await pumpEventQueue();
      expect(player.carregando, isTrue);
      expect(player.tocando, isFalse);

      await player.alternarPlayPause();
      await pumpEventQueue();
      expect(motor.pausas, 1);
      expect(player.carregando, isFalse);

      motor.segurarPlay = false;
      await player.alternarPlayPause();
      await pumpEventQueue();
      expect(player.tocando, isTrue);
      expect(player.carregando, isFalse);
    });

    test('anterior com mais de 3 segundos so reinicia a faixa', () async {
      await player.tocarFila([faixa('a'), faixa('b')], indice: 1);
      motor.avancarPara(const Duration(seconds: 40));
      await pumpEventQueue();
      expect(player.posicao, const Duration(seconds: 40));

      await player.anterior();
      await pumpEventQueue();
      expect(player.faixaAtual?.id, 'b');
      expect(player.posicao, Duration.zero);
    });

    test(
      'fim natural avanca, repeticao fila volta, repeticao faixa repete',
      () async {
        await player.tocarFila([faixa('a'), faixa('b')]);
        motor.terminarFaixa();
        await pumpEventQueue();
        expect(player.faixaAtual?.id, 'b');

        // Sem repeticao, fim da ultima faixa para sem sumir com a fila.
        motor.terminarFaixa();
        await pumpEventQueue();
        expect(player.faixaAtual?.id, 'b');
        expect(player.tocando, isFalse);

        player.alternarRepeticao();
        expect(player.repeticao, ModoRepeticaoPlayer.fila);
        motor.terminarFaixa();
        await pumpEventQueue();
        expect(player.faixaAtual?.id, 'a');

        player.alternarRepeticao();
        expect(player.repeticao, ModoRepeticaoPlayer.faixa);
        motor.avancarPara(const Duration(minutes: 2));
        await pumpEventQueue();
        motor.terminarFaixa();
        await pumpEventQueue();
        expect(player.faixaAtual?.id, 'a');
        expect(player.posicao, Duration.zero);
      },
    );

    test('aleatorio mantem a atual e cobre a fila inteira', () async {
      await player.tocarFila([
        faixa('a'),
        faixa('b'),
        faixa('c'),
        faixa('d'),
      ], indice: 2);
      player.alternarAleatorio();
      expect(player.aleatorio, isTrue);
      expect(player.faixaAtual?.id, 'c');
      expect(player.ordemReproducao.toSet(), {0, 1, 2, 3});
      expect(player.ordemReproducao.first, 2);

      player.alternarAleatorio();
      expect(player.ordemReproducao, [0, 1, 2, 3]);
      expect(player.faixaAtual?.id, 'c');
    });

    test('velocidade segue o ciclo do real e chega ao motor', () async {
      await player.tocarFaixa(faixa('a'));
      for (final esperada in [1.25, 1.5, 2.0, 1.0]) {
        await player.alternarVelocidade();
        expect(player.velocidade, esperada);
        expect(motor.velocidadeAtual, esperada);
      }
    });

    test(
      'erro ao carregar nao mata a fila e tentar de novo recupera',
      () async {
        motor.falharCarregar = true;
        await player.tocarFila([faixa('a'), faixa('b')]);
        await pumpEventQueue();
        expect(player.erro, isNotNull);
        expect(player.fila.length, 2);

        motor.falharCarregar = false;
        await player.tentarDeNovo();
        await pumpEventQueue();
        expect(player.erro, isNull);
        expect(player.tocando, isTrue);
      },
    );

    test('fechar encerra e limpa, adicionar a fila nao interrompe', () async {
      await player.tocarFaixa(faixa('a'));
      player.adicionarAFila(faixa('b'));
      expect(player.fila.length, 2);
      expect(player.faixaAtual?.id, 'a');
      expect(player.temProxima, isTrue);

      await player.fechar();
      expect(player.faixaAtual, isNull);
      expect(player.tocando, isFalse);
      expect(motor.estaTocando, isFalse);
    });
  });

  group('dados reais das pilulas', () {
    test('slugs do R2 conferidos no CATALOGO_R2 real', () {
      expect(
        urlAudioPilula('clt', 3),
        'https://pub-2253df1d9e164219b3c862e4877c6f3f.r2.dev/pilulas/clt/artigo-3.mp3',
      );
      expect(
        urlAudioPilula('l8112', 1),
        'https://pub-2253df1d9e164219b3c862e4877c6f3f.r2.dev/pilulas/lei-8112/artigo-1.mp3',
      );
      expect(
        urlAudioPilula('eca', 1),
        'https://pub-2253df1d9e164219b3c862e4877c6f3f.r2.dev/pilulas/eca/artigo-1.mp3',
      );
      expect(
        urlAudioPilula('cp', 5),
        'https://pub-2253df1d9e164219b3c862e4877c6f3f.r2.dev/pilulas/codigo-penal/artigo-5.mp3',
      );
      expect(urlAudioPilula('lbps', 1), isNull);
    });

    test('100 pilulas prontas, 10 por area, URL no padrao do slug', () {
      expect(pilulasDisponiveis.length, 100);
      final porArea = <String, int>{};
      for (final pilula in pilulasDisponiveis) {
        porArea[pilula.areaId] = (porArea[pilula.areaId] ?? 0) + 1;
        expect(pilula.cornell, isNotEmpty);
        expect(pilula.audioUrl, contains('/pilulas/'));
        expect(pilula.audioUrl, endsWith('/artigo-${pilula.numero}.mp3'));
      }
      expect(porArea.values.every((total) => total == 10), isTrue);
      expect(pilulaDisponivelDe('penal', 5)?.titulo, 'Territorialidade');
      expect(pilulaDisponivelDe('penal', 11), isNull);
    });

    test('catalogo de 138 leis, sem categoria Constituicoes, CF nos codigos regra 465', () {
      expect(catalogoLeisPilulas.length, 138);
      var soma = 0;
      for (final categoria in categoriasPilulas) {
        soma += leisDaCategoriaPilulas(categoria.id).length;
      }
      expect(soma, 131);
      expect(leisDaCategoriaPilulas('constituicoes'), isEmpty);
      expect(leisDaCategoriaPilulas('codigos').map((l) => l.id), contains('cf88'));
      expect(
        leisDaCategoriaPilulas('codigos').map((l) => l.id),
        containsAll(codigosPrincipaisPilulas),
      );
    });

    test('busca sem acento e sem pontuacao, como no real', () {
      expect(normalizarBuscaPilulas('Lei 11.343, Drogas'), 'lei 11 343 drogas');
      final clt = catalogoLeisPilulas.firstWhere((l) => l.id == 'clt');
      expect(leiCasaBuscaPilulas(clt, 'consolidacao trabalho'), isTrue);
      expect(leiCasaBuscaPilulas(clt, 'penal'), isFalse);
    });
  });

  group('favoritos e recentes locais', () {
    PilulaSnapshotVacatio snapshot(String id) => PilulaSnapshotVacatio(
      pilulaId: id,
      leiId: 'cp',
      leiNome: 'Código Penal',
      artigoNumero: id.split(':').last,
      artigoRotulo: 'Art. ${id.split(':').last}º',
      titulo: 'Territorialidade',
      cor: const Color(0xFFFF2E55),
      duracao: '2 min 16 s',
      audioUrl: urlAudioPilula('cp', 5),
    );

    test('alternar favorito grava e remove no aparelho', () async {
      SharedPreferences.setMockInitialValues({});
      final pessoais = PilulasPessoaisVacatio(sincronizar: false);
      expect(await pessoais.alternarFavorita(snapshot('cp:5')), isTrue);
      var favoritos = await pessoais.lerFavoritosLocais();
      expect(favoritos.single.pilulaId, 'cp:5');
      expect(favoritos.single.cor, const Color(0xFFFF2E55));

      expect(await pessoais.alternarFavorita(snapshot('cp:5')), isFalse);
      favoritos = await pessoais.lerFavoritosLocais();
      expect(favoritos, isEmpty);
    });

    test('recente nao duplica, mais novo primeiro, limite de 30', () async {
      SharedPreferences.setMockInitialValues({});
      final pessoais = PilulasPessoaisVacatio(sincronizar: false);
      await pessoais.registrarRecente(snapshot('cp:1'));
      await pessoais.registrarRecente(snapshot('cp:5'));
      var recentes = await pessoais.registrarRecente(snapshot('cp:1'));
      expect(recentes.map((r) => r.pilulaId), ['cp:1', 'cp:5']);

      for (var i = 0; i < 35; i++) {
        recentes = await pessoais.registrarRecente(snapshot('cp:$i'));
      }
      expect(recentes.length, PilulasPessoaisVacatio.limiteRecentes);
    });
  });

  testWidgets('pilulas painel padrao aulas, atalhos folha, principais e catalogo', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final player = PlayerGlobalVacatio(motor: MotorFalso());
    addTearDown(player.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: TelaPilulasVacatio(
          player: player,
          pessoais: PilulasPessoaisVacatio(sincronizar: false),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));

    // Painel padrao do Aprenda em audio igual Aulas Interativas,
    // ordem de Wesley em 2026-12-23: bordas arredondadas, busca
    // encaixada atras do painel e atalhos Em Alta, Favoritos,
    // Recentes e Desempenho, sem carrossel Em Alta na tela.
    expect(find.byKey(const Key('pilulas-painel-padrao-aulas')),
        findsOneWidget);
    expect(find.text('Pílulas'), findsOneWidget);
    expect(find.text('em áudio'), findsOneWidget);
    expect(
      find.text(
        'Um artigo por vez, em áudio curto, para entender hoje e lembrar amanhã.',
      ),
      findsOneWidget,
    );
    expect(find.byKey(const Key('pilulas-busca-preta-padrao')),
        findsOneWidget);
    for (final atalho in ['Em Alta', 'Favoritos', 'Recentes', 'Desempenho']) {
      expect(find.text(atalho), findsOneWidget);
    }
    expect(find.text('EM ALTA'), findsNothing);
    expect(find.text('CÓDIGOS PRINCIPAIS'), findsOneWidget);
    expect(find.text('EXPLORAR CATÁLOGO'), findsOneWidget);
    expect(find.text('Mais no catálogo'), findsNothing);
    expect(find.text('OUTROS CÓDIGOS'), findsNothing);
    expect(find.byKey(const Key('miniplayer-global')), findsNothing);

    // Em Alta real da conta: sem abertura registrada, folha
    // honesta sem ranking fixo fingindo mais ouvidas.
    await tester.tap(find.text('Em Alta'));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byKey(const Key('tela-atalho-aprenda-audio-pilulas-em-alta')),
        findsOneWidget);
    expect(
        find.textContaining('Ainda sem pílulas ouvidas registradas'),
        findsOneWidget);
    expect(find.text('Art. 5º · Territorialidade'), findsNothing);
    await tester.tap(
        find.byKey(const Key('voltar-tela-atalho-pilulas-em-alta')));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byKey(const Key('tela-atalho-aprenda-audio-pilulas-em-alta')),
        findsNothing);

    await tester.enterText(
      find.byKey(const Key('pilulas-busca-preta-padrao')),
      'consolidacao',
    );
    await tester.pump();
    expect(find.text('CÓDIGOS PRINCIPAIS'), findsNothing);
    expect(find.text('Consolidação das Leis do Trabalho'), findsWidgets);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'tocar artigo abre folha com Cornell e fechar mantem miniplayer tocando',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final motor = MotorFalso();
      final player = PlayerGlobalVacatio(motor: motor);
      // Lei fora da build: cache semeado com o original do disco.
      await tester.runAsync(_semearCpNaChaveAtual);
      addTearDown(player.dispose);

      // Com o overlay global junto, igual ao aplicativo real: a tela
      // de Pilulas tem capsula propria e esconde a global, senao as
      // duas duplicam e piscam a cada tick de posicao.
      await tester.pumpWidget(
        MaterialApp(
          home: PlayerGlobalOverlayVacatio(
            player: player,
            margemInferior: 96,
            child: TelaPilulasVacatio(
              player: player,
              pessoais: PilulasPessoaisVacatio(sincronizar: false),
              leiInicialId: 'cp',
            ),
          ),
        ),
      );
      // Artigos vem do asset embutido, leitura real fora do relogio falso.
      await tester.runAsync(
        () async => Future<void>.delayed(const Duration(milliseconds: 300)),
      );
      await tester.pump();

      expect(find.text('Código Penal'), findsWidgets);
      expect(find.text('Títulos'), findsOneWidget);
      final linhaArtigo5 = find.text('Art. 5º · Territorialidade');
      // Artigos carregam do cache fora do relogio falso: esperar
      // a linha nascer, com teto, antes de rolar ate ela.
      for (var i = 0; i < 20 && linhaArtigo5.evaluate().isEmpty; i++) {
        await tester.runAsync(
          () async => Future<void>.delayed(const Duration(milliseconds: 100)),
        );
        await tester.pump();
      }
      expect(linhaArtigo5, findsOneWidget);
      await tester.scrollUntilVisible(
        linhaArtigo5,
        120,
        scrollable: find
            .descendant(
              of: find.byType(CustomScrollView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pump();
      // scrollUntilVisible encosta a linha no topo (centro em
      // y=10,5 na build 170) e o toque nao acerta: recentrar
      // a linha no meio da tela antes de tocar.
      await Scrollable.ensureVisible(
        tester.element(linhaArtigo5),
        alignment: 0.35,
      );
      await tester.pump();
      await tester.tap(linhaArtigo5);
      await tester.pump(const Duration(milliseconds: 500));

      // Folha completa com a fila da lei e a tabela Cornell do real.
      expect(find.byKey(const Key('folha-player-global')), findsOneWidget);
      expect(player.faixaAtual?.id, 'cp:5');
      expect(player.fila.length, 10);
      expect(player.tocando, isTrue);
      expect(
        motor.carregadas.single,
        'https://pub-2253df1d9e164219b3c862e4877c6f3f.r2.dev/pilulas/codigo-penal/artigo-5.mp3',
      );
      // Sem pumpAndSettle: o player tocando mantem animacao viva
      // e o settle nunca assenta. Quadro fixo basta para a folha.
      await tester.pump(const Duration(milliseconds: 500));
      final listaFolha = find.descendant(
        of: find.byKey(const Key('folha-player-global')),
        matching: find.byType(ListView),
      );
      await tester.drag(listaFolha, const Offset(0, -900));
      // Sem pumpAndSettle: o player tocando mantem animacao viva
      // e o settle nunca assenta. Quadro fixo basta para a folha.
      await tester.pump(const Duration(milliseconds: 500));
      await tester.drag(listaFolha, const Offset(0, -900));
      // Sem pumpAndSettle: o player tocando mantem animacao viva
      // e o settle nunca assenta. Quadro fixo basta para a folha.
      await tester.pump(const Duration(milliseconds: 500));
      expect(
        find.text('Qual é a regra principal do artigo 5º?'),
        findsOneWidget,
      );
      expect(find.text('PERGUNTA'), findsOneWidget);
      expect(find.text('RESPOSTA CURTA'), findsOneWidget);

      // Fechar a folha nao mata o audio: miniplayer capsula segue tocando.
      // Fechar a folha pela rota, igual ao Voltar dela: a
      // barreira no topo nao fecha com a folha em 96% da
      // tela neste teste e o Voltar saiu da lista preguicosa.
      tester.state<NavigatorState>(find.byType(Navigator).first).pop();
      // Sem pumpAndSettle: o player tocando mantem animacao viva
      // e o settle nunca assenta. Pump unico de 500 ms so
      // inicia o ticker da saida naquele quadro e a folha
      // continua na arvore: avancar em passos curtos roda a
      // animacao de saida quadro a quadro e tira a rota.
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      // Saida da folha anda quadro a quadro: esperar o
      // dispose registrar o fechamento, com teto.
      for (var i = 0; i < 30 && player.folhaPlayerAberta; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(player.folhaPlayerAberta, isFalse);
      expect(find.byKey(const Key('folha-player-global')), findsNothing);
      // Uma capsula so, mesmo com o overlay global montado: a propria
      // de Pilulas, sem a global duplicada piscando por cima.
      expect(find.byKey(const Key('miniplayer-global')), findsOneWidget);
      expect(player.miniplayerGlobalOculto, isTrue);
      expect(player.tocando, isTrue);
      expect(motor.estaTocando, isTrue);

      // X do miniplayer encerra de verdade.
      await tester.tap(find.byKey(const Key('miniplayer-fechar')));
      await tester.pump();
      expect(find.byKey(const Key('miniplayer-global')), findsNothing);
      expect(player.faixaAtual, isNull);

      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'folha da lei com barra, Todos Concluidos Favoritos e progresso da conta',
    (tester) async {
      SharedPreferences.setMockInitialValues({
        'estruturas_progresso_pilulas':
            '{"cp:5":{"percentual":100,"concluida":true,"favorito":true,"aberturas":3}}',
      });
      tester.view.physicalSize = const Size(500, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final player = PlayerGlobalVacatio(motor: MotorFalso());
      addTearDown(player.dispose);
      await tester.runAsync(_semearCpNaChaveAtual);
      await tester.pumpWidget(
        MaterialApp(
          home: TelaPilulasVacatio(
            player: player,
            pessoais: PilulasPessoaisVacatio(sincronizar: false),
            leiInicialId: 'cp',
          ),
        ),
      );
      await tester.runAsync(
        () async => Future<void>.delayed(const Duration(milliseconds: 300)),
      );
      await tester.pump();
      expect(find.byKey(const Key('pilulas-progresso-lei-cp')), findsOneWidget);
      expect(find.text('1 de 10 pílulas concluídas nesta lei'), findsOneWidget);
      await tester.tap(find.byKey(const Key('pilulas-folha-lei-cp')));
      // A folha espera os artigos do cache (disco real) antes de
      // subir: alternar relogio real e quadro, com teto.
      for (var i = 0;
          i < 20 &&
              find
                  .byKey(const Key('estrutura-folha-pilulas'))
                  .evaluate()
                  .isEmpty;
          i++) {
        await tester.runAsync(
          () async => Future<void>.delayed(const Duration(milliseconds: 100)),
        );
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.byKey(const Key('estrutura-folha-pilulas')), findsOneWidget);
      for (final rotulo in ['Todos', 'Concluídos', 'Favoritos']) {
        expect(find.text(rotulo), findsOneWidget, reason: rotulo);
      }
      expect(find.byKey(const Key('estrutura-busca')), findsOneWidget);
      expect(find.byKey(const Key('estrutura-geral-barra')), findsOneWidget);
      // A folha ainda esta subindo quando a chave nasce: esperar
      // o chip entrar na tela, senao o toque acerta fora dela.
      for (var i = 0;
          i < 20 &&
              tester
                      .getCenter(
                          find.byKey(const Key('estrutura-filtro-concluidos')))
                      .dy >
                  800;
          i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      await tester.tap(find.byKey(const Key('estrutura-filtro-concluidos')));
      await tester.pump(const Duration(milliseconds: 200));
      expect(
        find.descendant(
          of: find.byKey(const Key('estrutura-folha-pilulas')),
          matching: find.textContaining('Territorialidade'),
        ),
        findsOneWidget,
      );
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
