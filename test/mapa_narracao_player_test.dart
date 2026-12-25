import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';

import 'package:estudos_juridicos_flutter/mapa_narracao_player.dart';
import 'package:estudos_juridicos_flutter/mapas_mentais_prime.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'apoio_mapas_piloto.dart';

class _NarradorFalso implements NarradorMapa {
  final falas = <String>[];
  final assets = <String?>[];
  Completer<void>? _atual;
  var paradas = 0;

  @override
  Future<void> falarBloco(BlocoNarracaoMapa bloco) {
    falas.add(bloco.explicacao);
    assets.add(bloco.assetAudio);
    _atual = Completer<void>();
    return _atual!.future;
  }

  void concluirFala() {
    if (_atual != null && !_atual!.isCompleted) _atual!.complete();
  }

  @override
  Future<void> parar() async {
    paradas++;
    concluirFala();
  }

  @override
  Future<void> fechar() async {
    concluirFala();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('narracao monta abertura, blocos do mapa e fechamento', () async {
    final prontos = await carregarMapasPilotoDoDisco();
    final concurso = prontos.firstWhere(
      (v) => v.tipo == 'mapa_mental' && v.titulo == '2. Concurso Material',
    );
    final ramos = (concurso.conteudo['ramos'] as List)
        .whereType<Map>()
        .map((item) => item.cast<String, dynamic>())
        .toList();
    final blocos = montarBlocosNarracaoMapa(
      titulo: concurso.titulo,
      central: concurso.conteudo['central'].toString(),
      ramos: ramos,
      itemKey: concurso.itemKey,
    );
    // Mapa principal aprofundado tem mais ramos na tela, mas a
    // narracao continua so nos ramos originais com audio gerado.
    expect(ramos.length, greaterThan(5));
    expect(
      ramos.where((ramo) => ramo['aprofundamento'] == true),
      hasLength(4),
    );
    expect(blocos, hasLength(7));
    expect(blocos.first.titulo, 'Abertura');
    expect(blocos[1].titulo, 'O que é?');
    expect(blocos[1].explicacao, contains('Mais de uma ação ou omissão'));
    expect(blocos.last.titulo, 'Fechamento');
    expect(blocos.map((b) => b.indiceVisual), [-1, 0, 1, 2, 3, 4, 9]);
    expect(
      blocos.first.assetAudio,
      'https://pub-2253df1d9e164219b3c862e4877c6f3f.r2.dev/mapas/narracao/concurso-de-crimes-2-concurso-material-b00.mp3',
    );
    expect(vozNarracaoMapaGerada, 'Placid Sandbar');
    expect(velocidadeNarracaoMapaGerada, 1.01);
  });

  test('89 audios gerados dos 12 capitulos no R2 com original no disco', () async {
    final prontos = await carregarMapasPilotoDoDisco();
    final mapas = prontos
        .where(
          (v) =>
              v.tipo == 'mapa_mental' &&
              (v.itemKey.contains('tema-concurso-de-crimes-') ||
                  v.itemKey.contains('tema-crimes-contra-a-vida-')),
        )
        .toList();
    expect(mapas, hasLength(12));
    var total = 0;
    for (final visual in mapas) {
      final ramos = (visual.conteudo['ramos'] as List)
          .whereType<Map>()
          .map((item) => item.cast<String, dynamic>())
          .toList();
      final blocos = montarBlocosNarracaoMapa(
        titulo: visual.titulo,
        central: visual.conteudo['central'].toString(),
        ramos: ramos,
        itemKey: visual.itemKey,
      );
      for (final bloco in blocos) {
        total++;
        // Super leve: audio mora no R2, original no disco para
        // a subida. URL certa e arquivo gerado inteiro.
        expect(bloco.assetAudio, contains('/mapas/narracao/'));
        final nome = bloco.assetAudio!.split('/').last;
        final arquivo = File('assets/mapas/narracao/$nome');
        expect(arquivo.existsSync(), isTrue, reason: nome);
        expect(arquivo.lengthSync(), greaterThan(5000), reason: nome);
      }
    }
    expect(total, 89);
  });

  testWidgets(
    'Infanticidio narra descendo, bloco claro e outros escuros borrados',
    (tester) async {
      // Asset lido pelo relogio real: dentro do testWidgets o
      // await direto trava no relogio falso ate o timeout.
      final prontos = (await tester.runAsync(carregarMapasPilotoDoDisco))!;
      final visual = prontos.firstWhere(
        (v) => v.tipo == 'mapa_mental' && v.titulo == '7. Infanticídio',
      );
      final narrador = _NarradorFalso();
      tester.view.physicalSize = const Size(412, 740);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          home: VisualizadorMapaPrime(
            visual: visual,
            narradorMapa: narrador,
          ),
        ),
      );
      await tester.pump();
      expect(find.byKey(const Key('player-narracao-mapa')), findsOneWidget);
      expect(find.text('Ouvir mapa'), findsOneWidget);
      expect(find.byKey(const Key('copiar-mapa-topo')), findsOneWidget);
      expect(find.text('Copiar'), findsNothing);
      final playerRect = tester.getRect(
        find.byKey(const Key('player-narracao-mapa')),
      );
      final copiarRect = tester.getRect(
        find.byKey(const Key('copiar-mapa-topo')),
      );
      expect(copiarRect.top, lessThan(playerRect.top));
      expect(playerRect.bottom, greaterThan(680));
      expect(find.byKey(const Key('bloco-mapa-narrado-atual')), findsNothing);

      await tester.tap(find.byKey(const Key('player-narracao-alternar')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 800));
      expect(find.byTooltip('Pausar narração'), findsOneWidget);
      expect(find.textContaining('Vou explicar para você o Infanticídio'), findsNothing);
      expect(narrador.falas.single, contains('Me siga nos blocos'));
      expect(
        find.byKey(const Key('bloco-mapa-narrado-esmaecido')),
        findsNWidgets(10),
      );
      expect(find.byType(ImageFiltered), findsNWidgets(10));
      expect(narrador.falas.single, contains('Infanticídio'));

      // Entre blocos ha pausa de 220 ms, depois a descida espera
      // o fim do frame e anima a rolagem por 680 ms: sem o pump
      // do meio a fala seguinte ainda nao comecou.
      Future<void> avancarFala() async {
        narrador.concluirFala();
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 900));
        await tester.pump();
      }

      await avancarFala();
      expect(narrador.assets.length, 2);
      expect(find.textContaining('Elementares citadas'), findsWidgets);
      expect(find.byKey(const Key('bloco-mapa-narrado-atual')), findsOneWidget);
      expect(
        find.byKey(const Key('bloco-mapa-narrado-esmaecido')),
        findsNWidgets(9),
      );
      var atual = tester.getRect(
        find.byKey(const Key('bloco-mapa-narrado-atual')),
      );
      final foco = tester.widget<AnimatedContainer>(
        find.byKey(const Key('bloco-mapa-narrado-atual')),
      );
      final decoracao = foco.decoration! as BoxDecoration;
      expect(decoracao.border!.top.color, const Color(0xFF0B1F3A));
      expect(atual.top, greaterThanOrEqualTo(0));
      expect(atual.bottom, lessThan(740));

      // Desce acompanhando a fala ate Estado puerperal, sem a
      // pessoa rolar a tela na mao.
      await avancarFala();
      await avancarFala();
      expect(narrador.assets.length, 4);
      expect(find.textContaining('Estado puerperal'), findsWidgets);
      atual = tester.getRect(find.byKey(const Key('bloco-mapa-narrado-atual')));
      expect(atual.top, greaterThanOrEqualTo(0));
      expect(atual.bottom, lessThan(740));
      expect(tester.takeException(), isNull);

      await tester.tap(find.byTooltip('Pausar narração'));
      await tester.pump();
      expect(find.byTooltip('Continuar narração'), findsOneWidget);
      expect(narrador.paradas, greaterThan(0));

      await tester.tap(find.byTooltip('Próximo bloco'));
      await tester.pump(const Duration(milliseconds: 900));
      expect(narrador.falas.last, contains('Culposo'));
      expect(find.textContaining('Culposo em divergência'), findsWidgets);

      await tester.tap(find.byTooltip('Bloco anterior'));
      await tester.pump(const Duration(milliseconds: 900));
      expect(narrador.assets.length, 4);

      await tester.tap(find.byTooltip('Parar narração'));
      await tester.pump(const Duration(milliseconds: 900));
      expect(find.text('Ouvir mapa'), findsOneWidget);
      expect(find.byKey(const Key('bloco-mapa-narrado-atual')), findsNothing);
      expect(
        find.byKey(const Key('bloco-mapa-narrado-esmaecido')),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
    },
  );


  test('aberturas e transicoes variam por capitulo, sem frase repetida', () async {
    final prontos = await carregarMapasPilotoDoDisco();
    final mapas = prontos
        .where(
          (v) =>
              v.tipo == 'mapa_mental' &&
              (v.itemKey.contains('tema-concurso-de-crimes-') ||
                  v.itemKey.contains('tema-crimes-contra-a-vida-')),
        )
        .toList();
    final aberturas = <String>{};
    final transicoes = <String>[];
    for (final visual in mapas) {
      final ramos = (visual.conteudo['ramos'] as List)
          .whereType<Map>()
          .map((item) => item.cast<String, dynamic>())
          .toList();
      final blocos = montarBlocosNarracaoMapa(
        titulo: visual.titulo,
        central: visual.conteudo['central'].toString(),
        ramos: ramos,
        itemKey: visual.itemKey,
      );
      aberturas.add(blocos.first.explicacao);
      expect(blocos.first.explicacao, isNot(contains('Vamos estudar')));
      for (final bloco in blocos.skip(1).take(blocos.length - 2)) {
        transicoes.add(bloco.explicacao.split('.').first);
        expect(bloco.explicacao, isNot(contains('ideia principal é')));
        expect(bloco.explicacao, isNot(contains('Guarde esta atenção')));
      }
    }
    expect(mapas, hasLength(12));
    expect(aberturas, hasLength(12));
    expect(transicoes.toSet().length, greaterThan(24));
  });

  testWidgets('player cabe no terco do rodape sem overflow', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 104,
              child: BarraPlayerNarracaoMapa(
                ativo: true,
                narrando: true,
                pausado: false,
                terminado: false,
                blocoAtual: 2,
                totalBlocos: 8,
                aoAlternar: () {},
                aoAnterior: () {},
                aoProximo: () {},
                aoParar: () {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(tester.getSize(find.byKey(const Key('player-narracao-mapa'))),
        const Size(104, 52));
    expect(find.byTooltip('Pausar narração'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Concurso de Crimes tambem abre o player narrado', (
    tester,
  ) async {
    final prontos = (await tester.runAsync(carregarMapasPilotoDoDisco))!;
    final visual = prontos.firstWhere(
      (v) => v.tipo == 'mapa_mental' && v.titulo == '2. Concurso Material',
    );
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        builder: (contexto, filho) => MediaQuery(
          data: MediaQuery.of(
            contexto,
          ).copyWith(textScaler: const TextScaler.linear(1.3)),
          child: filho!,
        ),
        home: VisualizadorMapaPrime(
          visual: visual,
          narradorMapa: _NarradorFalso(),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('Ouvir mapa'), findsOneWidget);
    expect(find.text('Exportar PDF'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
