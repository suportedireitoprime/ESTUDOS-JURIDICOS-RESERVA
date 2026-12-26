import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart' show ValueNotifier;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:estudos_juridicos_flutter/player_global.dart';
import 'package:estudos_juridicos_flutter/player_transcricao.dart';
import 'package:estudos_juridicos_flutter/transcricao_sincronizada.dart';

class _MotorFalsoMiniplayer extends MotorAudioVacatio {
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
    _posicao.add(Duration.zero);
    _duracao.add(const Duration(minutes: 4, seconds: 41));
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
  testWidgets('transcricao nasce desligada e ativar mostra o texto', (
    tester,
  ) async {
    final segundos = ValueNotifier<double>(0);
    addTearDown(segundos.dispose);
    // Chavinha ao lado da velocidade manda, ordem de Mason
    // em 2026-12-23: desligada nao mostra nada, ligada
    // mostra so a transcricao embaixo.
    Widget tela(bool ligada) => MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: SecaoTranscricaoPlayerEstudos(
                segundos: segundos,
                cor: const Color(0xFFE61942),
                texto: 'Texto da audioaula para acompanhar.',
                transcricaoLigada: ligada,
              ),
            ),
          ),
        );
    await tester.pumpWidget(tela(false));
    expect(find.textContaining('Texto da audioaula'), findsNothing);
    await tester.pumpWidget(tela(true));
    await tester.pump();
    expect(find.textContaining('Texto da audioaula'), findsOneWidget);
    await tester.pumpWidget(tela(false));
    await tester.pump();
    expect(find.textContaining('Texto da audioaula'), findsNothing);
  });

  testWidgets('ativar com frases mostra palco sincronizado', (tester) async {
    final segundos = ValueNotifier<double>(0);
    addTearDown(segundos.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: SecaoTranscricaoPlayerEstudos(
              segundos: segundos,
              cor: const Color(0xFFE61942),
              transcricaoLigada: true,
              frases: const [
                FraseTranscricaoEstudos(
                  paragrafo: 0,
                  inicio: 0,
                  fim: 5,
                  texto: 'Primeira frase da aula.',
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.byKey(const Key('transcricao-sincronizada')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('sumula sem aba transcricao, chavinha mostra so ela', (
    tester,
  ) async {
    final segundos = ValueNotifier<double>(0);
    addTearDown(segundos.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: SecaoTranscricaoPlayerEstudos(
              segundos: segundos,
              cor: const Color(0xFFE61942),
              fonteTitulo: 'Súmula',
              fonteTexto: 'Enunciado oficial real da súmula.',
              fonteDescricao: 'Direito Tributário · vigente',
              texto: 'Roteiro narrado da audioaula.',
              transcricaoLigada: true,
            ),
          ),
        ),
      ),
    );
    expect(
      find.byKey(const Key('player-fonte-transcricao-alternancia')),
      findsOneWidget,
    );
    expect(find.text('Súmula'), findsOneWidget);
    // Transcricao fora do menu, so pela chavinha.
    expect(find.byKey(const Key('player-aba-transcricao')), findsNothing);
    expect(find.textContaining('Roteiro narrado'), findsOneWidget);
    expect(find.textContaining('Enunciado oficial real'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'sumula alterna cinco abas sem transcricao no menu',
    (tester) async {
      final segundos = ValueNotifier<double>(0);
      addTearDown(segundos.dispose);
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: SecaoTranscricaoPlayerEstudos(
                segundos: segundos,
                cor: const Color(0xFFE61942),
                fonteTitulo: 'Súmula',
                fonteTexto: 'Enunciado oficial real da súmula.',
                texto: 'Roteiro narrado da audioaula.',
                estudo: const EstudoAudioPlayerEstudos(
                  ideiaCentral: 'A ideia central explicada simples.',
                  cornellPerguntas: ['Qual é a pegadinha de prova?'],
                  cornellAnotacoes: ['A anotação que responde a pergunta.'],
                  cornellSintese: 'Síntese curta para guardar.',
                  formulaFrase: 'Frase fórmula de fechamento.',
                  formulaExplicacao: 'Por que a fórmula funciona.',
                  formulaPassos: ['termo um', 'termo dois', 'termo três'],
                  termos: [
                    TermoEstudoPlayerEstudos(
                      termo: 'termo um',
                      explicacao: 'Explicação do termo um.',
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      for (final rotulo in [
        'Súmula',
        'Ideia central',
        'Resumo Cornell',
        'Fórmula',
        'Termos',
      ]) {
        expect(find.text(rotulo), findsOneWidget, reason: rotulo);
      }
      // Menu menor em uma linha so, rolando de lado no
      // celular, nunca uma aba acima da outra e nunca rotulo
      // cortado. Alvo confortavel de 44 de altura.
      expect(
        find.byKey(const Key('player-alternancia-linha-unica')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('player-alternancia-rolagem')),
        findsOneWidget,
      );
      final chavesSeis = [
        'player-aba-fonte',
        'player-aba-ideia-central',
        'player-aba-cornell',
        'player-aba-formula',
        'player-aba-termos',
      ];
      final topoPrimeira = tester.getTopLeft(find.byKey(Key(chavesSeis.first)));
      for (final chave in chavesSeis) {
        final tamanho = tester.getSize(find.byKey(Key(chave)));
        expect(tamanho.height, greaterThanOrEqualTo(44), reason: chave);
        expect(tamanho.height, lessThanOrEqualTo(48), reason: chave);
        expect(
          tester.getTopLeft(find.byKey(Key(chave))).dy,
          topoPrimeira.dy,
          reason: chave,
        );
      }
      Future<void> tocarAba(String chave) async {
        await tester.ensureVisible(find.byKey(Key(chave)));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(Key(chave)));
        await tester.pumpAndSettle();
      }

      await tocarAba('player-aba-ideia-central');
      expect(find.textContaining('ideia central explicada'), findsOneWidget);
      await tocarAba('player-aba-cornell');
      expect(find.textContaining('anotação que responde'), findsOneWidget);
      expect(find.textContaining('Síntese curta'), findsOneWidget);
      await tocarAba('player-aba-formula');
      // Desenho aprovado da equacao: a frase fecha o resultado
      // azul e repete na pilula verde de guardar.
      expect(find.textContaining('Frase fórmula'), findsNWidgets(2));
      expect(find.textContaining('Por que a fórmula'), findsWidgets);
      expect(
        find.byKey(const Key('formula-equacao-sumula2')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('formula-matematica')), findsOneWidget);
      expect(find.byKey(const Key('formula-resultado-azul')), findsOneWidget);
      expect(find.byKey(const Key('formula-frase-guardar')), findsOneWidget);
      expect(find.text('As três palavras da fórmula'), findsNothing);
      expect(find.text('Fórmula para guardar, bem explicada'), findsNothing);
      await tocarAba('player-aba-termos');
      expect(find.textContaining('Explicação do termo um'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'lei seca seis abas sem transcricao numa linha so',
    (tester) async {
      final segundos = ValueNotifier<double>(0);
      addTearDown(segundos.dispose);
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: SecaoTranscricaoPlayerEstudos(
                segundos: segundos,
                cor: const Color(0xFFE61942),
                fonteTitulo: 'Artigo',
                fonteTexto: 'Texto integral do artigo.',
                fonteEhArtigo: true,
                texto: 'Roteiro narrado da Lei Seca.',
                estudo: const EstudoAudioPlayerEstudos(
                  ideiaTitulo: 'Titulo da ideia do Vade Mecum',
                  ideiaCentral: 'A ideia central do artigo.',
                  ideiaComplemento: 'Complemento que explica a ideia.',
                  cornellPerguntas: ['Qual é a regra?'],
                  cornellAnotacoes: ['A anotação da regra.'],
                  cornellSintese: 'Síntese do artigo.',
                  formulaFrase: 'Frase fórmula do artigo.',
                  formulaExplicacao: 'Por que funciona.',
                  formulaPassos: ['um', 'dois', 'três'],
                  termos: [
                    TermoEstudoPlayerEstudos(
                      termo: 'termo',
                      explicacao: 'Explicação do termo.',
                    ),
                  ],
                  exemploTitulo: 'Exemplo do Vade Mecum',
                  exemploTexto: 'Exemplo prático do artigo.',
                ),
              ),
            ),
          ),
        ),
      );
      final rotulos = [
        'Artigo',
        'Ideia central',
        'Resumo Cornell',
        'Fórmula',
        'Termos',
        'Exemplo prático',
      ];
      for (final rotulo in rotulos) {
        expect(find.text(rotulo), findsOneWidget, reason: rotulo);
        final texto = tester.widget<Text>(find.text(rotulo));
        expect(texto.overflow, isNot(TextOverflow.ellipsis), reason: rotulo);
        expect(texto.softWrap, isFalse, reason: rotulo);
      }
      final chaves = [
        'player-aba-fonte',
        'player-aba-ideia-central',
        'player-aba-cornell',
        'player-aba-formula',
        'player-aba-termos',
        'player-aba-exemplo-pratico',
      ];
      final topo = tester.getTopLeft(find.byKey(Key(chaves.first))).dy;
      for (final chave in chaves) {
        expect(tester.getTopLeft(find.byKey(Key(chave))).dy, topo);
        expect(tester.getSize(find.byKey(Key(chave))).height, 44);
      }
      await tester.ensureVisible(
        find.byKey(const Key('player-aba-ideia-central')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('player-aba-ideia-central')));
      await tester.pumpAndSettle();
      expect(find.text('IDEIA CENTRAL'), findsOneWidget);
      expect(find.textContaining('Titulo da ideia do Vade'), findsOneWidget);
      expect(find.textContaining('ideia central do artigo'), findsOneWidget);
      expect(
        find.textContaining('Complemento que explica'),
        findsOneWidget,
      );
      // Ideia central menor e legivel, correcao de Wesley em
      // 2026-12-23: no celular titulo 15, frase 18 e
      // complemento 15, sem cortar.
      final tituloIdeia = tester.widget<Text>(
        find.byKey(const Key('player-ideia-titulo')),
      );
      final fraseIdeia = tester.widget<SelectableText>(
        find.byKey(const Key('player-ideia-frase')),
      );
      final complementoIdeia = tester.widget<SelectableText>(
        find.byKey(const Key('player-ideia-complemento')),
      );
      expect(tituloIdeia.style?.fontSize, 15);
      expect(fraseIdeia.style?.fontSize, 18);
      expect(fraseIdeia.style?.height, 1.42);
      expect(complementoIdeia.style?.fontSize, 15);
      expect(complementoIdeia.style?.height, 1.55);
      await tester.ensureVisible(
        find.byKey(const Key('player-aba-exemplo-pratico')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('player-aba-exemplo-pratico')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Exemplo prático do artigo'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  test('folhas padrao e sumulas usam player unico com transcricao', () {
    final global = File('lib/player_global.dart').readAsStringSync();
    final audio = File('lib/player_audio.dart').readAsStringSync();
    final sumulas = File('lib/sumulas_audio.dart').readAsStringSync();
    expect(global, contains('SecaoTranscricaoPlayerEstudos'));
    expect(audio, contains('SecaoTranscricaoPlayerEstudos'));
    expect(sumulas, contains('abrirFolhaPlayerGlobal'));
    expect(sumulas, contains("fonteTitulo: 'Súmula'"));
    expect(sumulas, contains('fonteTexto: item.enunciado'));
    expect(sumulas, isNot(contains('TelaAudioaulaTranscricaoEstudos(')));
    expect(global, contains('registrarFolhaPlayerAberta'));
    expect(audio, contains('registrarFolhaPlayerAberta'));
    expect(global, contains('tocador.folhaPlayerAberta'));
    final player = File('lib/player_transcricao.dart').readAsStringSync();
    expect(player, contains('player-alternancia-linha-unica'));
    expect(player, contains('player-alternancia-rolagem'));
    expect(player, isNot(contains('final porLinha')));
    expect(player, isNot(contains('overflow: TextOverflow.ellipsis')));
    // Mesmo card Ideia central no Vade Mecum, nos tres
    // lugares: frase no maximo 19 no celular e 21 em tela
    // larga, nunca fonte + 9 de novo.
    for (final caminho in [
      'lib/artigo_estudo_conteudo.dart',
      'lib/artigo_piloto_cp_1_20.dart',
      'lib/artigo_piloto_cp_art1.dart',
    ]) {
      final fonte = File(caminho).readAsStringSync();
      expect(fonte, contains('tamanhoFrase'), reason: caminho);
      expect(fonte, contains('telaLarga ? 21.0 : 19.0'), reason: caminho);
      expect(fonte, isNot(contains('fontSize: fonte + 9')), reason: caminho);
    }
  });

  testWidgets(
    'miniplayer sem Overlay nao quebra e folha aberta esconde a capsula',
    (tester) async {
      final player = PlayerGlobalVacatio(motor: _MotorFalsoMiniplayer());
      addTearDown(player.dispose);
      await player.tocarFila(const [
        FaixaPlayerGlobal(
          id: 'sv14',
          titulo: 'Súmula Vinculante 14',
          subtitulo: 'Súmulas em áudio',
          url: 'https://exemplo.invalid/sv14.mp3',
        ),
        FaixaPlayerGlobal(
          id: 'sv13',
          titulo: 'Súmula Vinculante 13',
          subtitulo: 'Súmulas em áudio',
          url: 'https://exemplo.invalid/sv13.mp3',
        ),
      ]);
      // Sem MaterialApp, sem Navigator e sem Overlay, igual ao
      // builder do MaterialApp onde a capsula global mora. Antes
      // os IconButton com tooltip quebravam em RawTooltip.
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: MediaQuery(
            data: const MediaQueryData(size: Size(390, 844)),
            child: Material(
              type: MaterialType.transparency,
              child: Align(
                alignment: Alignment.bottomCenter,
                child: MiniplayerGlobalVacatio(
                  player: player,
                  ehFavorita: (_) => false,
                  aoAlternarFavorito: (_) async {},
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('miniplayer-global')), findsOneWidget);
      expect(find.bySemanticsLabel('Adicionar aos favoritos'), findsOneWidget);
      expect(find.bySemanticsLabel('Próxima faixa'), findsOneWidget);
      expect(find.bySemanticsLabel('Encerrar áudio'), findsOneWidget);

      // Folha do player aberta: miniplayer some, nunca dois players.
      player.registrarFolhaPlayerAberta();
      await tester.pump();
      expect(find.byKey(const Key('miniplayer-global')), findsNothing);

      // Fechou a folha: o flutuante aparece.
      player.registrarFolhaPlayerFechada();
      await tester.pump();
      expect(find.byKey(const Key('miniplayer-global')), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 200)));
      await tester.pump(const Duration(seconds: 1));
    },
  );

  test('campo novo em tela aberta nasce preguicoso, nunca nulo', () {
    // Erro de Mason em 2026-12-23, print TypeError null nao e
    // subtipo de List<GlobalKey>: campo final novo numa tela ja
    // aberta nao nasce no hot reload e fica nulo. Chaves das
    // abas e registros do maestro nascem em getter preguicoso.
    final player = File('lib/player_transcricao.dart').readAsStringSync();
    expect(player, contains('List<GlobalKey> get _chavesAbas'));
    expect(player, isNot(contains('final _chavesAbas =')));
    for (final caminho in [
      'lib/audiobooks_secao_inicio.dart',
      'lib/ferramentas_carrossel.dart',
    ]) {
      final fonte = File(caminho).readAsStringSync();
      expect(fonte, contains('RegistroFocoCarrosselInicio?'), reason: caminho);
      expect(fonte, isNot(contains('final _registro')), reason: caminho);
    }
  });
}
