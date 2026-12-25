// Trava da regra 484: player fluido, sem engasgar no toque e
// sem miniplayer atras da folha, correcoes de Wesley em
// 2026-12-23. Lei Seca abre so o artigo clicado, sem fila
// embaixo, lista leve e estudo so do artigo clicado.
import 'dart:async';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:estudos_juridicos_flutter/player_global.dart';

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
    _duracao.add(const Duration(minutes: 8));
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
  testWidgets(
    'folha aberta esconde miniplayer antes de subir e so volta ao fechar',
    (tester) async {
      final player = PlayerGlobalVacatio(motor: _MotorFalso());
      addTearDown(player.dispose);
      unawaited(
        player.tocarFaixa(
          const FaixaPlayerGlobal(
            id: 'lei-seca-cp-artigo-1',
            titulo: 'Art. 1 · Código Penal',
            subtitulo: 'Lei Seca em áudio',
            url: 'https://exemplo.invalid/cp1.mp3',
            mostrarFila: false,
          ),
        ),
      );
      late BuildContext contexto;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) {
                contexto = context;
                return MiniplayerGlobalVacatio(player: player);
              },
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.byKey(const Key('miniplayer-global')), findsOneWidget);
      expect(player.fila.length, 1);
      expect(player.faixaAtual!.mostrarFila, isFalse);

      // Abrir registra antes da subida: no primeiro quadro da
      // folha o miniplayer ja sumiu, nunca atras dela.
      final abertura = abrirFolhaPlayerGlobal(contexto, player: player);
      await tester.pump();
      expect(player.folhaPlayerAberta, isTrue);
      expect(find.byKey(const Key('miniplayer-global')), findsNothing);
      await tester.pump(const Duration(milliseconds: 700));
      expect(find.byKey(const Key('folha-player-global')), findsOneWidget);
      expect(find.byKey(const Key('miniplayer-global')), findsNothing);
      // Sem fila embaixo para artigo unico da Lei Seca.
      expect(find.text('Fila'), findsNothing);

      // Segunda abertura nao empilha folha.
      unawaited(abrirFolhaPlayerGlobal(contexto, player: player));
      await tester.pump();
      expect(find.byKey(const Key('folha-player-global')), findsOneWidget);

      Navigator.of(contexto).pop();
      // Sem pumpAndSettle: o miniplayer volta tocando, com
      // animacao viva, e o settle nunca assenta. Avancar em
      // passos curtos roda a saida da folha quadro a quadro.
      for (var i = 0; i < 30 && player.folhaPlayerAberta; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      await abertura;
      expect(player.folhaPlayerAberta, isFalse);
      expect(find.byKey(const Key('miniplayer-global')), findsOneWidget);
    },
  );

  test('toque nao espera rede nem carga antes de abrir a folha', () {
    final leiSeca = File('lib/lei_seca_audio.dart').readAsStringSync();
    expect(leiSeca, contains('unawaited(registrarPlayLeiSecaConta'));
    expect(leiSeca, contains('unawaited(player.tocarFaixa'));
    expect(leiSeca, contains('buscarEstudoArtigoLeiSeca'));
    expect(leiSeca, contains('buscarArtigosLeiSecaLeve'));
    expect(leiSeca, isNot(contains('filaArtigos')));
    for (final caminho in [
      'lib/sumulas_audio.dart',
      'lib/pilulas.dart',
      'lib/questoes_comentadas_audio.dart',
    ]) {
      final fonte = File(caminho).readAsStringSync();
      expect(
        fonte,
        isNot(contains('await PlayerGlobalVacatio.instancia.tocarFaixa')),
        reason: caminho,
      );
      expect(fonte, isNot(contains('await _player.tocarFila')), reason: caminho);
      expect(fonte, isNot(contains('await _player.tocarFaixa')), reason: caminho);
    }
    final audiobooks = File('lib/audiobooks_telas.dart').readAsStringSync();
    expect(audiobooks, contains('unawaited(widget.player.tocarFila'));
    final global = File('lib/player_global.dart').readAsStringSync();
    expect(global, contains('precarregarTranscricaoPlayerEstudos()'));
    expect(global, contains('estiloFolhaResponsivaEstudos(context)'));
    expect(global, isNot(contains('Curves.elasticOut')));
    expect(global, contains('_janelaFila'));
    final conta = File('lib/lei_seca_conta.dart').readAsStringSync();
    expect(conta, contains('colunasLevesArtigosLeiSeca'));
    expect(
      conta.split('colunasLevesArtigosLeiSeca =').last.split(';').first,
      isNot(contains('audio_transcricao')),
    );
  });

  test('lei seca e funcoes de audio so entram deferred', () {
    final rotas = File('lib/rotas_deferred.dart').readAsStringSync();
    for (final arquivo in [
      'lei_seca_audio',
      'sumulas_audio',
      'pilulas',
      'audioaulas',
      'audiobooks_telas',
      'player_transcricao',
    ]) {
      expect(
        rotas,
        contains("import '$arquivo.dart' deferred as"),
        reason: arquivo,
      );
    }
    final main = File('lib/main.dart').readAsStringSync();
    expect(main, isNot(contains("import 'lei_seca_audio.dart'")));
  });
}
