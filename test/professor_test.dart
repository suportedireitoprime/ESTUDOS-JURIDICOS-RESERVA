import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:estudos_juridicos_flutter/main.dart' hide TelaProfessor;
import 'package:estudos_juridicos_flutter/professor.dart';
import 'package:estudos_juridicos_flutter/transicoes_pagina.dart';
import 'package:shared_preferences/shared_preferences.dart';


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

class _SessaoFalsa implements SessaoProfessor {
  _SessaoFalsa({
    required this.somenteAudio,
    required this.instrucaoInicial,
    required this.onStatus,
    required this.onTranscricao,
  });

  final bool somenteAudio;
  final String? instrucaoInicial;
  final void Function(StatusProfessorLive) onStatus;
  final void Function(FalaProfessor) onTranscricao;
  final textos = <String>[];
  bool encerrada = false;
  bool _mic = true;

  @override
  bool get microfoneAtivo => _mic;

  @override
  Future<void> iniciar() async {
    onStatus(StatusProfessorLive.ouvindo);
  }

  @override
  void enviarTexto(String texto, {bool silencioso = false}) {
    textos.add(texto);
    onStatus(StatusProfessorLive.falando);
    onTranscricao(
        const FalaProfessor(quem: 'professor', texto: 'Resposta falada.'));
    onStatus(StatusProfessorLive.ouvindo);
  }

  @override
  void enviarFrameJpeg(Uint8List jpeg, {String mimeType = 'image/jpeg'}) {}

  @override
  bool alternarMicrofone() => _mic = !_mic;

  bool pausada = false;

  @override
  Future<void> definirPausa(bool pausado) async {
    pausada = pausado;
  }

  @override
  Future<bool> tentarOuvirVoz() async => true;

  @override
  Future<void> encerrar() async {
    encerrada = true;
    onStatus(StatusProfessorLive.inativo);
  }
}

Widget _tela({
  bool premium = true,
  bool logado = true,
  ObterTokenProfessor? obterToken,
  void Function(_SessaoFalsa)? aoCriarSessao,
  VoidCallback? aoAbrirPremium,
  List<LeiProfessor> leisCatalogo = leisPrincipaisProfessor,
}) {
  return MaterialApp(
    home: TelaProfessor(
      onAbrirPremium: aoAbrirPremium,
      leisCatalogo: leisCatalogo,
      verificarAcesso: () async => (logado: logado, premium: premium),
      obterToken: obterToken ??
          () async =>
              const TokenProfessor(token: 'efemero', modelo: 'modelo-live'),
      criarSessao: ({
        required token,
        required somenteAudio,
        instrucaoInicial,
        required onStatus,
        required onTranscricao,
        required onErro,
      }) {
        final sessao = _SessaoFalsa(
          somenteAudio: somenteAudio,
          instrucaoInicial: instrucaoInicial,
          onStatus: onStatus,
          onTranscricao: onTranscricao,
        );
        aoCriarSessao?.call(sessao);
        return sessao;
      },
      buscarTextoArtigo: (lei, artigo) async =>
          'Texto do artigo $artigo da ${lei.sigla}.',
    ),
  );
}

void _tamanho(WidgetTester tester, Size tamanho) {
  tester.view.physicalSize = tamanho;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void main() {
  test('token efemero do servidor com setup economico travado', () {
    final token = TokenProfessor.deJson({
      'token': 'abc',
      'modelo': 'models/gemini-live-1',
      'sessaoId': 'sessao-1',
      'limiteSegundos': 300,
      'alertaCustoUsd': 0.10,
      'tetoCustoUsd': 0.15,
      'setup': setupEconomicoProfessorLive,
    });
    expect(token.sessaoId, 'sessao-1');
    expect(token.limiteSegundos, 300);
    expect(token.tetoCustoUsd, 0.15);
    expect(setupProfessorLiveEconomico(token.setup), isTrue);
    expect(mensagemSetupProfessor(token)['setup'],
        setupEconomicoProfessorLive);
    final setup = mensagemSetupProfessor(token)['setup'] as Map;
    expect(setup['model'], 'models/gemini-live-1');
    expect(setup['contextWindowCompression'], {
      'triggerTokens': '10000',
      'slidingWindow': {'targetTokens': '5000'},
    });
    expect(deteccaoAtividadeProfessor['turnCoverage'],
        'TURN_INCLUDES_ONLY_ACTIVITY');
    final semSetup =
        TokenProfessor.deJson({'token': 'abc', 'modelo': 'gemini-live-1'});
    expect(mensagemSetupProfessor(semSetup)['setup'],
        setupEconomicoProfessorLive);
    expect(setupProfessorLiveEconomico(null), isFalse);
    expect(() => TokenProfessor.deJson({'modelo': 'x'}),
        throwsA(isA<ProfessorException>()));
    expect(
        () => TokenProfessor.deJson(null), throwsA(isA<ProfessorException>()));
  });

  test('porteira local nao envia silencio e fecha fluxo uma vez', () {
    final porteira = PorteiraVozProfessor();
    Uint8List quadro(int valor) => Uint8List.fromList([valor, 0]);
    expect(porteira.processar(quadro(1), falando: false).enviar, isEmpty);
    expect(porteira.processar(quadro(2), falando: false).enviar, isEmpty);
    expect(porteira.processar(quadro(3), falando: true).enviar, isEmpty);
    final abertura = porteira.processar(quadro(4), falando: true);
    expect(abertura.enviar.map((q) => q.first), [1, 2, 3, 4]);
    expect(
        porteira.processar(quadro(5), falando: true).enviar.single.first, 5);
    var fechamentos = 0;
    for (var i = 6; i < 20; i++) {
      final resultado = porteira.processar(quadro(i), falando: false);
      if (resultado.fecharFluxo) fechamentos++;
      if (fechamentos == 1 && i > 12) {
        expect(resultado.enviar, isEmpty);
      }
    }
    expect(fechamentos, 1);
    expect(mensagemFimAudioProfessor(), {
      'realtimeInput': {'audioStreamEnd': true},
    });
  });

  test('usageMetadata vira custo com cache e sem somar foto repetida', () {
    final uso = UsoProfessorLive.deJson({
      'promptTokenCount': 10000,
      'cachedContentTokenCount': 8000,
      'responseTokenCount': 1000,
      'totalTokenCount': 11000,
      'promptTokensDetails': [
        {'modality': 'AUDIO', 'tokenCount': 9000},
        {'modality': 'TEXT', 'tokenCount': 1000},
      ],
      'cacheTokensDetails': [
        {'modality': 'AUDIO', 'tokenCount': 7000},
        {'modality': 'TEXT', 'tokenCount': 1000},
      ],
      'responseTokensDetails': [
        {'modality': 'AUDIO', 'tokenCount': 900},
        {'modality': 'TEXT', 'tokenCount': 100},
      ],
    })!;
    expect(uso.custoUsd, closeTo(0.0183375, 0.0000001));
    expect(uso.maior(uso).custoUsd, uso.custoUsd);
    final evento = interpretarMensagemLiveProfessor({
      'usageMetadata': uso.toJson(),
      'serverContent': {'turnComplete': true},
    });
    expect(evento.uso?.totalTokens, 11000);
    expect(evento.turnoCompleto, isTrue);
  });

  test('erro do token por status sem generico escondendo causa', () {
    expect(mensagemErroTokenProfessor(403), contains('Premium'));
    expect(mensagemErroTokenProfessor(503), contains('(503)'));
    expect(mensagemErroTokenProfessor(502), contains('(502)'));
    expect(mensagemErroTokenProfessor(500), contains('(500)'));
    expect(mensagemErroTokenProfessor(418), contains('(418)'));
    // Etapa exata do servidor aparece, 500 nunca generico.
    expect(
        mensagemErroTokenProfessor(500, codigo: 'chave_gemini_ausente'),
        contains('(500, chave_gemini_ausente)'));
    expect(mensagemErroTokenProfessor(500, codigo: 'config_cota'),
        contains('config_cota'));
  });

  test('Professor desliza global sem espera de despedida', () {
    final rota = RotaProfessorInstantanea(builder: (_) => const SizedBox());
    expect(rota, isA<RotaPaginaEstudos<void>>());
    expect(TransicaoPaginaPadraoEstudos.duracaoEntrada,
        const Duration(milliseconds: 240));
    expect(TransicaoPaginaPadraoEstudos.duracaoVolta,
        const Duration(milliseconds: 200));
    final fonte = File('lib/professor.dart').readAsStringSync();
    expect(fonte, isNot(contains('delayed(const Duration(milliseconds: 1400')));
    expect(fonte, contains('Sair sem espera de despedida falada'));
  });

  test('professor fala na abertura sem sessao morta nem token queimado', () {
    final fonte = File('lib/professor.dart').readAsStringSync();
    // Token efemero uses igual a 1: so o endpoint constrained v1beta.
    expect(SessaoProfessorLive.urlLiveProfessor,
        contains('v1beta.GenerativeService.BidiGenerateContentConstrained'));
    expect(fonte, isNot(contains('v1alpha.GenerativeService')));
    expect(fonte, isNot(contains('BidiGenerateContent\',')));
    // Prompt de permissao gera inactive e nao pode encerrar a sessao.
    expect(fonte, contains('AppLifecycleState.hidden'));
    expect(fonte, isNot(contains('estado == AppLifecycleState.inactive')));
    // Abertura imediata, microfone liberado so depois do primeiro turno.
    expect(fonte, contains('_micLiberado'));
    expect(
        fonte, isNot(contains('Timer(const Duration(milliseconds: 900)')));
    // Falha de reproducao aparece com botao, nunca silencio engolido.
    expect(fonte, contains('erroReproducaoVozProfessor'));
    expect(fonte, contains('Ouvir a voz'));
    expect(fonte, contains('professor_voz'));
    expect(fonte, contains('PorteiraVozProfessor'));
    expect(fonte, contains('mensagemFimAudioProfessor'));
    expect(fonte, contains('intervaloFrameCameraProfessor'));
    expect(fonte, contains('ResolutionPreset.medium'));
    // Voz desbloqueada no toque que abre, fila nunca vazia na
    // fonte e cartao so depois de retry: sem segundo toque.
    expect(fonte, contains('prepararVozProfessorNoToque();'));
    expect(fonte, contains('_adotarVozProfessor(onErro)'));
    expect(fonte, contains('onPointerDown'));
    expect(fonte, isNot(contains('await _player.setAudioSource(_fila, preload: false);\n      }\n    } catch')));
    expect(setupEconomicoProfessorLive['model'], 'models/gemini-live-1');
  });

  test('mensagens do protocolo live iguais ao real', () {
    expect(mensagemTextoProfessor('oi'), {
      'clientContent': {
        'turns': [
          {
            'role': 'user',
            'parts': [
              {'text': 'oi'}
            ]
          }
        ],
        'turnComplete': true,
      }
    });
    final audio = mensagemAudioProfessor(Uint8List.fromList([1, 2, 3]));
    expect((audio['realtimeInput'] as Map)['audio'], {
      'data': base64Encode([1, 2, 3]),
      'mimeType': 'audio/pcm;rate=16000',
    });
    final video = mensagemVideoProfessor(Uint8List.fromList([4, 5]));
    expect((video['realtimeInput'] as Map)['video'], {
      'data': base64Encode([4, 5]),
      'mimeType': 'image/jpeg',
    });
  });

  test('interpreta setup, voz, transcricoes e interrupcao do servidor', () {
    expect(
        interpretarMensagemLiveProfessor('{"setupComplete":{}}').setupCompleto,
        isTrue);
    final evento = interpretarMensagemLiveProfessor(jsonEncode({
      'serverContent': {
        'modelTurn': {
          'parts': [
            {
              'inlineData': {
                'mimeType': 'audio/pcm;rate=24000',
                'data': base64Encode([10, 0, 20, 0]),
              }
            },
            {'text': 'ignorado'},
          ]
        },
        'inputTranscription': {'text': 'pergunta'},
        'outputTranscription': {'text': 'resposta'},
        'turnComplete': true,
      }
    }));
    expect(evento.audioPcm24.single, [10, 0, 20, 0]);
    expect(evento.transcricaoAluno, 'pergunta');
    expect(evento.transcricaoProfessor, 'resposta');
    expect(evento.turnoCompleto, isTrue);
    expect(
        interpretarMensagemLiveProfessor({
          'serverContent': {'interrupted': true}
        }).interrompido,
        isTrue);
    expect(interpretarMensagemLiveProfessor('lixo').setupCompleto, isFalse);
  });

  test('wav da voz do professor com cabecalho pcm 24khz', () {
    final wav = wavDePcm16Professor(Uint8List.fromList([1, 0, 2, 0]));
    expect(wav.length, 48);
    expect(String.fromCharCodes(wav.sublist(0, 4)), 'RIFF');
    expect(String.fromCharCodes(wav.sublist(8, 12)), 'WAVE');
    final dados = ByteData.sublistView(wav);
    expect(dados.getUint32(24, Endian.little), 24000);
    expect(dados.getUint32(40, Endian.little), 4);
    expect(wav.sublist(44), [1, 0, 2, 0]);
  });

  testWidgets('professor abre direto falando sem tela de escolha',
      (tester) async {
    _tamanho(tester, const Size(390, 844));
    _SessaoFalsa? sessao;
    await tester.pumpWidget(_tela(aoCriarSessao: (s) => sessao = s));
    await tester.pump();
    await tester.pump();
    expect(find.text('Escolha como deseja aprender'), findsNothing);
    expect(find.text('Usar Câmera ao Vivo'), findsNothing);
    expect(find.text('Modo Livre (Dialogar)'), findsNothing);
    expect(find.text('Professor Jurídico IA'), findsOneWidget);
    expect(find.text('Câmera'), findsOneWidget);
    expect(find.text('Imagem ou PDF'), findsOneWidget);
    expect(find.text('Leis'), findsOneWidget);
    expect(sessao, isNotNull);
    expect(sessao!.instrucaoInicial, contains('Estou ouvindo você'));
    expect(find.text('AO VIVO'), findsOneWidget);
  });

  testWidgets('modo livre conversa por voz com sessao real injetada',
      (tester) async {
    _tamanho(tester, const Size(390, 844));
    _SessaoFalsa? sessao;
    await tester.pumpWidget(_tela(aoCriarSessao: (s) => sessao = s));
    await tester.pump();
    await tester.pump();
    expect(find.text('Professor Jurídico IA'), findsOneWidget);
    expect(find.text('Diferença entre dolo eventual e culpa consciente'),
        findsOneWidget);
    expect(sessao, isNotNull);
    expect(sessao!.somenteAudio, isTrue);
    expect(sessao!.instrucaoInicial, contains('Estou ouvindo você'));
    expect(find.text('AO VIVO'), findsOneWidget);
    expect(find.text('Ao vivo · encerrar'), findsOneWidget);
    expect(find.text('Ouvindo sua dúvida…'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.mic_outlined).last);
    await tester.pump();
    expect(sessao!.microfoneAtivo, isFalse);

    await tester.enterText(find.byType(TextField), 'O que é dolo eventual?');
    await tester.pump();
    await tester.tapAt(tester.getCenter(find.byIcon(Icons.send).last));
    await tester.pump();
    expect(sessao!.textos, contains('O que é dolo eventual?'));
    expect(find.text('O que é dolo eventual?'), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('professor-funcao-transcricao')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('professor-funcao-transcricao')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Explicação salva'), findsOneWidget);
    expect(find.text('Baixar PDF'), findsOneWidget);
    expect(find.text('TXT'), findsOneWidget);
    // A fala vive no balao da conversa e na folha de transcricao.
    expect(find.text('Resposta falada.'), findsWidgets);
    await tester.tap(find.byIcon(Icons.close).last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    await tester.tap(find.text('Ao vivo · encerrar'));
    await tester.pump();
    expect(sessao!.encerrada, isTrue);
    expect(find.text('Falar agora'), findsOneWidget);
  });

  testWidgets('sem premium abre a trava e nao inicia sessao', (tester) async {
    _tamanho(tester, const Size(390, 844));
    var abriuPremium = false;
    var criouSessao = false;
    await tester.pumpWidget(_tela(
      premium: false,
      aoAbrirPremium: () => abriuPremium = true,
      aoCriarSessao: (_) => criouSessao = true,
    ));
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Professor ao vivo por IA'), findsOneWidget);
    expect(criouSessao, isFalse);
    await tester.tap(find.text('Ver Premium'));
    await tester.pump();
    expect(abriuPremium, isTrue);
  });

  testWidgets('erro do servidor aparece e nao finge conversa', (tester) async {
    _tamanho(tester, const Size(390, 844));
    await tester.pumpWidget(_tela(
      obterToken: () async => throw const ProfessorException(
          'A função do Professor ao vivo ainda não está publicada no servidor. Tente de novo mais tarde.'),
    ));
    await tester.pump();
    await tester.pump();
    await tester.pump();
    expect(find.textContaining('ainda não está publicada'), findsOneWidget);
    expect(find.text('Tentar de novo'), findsOneWidget);
    expect(find.text('AO VIVO'), findsNothing);
  });

  testWidgets('modo leis pelo seletor explica o artigo escolhido',
      (tester) async {
    _tamanho(tester, const Size(390, 844));
    _SessaoFalsa? sessao;
    await tester.pumpWidget(_tela(aoCriarSessao: (s) => sessao = s));
    await tester.pump();
    await tester.pump();
    await tester.ensureVisible(find.byKey(const Key('professor-funcao-leis')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('professor-funcao-leis')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Me Explique de Leis'), findsOneWidget);
    expect(find.text('1. ESCOLHA A LEI'), findsOneWidget);
    expect(find.text('CF/88'), findsWidgets);
    await tester.tap(find.text('CP').first);
    await tester.pump();
    await tester.tap(find.text('Art. 121'));
    await tester.pump();
    await tester.pump();
    expect(find.text('Explicar Art. 121 da CP'), findsOneWidget);
    await tester.tap(find.text('Explicar Art. 121 da CP'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();
    expect(sessao, isNotNull);
    expect(sessao!.instrucaoInicial, contains('Artigo 121'));
    expect(sessao!.instrucaoInicial, contains('Código Penal'));
    expect(find.text('Código Penal (CP)'), findsOneWidget);
    expect(find.text('Artigo 121'), findsOneWidget);
  });

  test('pdf da transcricao com titulo, falas e paginas', () {
    final pdf = pdfTranscricaoProfessor(
      [
        const FalaProfessor(
            quem: 'professor',
            texto: 'O artigo 5º garante igualdade perante a lei.',
            em: 0),
        FalaProfessor(
            quem: 'aluno', texto: 'E a propriedade? ' * 400, em: 60000),
      ],
      agora: DateTime(2026, 12, 17, 13, 30),
    );
    final texto = String.fromCharCodes(pdf);
    expect(texto.startsWith('%PDF-1.4'), isTrue);
    expect(texto, contains('(Me Explique)'));
    expect(texto, contains('PROFESSOR'));
    expect(texto, contains('igualdade perante a lei'));
    expect(texto.trimRight().endsWith('%%EOF'), isTrue);
    // Texto longo pagina: mais de uma pagina no catalogo.
    expect(RegExp(r'/Type /Page[^s]').allMatches(texto).length, greaterThan(1));
  });

  testWidgets('busca do seletor varre o catalogo completo de leis',
      (tester) async {
    _tamanho(tester, const Size(390, 844));
    await tester.pumpWidget(_tela(leisCatalogo: const [
      ...leisPrincipaisProfessor,
      LeiProfessor('lgpd', 'Lei Geral de Proteção de Dados', 'LGPD',
          'Lei nº 13.709/2018', 'LGPD_PROTECAO_DADOS', ['privacidade']),
    ]));
    await tester.pump();
    await tester.pump();
    await tester.ensureVisible(find.byKey(const Key('professor-funcao-leis')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('professor-funcao-leis')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    // Sem busca, so as principais, igual ao real.
    expect(find.text('LGPD'), findsNothing);
    await tester.enterText(
        find.byKey(const Key('professor-leis-busca')), 'privacidade');
    await tester.pump();
    expect(find.text('LGPD'), findsOneWidget);
    await tester.tap(find.text('LGPD'));
    await tester.pump();
    expect(find.text('Explicar Art. 5º da LGPD'), findsOneWidget);
  });

  testWidgets('modo camera sem aparelho mostra erro e saida para o livre',
      (tester) async {
    _tamanho(tester, const Size(390, 844));
    // Aparelho sem camera: o canal da camera responde lista vazia.
    const canalCamera = MethodChannel('plugins.flutter.io/camera');
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        canalCamera, (chamada) async => <Map<String, dynamic>>[]);
    addTearDown(() => tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(canalCamera, null));
    await tester.pumpWidget(_tela());
    await tester.pump();
    await tester.pump();
    await tester.ensureVisible(find.byKey(const Key('professor-funcao-camera')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('professor-funcao-camera')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Aponte para o livro, slide ou caderno'), findsWidgets);
    expect(find.text('Me explique'), findsOneWidget);
    // Sem camera no ambiente de teste, o erro aparece com as duas
    // saidas: tentar de novo ou conversar sem camera.
    expect(find.text('Tentar de novo'), findsWidgets);
    expect(find.text('Conversar sem câmera'), findsOneWidget);
    await tester.tap(find.text('Conversar sem câmera'));
    await tester.pump();
    await tester.pump();
    expect(find.text('Professor Jurídico IA'), findsOneWidget);
  });

  testWidgets('rodape tem aulas no centro e professor fora do dock',
      (tester) async {
    _tamanho(tester, const Size(390, 844));
    // App inteiro le preferencias e deep link na abertura:
    // sem mock, o canal real lanca MissingPlugin quando a
    // espera deferred anda no relogio real (build 173.7).
    SharedPreferences.setMockInitialValues({});
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    for (final canal in [
      'com.llfbandit.app_links/events',
      'com.llfbandit.app_links/messages',
    ]) {
      messenger.setMockMethodCallHandler(
          MethodChannel(canal), (call) async => null);
    }
    await tester.pumpWidget(const VacatioApp());
    await tester.pump(const Duration(milliseconds: 2400));
    await tester.pump(const Duration(milliseconds: 2400));
    // Desenho novo: Aulas no centro do dock, Professor fora dele.
    // Praticar saiu do rodape e continua no Inicio.
    expect(find.byKey(const Key('rodape-aulas')), findsOneWidget);
    expect(find.byKey(const Key('rodape-praticar')), findsNothing);
    expect(find.byKey(const Key('rodape-professor')), findsNothing);
    expect(find.byKey(const Key('rodape-professor-circulo')), findsNothing);
    expect(find.text('Início'), findsWidgets);
    expect(find.text('Aulas'), findsWidgets);
    expect(find.text('Biblioteca'), findsWidgets);
    expect(find.text('Tutoriais'), findsOneWidget);
    expect(find.text('Chat'), findsNothing);
    // Toque em Aulas abre as Aulas Interativas direto na aba.
    await tester.tap(find.byKey(const Key('rodape-aulas')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await _esperarDeferred(
        tester, find.byKey(const Key('aulas-painel-padrao-inicio')));
    // Titulo da capa em duas linhas, Aulas e Interativas.
    expect(find.byKey(const Key('aulas-painel-padrao-inicio')),
        findsOneWidget);
    expect(
        find.descendant(
            of: find.byKey(const Key('aulas-painel-padrao-inicio')),
            matching: find.text('Interativas')),
        findsOneWidget);
    expect(find.byKey(const Key('folha-praticar')), findsNothing);
    expect(find.byKey(const Key('rodape-tutoriais')), findsOneWidget);
    expect(find.byKey(const Key('rodape-chat')), findsNothing);
  });

  testWidgets('Professor desktop menu esquerdo e personagem central grande', (tester) async {
    _tamanho(tester, const Size(1366, 768));
    await tester.pumpWidget(_tela());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const Key('professor-menu-conversas')), findsOneWidget);
    expect(find.byKey(const Key('professor-nova-conversa')), findsOneWidget);
    expect(find.text('Conversas passadas'), findsOneWidget);
    final personagem = find.byKey(const Key('professor-personagem-central'));
    expect(personagem, findsOneWidget);
    final centro = tester.getCenter(personagem);
    // Centro da area util depois do menu de 288: (288+1366)/2.
    expect((centro.dx - 827).abs(), lessThan(30));
    expect(tester.getSize(personagem).width, greaterThan(300));
    for (final chave in ['professor-funcao-camera','professor-funcao-arquivo','professor-funcao-leis','professor-funcao-transcricao']) {
      expect(find.byKey(Key(chave)), findsOneWidget);
      expect(tester.getRect(find.byKey(Key(chave))).right, lessThanOrEqualTo(1366));
    }
  });

  test('permissao do Professor no navegador nao manda para Ajustes', () {
    final web = mensagemPermissaoProfessor(camera: false, web: true);
    expect(web, contains('Permitir microfone'));
    expect(web, contains('Permissões do site'));
    expect(web, isNot(contains('Ajustes do aparelho')));
    final webCamera = mensagemPermissaoProfessor(camera: true, web: true);
    expect(webCamera, contains('Câmera e Microfone em Permitir'));
    final aparelho = mensagemPermissaoProfessor(camera: false, web: false);
    expect(aparelho, contains('Ajustes do aparelho'));
  });
}
