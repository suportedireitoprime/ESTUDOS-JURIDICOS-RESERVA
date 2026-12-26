// Trava da secao Audiobooks do Inicio, ordem de Mason em
// 2026-12-20: depois de Ferramentas so audiobooks, sem
// alternancia Livros, Audiobooks e Resumos, capa inteira em 2/3
// com margem em cima, embaixo e na esquerda, quatro cantos
// arredondados sem cortar o lado direito e notas subindo.
import 'package:estudos_juridicos_flutter/audiobook_catalogo_obras.dart';
import 'package:estudos_juridicos_flutter/audiobook_delitos_penas_catalogo.dart';
import 'package:estudos_juridicos_flutter/audiobook_delitos_penas_fundos.dart';
import 'package:estudos_juridicos_flutter/audiobook_legenda_srt.dart';
import 'package:estudos_juridicos_flutter/audiobook_legendas.dart';
import 'package:estudos_juridicos_flutter/audiobooks_secao_inicio.dart';
import 'package:estudos_juridicos_flutter/biblioteca.dart' show LivroBiblioteca;

import 'dart:async';
import 'dart:io';

import 'package:estudos_juridicos_flutter/secoes_inicio.dart';
import 'package:estudos_juridicos_flutter/livro_audio_resumo.dart';
import 'package:estudos_juridicos_flutter/player_global.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:estudos_juridicos_flutter/audiobooks_telas.dart';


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

LivroBiblioteca _livro(String titulo, String colecao, {String capa = ''}) =>
    LivroBiblioteca(
      id: titulo,
      titulo: titulo,
      colecaoId: colecao,
      autor: 'Autor de $titulo',
      capa: capa,
      pdf: 'https://exemplo.invalid/$titulo.pdf',
    );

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
  Future<void> carregar(
    String url, {
    Duration posicaoInicial = Duration.zero,
  }) async {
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

void main() {
  setUp(() {
    // Dos Delitos e das Penas com metade deste audio ja escutada:
    // card, tela Ver todos e retomada leem o mesmo registro.
    SharedPreferences.setMockInitialValues({
      chavePosicaoProgressoAudioInicio('audiobook:dos-delitos-e-das-penas'):
          300000,
      chaveDuracaoProgressoAudioInicio('audiobook:dos-delitos-e-das-penas'):
          600000,
    });
  });

  test('aba Livros: Em Alta, classicos e resto, sem repetir', () {
    final ordenados = ordenarLivrosAudiobooksInicio([
      _livro('Zebra Juridica', 'areas'),
      _livro('A República', 'classicos', capa: 'capa.webp'),
      _livro('Alfa Penal', 'areas'),
      _livro('Beta Civil', 'classicos'),
    ]);
    expect(ordenados.map((l) => l.titulo).toList(), [
      'A República',
      'Beta Civil',
      'Alfa Penal',
      'Zebra Juridica',
    ]);
  });

  testWidgets('so audiobooks, sem alternancia, capa inteira e notas', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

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
              carregarLivros: () async => [
                _livro('Dos Delitos e das Penas', 'classicos'),
                _livro('Alfa Penal', 'areas'),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(find.text('AUDIOBOOKS'), findsOneWidget);
    // Sem alternancia: nada de Livros, Audiobooks (25) ou Resumos.
    expect(
      find.byKey(const Key('inicio-audiobooks-alternancia')),
      findsNothing,
    );
    expect(find.text('Livros (2)'), findsNothing);
    expect(find.text('Audiobooks (25)'), findsNothing);
    expect(find.text('Resumos (42)'), findsNothing);
    expect(
      find.byKey(const Key('inicio-audiobooks-carrossel-audiobooks')),
      findsOneWidget,
    );
    // Notas musicais subindo no fundo vermelho do card.
    expect(find.byKey(const Key('nota-musical-parada-0')), findsWidgets);
    // Progresso guardado aparece no card como metade deste
    // audio, nunca como metade da obra de varias horas.
    expect(
      find.byKey(const Key("[<'inicio-audiobooks-audiobook-0'>]-progresso")),
      findsOneWidget,
    );
    expect(find.text('50% deste áudio'), findsOneWidget);
    // Margem de volta em cima, embaixo e na esquerda, capa
    // inteira em 2/3 sobre a altura ja com a margem descontada,
    // sem cortar o lado direito como os 96 por 164 cortavam.
    final card = tester.getRect(
      find.byKey(const Key('inicio-audiobooks-audiobook-0')),
    );
    final chaveCapa = find.byKey(
      const Key("[<'inicio-audiobooks-audiobook-0'>]-capa"),
    );
    final capa = tester.getRect(chaveCapa);
    // Margem de 10 com zoom central de 1,06 vira 10,6 na tela.
    expect(capa.left, closeTo(card.left + 10.6, .6));
    expect(capa.top, closeTo(card.top + 10.6, .6));
    expect(capa.bottom, closeTo(card.bottom - 10.6, .6));
    expect(capa.width / capa.height, closeTo(2 / 3, .01));
    // Card um pouco menor, de 292 por 188 para 262 por 168,
    // para aparecer mais do segundo livro antes de rolar. Na
    // tela de 360 deste teste, o segundo card mostra cerca de
    // 70 pixels, contra cerca de 40 no tamanho anterior.
    // Zoom central da regra 451: card do meio em 1,06.
    expect(card.width, closeTo(larguraCardAudiobookInicio * 1.06, .6));
    expect(card.height, closeTo(alturaCardAudiobookInicio * 1.06, .6));
    final segundoCard = tester.getRect(
      find.byKey(const Key('inicio-audiobooks-audiobook-1')),
    );
    // Carrossel nasce centralizado com zoom no card do meio:
    // o segundo card aparece parcialmente, sem exigir os 64px
    // do desenho antigo encostado a esquerda.
    expect(360 - segundoCard.left, greaterThan(0));
    expect(card.center.dx, closeTo(180, 24));
    // Arredondada tambem do lado direito: os quatro cantos.
    final recorte = tester.widget<ClipRRect>(
      find.descendant(of: chaveCapa, matching: find.byType(ClipRRect)).first,
    );
    expect(recorte.borderRadius, BorderRadius.circular(12));
    // Clicar no audiobook abre a tela toda dele, igual ao Caso
    // dos Exploradores de Cavernas: sem folha nem alca, capa de
    // fundo ocupando a tela, menu flutuante no topo com a opcao
    // Ver capitulos, descricao, controles e barra de progresso
    // mostrando quanto ja foi escutado.
    await tester.tap(find.byKey(const Key('inicio-audiobooks-audiobook-0')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await _esperarDeferred(
        tester, find.byKey(const Key('tela-audiobook-imersivo-inicio')));
    expect(
      find.byKey(const Key('tela-audiobook-imersivo-inicio')),
      findsOneWidget,
    );
    final telaToda = tester.getRect(
      find.byKey(const Key('tela-audiobook-imersivo-inicio')),
    );
    expect(telaToda.width, closeTo(360, .6));
    expect(telaToda.height, closeTo(900, .6));
    expect(find.byKey(const Key('audio-imersivo-alca-folha')), findsNothing);
    expect(
      find.byKey(const Key('audio-imersivo-fundo-capitulo')),
      findsOneWidget,
    );
    expect(find.byKey(const Key('audio-imersivo-menu-topo')), findsOneWidget);
    expect(
      find.byKey(const Key('audio-imersivo-ver-capitulos')),
      findsNothing,
    );
    expect(
      find.byKey(const Key('audio-imersivo-capitulos-topo')),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('audio-imersivo-chip-capitulo-0')),
      findsOneWidget,
    );
    // Cena do capitulo protagonista, sem caixa cobrindo a
    // imagem: titulo do item que toca e indicador de imagem
    // do momento, correcao do print do Sumario Narrado.
    expect(find.byKey(const Key('audio-imersivo-item-titulo')), findsOneWidget);
    expect(
      find.byKey(const Key('audio-imersivo-imagem-momento')),
      findsOneWidget,
    );
    expect(find.textContaining('Imagem 1 de 3'), findsOneWidget);
    expect(find.byKey(const Key('audio-imersivo-progresso')), findsOneWidget);
    for (var i = 0;
        i < 100 &&
            find.textContaining('50% deste áudio').evaluate().isEmpty;
        i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.textContaining('50% deste áudio'), findsOneWidget);
    expect(find.textContaining('faltam'), findsOneWidget);
    expect(player.faixaAtual?.id, 'audiobook:dos-delitos-e-das-penas');
    // A fila ja nasce com os 47 itens catalogados da obra, sem
    // sumario narrado, regra 459.
    expect(player.fila.length, 47);
    // Retomou de onde parou: metade do audio falso de 10 min.
    expect(player.posicao, const Duration(minutes: 5));
    // Segurar o chip abre a lista da obra catalogada: os 42
    // capitulos tocaveis com duracao, mais apresentacao,
    // frentes e apendice, sem sumario narrado e sem texto de audio nao
    // catalogado para esta obra.
    await tester.longPress(find.byKey(const Key('audio-imersivo-chip-capitulo-0')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(
      find.byKey(const Key('audio-imersivo-lista-capitulos')),
      findsOneWidget,
    );
    expect(find.text('Apresentação da Obra'), findsWidgets);
    expect(
      find.textContaining('Os 42 capítulos estão catalogados'),
      findsOneWidget,
    );
    expect(find.textContaining('Áudio ainda não catalogado'), findsNothing);
    expect(find.text('Tocando agora · 00:25'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Capítulo 42: Conclusão'),
      320,
      scrollable: find.descendant(
        of: find.byKey(const Key('audio-imersivo-lista-capitulos')),
        matching: find.byType(Scrollable),
      ),
    );
    await tester.pump();
    expect(find.text('Capítulo 42: Conclusão'), findsOneWidget);
    expect(find.text('Áudio disponível · 00:26'), findsOneWidget);
    expect(find.textContaining('Áudio ainda não catalogado'), findsNothing);
    await tester.scrollUntilVisible(
      find.text('Apêndice'),
      320,
      scrollable: find.descendant(
        of: find.byKey(const Key('audio-imersivo-lista-capitulos')),
        matching: find.byType(Scrollable),
      ),
    );
    await tester.pump();
    expect(find.text('Áudio disponível · 53:17'), findsOneWidget);
    await tester.tap(find.byKey(const Key('audio-imersivo-fechar-capitulos')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.byKey(const Key('audio-imersivo-voltar')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    // Esvazia o prazo honesto de 20s do player falso.
    await tester.pump(const Duration(seconds: 21));
  });

  testWidgets('Ver todos abre tela dedicada e item abre tela toda', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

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
              carregarLivros: () async => [
                _livro('Dos Delitos e das Penas', 'classicos'),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(find.text('Ver todos'), findsOneWidget);
    await tester.tap(find.byKey(const Key('inicio-audiobooks-ver-todos')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await _esperarDeferred(
        tester, find.byKey(const Key('tela-audiobooks-todos-inicio')));
    expect(
      find.byKey(const Key('tela-audiobooks-todos-inicio')),
      findsOneWidget,
    );
    expect(find.text('25 audiobooks'), findsOneWidget);
    expect(find.byKey(const Key('audiobooks-busca-preta-padrao')), findsOneWidget);
    expect(
      find.byKey(const Key('audiobooks-painel-padrao-aulas')),
      findsOneWidget,
    );
    expect(find.byKey(const Key('audiobooks-capa')), findsOneWidget);
    for (final acao in ['desempenho', 'favoritos', 'recentes', 'em alta']) {
      expect(find.byKey(Key('audiobooks-atalho-$acao')), findsOneWidget);
    }
    await tester.ensureVisible(find.byKey(const Key('audiobooks-favorito-0')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('audiobooks-favorito-0')));
    await tester.pump();
    await tester.drag(find.byType(CustomScrollView), const Offset(0, 700));
    await tester.pump();
    // Regra 543: os 4 atalhos abrem tela nova dedicada.
    for (final (atalho, tela) in [
      ('favoritos', 'favoritos'),
      ('recentes', 'recentes'),
      ('em alta', 'alta'),
      ('desempenho', 'desempenho'),
    ]) {
      await tester.tap(find.byKey(Key('audiobooks-atalho-$atalho')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(
        find.byKey(Key('tela-atalho-audiobooks-$tela')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(Key('audiobooks-atalho-voltar-$tela')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
    }
    await tester.scrollUntilVisible(
      find.byKey(const Key('audiobooks-todos-item-0')),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.byKey(const Key('audiobooks-todos-item-0')), findsOneWidget);
    expect(find.text('50% deste áudio'), findsOneWidget);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, 1200));
    await tester.pump();

    // Busca filtra pelo titulo sem depender de acento.
    await tester.enterText(
      find.byKey(const Key('audiobooks-busca-preta-padrao')),
      'etica',
    );
    // Busca tem debounce de 220 ms: avancar o relogio falso.
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.byKey(const Key('audiobooks-todos-item-2')), findsOneWidget);
    // Exploradores aparece na busca e na lista, em segundo lugar.
    await tester.enterText(
      find.byKey(const Key('audiobooks-busca-preta-padrao')),
      'exploradores',
    );
    // Busca tem debounce de 220 ms: avancar o relogio falso.
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.byKey(const Key('audiobooks-todos-item-1')), findsOneWidget);
    expect(find.textContaining('10 capítulos'), findsOneWidget);
    await tester.enterText(
      find.byKey(const Key('audiobooks-busca-preta-padrao')),
      'delitos',
    );
    // Busca tem debounce de 220 ms: avancar o relogio falso.
    await tester.pump(const Duration(milliseconds: 350));
    // Secao de capitulos da busca empurra o card da obra para
    // baixo da dobra: rolar ate ele nascer na lista preguicosa.
    await tester.scrollUntilVisible(
      find.byKey(const Key('audiobooks-todos-item-0')),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.byKey(const Key('audiobooks-todos-item-0')), findsOneWidget);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, 1200));
    await tester.pump(const Duration(milliseconds: 350));
    await tester.enterText(
      find.byKey(const Key('audiobooks-busca-preta-padrao')),
      'zzz sem audiobook',
    );
    // Busca tem debounce de 220 ms: avancar o relogio falso.
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('Nenhum audiobook ou capítulo com esse nome.'),
        findsOneWidget);
    await tester.enterText(find.byKey(const Key('audiobooks-busca-preta-padrao')), '');
    await tester.pump(const Duration(milliseconds: 350));
    // Tocar no audiobook abre a tela toda dele, com capa de
    // fundo, menu no topo e chips, sem folha nem alca.
    await tester.scrollUntilVisible(
      find.byKey(const Key('audiobooks-todos-item-0')),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('audiobooks-todos-item-0')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await _esperarDeferred(
        tester, find.byKey(const Key('tela-audiobook-imersivo-inicio')));
    expect(
      find.byKey(const Key('tela-audiobook-imersivo-inicio')),
      findsOneWidget,
    );
    expect(find.byKey(const Key('audio-imersivo-alca-folha')), findsNothing);
    expect(
      find.byKey(const Key('audio-imersivo-fundo-capitulo')),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('audio-imersivo-ver-capitulos')),
      findsNothing,
    );
    for (var i = 0;
        i < 100 &&
            find.textContaining('50% deste áudio').evaluate().isEmpty;
        i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.textContaining('50% deste áudio'), findsOneWidget);
    expect(player.faixaAtual?.id, 'audiobook:dos-delitos-e-das-penas');
    expect(player.posicao, const Duration(minutes: 5));
    await tester.tap(find.byKey(const Key('audio-imersivo-voltar')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(seconds: 21));
  });

  testWidgets('no Inicio Pratique e fixe vem antes de Audiobooks', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: child!,
        ),
        home: Scaffold(
          body: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: SecoesInicioVacatio(
                abrirBiblioteca: (_) {},
                abrirAulas: (_) {},
                carregarLivrosAudiobooks: () async => const [],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();

    final audiobooks = tester.getTopLeft(find.text('AUDIOBOOKS')).dy;
    final pratique = tester.getTopLeft(find.text('PRATIQUE E FIXE')).dy;
    final aprenda = tester.getTopLeft(find.text('APRENDA EM ÁUDIO')).dy;
    expect(pratique, lessThan(aprenda));
    expect(aprenda, lessThan(audiobooks));
    // Carrossel de volta uma vez so no Inicio, sem duplicar o
    // card Audiobooks do Aprenda em audio.
    expect(find.byKey(const Key('inicio-audiobooks-secao')), findsOneWidget);
    expect(
      find.byKey(const Key('inicio-audiobooks-carrossel-audiobooks')),
      findsOneWidget,
    );
    // Card do Aprenda em audio: no carrossel infinito a copia
    // base pode nao estar montada, vale qualquer copia dele.
    // Arrastar a fileira do Aprenda ate o card nascer.
    Finder cardsAudiobooksAprenda() => find.byWidgetPredicate((w) {
          final chave = w.key;
          return chave is ValueKey<String> &&
              (chave.value == 'inicio-audiobooks' ||
                  chave.value.startsWith('inicio-audiobooks-copia-'));
        });
    for (var i = 0; i < 12 && cardsAudiobooksAprenda().evaluate().isEmpty; i++) {
      await tester.dragFrom(
        Offset(330, aprenda + 130),
        const Offset(-220, 0),
      );
      await tester.pump(const Duration(milliseconds: 350));
    }
    expect(
      find.byWidgetPredicate((w) {
        final chave = w.key;
        return chave is ValueKey<String> &&
            (chave.value == 'inicio-audiobooks' ||
                chave.value.startsWith('inicio-audiobooks-copia-'));
      }),
      findsWidgets,
    );
  });

  test('catalogo de Dos Delitos: 47 itens sem sumario, 42 capitulos', () {
    expect(itensAudiobookDelitosPenas.length, 47);
    final capitulos = capitulosAudiobookDelitosPenas;
    expect(capitulos.length, 42);
    expect(capitulos.map((c) => c.numero).toList(), [
      for (var n = 1; n <= 42; n++) n,
    ]);
    expect(itensAudiobookDelitosPenas.map((i) => i.id).toSet().length, 47);
    expect(
      itensAudiobookDelitosPenas.map((i) => i.audioUrl).toSet().length,
      47,
    );
    // Regra 459: sumario nunca narrado, nem aqui nem em outro livro.
    expect(itensAudiobookDelitosPenas.any((i) => i.id == 'sumario'), isFalse);
    for (final item in itensAudiobookDelitosPenas) {
      expect(
        item.audioUrl,
        startsWith(
          'https://pub-2253df1d9e164219b3c862e4877c6f3f.r2.dev/'
          'audiobooks/dos-delitos-e-das-penas/',
        ),
      );
      expect(item.audioUrl, endsWith('.mp3'));
      expect(item.duracaoSegundos, greaterThan(0));
      expect(item.duracaoFormatada, matches(RegExp(r'^\d\d:\d\d$')));
      expect(item.titulo.trim(), isNotEmpty);
    }
    // Extras na ordem da obra, antes e depois dos capitulos.
    expect(itensAudiobookDelitosPenas.take(4).map((i) => i.titulo).toList(), [
      'Apresentação da Obra',
      'Frente: Apresentação',
      'Frente: Biografia do Autor',
      'Frente: Prefácio do Autor',
    ]);
    expect(itensAudiobookDelitosPenas.last.titulo, 'Apêndice');
    expect(capitulos.first.titulo, 'Capítulo 01: Introdução');
    expect(capitulos.first.arquivo, 'capitulo-01-introducao.mp3');
    expect(capitulos[11].titulo, 'Capítulo 12: Da questão ou tortura');
    expect(capitulos[11].duracaoFormatada, '14:55');
    expect(capitulos.last.titulo, 'Capítulo 42: Conclusão');
    // Faixa do capitulo: id estavel, titulo do capitulo,
    // subtitulo da obra e capa herdada para a notificacao.
    final faixa = faixaItemDelitosPenas(
      capitulos[11],
      capaUrl: 'https://exemplo.invalid/capa.jpg',
    );
    expect(faixa.id, 'audiobook:dos-delitos-e-das-penas:capitulo-12');
    expect(faixa.titulo, 'Capítulo 12: Da questão ou tortura');
    expect(faixa.subtitulo, 'Dos Delitos e das Penas');
    expect(faixa.url, capitulos[11].audioUrl);
    expect(faixa.capaUrl, 'https://exemplo.invalid/capa.jpg');
    // Apresentacao mantem o id antigo, progresso ja guardado.
    expect(
      idFaixaItemDelitosPenas(itensAudiobookDelitosPenas.first),
      'audiobook:dos-delitos-e-das-penas',
    );
  });

  testWidgets('tocar num capitulo chama a faixa dele no player global', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final player = PlayerGlobalVacatio(motor: _MotorFalso());
    await tester.pumpWidget(
      MaterialApp(
        home: TelaAudiobookImersivoInicio(
          audiobook: audiobooksLivrosClassicos.first,
          livro: _livro(
            'Dos Delitos e das Penas',
            'classicos',
            capa: 'https://exemplo.invalid/capa.jpg',
          ),
          player: player,
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(player.fila.length, 47);
    expect(player.faixaAtual?.capaUrl, 'https://exemplo.invalid/capa.jpg');

    await tester.longPress(find.byKey(const Key('audio-imersivo-chip-capitulo-0')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.scrollUntilVisible(
      find.text('Capítulo 12: Da questão ou tortura'),
      320,
      scrollable: find.descendant(
        of: find.byKey(const Key('audio-imersivo-lista-capitulos')),
        matching: find.byType(Scrollable),
      ),
    );
    await tester.pump();
    expect(find.text('Áudio disponível · 14:55'), findsOneWidget);
    await tester.tap(find.text('Capítulo 12: Da questão ou tortura'));
    await tester.pump();
    // Espera a folha fechar, senao o titulo aparece na lista e
    // na caixa de informacoes ao mesmo tempo.
    await tester.pump(const Duration(milliseconds: 600));

    final faixa = player.faixaAtual;
    expect(faixa?.id, 'audiobook:dos-delitos-e-das-penas:capitulo-12');
    expect(faixa?.titulo, 'Capítulo 12: Da questão ou tortura');
    expect(faixa?.subtitulo, 'Dos Delitos e das Penas');
    expect(
      faixa?.url,
      endsWith('audiobook-capitulo-cap12-da-questao-ou-tortura.mp3'),
    );
    expect(faixa?.capaUrl, 'https://exemplo.invalid/capa.jpg');
    expect(player.fila.length, 47);
    expect(player.indiceAtual, 15);
    // Fundo do capitulo continua na tela e a caixa de
    // informacoes mostra o capitulo que esta tocando.
    expect(
      find.byKey(const Key('audio-imersivo-fundo-capitulo')),
      findsOneWidget,
    );
    expect(find.text('Capítulo 12: Da questão ou tortura'), findsOneWidget);

    // A fila avanca para o capitulo seguinte sozinha no player.
    await player.proxima();
    await tester.pump();
    expect(
      player.faixaAtual?.id,
      'audiobook:dos-delitos-e-das-penas:capitulo-13',
    );
    expect(
      find.text('Capítulo 13: Da duração do processo e da prescrição'),
      findsOneWidget,
    );
    await tester.pump(const Duration(seconds: 21));
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('Etica no player unico: fila, chips, legenda SRT e olho', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    CacheLegendaSrtAudiobook.limparMemoria();

    final player = PlayerGlobalVacatio(motor: _MotorFalso());
    await tester.pumpWidget(
      MaterialApp(
        home: TelaAudiobookImersivoInicio(
          audiobook: audiobooksLivrosClassicos[2],
          player: player,
          buscadorSrt: (url) async =>
              '1\n00:00:00,000 --> 00:00:09,000\n'
              'Legenda real do trecho que toca.\n\n'
              '2\n00:00:09,000 --> 00:00:20,000\n'
              'Segundo trecho da legenda.\n',
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    // 12 catalogados menos o Sumario Narrado, regra 459.
    expect(player.fila.length, 11);
    expect(player.faixaAtual?.id, 'audiobook:etica-a-nicomaco');
    expect(
      find.byKey(const Key('audio-imersivo-capitulos-topo')),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('audio-imersivo-fundo-trecho')),
      findsOneWidget,
    );
    expect(find.text('TRECHO 1 DE 11'), findsOneWidget);
    expect(find.text('Legenda real do trecho que toca.'), findsOneWidget);
    expect(find.textContaining('Sumário Narrado'), findsNothing);

    // Lista completa com todos os trechos, sem sumario.
    await tester.longPress(find.byKey(const Key('audio-imersivo-chip-capitulo-0')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.textContaining('11 trechos'), findsOneWidget);
    expect(find.textContaining('sem sumário narrado'), findsOneWidget);
    // Tocar no segundo trecho troca a faixa na fila.
    await tester.tap(find.text('Capítulo 01 — Livro I'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(player.faixaAtual?.id, 'audiobook:etica-a-nicomaco:trecho-02');
    expect(find.text('TRECHO 2 DE 11'), findsOneWidget);

    // Chavinha olho oculta legenda, titulo e capitulos.
    await tester.tap(find.byKey(const Key('audio-imersivo-so-imagem')));
    await tester.pump();
    expect(find.byKey(const Key('audio-imersivo-legenda')), findsNothing);
    expect(
      find.byKey(const Key('audio-imersivo-capitulos-topo')),
      findsNothing,
    );
    await tester.tap(find.byKey(const Key('audio-imersivo-mostrar-tudo')));
    await tester.pump();
    expect(
      find.byKey(const Key('audio-imersivo-capitulos-topo')),
      findsOneWidget,
    );

    await tester.pump(const Duration(seconds: 21));
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });

  test('catalogo completo com 25 obras e Exploradores honesto', () {
    expect(audiobooksLivrosClassicos, hasLength(25));
    expect(audiobooksLivrosClassicos.map((a) => a.slug).toSet(), hasLength(25));
    final exploradores = audiobooksLivrosClassicos[1];
    expect(exploradores.slug, 'o-caso-dos-exploradores-de-cavernas');
    expect(exploradores.capitulos, 10);
    expect(exploradores.duracao, '1h 54min');
    expect(exploradores.audioUrl, isEmpty);
    // Regra 463: capa da Editora 34 no R2, banco so com link.
    final crime = audiobookDoLivroClassico('crime-e-castigo');
    expect(crime, isNotNull);
    expect(crime!.autor, 'Fiódor Dostoiévski');
    expect(
      crime.capaUrl,
      endsWith('/capas/audiobooks/crime-e-castigo-editora34.webp'),
    );
    final inicio = File('lib/audiobooks_inicio.dart').readAsStringSync();
    expect(
      inicio,
      contains('/capas/audiobooks/crime-e-castigo-editora34.webp'),
    );
    expect(inicio, isNot(contains('crime_e_castigo_manual.jpg')));
    // Regra 467: 50 Discursos L&PM no R2 e capa propria
    // vencendo a generica da Biblioteca no card.
    final discursos =
        audiobookDoLivroClassico('50-discursos-que-marcaram-o-mundo-moderno');
    expect(discursos, isNotNull);
    expect(discursos!.autor, 'Andrew Burnet');
    expect(
      discursos.capaUrl,
      endsWith('/capas/audiobooks/50-discursos-lpm.webp'),
    );
    expect(
      inicio,
      contains('/capas/audiobooks/50-discursos-lpm.webp'),
    );
    final secao = File(
      'lib/audiobooks_secao_inicio.dart',
    ).readAsStringSync();
    expect(secao, contains('child: capaMiniAsset.isNotEmpty'));
    expect(
      secao.indexOf('child: capaMiniAsset.isNotEmpty'),
      lessThan(secao.indexOf('CapaLivroInternaBiblioteca(livro, raio: 0)')),
    );
    for (final slug in [
      '1984',
      '50-discursos-que-marcaram-o-mundo-moderno',
      'como-as-democracias-morrem',
      'a-revolucao-dos-bichos',
      'o-monge-e-o-executivo',
      'o-mundo-assombrado-pelos-demonios',
      'o-mundo-de-sofia',
      'o-ultimo-dia-de-um-condenado',
    ]) {
      final obra = audiobookDoLivroClassico(slug);
      expect(obra, isNotNull, reason: slug);
      expect(obra!.audioUrl, startsWith('https://'), reason: slug);
      expect(obra.autor, isNotEmpty, reason: slug);
    }
  });

  test('fundos de Dos Delitos e das Penas, 42 capitulos e 126 imagens', () {
    expect(capitulosDelitosPenas.length, 42);
    expect(capitulosDelitosPenas.first, 'Introdução');
    expect(capitulosDelitosPenas[11], 'Da tortura');
    expect(capitulosDelitosPenas.last, 'Conclusão');
    final urls = urlsFundosDelitosPenas();
    expect(urls.length, 126);
    expect(urls.toSet().length, 126);
    expect(
      urlFundoDelitosPenas(1, 1),
      endsWith(
        '/audiobooks/dos-delitos-e-das-penas/fundos/'
        'capitulo-01-momento-1.webp',
      ),
    );
    expect(urlFundoDelitosPenas(42, 3), endsWith('capitulo-42-momento-3.webp'));
    // Cena 3 por 4 inteira no topo, igual aos Exploradores,
    // nunca cover na tela alta cortando o motivo do capitulo.
    // Proximo capitulo precarregado para a troca nao esperar.
    final tela = File('lib/audiobooks_telas.dart').readAsStringSync();
    expect(tela, contains('aspectRatio: 3 / 4'));
    expect(tela, contains('urlFundoDelitosPenas(_capituloFundo + 1, 1)'));
    expect(tela, contains('loadingBuilder:'));
    // A imagem do capitulo tambem aparece na lista Ver
    // capitulos, nao so atras do texto como fundo.
    expect(tela, contains('audio-imersivo-capitulo-imagem-'));
    expect(tela, contains('item.capitulo,'));
    // Partes fora dos capitulos com imagem propria, 5 partes
    // e 15 imagens, sem sumario na rotacao, regra 459.
    expect(partesFundoDelitosPenas.length, 5);
    final urlsPartes = urlsFundosPartesDelitosPenas();
    expect(urlsPartes.length, 15);
    expect(urlsPartes.toSet().length, 15);
    expect(urlFundoParteDelitosPenas('sumario', 1), isEmpty);
    expect(urlFundoParteDelitosPenas('desconhecido', 1), isEmpty);
    expect(tela, contains('_urlFundoAtual'));
    expect(tela, contains('audio-imersivo-imagem-momento'));
  });

  test('padrao unico audiobooks capitulos no topo e legenda real', () {
    final telas = File('lib/audiobooks_telas.dart').readAsStringSync();
    expect(telas, contains("Key('audio-imersivo-capitulos-topo')"));
    expect(telas, contains('audio-imersivo-chip-capitulo-'));
    expect(telas, contains('_centralizarChipAtual'));
    expect(telas, contains("Key('audio-imersivo-legenda')"));
    expect(telas, contains('legendaTrechos'));
    final legendas = File('lib/audiobook_legendas.dart').readAsStringSync();
    expect(legendas, contains('legendasAudiobookInicio'));
    expect(legendas, contains('nunca legenda'));
    final exploradores = File('lib/audiobook_imersivo.dart').readAsStringSync();
    expect(exploradores, contains("Key('audiobook-imersivo-capitulos-topo')"));
    expect(exploradores, contains("Key('audiobook-imersivo-legenda')"));
  });

  test('regra 458 Dos Delitos legenda por item igual Exploradores', () {
    // Legenda real por item do catalogo, nao so pelo slug:
    // fonte com 48 itens e 2414 trechos, catalogo com 47
    // itens sem sumario, legenda fechada com 2407 trechos.
    expect(legendasDosDelitosPorItem.length, 47);
    expect(
      legendasDosDelitosPorItem.values.fold<int>(
        0,
        (soma, trechos) => soma + trechos.length,
      ),
      2407,
    );
    expect(legendasDosDelitosPorItem['apresentacao-do-livro'], isNotEmpty);
    expect(legendasDosDelitosPorItem['capitulo-01'], isNotEmpty);
    expect(legendasDosDelitosPorItem['capitulo-41']!.length, 117);
    expect(legendasDosDelitosPorItem['capitulo-42']!.length, 3);
    expect(legendasDosDelitosPorItem['apendice']!.length, 506);
    expect(legendasDosDelitosPorItem.containsKey('sumario'), isFalse);
    final telas = File('lib/audiobooks_telas.dart').readAsStringSync();
    expect(telas, contains('legendasDosDelitosPorItem'));
    expect(telas, contains('_legendaItemAtual'));
    expect(telas, contains('trechosTempo[i].inicio'));
    // Titulo do menu do topo completo, 2 linhas sem cortar.
    expect(
      telas,
      contains('widget.titulo,\n                      maxLines: 2,'),
    );
    // Regra 497: sem icone de lista ao lado dos chips, os
    // capitulos ja estao na alternancia e duplicava. Lista
    // completa so segurando o chip.
    expect(telas, isNot(contains('audio-imersivo-ver-capitulos')));
    expect(telas, isNot(contains('Icons.format_list_bulleted_rounded')));
    expect(telas, contains('onLongPress: () => unawaited(_abrirCapitulos())'));
    expect(telas, contains('width: 58,\n                              height: 58,'));
    expect(telas, isNot(contains("Text('Ver capítulos')")));
    expect(telas, isNot(contains("label: const Text('Ver capítulos')")));
    // Chavinha olho continua no topo.
    expect(telas, contains('audio-imersivo-so-imagem'));
    expect(telas, contains('Icons.visibility_off_rounded'));
  });

  test('player unico 23 obras, 506 trechos, sem sumario, SRT e fundos', () {
    // 526 catalogados menos 20 sumarios narrados, regra 459.
    expect(catalogoTrechosAudiobooks.length, 23);
    final todos = catalogoTrechosAudiobooks.values
        .expand((itens) => itens)
        .toList();
    expect(todos.length, 506);
    expect(todos.where((i) => !i.tocavel).length, 2);
    expect(
      todos.where((i) => i.titulo.toLowerCase().startsWith('sumário')),
      isEmpty,
    );
    expect(todos.map((i) => i.caminhoAudio).toSet().length, todos.length);
    for (final entrada in catalogoTrechosAudiobooks.entries) {
      expect(entrada.value.first.indice, 0, reason: entrada.key);
      expect(
        idFaixaItemAudiobookCatalogo(entrada.value.first),
        'audiobook:${entrada.key}',
      );
      for (final item in entrada.value) {
        expect(item.audioUrl, startsWith('https://'), reason: item.titulo);
        expect(item.srtUrl, endsWith('.srt'), reason: item.titulo);
        expect(
          item.urlFundoMomento(2),
          endsWith(
            '/audiobooks/${item.slug}/fundos/'
            'trecho-${(item.indice + 1).toString().padLeft(2, '0')}'
            '-momento-2.webp',
          ),
        );
      }
    }
    // Dos Delitos e Exploradores nao entram neste catalogo:
    // tem catalogo proprio, 47 e 10 trechos.
    expect(itensAudiobookCatalogo('dos-delitos-e-das-penas'), isEmpty);
    expect(
      itensAudiobookCatalogo('o-caso-dos-exploradores-de-cavernas'),
      isEmpty,
    );
    // Catalogo e SRT fora da abertura, deferred regra 442:
    // so a tela pesada importa os dois.
    final telas = File('lib/audiobooks_telas.dart').readAsStringSync();
    expect(telas, contains("import 'audiobook_catalogo_obras.dart';"));
    expect(telas, contains("import 'audiobook_legenda_srt.dart';"));
    expect(telas, contains('_filaCatalogo'));
    expect(telas, contains('_carregarLegendaSrt'));
    expect(telas, contains('audio-imersivo-fundo-trecho'));
    expect(telas, contains('Legenda ainda não disponível neste trecho.'));
    final secao = File('lib/audiobooks_secao_inicio.dart').readAsStringSync();
    expect(secao, isNot(contains('audiobook_catalogo_obras')));
    expect(secao, isNot(contains('audiobook_legenda_srt')));
  });

  test('SRT real parseia com tempo e cache nao baixa de novo', () async {
    CacheLegendaSrtAudiobook.limparMemoria();
    var buscas = 0;
    Future<String?> buscador(String url) async {
      buscas++;
      return '1\r\n00:00:01,500 --> 00:00:04,000\r\n'
          'Primeiro <i>trecho</i> real.\r\n\r\n'
          '2\n00:01:00,000 --> 00:01:05,250\n'
          'Segundo trecho\nem duas linhas.\n\n'
          'bloco sem tempo fora\n';
    }

    const url = 'https://exemplo.invalid/obra/intro.srt';
    final trechos = await CacheLegendaSrtAudiobook.carregar(
      url,
      buscador: buscador,
    );
    expect(trechos.length, 2);
    expect(trechos.first.inicio, 1.5);
    expect(trechos.first.fim, 4.0);
    expect(trechos.first.texto, 'Primeiro trecho real.');
    expect(trechos.last.texto, 'Segundo trecho em duas linhas.');
    // Memoria da sessao: segunda leitura nao busca de novo.
    await CacheLegendaSrtAudiobook.carregar(url, buscador: buscador);
    expect(buscas, 1);
    // Aparelho: sem memoria, le do cache guardado.
    CacheLegendaSrtAudiobook.limparMemoria();
    final doAparelho = await CacheLegendaSrtAudiobook.carregar(
      url,
      buscador: buscador,
    );
    expect(doAparelho.length, 2);
    expect(buscas, 1);
    // Sem SRT respondendo, vazio honesto, nunca inventado.
    final vazio = await CacheLegendaSrtAudiobook.carregar(
      'https://exemplo.invalid/obra/sem-legenda.srt',
      buscador: (url) async => null,
    );
    expect(vazio, isEmpty);
    expect(lerSrtAudiobook(''), isEmpty);
  });

  test('regra 449 chavinha olho oculta tudo menos imagem', () {
    final telas = File('lib/audiobooks_telas.dart').readAsStringSync();
    final imersivo = File('lib/audiobook_imersivo.dart').readAsStringSync();
    expect(telas, contains('audio-imersivo-so-imagem'));
    expect(telas, contains('audio-imersivo-mostrar-tudo'));
    expect(imersivo, contains('audiobook-imersivo-so-imagem'));
    expect(imersivo, contains('audiobook-imersivo-mostrar-tudo'));
  });
}
