import 'dart:async';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:estudos_juridicos_flutter/player_global.dart';

class _MotorFalso extends MotorAudioVacatio {
  final _posicao = StreamController<Duration>.broadcast();
  final _duracao = StreamController<Duration?>.broadcast();
  final _tocando = StreamController<bool>.broadcast();
  final _carregando = StreamController<bool>.broadcast();
  final _terminou = StreamController<void>.broadcast();
  final carregadas = <String>[];

  @override
  Stream<Duration> get posicao => _posicao.stream;
  @override
  Stream<Duration?> get duracao => _duracao.stream;
  @override
  Stream<bool> get tocando => _tocando.stream;
  @override
  Stream<bool> get carregando => _carregando.stream;
  @override
  Stream<void> get terminou => _terminou.stream;

  @override
  Future<void> carregar(
    String url, {
    Duration posicaoInicial = Duration.zero,
  }) async {
    carregadas.add(url);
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

FaixaPlayerGlobal _faixa(String id) => FaixaPlayerGlobal(
  id: id,
  titulo: 'Audiobook teste',
  subtitulo: 'Audiobook',
  url: 'https://exemplo.invalid/$id.mp3',
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'regra 607 abertura repetida executa uma vez e libera ao fechar',
    () async {
      var aberturas = 0;
      final liberar = Completer<void>();
      Future<void> abrir() async {
        aberturas++;
        await liberar.future;
      }

      final primeira = abrirUmaVezAudioEstudos('teste-audiobook', abrir);
      final segunda = abrirUmaVezAudioEstudos('teste-audiobook', abrir);
      final terceira = abrirUmaVezAudioEstudos('teste-audiobook', abrir);
      expect(aberturas, 1);
      expect(identical(primeira, segunda), isTrue);
      expect(identical(segunda, terceira), isTrue);
      expect(aberturaAudioEmAndamentoEstudos('teste-audiobook'), isTrue);

      liberar.complete();
      await Future.wait([primeira, segunda, terceira]);
      expect(aberturaAudioEmAndamentoEstudos('teste-audiobook'), isFalse);

      await abrirUmaVezAudioEstudos('teste-audiobook', () async {
        aberturas++;
      });
      expect(aberturas, 2);
    },
  );

  test('regra 607 mesma fila tocando nao recarrega nem reinicia', () async {
    final motor = _MotorFalso();
    final player = PlayerGlobalVacatio(motor: motor);
    await player.tocarFila([_faixa('audiobook:a')]);
    await Future<void>.delayed(Duration.zero);
    expect(player.tocando, isTrue);
    expect(motor.carregadas, hasLength(1));

    await player.tocarFila([_faixa('audiobook:a')]);
    await player.tocarFaixa(_faixa('audiobook:a'));
    expect(motor.carregadas, hasLength(1));
    player.dispose();
  });

  testWidgets('regra 607 miniplayer volta ao cobrir e sair da tela imersiva', (
    tester,
  ) async {
    final player = PlayerGlobalVacatio(motor: _MotorFalso());
    await player.tocarFila([_faixa('audiobook:a')]);
    await tester.pump();

    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => PlayerGlobalOverlayVacatio(
          player: player,
          child: child ?? const SizedBox.shrink(),
        ),
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: FilledButton(
                key: const Key('abrir-imersivo'),
                onPressed: () => Navigator.of(context).push<void>(
                  MaterialPageRoute<void>(
                    builder: (_) => OcultarMiniplayerEnquantoRotaAtualEstudos(
                      player: player,
                      child: Builder(
                        builder: (contextoImersivo) => Scaffold(
                          body: Center(
                            child: FilledButton(
                              key: const Key('cobrir-imersivo'),
                              onPressed: () =>
                                  Navigator.of(contextoImersivo).push<void>(
                                    MaterialPageRoute<void>(
                                      builder: (_) => const Scaffold(
                                        body: Center(child: Text('Livro')),
                                      ),
                                    ),
                                  ),
                              child: const Text('Ver livro'),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                child: const Text('Audiobook'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.byKey(const Key('miniplayer-global')), findsOneWidget);

    await tester.tap(find.byKey(const Key('abrir-imersivo')));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump();
    expect(find.byKey(const Key('miniplayer-global')), findsNothing);
    expect(player.miniplayerGlobalOculto, isTrue);

    await tester.tap(find.byKey(const Key('cobrir-imersivo')));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump();
    expect(find.text('Livro'), findsOneWidget);
    expect(find.byKey(const Key('miniplayer-global')), findsOneWidget);
    expect(player.miniplayerGlobalOculto, isFalse);

    final navegador = tester.state<NavigatorState>(find.byType(Navigator));
    navegador.pop();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump();
    expect(find.byKey(const Key('miniplayer-global')), findsNothing);
    expect(player.miniplayerGlobalOculto, isTrue);

    navegador.pop();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump();
    expect(find.byKey(const Key('miniplayer-global')), findsOneWidget);
    expect(player.miniplayerGlobalOculto, isFalse);
    player.dispose();
  });

  test('regra 607 auditoria entradas de audio com clique unico', () {
    String ler(String caminho) => File(caminho).readAsStringSync();
    final secao = ler('lib/audiobooks_secao_inicio.dart');
    final imersivo = ler('lib/audiobook_imersivo.dart');
    final telas = ler('lib/audiobooks_telas.dart');
    final pilulas = File('lib/pilulas_tela.dart').existsSync()
        ? ler('lib/pilulas_tela.dart')
        : ler('lib/pilulas.dart');
    final explorar = ler('lib/secoes_inicio.dart');
    final inicio = ler('lib/inicio.dart');

    expect(secao, contains("abrirUmaVezAudioEstudos('audiobook-imersivo'"));
    expect(secao, contains("abrirUmaVezAudioEstudos('audiobooks-todos'"));
    expect(
      imersivo,
      contains("abrirUmaVezAudioEstudos('audiobook-exploradores'"),
    );
    expect(telas, contains("'resumo-imersivo:"));
    expect(explorar, contains("chaveAudio: 'audioaulas'"));
    expect(explorar, contains("chaveAudio: 'pilulas'"));
    expect(explorar, contains("chaveAudio: 'resumos'"));
    expect(inicio, contains("'sumulas-audio'"));
    expect(inicio, contains("'lei-seca-audio'"));

    for (final fonte in [imersivo, telas, pilulas]) {
      expect(fonte, contains('OcultarMiniplayerEnquantoRotaAtualEstudos'));
      expect(fonte, isNot(contains('_ocultacaoMiniplayer')));
    }
  });
}
