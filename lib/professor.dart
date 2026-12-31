// Professor do Vacatio Flutter, rota /me-explique do Vacatio real.
//
// Conversao de src/pages/MeExplique.tsx, src/lib/meExplique/liveClient.ts,
// src/components/meExplique/LeisSelectorModal.tsx e TranscricaoSheet.tsx:
// tela de escolha com fundo hero e dois cards, modo Camera apontando para
// livro, slide ou caderno, Modo Livre dialogando com o avatar e modo Leis
// com artigo do Vade Mecum. A voz e a mesma do real: token efemero da
// funcao me-explique-token do Supabase, WebSocket da Gemini Live, microfone
// PCM 16 kHz, frames JPEG da camera e audio PCM 24 kHz do professor com
// transcricao dos dois lados. Nenhuma chave entra no aplicativo, so o token
// efemero que o servidor entrega para a sessao da pessoa logada Premium.
import 'registro_erros.dart';
import 'motion_estudo_estudos.dart';
import 'tema_estudos.dart' show BotaoVoltarEstudos;
import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';
import 'package:record/record.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import 'auth_config.dart';
import 'design_vacatio.dart' show PesoNormalSemNegritoForcadoEstudos;
import 'captura_audio.dart';
import 'rotas_deferred.dart'
    show AcessoChatJuridicoDeferred, verificarAcessoChatJuridicoDeferred;
import 'janela_desktop.dart';
import 'professor_genui.dart';
import 'professor_live_economia.dart';
import 'professor_modelos.dart';
export 'professor_live_economia.dart';
export 'professor_modelos.dart';
import 'professor_personagem.dart';
import 'temporizador_contagem.dart';
import 'transicoes_pagina.dart' show RotaPaginaEstudos;

// Identidade do MeExplique real: primary hsl(348 80% 50%), fundo preto,
// zinc 950, 900, 800, 400 e 500, ambar da mira e verde do ao vivo.
const _principal = Color(0xFFE61942);
const _zinc950 = Color(0xFF09090B);
const _zinc900 = Color(0xFF18181B);
const _zinc800 = Color(0xFF27272A);
const _zinc400 = Color(0xFFA1A1AA);
const _zinc500 = Color(0xFF71717A);
const _ambar = Color(0xFFFBBF24);
const _verde = Color(0xFF16A34A);
const _verdeClaro = Color(0xFF34D399);
const _hero = 'assets/images/professor/hero-justice.webp';
const _avatar = 'assets/images/professor/lady-justice-avatar.webp';

/// Mensagem de permissao negada do Professor, regra 444. No navegador
/// nao existe Ajustes do aparelho: quem libera e o pedido do proprio
/// navegador, e se ele ja foi negado, as permissoes do site no icone a
/// esquerda do endereco. No aparelho, continua Ajustes do aparelho.
String mensagemPermissaoProfessor({required bool camera, bool web = kIsWeb}) {
  if (web) {
    return camera
        ? 'Precisamos da sua câmera e microfone. Toque em Permitir microfone e aceite o pedido do navegador. Se o pedido não aparecer, clique no ícone à esquerda do endereço, abra Permissões do site e deixe Câmera e Microfone em Permitir.'
        : 'Precisamos da permissão do microfone para você conversar com o professor. Toque em Permitir microfone e aceite o pedido do navegador. Se o pedido não aparecer, clique no ícone à esquerda do endereço, abra Permissões do site e deixe Microfone em Permitir.';
  }
  return camera
      ? 'Precisamos da sua câmera e microfone. Abra os Ajustes do aparelho e libere as permissões para o app.'
      : 'Precisamos da permissão do microfone para você conversar com o professor. Abra os Ajustes do aparelho.';
}

enum StatusProfessorLive {
  inativo,
  conectando,
  ouvindo,
  falando,
  erro,
  encerrado
}

const rotuloStatusProfessor = <StatusProfessorLive, String>{
  StatusProfessorLive.inativo: 'Toque para iniciar',
  StatusProfessorLive.conectando: 'Conectando com o professor…',
  StatusProfessorLive.ouvindo: 'Ouvindo você…',
  StatusProfessorLive.falando: 'Professor explicando…',
  StatusProfessorLive.erro: 'Ocorreu um erro',
  StatusProfessorLive.encerrado: 'Sessão encerrada',
};

const sugestoesCameraProfessor = <String>[
  'Explique isso de forma simples',
  'Isso cai na OAB? Como cobram?',
  'Me dê um exemplo prático',
  'Qual a diferença entre esses institutos?',
];

const sugestoesLeisProfessor = <String>[
  'Explique o artigo de forma simples',
  'Como esse artigo cai na OAB?',
  'Me dê um exemplo prático do cotidiano',
  'Quais as principais exceções dessa norma?',
];

const sugestoesLivreProfessor = <String>[
  'Diferença entre dolo eventual e culpa consciente',
  'Como funciona a audiência de custódia?',
  'Explique a tutela de urgência e evidência',
  'O que é controle difuso de constitucionalidade?',
];

/// Primeira instrucao falada do modo camera, igual ao liveClient real.
const aberturaCameraProfessor =
    'Estou apontando a câmera agora. Diga em uma frase o que você está vendo e comece a explicar se for material de estudo.';


const chaveHistoricoProfessor = 'professor_conversas_v1';

class ConversaProfessor {
  const ConversaProfessor({required this.id, required this.titulo, required this.falas, required this.atualizadaEm});
  final String id; final String titulo; final List<FalaProfessor> falas; final int atualizadaEm;
  Map<String,dynamic> toJson()=>{'id':id,'titulo':titulo,'atualizadaEm':atualizadaEm,'falas':[for(final f in falas){'quem':f.quem,'texto':f.texto,'em':f.em}]};
  static ConversaProfessor? deJson(Object? bruto){
    if(bruto is! Map) return null;
    final falas=<FalaProfessor>[];
    final lista=bruto['falas'];
    if(lista is List) for(final item in lista){ if(item is Map && '${item['texto']??''}'.trim().isNotEmpty) falas.add(FalaProfessor(quem:'${item['quem']??'professor'}',texto:'${item['texto']}',em:(item['em'] as num?)?.toInt()??0)); }
    if(falas.isEmpty) return null;
    return ConversaProfessor(id:'${bruto['id']??''}',titulo:'${bruto['titulo']??'Conversa com o Professor'}',falas:falas,atualizadaEm:(bruto['atualizadaEm'] as num?)?.toInt()??0);
  }
}


/// Token efemero da funcao me-explique-token. O setup vem travado pelo
/// servidor quando existe, igual ao real, e nunca e gravado nem exibido.

/// Rota do Professor no deslize global da direita para a
/// esquerda, correcao de Wesley em 2026-12-23: qualquer tela
/// nova entra deslizando, sem troca seca instantanea. O nome
/// antigo fica para nao quebrar quem chama. Sair continua sem
/// espera de despedida falada, so a rota desliza de volta.
class RotaProfessorInstantanea extends RotaPaginaEstudos<void> {
  RotaProfessorInstantanea({required super.builder}) {
    // A rota nasce no toque que abre o Professor: desbloquear o
    // player nesse gesto, antes de token e rede comerem a janela
    // de permissao do navegador. Sem isso a conversa abria sozinha
    // e a primeira voz caia no cartao vermelho de bloqueio.
    prepararVozProfessorNoToque();
  }
}

/// Mensagem por status da funcao de token. Erro de servidor nunca vira
/// generico sem codigo: 500 e configuracao, 502 e Gemini recusando o
/// token e 503 e cota ou RPC reivindicar_ia indisponivel na VPS.
String mensagemErroTokenProfessor(int status, {String? codigo}) {
  final etapa = (codigo == null || codigo.isEmpty) ? '' : ', $codigo';
  if (status == 404) {
    return 'A função do Professor ao vivo ainda não está publicada no servidor. Tente de novo mais tarde.';
  }
  if (status == 403) return 'O Professor ao vivo é um recurso Premium.';
  if (status == 429) {
    return 'Você atingiu o limite de conversas de hoje. Tente de novo amanhã.';
  }
  if (status == 401) {
    return 'Sua sessão não foi autorizada para o Professor ao vivo. Saia e entre de novo na sua conta.';
  }
  if (status == 503) {
    return 'A cota do Professor ainda não está ativa no servidor. Tente de novo mais tarde. (503$etapa)'; 
  }
  if (status == 502) {
    return 'O serviço de voz recusou a sessão agora. Tente de novo em instantes. (502$etapa)'; 
  }
  if (status == 500) {
    return 'O servidor do Professor está sem configuração completa. Tente de novo mais tarde. (500$etapa)'; 
  }
  return 'Não foi possível autorizar a sessão ao vivo agora. Tente de novo em instantes. ($status)';
}

/// Busca o token efemero no mesmo backend do Vacatio real, com a sessao da
/// pessoa logada. Sem sessao, sem chave publica ou sem a funcao no servidor,
/// o erro aparece na tela e nenhuma conversa e fingida.
Future<TokenProfessor> obterTokenProfessorSupabase() async {
  if (supabaseAnonKeyVacatio.isEmpty) {
    throw const ProfessorException(
        'A chave pública do Supabase não entrou nesta build, então o Professor não consegue falar com o servidor.');
  }
  final cliente = Supabase.instance.client;
  final sessao = cliente.auth.currentSession;
  if (sessao == null) {
    throw const ProfessorException(
        'Entre na sua conta para conversar com o Professor.');
  }
  try {
    final res = await cliente.functions.invoke(
      'me-explique-token',
      headers: {'Authorization': 'Bearer ${sessao.accessToken}'},
      body: {'acao': 'token'},
    ).timeout(const Duration(seconds: 30));
    final token = TokenProfessor.deJson(res.data);
    if (!setupProfessorLiveEconomico(token.setup)) {
      throw const ProfessorException(
          'O servidor do Professor ainda não está no modelo econômico novo. Tente de novo em instantes.');
    }
    return token;
  } on FunctionException catch (e, stack) {
    registrarErroEstudos(e, stack, 'professor_token');
    // A funcao devolve a etapa exata em codigo, config_auth,
    // config_cota, chave_gemini_ausente ou gemini_auth_tokens.
    // Mostrar a etapa, nunca esconder a causa atras do 500.
    final detalhes = e.details;
    final codigo = detalhes is Map ? '${detalhes['codigo'] ?? ''}' : '';
    throw ProfessorException(
        mensagemErroTokenProfessor(e.status, codigo: codigo));
  }
}

/// Relata so numeros de uso ao servidor, sem texto, audio ou imagem.
/// Falha de relato nao derruba a conversa, mas o teto local continua
/// valendo e o servidor guarda a ultima foto recebida da sessao.
Future<void> registrarUsoProfessorSupabase({
  required String sessaoId,
  required UsoProfessorLive uso,
  required int duracaoSegundos,
  required String motivo,
}) async {
  if (sessaoId.isEmpty || uso.vazio) return;
  try {
    final cliente = Supabase.instance.client;
    final sessao = cliente.auth.currentSession;
    if (sessao == null) return;
    await cliente.functions.invoke(
      'me-explique-token',
      headers: {'Authorization': 'Bearer ${sessao.accessToken}'},
      body: {
        'acao': 'uso',
        'sessaoId': sessaoId,
        'uso': uso.toJson(),
        'duracaoSegundos': duracaoSegundos,
        'motivo': motivo,
      },
    ).timeout(const Duration(seconds: 10));
  } catch (erro, stack) {
    registrarErroEstudos(erro, stack, 'professor_uso');
  }
}

// Mensagens do protocolo Gemini Live, mesmas do liveClient real.

/// Sensibilidade e cobertura do turno travadas no setup economico:
/// inicio sensivel para fala baixa, fim paciente, interrupcao ao falar
/// por cima e turno so com atividade, sem silencio cobrado.
const deteccaoAtividadeProfessor = <String, dynamic>{
  'automaticActivityDetection': {
    'disabled': false,
    'startOfSpeechSensitivity': 'START_SENSITIVITY_HIGH',
    'endOfSpeechSensitivity': 'END_SENSITIVITY_LOW',
    'prefixPaddingMs': 200,
    'silenceDurationMs': 800,
  },
  'activityHandling': 'START_OF_ACTIVITY_INTERRUPTS',
  'turnCoverage': 'TURN_INCLUDES_ONLY_ACTIVITY',
};

Map<String, dynamic> mensagemSetupProfessor(TokenProfessor token) {
  final setup = token.setup ?? setupEconomicoProfessorLive;
  return {'setup': Map<String, dynamic>.from(setup)};
}

/// Mensagem unica quando a voz chega do Gemini mas a reproducao local
/// falha ou e bloqueada. A tela mostra botao Ouvir a voz para o toque
/// da pessoa liberar o som, principalmente no navegador.
const erroReproducaoVozProfessor =
    'A voz do Professor chegou, mas o aparelho ou navegador bloqueou a reprodução. Toque em Ouvir a voz para liberar o som.';

Map<String, dynamic> mensagemTextoProfessor(String texto) => {
      'clientContent': {
        'turns': [
          {
            'role': 'user',
            'parts': [
              {'text': texto}
            ],
          }
        ],
        'turnComplete': true,
      },
    };

Map<String, dynamic> mensagemAudioProfessor(Uint8List pcm16) => {
      'realtimeInput': {
        'audio': {
          'data': base64Encode(pcm16),
          'mimeType': 'audio/pcm;rate=16000',
        },
      },
    };

Map<String, dynamic> mensagemVideoProfessor(
  Uint8List imagem, {
  String mimeType = 'image/jpeg',
}) =>
    {
      'realtimeInput': {
        'video': {'data': base64Encode(imagem), 'mimeType': mimeType},
      },
    };

/// O que uma mensagem do servidor carrega, ja separado para a tela e para
/// os testes, sem tocar em rede nem em audio.
class EventoLiveProfessor {
  const EventoLiveProfessor({
    this.setupCompleto = false,
    this.audioPcm24 = const [],
    this.transcricaoAluno = '',
    this.transcricaoProfessor = '',
    this.interrompido = false,
    this.turnoCompleto = false,
    this.geracaoCompleta = false,
    this.uso,
    this.encerrandoServidor = false,
  });
  final bool setupCompleto;
  final List<Uint8List> audioPcm24;
  final String transcricaoAluno;
  final String transcricaoProfessor;
  final bool interrompido;
  final bool turnoCompleto;
  final bool geracaoCompleta;
  final UsoProfessorLive? uso;
  final bool encerrandoServidor;
}

EventoLiveProfessor interpretarMensagemLiveProfessor(Object? dados) {
  var mapa = dados;
  if (mapa is List<int>) mapa = utf8.decode(mapa, allowMalformed: true);
  if (mapa is String) {
    try {
      mapa = jsonDecode(mapa);
    } catch (_) {
      return const EventoLiveProfessor();
    }
  }
  if (mapa is! Map) return const EventoLiveProfessor();
  final uso = UsoProfessorLive.deJson(mapa['usageMetadata']);
  if (mapa['setupComplete'] != null) {
    return EventoLiveProfessor(setupCompleto: true, uso: uso);
  }
  if (mapa['goAway'] != null) {
    return EventoLiveProfessor(uso: uso, encerrandoServidor: true);
  }
  final conteudo = mapa['serverContent'];
  if (conteudo is! Map) return EventoLiveProfessor(uso: uso);
  final audios = <Uint8List>[];
  final turno = conteudo['modelTurn'];
  if (turno is Map && turno['parts'] is List) {
    for (final parte in turno['parts'] as List) {
      if (parte is! Map) continue;
      final inline = parte['inlineData'];
      if (inline is Map &&
          inline['data'] is String &&
          '${inline['mimeType'] ?? ''}'.contains('audio')) {
        try {
          audios.add(base64Decode(inline['data'] as String));
        } catch (_) {
          // Pedaco de audio ilegivel nao derruba a sessao.
        }
      }
    }
  }
  String textoDe(Object? transcricao) =>
      transcricao is Map ? '${transcricao['text'] ?? ''}' : '';
  return EventoLiveProfessor(
    audioPcm24: audios,
    transcricaoAluno: textoDe(conteudo['inputTranscription']),
    transcricaoProfessor: textoDe(conteudo['outputTranscription']),
    interrompido: conteudo['interrupted'] == true,
    turnoCompleto: conteudo['turnComplete'] == true,
    geracaoCompleta: conteudo['generationComplete'] == true,
    uso: uso,
  );
}

/// WAV PCM 16 bits mono com cabecalho, para tocar cada pedaco da voz do
/// professor na fila do just_audio sem arquivo temporario.
Uint8List wavDePcm16Professor(Uint8List pcm, {int taxa = 24000}) {
  final cabecalho = ByteData(44);
  void texto(int pos, String s) {
    for (var i = 0; i < s.length; i++) {
      cabecalho.setUint8(pos + i, s.codeUnitAt(i));
    }
  }

  texto(0, 'RIFF');
  cabecalho.setUint32(4, 36 + pcm.length, Endian.little);
  texto(8, 'WAVE');
  texto(12, 'fmt ');
  cabecalho.setUint32(16, 16, Endian.little);
  cabecalho.setUint16(20, 1, Endian.little); // PCM
  cabecalho.setUint16(22, 1, Endian.little); // mono
  cabecalho.setUint32(24, taxa, Endian.little);
  cabecalho.setUint32(28, taxa * 2, Endian.little);
  cabecalho.setUint16(32, 2, Endian.little);
  cabecalho.setUint16(34, 16, Endian.little);
  texto(36, 'data');
  cabecalho.setUint32(40, pcm.length, Endian.little);
  return Uint8List.fromList([...cabecalho.buffer.asUint8List(), ...pcm]);
}

class _FonteWavProfessor extends StreamAudioSource {
  _FonteWavProfessor(this.bytes);
  final Uint8List bytes;
  @override
  Future<StreamAudioResponse> request([int? start, int? end]) async {
    final inicio = start ?? 0;
    final fim = end ?? bytes.length;
    final pedaco = bytes.sublist(inicio, fim);
    return StreamAudioResponse(
      sourceLength: bytes.length,
      contentLength: pedaco.length,
      offset: inicio,
      stream: Stream.value(pedaco),
      contentType: 'audio/wav',
    );
  }
}

/// Fila da voz do professor: junta o PCM 24 kHz em pedacos de cerca de
/// 0,6 segundo e toca em sequencia. Interrupcao limpa a fila na hora,
/// igual ao pararFala do real quando a pessoa fala por cima.
class _FilaVozProfessor {
  _FilaVozProfessor({required this.onErro});

  void Function(String) onErro;
  final _player = AudioPlayer();
  ConcatenatingAudioSource _fila = ConcatenatingAudioSource(children: const []);
  final _buffer = BytesBuilder();
  Future<void> _cadeia = Future.value();
  bool _fonteDefinida = false;
  bool _desbloqueado = false;
  bool _temVoz = false;
  bool _fechada = false;
  bool _erroAvisado = false;
  bool _pausada = false;

  void _avisarErro(Object erro, StackTrace stack) {
    registrarErroEstudos(erro, stack, 'professor_voz');
    if (_erroAvisado || _fechada) return;
    _erroAvisado = true;
    onErro(erroReproducaoVozProfessor);
  }

  /// Play com zona guardada: o just_audio dispara a ativacao da
  /// plataforma numa cadeia interna que ele nao devolve, e um
  /// MissingPluginException dessa cadeia escapa como erro nao
  /// tratado mesmo com catchError no futuro do play, derrubando
  /// quem so criou a rota do Professor. A falha do futuro continua
  /// voltando para quem chamou, so a cadeia interna e registrada.
  Future<void> _playGuardado() {
    return runZonedGuarded(
      () => _player.play(),
      (erro, stack) =>
          registrarErroEstudos(erro, stack, 'professor_voz_play'),
    )!;
  }

  /// Desbloqueio no gesto: toca 0,1 segundo de silencio no mesmo
  /// player que vai falar. Falha aqui nao mostra cartao, porque
  /// ainda nao ha voz para perder; no Android nao ha bloqueio de
  /// gesto e no web o toque que abriu a rota ja liberou o elemento.
  void desbloquear() {
    if (_fechada || _desbloqueado || _temVoz) return;
    _desbloqueado = true;
    // Desbloqueio falho e silencioso, a voz de verdade tem o
    // proprio aviso com botao.
    _cadeia = _cadeia.then((_) async {
      if (_fechada || _temVoz) return;
      await _player.setVolume(1);
      await _player.setAudioSource(
          _FonteWavProfessor(wavDePcm16Professor(Uint8List(4800))),
          preload: false);
      _fonteDefinida = false;
      unawaited(_playGuardado().catchError(
          (Object erro, StackTrace stack) {
        registrarErroEstudos(erro, stack, 'professor_voz_desbloqueio');
        _desbloqueado = false;
      }));
    }).catchError((Object erro, StackTrace stack) {
      registrarErroEstudos(erro, stack, 'professor_voz_desbloqueio');
      _desbloqueado = false;
    });
  }

  /// Prepara sem fonte vazia: setAudioSource de fila vazia era a
  /// falha que derrubava a reproducao no Android antes da voz.
  Future<void> preparar() async {
    desbloquear();
    try {
      await _player.setVolume(1);
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'professor_voz_preparar');
    }
  }

  Future<Object?> _iniciarPlay() async {
    Object? falha;
    final futuro = _playGuardado().then((_) {}, onError: (Object e) {
      falha = e;
    });
    // play() so completa ao pausar ou terminar; esperar so a janela
    // em que um bloqueio aparece, sem segurar a fila inteira.
    await Future.any(
        [futuro, Future<void>.delayed(const Duration(milliseconds: 350))]);
    return falha;
  }

  Future<void> _garantirFonte() async {
    if (!_fonteDefinida) {
      _fonteDefinida = true;
      await _player.setAudioSource(_fila, preload: false);
    }
    if (_player.processingState == ProcessingState.completed) {
      final ultimo = (_player.sequence?.length ?? 1) - 1;
      await _player.seek(Duration.zero, index: math.max(0, ultimo));
    }
  }

  /// Toque da pessoa: sem voz ainda, so desbloqueia. Com voz,
  /// retoma a fila. Retorna true quando o play foi aceito.
  Future<bool> tentarTocar() async {
    if (_fechada) return false;
    if (!_temVoz) {
      desbloquear();
      return true;
    }
    try {
      await _garantirFonte();
      _erroAvisado = false;
      final falha = await _iniciarPlay();
      if (falha != null) throw falha;
      return true;
    } catch (erro, stack) {
      _avisarErro(erro, stack);
      return false;
    }
  }

  Future<void> pausar() async {
    _pausada = true;
    try {
      await _player.pause();
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'professor_voz_pausar');
    }
  }

  Future<void> retomar() async {
    _pausada = false;
    if (_temVoz && !_fechada) await tentarTocar();
  }

  void adicionar(Uint8List pcm24) {
    if (_fechada || pcm24.isEmpty) return;
    _buffer.add(pcm24);
    if (_buffer.length >= 24000 * 2 * 6 ~/ 10) _despejar();
  }

  void despejarResto() {
    if (_buffer.isNotEmpty) _despejar();
  }

  void _despejar() {
    final pcm = _buffer.takeBytes();
    if (pcm.isEmpty) return;
    _temVoz = true;
    final wav = wavDePcm16Professor(pcm);
    _cadeia = _cadeia.then((_) async {
      if (_fechada) return;
      await _fila.add(_FonteWavProfessor(wav));
      await _garantirFonte();
      if (_pausada || _player.playing) return;
      var falha = await _iniciarPlay();
      if (falha != null && !_fechada) {
        // Uma segunda tentativa remontando a fonte antes de
        // mostrar cartao: bloqueio de verdade e raro depois do
        // desbloqueio no toque, falha transitoria nao vira erro.
        _fonteDefinida = false;
        await _garantirFonte();
        falha = await _iniciarPlay();
      }
      if (falha != null) throw falha;
      _erroAvisado = false;
    }).catchError((Object erro, StackTrace stack) {
      _avisarErro(erro, stack);
    });
  }

  void interromper() {
    _buffer.clear();
    _cadeia = _cadeia.then((_) async {
      await _player.stop();
      _fila = ConcatenatingAudioSource(children: const []);
      _fonteDefinida = false;
      _temVoz = false;
    }).catchError((_) {});
  }

  Future<void> fechar() async {
    _fechada = true;
    _buffer.clear();
    try {
      await _player.stop();
    } catch (erro, stack) { registrarErroEstudos(erro, stack, 'professor'); }
    await _player.dispose();
  }
}

/// Player desbloqueado no toque que abre o Professor, adotado pela
/// sessao quando o token chega. Um so por vez.
_FilaVozProfessor? _vozPendenteProfessor;

void prepararVozProfessorNoToque() {
  _vozPendenteProfessor ??= _FilaVozProfessor(onErro: (_) {});
  _vozPendenteProfessor!.desbloquear();
}

_FilaVozProfessor _adotarVozProfessor(void Function(String) onErro) {
  final voz = _vozPendenteProfessor ?? _FilaVozProfessor(onErro: onErro);
  _vozPendenteProfessor = null;
  voz.onErro = onErro;
  return voz;
}

/// Sessao ao vivo do Professor. A tela depende desta interface, os testes
/// entram com uma sessao falsa e a sessao real e a SessaoProfessorLive.
abstract class SessaoProfessor {
  Future<void> iniciar();
  void enviarTexto(String texto, {bool silencioso = false});
  void enviarFrameJpeg(Uint8List jpeg, {String mimeType = 'image/jpeg'});
  bool alternarMicrofone();
  Future<void> definirPausa(bool pausado);
  bool get microfoneAtivo;
  Future<bool> tentarOuvirVoz();
  Future<void> encerrar();
}

typedef CriarSessaoProfessor = SessaoProfessor Function({
  required TokenProfessor token,
  required bool somenteAudio,
  String? instrucaoInicial,
  required void Function(StatusProfessorLive) onStatus,
  required void Function(FalaProfessor) onTranscricao,
  required void Function(String) onErro,
});

SessaoProfessor criarSessaoProfessorLive({
  required TokenProfessor token,
  required bool somenteAudio,
  String? instrucaoInicial,
  required void Function(StatusProfessorLive) onStatus,
  required void Function(FalaProfessor) onTranscricao,
  required void Function(String) onErro,
}) =>
    SessaoProfessorLive(
      token: token,
      somenteAudio: somenteAudio,
      instrucaoInicial: instrucaoInicial,
      onStatus: onStatus,
      onTranscricao: onTranscricao,
      onErro: onErro,
    );

/// Cliente Gemini Live com token efemero: um unico endpoint
/// BidiGenerateContentConstrained em v1beta, porque o token nasce com
/// uses igual a 1 e tentar outro endpoint com o mesmo token queima a
/// sessao. Manda setup, microfone PCM 16 kHz e frames JPEG, recebe voz
/// PCM 24 kHz e transcricoes dos dois lados.
class SessaoProfessorLive implements SessaoProfessor {
  SessaoProfessorLive({
    required this.token,
    required this.somenteAudio,
    this.instrucaoInicial,
    required this.onStatus,
    required this.onTranscricao,
    required this.onErro,
  });

  final TokenProfessor token;
  final bool somenteAudio;
  final String? instrucaoInicial;
  final void Function(StatusProfessorLive) onStatus;
  final void Function(FalaProfessor) onTranscricao;
  final void Function(String) onErro;

  static const _urlLive =
      'wss://generativelanguage.googleapis.com/ws/google.ai.generativelanguage.v1beta.GenerativeService.BidiGenerateContentConstrained';

  /// URL publica do endpoint, sem token, para trava de teste.
  static const urlLiveProfessor = _urlLive;

  WebSocketChannel? _canal;
  StreamSubscription<dynamic>? _assinaturaWs;
  AudioRecorder? _gravador;
  StreamSubscription<Uint8List>? _assinaturaMic;
  late final _voz = _adotarVozProfessor(onErro);
  bool _pronto = false;
  bool _encerrada = false;
  bool _micAtivo = true;
  // Microfone so entra depois da abertura falada terminar. Audio do
  // ambiente durante o cumprimento podia interromper a geracao e o
  // Professor parecia nao falar. Prazo de seguranca libera se o turno
  // de abertura nao fechar.
  bool _micLiberado = false;
  bool _pausado = false;
  Timer? _timerLiberarMic;
  Timer? _timerInatividade;
  final _normalizador = NormalizadorPcm16();
  final _porteira = PorteiraVozProfessor();
  UsoProfessorLive _uso = const UsoProfessorLive();
  DateTime? _inicioSessao;
  bool _alertaCustoRelatado = false;
  bool _tetoCustoAtingido = false;
  bool _usoFinalRelatado = false;
  String _bufferAluno = '';
  String _bufferProfessor = '';
  Completer<void>? _setupCompleto;

  @override
  bool get microfoneAtivo => _micAtivo;

  @override
  Future<void> iniciar() async {
    onStatus(StatusProfessorLive.conectando);
    final gravador = AudioRecorder();
    _gravador = gravador;
    bool permitido;
    try {
      permitido = await gravador.hasPermission();
    } catch (_) {
      permitido = false;
    }
    if (!permitido) {
      throw ProfessorException(
          mensagemPermissaoProfessor(camera: !somenteAudio));
    }
    await _voz.preparar();
    _inicioSessao = DateTime.now();
    await _conectar();
    _reiniciarInatividade();
    final abertura = instrucaoInicial ?? aberturaCameraProfessor;
    // Ele comeca falando: instrucao de abertura sai na hora, antes de
    // liberar o microfone, sem espera de 900 ms com audio ambiente
    // podendo interromper o cumprimento.
    onStatus(StatusProfessorLive.falando);
    enviarTexto(abertura, silencioso: true);
    _timerLiberarMic = Timer(const Duration(seconds: 25), _liberarMicrofone);
    await _iniciarMicrofone(gravador);
  }

  Future<void> _conectar() async {
    if (_encerrada) throw const ProfessorException('Sessão encerrada.');
    try {
      await _abrirWs(_urlLive);
    } catch (e) {
      await _fecharWs();
      if (_encerrada) rethrow;
      throw ProfessorException(e is ProfessorException
          ? e.mensagem
          : 'Não foi possível conectar ao professor ao vivo.');
    }
  }

  void _liberarMicrofone() {
    _timerLiberarMic?.cancel();
    _timerLiberarMic = null;
    if (!_micLiberado) {
      _normalizador.reiniciar();
      _porteira.reiniciar();
    }
    _micLiberado = true;
  }

  int get _duracaoSegundos {
    final inicio = _inicioSessao;
    if (inicio == null) return 0;
    return DateTime.now().difference(inicio).inSeconds.clamp(0, 3600);
  }

  void _relatarUso(String motivo) {
    if (_uso.vazio) return;
    unawaited(registrarUsoProfessorSupabase(
      sessaoId: token.sessaoId,
      uso: _uso,
      duracaoSegundos: _duracaoSegundos,
      motivo: motivo,
    ));
  }

  void _reiniciarInatividade() {
    _timerInatividade?.cancel();
    if (_encerrada || !_pronto) return;
    _timerInatividade = Timer(inatividadeProfessorLive, () {
      if (_encerrada || !_pronto) return;
      _relatarUso('inatividade');
      onErro(
          'Fechei a conversa depois de quase 2 minutos sem fala para não gastar à toa. Toque em Falar agora para continuar.');
      unawaited(encerrar());
      onStatus(StatusProfessorLive.encerrado);
    });
  }

  void _aoReceberUso(UsoProfessorLive? uso) {
    if (uso == null) return;
    _uso = _uso.maior(uso);
    final custo = _uso.custoUsd;
    if (!_alertaCustoRelatado && custo >= token.alertaCustoUsd) {
      _alertaCustoRelatado = true;
      _relatarUso('alerta_custo');
    }
    if (!_tetoCustoAtingido && custo >= token.tetoCustoUsd) {
      _tetoCustoAtingido = true;
      _relatarUso('teto_custo');
      onErro(
          'Fechei esta conversa ao atingir o teto de custo da sessão. Toque em Falar agora para começar outra.');
      unawaited(encerrar());
      onStatus(StatusProfessorLive.encerrado);
    }
  }

  void _enviarFimAudioSePreciso() {
    if (!_pronto || _encerrada) return;
    _canal?.sink.add(jsonEncode(mensagemFimAudioProfessor()));
  }

  @override
  Future<bool> tentarOuvirVoz() => _voz.tentarTocar();

  Future<void> _abrirWs(String url) async {
    final canal = WebSocketChannel.connect(
        Uri.parse('$url?access_token=${Uri.encodeComponent(token.token)}'));
    _canal = canal;
    _setupCompleto = Completer<void>();
    _assinaturaWs = canal.stream.listen(
      _aoReceber,
      onError: (Object e) {
        if (!_pronto) {
          _falharSetup('Não foi possível conectar ao professor ao vivo.');
        } else if (!_encerrada) {
          onErro('Conexão instável com o professor ao vivo.');
        }
      },
      onDone: () {
        final motivo = canal.closeReason?.trim() ?? '';
        if (!_pronto) {
          _falharSetup(motivo.isNotEmpty
              ? 'Sessão ao vivo recusada: $motivo'
              : 'Não foi possível conectar ao professor ao vivo.');
          return;
        }
        _pronto = false;
        if (!_encerrada) {
          if (motivo.isNotEmpty) onErro(motivo);
          onStatus(StatusProfessorLive.encerrado);
        }
      },
    );
    await canal.ready.timeout(const Duration(seconds: 20),
        onTimeout: () => throw const ProfessorException(
            'Não foi possível conectar ao professor ao vivo.'));
    canal.sink.add(jsonEncode(mensagemSetupProfessor(token)));
    await _setupCompleto!.future.timeout(const Duration(seconds: 20),
        onTimeout: () => throw const ProfessorException(
            'Não foi possível conectar ao professor ao vivo.'));
  }

  void _falharSetup(String mensagem) {
    final completer = _setupCompleto;
    if (completer != null && !completer.isCompleted) {
      completer.completeError(ProfessorException(mensagem));
    }
  }

  void _aoReceber(dynamic dados) {
    final evento = interpretarMensagemLiveProfessor(dados);
    _aoReceberUso(evento.uso);
    if (evento.encerrandoServidor) {
      _relatarUso('go_away');
      onErro('O serviço de voz encerrou esta sessão. Toque em Falar agora para continuar.');
      unawaited(encerrar());
      onStatus(StatusProfessorLive.encerrado);
      return;
    }
    if (evento.setupCompleto) {
      _pronto = true;
      onStatus(StatusProfessorLive.ouvindo);
      final completer = _setupCompleto;
      if (completer != null && !completer.isCompleted) completer.complete();
      return;
    }
    for (final pcm in evento.audioPcm24) {
      _voz.adicionar(pcm);
      _reiniciarInatividade();
      onStatus(StatusProfessorLive.falando);
    }
    _bufferAluno += evento.transcricaoAluno;
    _bufferProfessor += evento.transcricaoProfessor;
    if (evento.interrompido) {
      _voz.interromper();
      onStatus(StatusProfessorLive.ouvindo);
    }
    if (evento.turnoCompleto || evento.geracaoCompleta) {
      _voz.despejarResto();
      if (_bufferAluno.trim().isNotEmpty) {
        onTranscricao(FalaProfessor(
            quem: 'aluno',
            texto: corrigirTranscricaoJuridica(_bufferAluno.trim())));
        _bufferAluno = '';
      }
      if (_bufferProfessor.trim().isNotEmpty) {
        onTranscricao(
            FalaProfessor(quem: 'professor', texto: _bufferProfessor.trim()));
        _bufferProfessor = '';
      }
      if (evento.turnoCompleto) {
        _liberarMicrofone();
        _relatarUso('turno');
        _reiniciarInatividade();
        onStatus(StatusProfessorLive.ouvindo);
      }
    }
  }

  Future<void> _iniciarMicrofone(AudioRecorder gravador) async {
    // Fonte de comunicacao de voz do Android, modo de comunicacao e
    // viva-voz: e a rota em que eco, ruido e ganho do aparelho tem
    // chance real de atuar. Por cima, normalizacao medida local com
    // teto, porque efeito ligado nao prova efeito ativo no Galaxy.
    final stream = await gravador.startStream(const RecordConfig(
      encoder: AudioEncoder.pcm16bits,
      sampleRate: 16000,
      numChannels: 1,
      echoCancel: true,
      noiseSuppress: true,
      autoGain: true,
      streamBufferSize: 4096,
      androidConfig: AndroidRecordConfig(
        audioSource: AndroidAudioSource.voiceCommunication,
        audioManagerMode: AudioManagerMode.modeInCommunication,
        speakerphone: true,
      ),
    ));
    _assinaturaMic = stream.listen((pcm) {
      if (!_pronto ||
          !_micLiberado ||
          !_micAtivo ||
          _pausado ||
          _encerrada ||
          pcm.isEmpty) {
        return;
      }
      final normalizado = _normalizador.processar(pcm);
      final resultado = _porteira.processar(
        normalizado,
        falando: _normalizador.falando,
      );
      for (final quadro in resultado.enviar) {
        _canal?.sink.add(jsonEncode(mensagemAudioProfessor(quadro)));
      }
      if (resultado.enviar.isNotEmpty) _reiniciarInatividade();
      if (resultado.fecharFluxo) _enviarFimAudioSePreciso();
    }, onError: (Object e) {
      if (!_encerrada) {
        onErro('O microfone parou de responder. Encerre e tente de novo.');
      }
    });
  }

  @override
  void enviarTexto(String texto, {bool silencioso = false}) {
    if (!_pronto || _encerrada || _pausado) return;
    _canal?.sink.add(jsonEncode(mensagemTextoProfessor(texto)));
    _reiniciarInatividade();
    if (!silencioso) onStatus(StatusProfessorLive.falando);
  }

  @override
  void enviarFrameJpeg(
    Uint8List jpeg, {
    String mimeType = 'image/jpeg',
  }) {
    if (!_pronto || _encerrada || _pausado || jpeg.isEmpty) return;
    _canal?.sink.add(
      jsonEncode(mensagemVideoProfessor(jpeg, mimeType: mimeType)),
    );
    _reiniciarInatividade();
  }

  @override
  bool alternarMicrofone() {
    _micAtivo = !_micAtivo;
    if (!_micAtivo) {
      if (_porteira.fecharAgora()) _enviarFimAudioSePreciso();
      limparNivelVozCaptura();
    } else {
      _normalizador.reiniciar();
      _porteira.reiniciar();
      _reiniciarInatividade();
    }
    return _micAtivo;
  }

  @override
  Future<void> definirPausa(bool pausado) async {
    _pausado = pausado;
    if (pausado) {
      if (_porteira.fecharAgora()) _enviarFimAudioSePreciso();
      limparNivelVozCaptura();
      await _voz.pausar();
    } else {
      _normalizador.reiniciar();
      _porteira.reiniciar();
      _reiniciarInatividade();
      await _voz.retomar();
    }
  }

  Future<void> _fecharWs() async {
    await _assinaturaWs?.cancel();
    _assinaturaWs = null;
    try {
      await _canal?.sink.close();
    } catch (erro, stack) { registrarErroEstudos(erro, stack, 'professor'); }
    _canal = null;
  }

  @override
  Future<void> encerrar() async {
    if (_encerrada) return;
    if (_porteira.fecharAgora()) _enviarFimAudioSePreciso();
    if (!_usoFinalRelatado) {
      _usoFinalRelatado = true;
      _relatarUso(_tetoCustoAtingido ? 'teto_custo' : 'encerrada');
    }
    _encerrada = true;
    _normalizador.reiniciar();
    _porteira.reiniciar();
    _pronto = false;
    _timerLiberarMic?.cancel();
    _timerLiberarMic = null;
    _timerInatividade?.cancel();
    _timerInatividade = null;
    await _assinaturaMic?.cancel();
    _assinaturaMic = null;
    try {
      await _gravador?.stop();
    } catch (erro, stack) { registrarErroEstudos(erro, stack, 'professor'); }
    await _gravador?.dispose();
    _gravador = null;
    await _voz.fechar();
    await _fecharWs();
    onStatus(StatusProfessorLive.inativo);
  }
}

/// Lei do seletor do Professor, mesmas principais e artigos notaveis do
/// LeisSelectorModal real.
class TelaProfessor extends StatefulWidget {
  const TelaProfessor({
    super.key,
    this.onVoltar,
    this.onAbrirPremium,
    this.modoInicial = ModoProfessor.livre,
    this.verificarAcesso = verificarAcessoChatJuridicoDeferred,
    this.obterToken = obterTokenProfessorSupabase,
    this.criarSessao = criarSessaoProfessorLive,
    this.buscarTextoArtigo = buscarTextoArtigoProfessor,
    this.leisCatalogo = leisPrincipaisProfessor,
  });

  final VoidCallback? onVoltar;
  final VoidCallback? onAbrirPremium;
  final ModoProfessor modoInicial;
  final VerificarAcessoProfessor verificarAcesso;
  final ObterTokenProfessor obterToken;
  final CriarSessaoProfessor criarSessao;
  final BuscarTextoArtigoProfessor buscarTextoArtigo;

  /// Catalogo completo das 138 leis para a busca do seletor, igual ao
  /// LeisSelectorModal real, que sem busca mostra so as principais e
  /// buscando varre o catalogo inteiro. O main passa o catalogo real.
  final List<LeiProfessor> leisCatalogo;

  @override
  State<TelaProfessor> createState() => _TelaProfessorState();
}

class _TelaProfessorState extends State<TelaProfessor>
    with WidgetsBindingObserver {
  // Escolha nao bloqueia mais a abertura: qualquer entrada antiga nesse
  // estado cai direto na conversa com o professor.
  late ModoProfessor _modo = widget.modoInicial == ModoProfessor.escolha
      ? ModoProfessor.livre
      : widget.modoInicial;
  StatusProfessorLive _status = StatusProfessorLive.inativo;
  String? _erro;
  String? _erroCamera;
  bool _micAtivo = true;
  bool _iniciando = false;
  bool _pausado = false;
  bool _despedindo = false;
  String? _analisando;
  String? _anexoNome;
  Timer? _timerLimite;
  // Relogio do limite fora do setState da tela: so o selo do
  // tempo redesenha a cada segundo, nao o personagem inteiro.
  final _restanteSegundos = ValueNotifier<int>(300);
  final _falas = <FalaProfessor>[];
  final _historico = <FalaProfessor>[];
  var _conversas = <ConversaProfessor>[];
  String _conversaId = '${DateTime.now().millisecondsSinceEpoch}';
  Timer? _timerPersistir;
  final _textoDigitado = TextEditingController();
  SessaoProfessor? _sessao;
  bool _descartado = false;

  LeiProfessor _leiAtiva = leisPrincipaisProfessor.first;
  String _artigoNumero = '5º';
  String? _artigoTexto =
      'Todos são iguais perante a lei, sem distinção de qualquer natureza, garantindo-se aos brasileiros e aos estrangeiros residentes no País a inviolabilidade do direito à vida, à liberdade, à igualdade, à segurança e à propriedade...';

  CameraController? _camera;
  bool _previewPronto = false;
  bool _lanterna = false;
  bool _temLanterna = false;
  double _zoom = 1;
  double _zoomMax = 1;
  double _zoomInicioPinca = 1;
  Offset? _foco;
  Timer? _timerFrames;
  bool _capturandoFrame = false;

  bool get _ativo =>
      _status == StatusProfessorLive.ouvindo ||
      _status == StatusProfessorLive.falando ||
      _status == StatusProfessorLive.conectando;
  bool get _aoVivo =>
      _status == StatusProfessorLive.ouvindo ||
      _status == StatusProfessorLive.falando;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _carregarConversas();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_modo == ModoProfessor.camera) {
        _abrirPreview();
      } else if (_modo == ModoProfessor.livre) {
        // Abre direto falando: cita o nome, diz que esta ouvindo e
        // pergunta o que a pessoa quer estudar, sem pedir modo antes.
        _iniciar(modo: ModoProfessor.livre);
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState estado) {
    // Sair do aplicativo encerra a sessao e libera a camera, voltar
    // reabre o preview se ainda estiver no modo camera. Inactive nao
    // encerra: o prompt de permissao de microfone ou camera e a perda
    // de foco no web geram inactive e matavam a sessao recem-criada,
    // entao a abertura nunca era falada.
    if (estado == AppLifecycleState.paused ||
        estado == AppLifecycleState.hidden ||
        estado == AppLifecycleState.detached) {
      _encerrar();
      _fecharCamera();
    } else if (estado == AppLifecycleState.resumed &&
        _modo == ModoProfessor.camera) {
      _abrirPreview();
    }
  }

  @override
  void dispose() {
    _descartado = true;
    WidgetsBinding.instance.removeObserver(this);
    _timerFrames?.cancel();
    _timerLimite?.cancel();
    _timerPersistir?.cancel();
    _sessao?.encerrar();
    _camera?.dispose();
    _textoDigitado.dispose();
    _restanteSegundos.dispose();
    super.dispose();
  }

  void _registrar(FalaProfessor fala) {
    final agora = DateTime.now().millisecondsSinceEpoch;
    setState(() {
      _falas.add(fala);
      if (_falas.length > 21) _falas.removeAt(0);
      final ultimo = _historico.isEmpty ? null : _historico.last;
      if (ultimo != null &&
          ultimo.quem == fala.quem &&
          agora - ultimo.em < 12000) {
        _historico[_historico.length - 1] = FalaProfessor(
          quem: ultimo.quem,
          texto: '${ultimo.texto} ${fala.texto}'
              .replaceAll(RegExp(r'\s+'), ' ')
              .trim(),
          em: ultimo.em,
        );
      } else {
        _historico
            .add(FalaProfessor(quem: fala.quem, texto: fala.texto, em: agora));
      }
    });
    _timerPersistir?.cancel();
    _timerPersistir = Timer(const Duration(milliseconds: 800), _persistirConversa);
  }

  Future<void> _carregarConversas() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final bruto = prefs.getString(chaveHistoricoProfessor);
      if (bruto == null || bruto.isEmpty) return;
      final lista = jsonDecode(bruto);
      if (lista is! List) return;
      final conversas = <ConversaProfessor>[];
      for (final item in lista) { final c = ConversaProfessor.deJson(item); if (c != null) conversas.add(c); }
      conversas.sort((a,b)=>b.atualizadaEm.compareTo(a.atualizadaEm));
      if (mounted) setState(() => _conversas = conversas);
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'professor-carregar-historico');
    }
  }

  Future<void> _persistirConversa() async {
    if (_historico.isEmpty) return;
    final primeiraAluno = _historico.where((f)=>f.quem!='professor').firstOrNull;
    final base = (primeiraAluno ?? _historico.first).texto.trim();
    final conversa = ConversaProfessor(id:_conversaId,titulo:base.length>60?base.substring(0,60):base,falas:List.of(_historico),atualizadaEm:DateTime.now().millisecondsSinceEpoch);
    _conversas = [conversa, ..._conversas.where((c)=>c.id!=_conversaId)].take(100).toList();
    if (mounted) setState(() {});
    try { final prefs=await SharedPreferences.getInstance(); await prefs.setString(chaveHistoricoProfessor, jsonEncode(_conversas.map((c)=>c.toJson()).toList())); } catch (erro, stack) { registrarErroEstudos(erro, stack, 'professor-persistir-conversa'); }
  }

  void _novaConversaProfessor() {
    _encerrar();
    setState(() { _conversaId='${DateTime.now().millisecondsSinceEpoch}'; _falas.clear(); _historico.clear(); _erro=null; _modo=ModoProfessor.livre; });
  }

  void _abrirConversaProfessor(ConversaProfessor conversa) {
    _encerrar();
    setState(() { _conversaId=conversa.id; _historico..clear()..addAll(conversa.falas); _falas..clear()..addAll(conversa.falas.length>4?conversa.falas.sublist(conversa.falas.length-4):conversa.falas); _erro=null; _modo=ModoProfessor.livre; });
  }

  Future<void> _excluirConversaProfessor(ConversaProfessor conversa) async {
    setState(()=>_conversas=_conversas.where((c)=>c.id!=conversa.id).toList());
    try { final prefs=await SharedPreferences.getInstance(); await prefs.setString(chaveHistoricoProfessor, jsonEncode(_conversas.map((c)=>c.toJson()).toList())); } catch (erro, stack) { registrarErroEstudos(erro, stack, 'professor-excluir-conversa'); }
  }

  Widget _menuConversasProfessor({VoidCallback? aoFechar}) {
    return Container(
      key: const Key('professor-menu-conversas'),
      width: 288,
      decoration: const BoxDecoration(color: Color(0xFF111113), border: Border(right: BorderSide(color: _zinc800))),
      child: SafeArea(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Padding(padding: const EdgeInsets.fromLTRB(16,16,8,8), child: Row(children:[
          const Expanded(child: Text('Professor', style: TextStyle(fontFamily:'PlusJakartaSans',fontSize:17,fontWeight:FontWeight.w700,color:Colors.white))),
          if (aoFechar != null) IconButton(tooltip:'Fechar conversas', onPressed:aoFechar, icon:const Icon(Icons.close,color:_zinc400)),
        ])),
        Padding(padding: const EdgeInsets.symmetric(horizontal:12), child: FilledButton.icon(
          key: const Key('professor-nova-conversa'),
          onPressed: () { aoFechar?.call(); _novaConversaProfessor(); },
          icon: const Icon(Icons.add_comment_outlined,size:18), label: const Text('Nova conversa'),
          style: FilledButton.styleFrom(backgroundColor:_principal, minimumSize:const Size.fromHeight(44), shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(12))),
        )),
        const Padding(padding: EdgeInsets.fromLTRB(16,18,16,6), child: Text('Conversas passadas', style:TextStyle(fontSize:12,fontWeight:FontWeight.w700,color:_zinc400))),
        Expanded(child: _conversas.isEmpty
          ? const Padding(padding:EdgeInsets.all(16), child:Text('Nenhuma conversa salva ainda. A conversa atual aparece aqui.', style:TextStyle(color:_zinc400,height:1.4)))
          : ListView.builder(padding:const EdgeInsets.symmetric(horizontal:8), itemCount:_conversas.length, itemBuilder:(_,i){
              final conversa=_conversas[i]; final atual=conversa.id==_conversaId;
              final d=DateTime.fromMillisecondsSinceEpoch(conversa.atualizadaEm);
              return ListTile(dense:true, shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(12)), tileColor:atual?_principal.withValues(alpha:.16):Colors.transparent,
                title:Text(conversa.titulo,maxLines:1,overflow:TextOverflow.ellipsis,style:TextStyle(color:Colors.white,fontWeight:atual?FontWeight.w400:FontWeight.w400)),
                subtitle:Text('${d.day.toString().padLeft(2,'0')}/${d.month.toString().padLeft(2,'0')}/${d.year}',style:const TextStyle(color:_zinc500,fontSize:11)),
                trailing:IconButton(tooltip:'Excluir conversa',icon:const Icon(Icons.close,size:18,color:_zinc500),onPressed:()=>_excluirConversaProfessor(conversa)),
                onTap:(){ aoFechar?.call(); _abrirConversaProfessor(conversa); });
            })),
      ])),
    );
  }

  void _abrirMenuConversasProfessor() {
    showGeneralDialog<void>(context:context, barrierDismissible:true, barrierLabel:'Fechar conversas', barrierColor:Colors.black.withValues(alpha:.5), transitionDuration:const Duration(milliseconds:300),
      transitionBuilder:(context,animacao,_,filho)=>SlideTransition(position:Tween<Offset>(begin:const Offset(-1,0),end:Offset.zero).animate(CurvedAnimation(parent:animacao,curve:Curves.easeOutCubic)),child:filho),
      pageBuilder:(contexto,_,__)=>Align(alignment:Alignment.centerLeft,child:Material(color:Colors.transparent,child:_menuConversasProfessor(aoFechar:()=>Navigator.of(contexto).pop()))));
  }

  String get _nomeAluno {
    try {
      final u = Supabase.instance.client.auth.currentUser;
      final meta = u?.userMetadata ?? const {};
      final nome = '${meta['full_name'] ?? meta['name'] ?? ''}'.trim();
      if (nome.isNotEmpty) return nome.split(' ').first;
      final email = u?.email ?? '';
      if (email.contains('@')) return email.split('@').first;
    } catch (erro, stack) { registrarErroEstudos(erro, stack, 'professor'); }
    return 'aluno';
  }

  void _iniciarLimite([int limiteSegundos = limiteSegundosProfessorLive]) {
    _timerLimite?.cancel();
    _restanteSegundos.value =
        limiteSegundos.clamp(30, limiteSegundosProfessorLive);
    _timerLimite = temporizadorCadaSegundoEstudos((_) {
      if (!mounted || _sessao == null) return;
      _restanteSegundos.value--;
      if (_restanteSegundos.value <= 0) _despedir(motivoLimite: true);
    });
  }

  Future<void> _despedir({bool motivoLimite = false}) async {
    // Sair sem espera de despedida falada, ordem de Mason em
    // 2026-12-19: encerra na hora e a rota desliza de volta.
    // motivoLimite so registra a origem, nao segura a tela.
    if (_despedindo) return;
    _despedindo = true;
    _encerrar(); 
    setState(() => _despedindo = false);
    if (widget.onVoltar != null) {
      widget.onVoltar!.call();
    } else if (!await Navigator.maybePop(context)) {
      // Embutido sem rota para voltar: fica na conversa direta, parado,
      // com o botao Falar agora para recomecar.
      if (mounted) setState(() => _modo = ModoProfessor.livre);
    }
  }

  void _alternarPausa() {
    final sessao = _sessao;
    if (sessao == null) return;
    HapticFeedback.lightImpact();
    final pausado = !_pausado;
    setState(() => _pausado = pausado);
    // Pausar fecha o fluxo de audio, para a voz e para os frames da
    // camera, sem religar microfone que a pessoa desligou na mao.
    unawaited(sessao.definirPausa(pausado));
  }

  Future<void> _enviarArquivo() async {
    final arquivo = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: ['jpg', 'jpeg', 'png', 'webp', 'pdf'],
    );
    if (arquivo == null || !mounted) return;
    setState(() {
      _analisando = arquivo.name;
      _anexoNome = arquivo.name;
    });
    await Future<void>.delayed(const Duration(milliseconds: 900));
    if (!mounted) return;
    setState(() => _analisando = null);
    final ehPdf = arquivo.extension?.toLowerCase() == 'pdf';
    final pergunta = ehPdf
        ? 'Selecionei o PDF "${arquivo.name}", mas o conteúdo dele não foi enviado nesta conversa. Pergunte qual tema ou página eu quero estudar.'
        : 'Enviei a imagem "${arquivo.name}". Diga o que viu e explique o conteúdo jurídico dela.';
    if (!_ativo) {
      _registrar(FalaProfessor(quem: 'aluno', texto: '📎 ${arquivo.name}'));
      await _iniciar(modo: ModoProfessor.livre, perguntaInicial: pergunta);
    } else {
      if (!ehPdf) {
        final extensao = arquivo.extension?.toLowerCase();
        final mime = switch (extensao) {
          'png' => 'image/png',
          'webp' => 'image/webp',
          _ => 'image/jpeg',
        };
        _sessao?.enviarFrameJpeg(
          await arquivo.readAsBytes(),
          mimeType: mime,
        );
      }
      _registrar(FalaProfessor(quem: 'aluno', texto: '📎 ${arquivo.name}'));
      _sessao?.enviarTexto(pergunta);
    }
  }

  Future<void> _abrirPreview() async {
    if (_modo != ModoProfessor.camera || _previewPronto) return;
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        throw const ProfessorException(
            'Não encontrei uma câmera disponível neste aparelho.');
      }
      final traseira = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );
      final controlador = CameraController(
        traseira,
        ResolutionPreset.medium,
        enableAudio: false,
      );
      _camera = controlador;
      await controlador.initialize();
      try {
        _zoomMax = await controlador.getMaxZoomLevel();
      } catch (_) {
        _zoomMax = 1;
      }
      _temLanterna = true;
      if (!mounted) return;
      setState(() {
        _previewPronto = true;
        _erroCamera = null;
      });
    } on CameraException catch (e) {
      if (!mounted) return;
      setState(() {
        _previewPronto = false;
        _erroCamera = e.code == 'CameraAccessDenied' ||
                e.code == 'CameraAccessDeniedWithoutPrompt' ||
                e.code == 'CameraAccessRestricted'
            ? mensagemPermissaoProfessor(camera: true)
            : 'Não consegui abrir a câmera. Tente novamente.';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _previewPronto = false;
        _erroCamera = e is ProfessorException
            ? e.mensagem
            : 'Não consegui abrir a câmera.';
      });
    }
  }

  void _fecharCamera() {
    _timerFrames?.cancel();
    _timerFrames = null;
    final camera = _camera;
    _camera = null;
    _previewPronto = false;
    _lanterna = false;
    camera?.dispose();
  }

  void _trocarModo(ModoProfessor modo) {
    // Sem tela de escolha: voltar para escolha significa conversa direta.
    final destino = modo == ModoProfessor.escolha ? ModoProfessor.livre : modo;
    _encerrar();
    setState(() {
      _modo = destino;
      _erro = null;
      _falas.clear();
    });
    if (destino == ModoProfessor.camera) {
      _abrirPreview();
    } else {
      _fecharCamera();
      setState(() => _erroCamera = null);
      if (destino == ModoProfessor.livre) {
        _iniciar(modo: ModoProfessor.livre);
      }
    }
  }

  void _encerrar() {
    _timerLimite?.cancel();
    _pausado = false;
    _timerFrames?.cancel();
    _timerFrames = null;
    final sessao = _sessao;
    _sessao = null;
    sessao?.encerrar();
    if (mounted && !_descartado) {
      setState(() => _status = StatusProfessorLive.inativo);
    }
  }

  Future<bool> _podeIniciar() async {
    final acesso = await widget.verificarAcesso();
    if (!mounted) return false;
    if (!acesso.logado) {
      setState(() {
        _erro = 'Entre na sua conta para conversar com o Professor.';
        _status = StatusProfessorLive.erro;
      });
      return false;
    }
    if (acesso.premium == false) {
      _abrirGatePremium();
      return false;
    }
    return true;
  }

  Future<void> _iniciar({
    required ModoProfessor modo,
    String? perguntaInicial,
    SelecaoLeiProfessor? selecao,
  }) async {
    if (_sessao != null || _iniciando) return;
    if (!await _podeIniciar()) return;
    if (!mounted) return;

    var lei = _leiAtiva;
    var artigoNumero = _artigoNumero;
    var artigoTexto = _artigoTexto;
    if (selecao != null) {
      lei = selecao.lei;
      artigoNumero = selecao.artigoNumero;
      artigoTexto = selecao.artigoTexto;
      setState(() {
        _leiAtiva = lei;
        _artigoNumero = artigoNumero;
        _artigoTexto = artigoTexto;
      });
    }
    if (modo == ModoProfessor.leis &&
        (artigoTexto == null || artigoTexto.isEmpty)) {
      artigoTexto = await widget.buscarTextoArtigo(lei, artigoNumero);
      if (!mounted) return;
      if (artigoTexto.isNotEmpty) {
        setState(() => _artigoTexto = artigoTexto);
      }
    }

    setState(() {
      _erro = null;
      _falas.clear();
      _iniciando = true;
      _status = StatusProfessorLive.conectando;
    });
    HapticFeedback.mediumImpact();
    try {
      if (modo == ModoProfessor.camera && !_previewPronto) {
        await _abrirPreview();
        if (!_previewPronto) {
          throw ProfessorException(_erroCamera ?? 'Câmera indisponível.');
        }
      }
      final token = await widget.obterToken();
      final instrucao = switch (modo) {
        ModoProfessor.camera => null,
        ModoProfessor.livre => perguntaInicial != null
            ? 'Pergunta do aluno: "$perguntaInicial". Responda direto, com exemplo curto e impacto em prova ou prática.'
            : 'Comece agora falando: \'Olá, $_nomeAluno! Estou ouvindo você. O que você quer estudar agora?\'',
        ModoProfessor.leis =>
          'Explique o Artigo $artigoNumero da ${lei.nome} (${lei.sigla}). Texto: "${artigoTexto == null || artigoTexto.isEmpty ? 'Artigo selecionado pelo aluno' : artigoTexto}". Comece pelo sentido simples, dê um exemplo e diga como cai em prova.',
        ModoProfessor.escolha => null,
      };
      final sessao = widget.criarSessao(
        token: token,
        somenteAudio: modo != ModoProfessor.camera,
        instrucaoInicial: instrucao,
        onStatus: (s) {
          if (!mounted || _descartado) return;
          setState(() => _status = s);
          if (s == StatusProfessorLive.encerrado) {
            _timerLimite?.cancel();
            _timerFrames?.cancel();
            _timerFrames = null;
            _sessao = null;
            _pausado = false;
          }
        },
        onTranscricao: (fala) {
          if (mounted && !_descartado) _registrar(fala);
        },
        onErro: (mensagem) {
          if (mounted && !_descartado) setState(() => _erro = mensagem);
        },
      );
      _sessao = sessao;
      await sessao.iniciar();
      if (!mounted || _sessao == null) return;
      _iniciarLimite(token.limiteSegundos);
      setState(() => _micAtivo = true);
      if (modo == ModoProfessor.camera) _iniciarFrames();
    } catch (e) {
      if (!mounted) return;
      final mensagem =
          e is ProfessorException ? e.mensagem : 'Falha ao iniciar.';
      setState(() {
        _erro = RegExp(r'permission|notallowed|denied', caseSensitive: false)
                .hasMatch(mensagem)
            ? mensagemPermissaoProfessor(
                camera: modo == ModoProfessor.camera)
            : mensagem;
        _status = StatusProfessorLive.erro;
      });
      final sessao = _sessao;
      _sessao = null;
      sessao?.encerrar();
    } finally {
      if (mounted) setState(() => _iniciando = false);
    }
  }

  /// Camera desligada fora do modo camera. No modo camera, primeira
  /// foto quase imediata e depois uma a cada 5 segundos, 0,2 fps, para
  /// nao pagar imagem repetida. Tocar para focar manda foto na hora.
  void _iniciarFrames() {
    _timerFrames?.cancel();
    Timer(const Duration(milliseconds: 400), _enviarFrame);
    _timerFrames = Timer.periodic(
      intervaloFrameCameraProfessor,
      (_) => _enviarFrame(),
    );
  }

  Future<void> _enviarFrame() async {
    final camera = _camera;
    final sessao = _sessao;
    if (camera == null ||
        sessao == null ||
        _pausado ||
        !_aoVivo ||
        !_previewPronto ||
        _capturandoFrame ||
        camera.value.isTakingPicture) {
      return;
    }
    _capturandoFrame = true;
    try {
      final foto = await camera.takePicture();
      final bytes = await foto.readAsBytes();
      sessao.enviarFrameJpeg(bytes);
    } catch (_) {
      // Frame perdido nao derruba a conversa, o proximo vem em 5 segundos.
    } finally {
      _capturandoFrame = false;
    }
  }

  void _perguntar(String texto) {
    final limpo = texto.trim();
    if (limpo.isEmpty) return;
    if (!_ativo) {
      _textoDigitado.clear();
      if (_modo == ModoProfessor.leis) {
        _iniciar(modo: ModoProfessor.leis);
      } else if (_modo == ModoProfessor.camera) {
        _iniciar(modo: ModoProfessor.camera);
      } else {
        _iniciar(modo: ModoProfessor.livre, perguntaInicial: limpo);
      }
      return;
    }
    _sessao?.enviarTexto(limpo);
    HapticFeedback.lightImpact();
    _registrar(FalaProfessor(quem: 'aluno', texto: limpo));
    _textoDigitado.clear();
  }

  Future<void> _abrirSeletorLeis() async {
    final selecao = await showModalBottomSheet<SelecaoLeiProfessor>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _SeletorLeisProfessor(
        leiInicial: _leiAtiva,
        artigoInicial: _artigoNumero,
        buscarTextoArtigo: widget.buscarTextoArtigo,
        leisCatalogo: widget.leisCatalogo,
      ),
    );
    if (selecao == null || !mounted) return;
    _encerrar();
    _fecharCamera();
    setState(() {
      _modo = ModoProfessor.leis;
      _leiAtiva = selecao.lei;
      _artigoNumero = selecao.artigoNumero;
      _artigoTexto = selecao.artigoTexto;
      _erro = null;
      _erroCamera = null;
    });
    _iniciar(modo: ModoProfessor.leis, selecao: selecao);
  }

  void _abrirGatePremium() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: const BoxDecoration(
          color: _zinc950,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          border: Border(top: BorderSide(color: _zinc800)),
        ),
        padding: EdgeInsets.fromLTRB(
            20, 20, 20, 20 + MediaQuery.paddingOf(context).bottom),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: _principal.withValues(alpha: .15),
              shape: BoxShape.circle,
              border: Border.all(color: _principal.withValues(alpha: .30)),
            ),
            child: const Icon(Icons.workspace_premium_outlined,
                color: _principal, size: 24),
          ),
          const SizedBox(height: 14),
          const Text('Professor ao vivo por IA',
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontFamily: 'PlusJakartaSans',
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: Colors.white)),
          const SizedBox(height: 6),
          const Text(
            'Explicações faladas e interativas tanto pela câmera quanto no diálogo livre com seu professor.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, height: 1.45, color: _zinc400),
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: FilledButton(
              onPressed: () {
                Navigator.pop(context);
                widget.onAbrirPremium?.call();
              },
              style: FilledButton.styleFrom(
                backgroundColor: _principal,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999)),
                textStyle: const TextStyle(
                    fontFamily: 'PlusJakartaSans',
                    fontSize: 15,
                    fontWeight: FontWeight.w400),
              ),
              child: const Text('Ver Premium'),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Agora não',
                style: TextStyle(color: _zinc400, fontSize: 13)),
          ),
        ]),
      ),
    );
  }

  void _abrirTranscricao() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _FolhaTranscricaoProfessor(falas: _historico),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      // Qualquer toque na tela desbloqueia ou retoma a voz, sem
      // exigir o botao do cartao vermelho.
      onPointerDown: (_) {
        final sessao = _sessao;
        if (sessao == null) {
          prepararVozProfessorNoToque();
        } else if (_erro == erroReproducaoVozProfessor) {
          sessao.tentarOuvirVoz().then((tocou) {
            if (tocou && mounted) setState(() => _erro = null);
          });
        }
      },
      child: Scaffold(
      backgroundColor: _modo == ModoProfessor.escolha
          ? const Color(0xFF050505)
          : Colors.black,
      body: _modo == ModoProfessor.escolha
          ? _telaEscolha(context)
          : _telaModo(context),
      ),
    );
  }

  // Tela de escolha inicial, fundo hero expandido e dois cards, igual real.
  Widget _telaEscolha(BuildContext context) {
    final topo = MediaQuery.paddingOf(context).top;
    final baixo = MediaQuery.paddingOf(context).bottom;
    return Stack(children: [
      Positioned.fill(
        child: Image.asset(
          _hero,
          cacheWidth: 1080,
          fit: BoxFit.cover,
          alignment: Alignment.center,
          opacity: const AlwaysStoppedAnimation(.45),
          color: Colors.white.withValues(alpha: .75),
          colorBlendMode: BlendMode.modulate,
          errorBuilder: (_, __, ___) =>
              const ColoredBox(color: Color(0xFF050505)),
        ),
      ),
      const Positioned.fill(
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.bottomCenter,
              end: Alignment.topCenter,
              colors: [Color(0xD9000000), Color(0x73000000), Color(0xBF000000)],
              stops: [0, .5, 1],
            ),
          ),
        ),
      ),
      Positioned(
        top: 40,
        left: 0,
        right: 0,
        child: Center(
          child: Container(
            width: 320,
            height: 320,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                    color: _principal.withValues(alpha: .15),
                    blurRadius: 90,
                    spreadRadius: 40),
              ],
            ),
          ),
        ),
      ),
      SafeArea(
        top: false,
        bottom: false,
        child: Column(children: [
          Padding(
            padding: EdgeInsets.fromLTRB(16, topo + 14, 16, 8),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 512),
                child: Row(children: [
                  _botaoCirculo(
                    icone: Icons.close,
                    rotulo: 'Voltar para a página anterior',
                    fundo: Colors.black.withValues(alpha: .50),
                    borda: Colors.white.withValues(alpha: .15),
                    aoTocar: () {
                      _encerrar();
                      if (widget.onVoltar != null) {
                        widget.onVoltar!();
                      } else {
                        Navigator.maybePop(context);
                      }
                    },
                  ),
                  Expanded(
                    child: Column(children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text('PROFESSOR',
                              style: TextStyle(
                                fontFamily: 'PlusJakartaSans',
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                letterSpacing: .8,
                                color: Colors.white,
                                shadows: [
                                  Shadow(
                                      color: Color(0xCC000000),
                                      blurRadius: 4,
                                      offset: Offset(0, 2))
                                ],
                              )),
                          const SizedBox(width: 6),
                          Container(
                            width: 6,
                            height: 6,
                            decoration: const BoxDecoration(
                                color: _principal, shape: BoxShape.circle),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text('Escolha como deseja aprender',
                          style: TextStyle(
                              fontSize: 11,
                              color: Colors.white.withValues(alpha: .70))),
                    ]),
                  ),
                  const SizedBox(width: 40),
                ]),
              ),
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 384),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(
                          height: math.max(
                              0, MediaQuery.sizeOf(context).height * .08)),
                      _cardEscolha(
                        tracejado: true,
                        topo: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: _principal.withValues(alpha: .15),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                                color: _principal.withValues(alpha: .30)),
                          ),
                          child: const Icon(Icons.photo_camera_outlined,
                              size: 24, color: _principal),
                        ),
                        titulo: 'Aponte para o livro, slide ou caderno',
                        descricao:
                            'Toque na tela para focar. Depois toque no botão abaixo para o professor explicar ao vivo.',
                        pilulaIcone: Icons.photo_camera_outlined,
                        pilulaTexto: 'Usar Câmera ao Vivo',
                        aoTocar: () {
                          HapticFeedback.mediumImpact();
                          _trocarModo(ModoProfessor.camera);
                        },
                      ),
                      const SizedBox(height: 12),
                      _cardEscolha(
                        tracejado: false,
                        topo: Container(
                          width: 48,
                          height: 48,
                          padding: const EdgeInsets.all(2),
                          decoration: BoxDecoration(
                            color: Colors.black,
                            shape: BoxShape.circle,
                            border: Border.all(
                                color: _principal.withValues(alpha: .80),
                                width: 2),
                            boxShadow: [
                              BoxShadow(
                                  color: _principal.withValues(alpha: .20),
                                  blurRadius: 12),
                            ],
                          ),
                          child: ClipOval(
                            child: Image.asset(_avatar,
                                fit: BoxFit.cover,
                                cacheWidth: 240,
                                errorBuilder: (_, __, ___) => const Icon(
                                    Icons.school_outlined,
                                    color: _principal)),
                          ),
                        ),
                        titulo: 'Modo Livre (Dialogar)',
                        descricao:
                            'Converse livremente com o professor por voz ou texto sobre qualquer tema jurídico.',
                        pilulaIcone: Icons.chat_bubble_outline,
                        pilulaTexto: 'Conversar com Professor',
                        aoTocar: () {
                          HapticFeedback.mediumImpact();
                          _trocarModo(ModoProfessor.livre);
                        },
                      ),
                      Padding(
                        padding: EdgeInsets.only(top: 8, bottom: baixo + 20),
                        child: TextButton.icon(
                          onPressed: () {
                            HapticFeedback.lightImpact();
                            _abrirSeletorLeis();
                          },
                          icon: const Icon(Icons.balance_outlined, size: 12),
                          label: const Text(
                              'Ou escolha um artigo de lei específico do Vade Mecum',
                              style: TextStyle(fontSize: 11.5)),
                          style: TextButton.styleFrom(
                            foregroundColor:
                                Colors.white.withValues(alpha: .60),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ]),
      ),
    ]);
  }

  Widget _cardEscolha({
    required bool tracejado,
    required Widget topo,
    required String titulo,
    required String descricao,
    required IconData pilulaIcone,
    required String pilulaTexto,
    required VoidCallback aoTocar,
  }) {
    final conteudo = Padding(
      padding: const EdgeInsets.all(16),
      child: Column(children: [
        topo,
        const SizedBox(height: 10),
        Text(titulo,
            textAlign: TextAlign.center,
            style: const TextStyle(
                fontFamily: 'PlusJakartaSans',
                fontSize: 15,
                fontWeight: FontWeight.w400,
                height: 1.3,
                color: Colors.white)),
        const SizedBox(height: 4),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 270),
          child: Text(descricao,
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 11.5,
                  height: 1.35,
                  color: Colors.white.withValues(alpha: .75))),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          decoration: BoxDecoration(
            color: _principal.withValues(alpha: .20),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: _principal.withValues(alpha: .40)),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(pilulaIcone, size: 12, color: _principal),
            const SizedBox(width: 6),
            Text(pilulaTexto,
                style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w400,
                    color: _principal)),
            const SizedBox(width: 4),
            const Icon(Icons.arrow_forward, size: 12, color: _principal),
          ]),
        ),
      ]),
    );
    return Material(
      color: Colors.black.withValues(alpha: .60),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: aoTocar,
        child: tracejado
            ? CustomPaint(
                painter: _BordaTracejadaProfessor(
                    cor: Colors.white.withValues(alpha: .35), raio: 16),
                child: conteudo,
              )
            : Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  border:
                      Border.all(color: Colors.white.withValues(alpha: .20)),
                ),
                child: conteudo,
              ),
      ),
    );
  }

  Widget _botaoCirculo({
    required IconData icone,
    required String rotulo,
    required VoidCallback aoTocar,
    Color? fundo,
    Color? borda,
    Color corIcone = Colors.white,
    double tamanho = 40,
    double iconeTamanho = 20,
  }) {
    return Semantics(
      button: true,
      label: rotulo,
      child: Material(
        color: fundo ?? Colors.white.withValues(alpha: .15),
        shape:
            CircleBorder(side: BorderSide(color: borda ?? Colors.transparent)),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: aoTocar,
          child: SizedBox(
            width: tamanho,
            height: tamanho,
            child: Icon(icone, size: iconeTamanho, color: corIcone),
          ),
        ),
      ),
    );
  }

  // Modos camera, livre e leis, mesma estrutura do real.
  Widget _telaModo(BuildContext context) {
    final largura = MediaQuery.sizeOf(context).width;
    final sugestoes = switch (_modo) {
      ModoProfessor.leis => sugestoesLeisProfessor,
      ModoProfessor.livre => sugestoesLivreProfessor,
      _ => sugestoesCameraProfessor,
    };
    final conteudo = Stack(children: [
      Positioned.fill(child: _fundoModo(context)),
      const Positioned.fill(
        child: IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xBF000000),
                  Colors.transparent,
                  Color(0xE6000000)
                ],
                stops: [0, .45, 1],
              ),
            ),
          ),
        ),
      ),
      SafeArea(
        top: false,
        bottom: false,
        child: Column(children: [
          _cabecalhoModo(context, largura),
          Expanded(child: _centroModo(context)),
          _areaInferior(context, sugestoes),
          _rodapeModo(context),
        ]),
      ),
      if (_analisando != null)
        Positioned.fill(
            child: ColoredBox(
          color: Colors.black.withValues(alpha: .55),
          child: Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
            const CircularProgressIndicator(color: _principal),
            const SizedBox(height: 14),
            Text('Analisando $_analisando…',
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w400)),
          ])),
        )),
      if (_status == StatusProfessorLive.conectando)
        const Positioned(
            top: 110,
            left: 0,
            right: 0,
            child: Center(
                child: Chip(
                    avatar: SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white)),
                    label: Text('Conectando…',
                        style: TextStyle(color: Colors.white, fontSize: 12)),
                    backgroundColor: _zinc900,
                    side: BorderSide(color: _zinc800)))),
    ]);
    if (largura >= 1024) {
      return Row(children: [_menuConversasProfessor(), Expanded(child: conteudo)]);
    }
    return conteudo;
  }

  Widget _fundoModo(BuildContext context) {
    if (_modo == ModoProfessor.camera) {
      final camera = _camera;
      if (_previewPronto && camera != null && camera.value.isInitialized) {
        return GestureDetector(
          onTapUp: (detalhes) => _tocarParaFocar(detalhes, context),
          onScaleStart: (_) => _zoomInicioPinca = _zoom,
          onScaleUpdate: (detalhes) {
            if (_zoomMax <= 1) return;
            final novo =
                (_zoomInicioPinca * detalhes.scale).clamp(1.0, _zoomMax);
            _zoom = novo;
            camera.setZoomLevel(novo).catchError((_) {});
          },
          child: Stack(fit: StackFit.expand, children: [
            FittedBox(
              fit: _aoVivo ? BoxFit.contain : BoxFit.cover,
              clipBehavior: Clip.hardEdge,
              child: SizedBox(
                width: camera.value.previewSize?.height ?? 720,
                height: camera.value.previewSize?.width ?? 1280,
                child: CameraPreview(camera),
              ),
            ),
            if (_foco != null)
              Positioned(
                left: _foco!.dx - 40,
                top: _foco!.dy - 40,
                child: Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                        color: Colors.white.withValues(alpha: .90), width: 2),
                  ),
                ),
              ),
          ]),
        );
      }
      return const ColoredBox(color: Colors.black);
    }
    if (_modo == ModoProfessor.livre) {
      return Stack(fit: StackFit.expand, children: [
        const ColoredBox(color: Color(0xFF080808)),
        Image.asset(
          _hero,
          cacheWidth: 1080,
          fit: BoxFit.cover,
          opacity: const AlwaysStoppedAnimation(.15),
          color: Colors.white.withValues(alpha: .25),
          colorBlendMode: BlendMode.modulate,
          errorBuilder: (_, __, ___) => const SizedBox.shrink(),
        ),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xD9000000), Color(0xBF000000), Color(0xF2000000)],
            ),
          ),
        ),
        _brilhoTopo(_principal.withValues(alpha: .10), 384),
      ]);
    }
    return Stack(fit: StackFit.expand, children: [
      const DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [_zinc950, _zinc900, Colors.black],
          ),
        ),
      ),
      _brilhoTopo(_principal.withValues(alpha: .10), 384),
    ]);
  }

  Widget _brilhoTopo(Color cor, double tamanho) {
    return Positioned(
      top: -128,
      left: 0,
      right: 0,
      child: Center(
        child: Container(
          width: tamanho,
          height: tamanho,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(color: cor, blurRadius: 90, spreadRadius: 30)
            ],
          ),
        ),
      ),
    );
  }

  void _tocarParaFocar(TapUpDetails detalhes, BuildContext context) {
    final camera = _camera;
    if (!_previewPronto || camera == null) return;
    final tamanho = MediaQuery.sizeOf(context);
    setState(() => _foco = detalhes.globalPosition);
    HapticFeedback.lightImpact();
    camera
        .setFocusPoint(Offset(detalhes.globalPosition.dx / tamanho.width,
            detalhes.globalPosition.dy / tamanho.height))
        .catchError((_) {});
    camera
        .setExposurePoint(Offset(detalhes.globalPosition.dx / tamanho.width,
            detalhes.globalPosition.dy / tamanho.height))
        .catchError((_) {});
    Timer(const Duration(milliseconds: 700), () {
      if (mounted) setState(() => _foco = null);
      _enviarFrame();
    });
  }

  Widget _cabecalhoModo(BuildContext context, double largura) {
    final topo = MediaQuery.paddingOf(context).top;
    final subtitulo = _modo == ModoProfessor.leis
        ? '${_leiAtiva.sigla} • Art. $_artigoNumero'
        : _modo == ModoProfessor.livre && _status == StatusProfessorLive.inativo
            ? 'Diálogo aberto com o professor'
            : rotuloStatusProfessor[_status]!;
    // Duas linhas: voltar, titulo e fechar em cima; acoes embaixo
    // em Wrap. Numa linha so, com historico, pausa, relogio e AO
    // VIVO, o cabecalho estourava a largura do celular.
    return Padding(
      padding: EdgeInsets.fromLTRB(16, topo + 14, 16, 8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          if (largura < 1024) ...[
            _botaoCirculo(
              icone: Icons.menu,
              rotulo: 'Conversas do Professor',
              aoTocar: _abrirMenuConversasProfessor,
            ),
            const SizedBox(width: 8),
          ],
          BotaoVoltarEstudos(onPressed: () => _despedir()),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  const Flexible(
                    child: Text('Professor',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontFamily: 'PlusJakartaSans',
                            fontSize: 16,
                            fontWeight: FontWeight.w400,
                            height: 1.2,
                            color: Colors.white)),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: .15),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        _modo == ModoProfessor.camera
                            ? 'CÂMERA'
                            : _modo == ModoProfessor.livre
                                ? 'CONVERSA'
                                : 'LEIS',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            letterSpacing: .6,
                            color: Colors.white.withValues(alpha: .90)),
                      ),
                    ),
                  ),
                ]),
                Text(subtitulo,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: 12,
                        height: 1.2,
                        color: Colors.white.withValues(alpha: .70))),
              ],
            ),
          ),
          const SizedBox(width: 8),
          _botaoCirculo(
              icone: Icons.close,
              rotulo: 'Fechar Professor',
              tamanho: 36,
              iconeTamanho: 16,
              aoTocar: () => _despedir()),
        ]),
        const SizedBox(height: 8),
        // Sem SizedBox entre os filhos: o spacing do Wrap ja separa,
        // e filho espacador somava de novo, empurrando o cabecalho
        // para duas linhas e roubando altura do personagem.
        Wrap(
            alignment: WrapAlignment.end,
            spacing: 8,
            runSpacing: 6,
            children: [
              _pilulaTopo(
                icone: Icons.auto_awesome_outlined,
                texto: 'Cards IA',
                destaque: true,
                aoTocar: () {
                  HapticFeedback.lightImpact();
                  final contexto = _historico.isNotEmpty
                      ? _historico.last.texto
                      : (_artigoTexto ?? '');
                  abrirPainelProfessorGenUi(
                    context,
                    tema: '${_leiAtiva.nome} Art. $_artigoNumero',
                    contexto: contexto,
                  );
                },
              ),
              if (kIsWeb && largura >= 1024)
                _pilulaTopo(
                  icone: Icons.open_in_new,
                  texto: 'Nova janela',
                  aoTocar: () async {
                    HapticFeedback.lightImpact();
                    final abriu =
                        await abrirJanelaDesktopEstudos('/me-explique');
                    if (!abriu && mounted) {
                      setState(() => _erro =
                          'O navegador bloqueou a nova janela do Professor. Libere pop-up para este site e tente de novo.');
                    }
                  },
                ),
              if (_modo == ModoProfessor.leis) ...[
                _pilulaTopo(
                  icone: Icons.balance_outlined,
                  texto: 'Trocar',
                  destaque: true,
                  aoTocar: () {
                    HapticFeedback.lightImpact();
                    _abrirSeletorLeis();
                  },
                ),
              ],
              if (_modo == ModoProfessor.camera && _temLanterna) ...[
                _botaoCirculo(
                  icone: _lanterna
                      ? Icons.flashlight_on
                      : Icons.flashlight_off_outlined,
                  rotulo: _lanterna ? 'Desligar lanterna' : 'Ligar lanterna',
                  tamanho: 36,
                  iconeTamanho: 16,
                  fundo: _lanterna ? Colors.white : null,
                  corIcone: _lanterna ? Colors.black : Colors.white,
                  aoTocar: () async {
                    HapticFeedback.lightImpact();
                    final camera = _camera;
                    if (camera == null) return;
                    try {
                      await camera.setFlashMode(
                          _lanterna ? FlashMode.off : FlashMode.torch);
                      if (mounted) setState(() => _lanterna = !_lanterna);
                    } catch (_) {
                      if (mounted) {
                        setState(() => _erroCamera =
                            'A lanterna não está disponível neste aparelho.');
                      }
                    }
                  },
                ),
              ],
              if (_historico.isNotEmpty) ...[
                Stack(clipBehavior: Clip.none, children: [
                  _botaoCirculo(
                    icone: Icons.description_outlined,
                    rotulo: 'Ver explicação gravada',
                    tamanho: 36,
                    iconeTamanho: 16,
                    aoTocar: () {
                      HapticFeedback.lightImpact();
                      _abrirTranscricao();
                    },
                  ),
                  Positioned(
                    right: -4,
                    top: -4,
                    child: Container(
                      constraints: const BoxConstraints(minWidth: 16),
                      height: 16,
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      decoration: const BoxDecoration(
                          color: _principal, shape: BoxShape.circle),
                      alignment: Alignment.center,
                      child: Text('${_historico.length}',
                          style: const TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w400,
                              color: Colors.white)),
                    ),
                  ),
                ]),
              ],
              if (_ativo) ...[
                _botaoCirculo(
                    icone: _pausado ? Icons.play_arrow : Icons.pause,
                    rotulo: _pausado ? 'Retomar conversa' : 'Pausar conversa',
                    tamanho: 36,
                    iconeTamanho: 16,
                    aoTocar: _alternarPausa),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: .15),
                      borderRadius: BorderRadius.circular(999)),
                  child: ValueListenableBuilder<int>(
                    valueListenable: _restanteSegundos,
                    builder: (_, restante, _) => Text(
                        '${restante ~/ 60}:${(restante % 60).toString().padLeft(2, '0')}',
                        style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w400,
                            color: Colors.white)),
                  ),
                ),
              ],
              if (_aoVivo) ...[
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                      color: _verde, borderRadius: BorderRadius.circular(999)),
                  child: const Row(mainAxisSize: MainAxisSize.min, children: [
                    _PontoPulsanteProfessor(),
                    SizedBox(width: 6),
                    Text('AO VIVO',
                        style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w400,
                            color: Colors.white)),
                  ]),
                ),
              ],
            ]),
      ]),
    );
  }

  Widget _pilulaTopo({
    required IconData icone,
    String? texto,
    bool destaque = false,
    required VoidCallback aoTocar,
  }) {
    return Material(
      color: destaque
          ? _principal.withValues(alpha: .20)
          : Colors.white.withValues(alpha: .15),
      shape: StadiumBorder(
        side: BorderSide(
            color: destaque
                ? _principal.withValues(alpha: .40)
                : Colors.white.withValues(alpha: .10)),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: aoTocar,
        child: Container(
          height: 36,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(icone, size: 14, color: _principal),
            if (texto != null) ...[
              const SizedBox(width: 6),
              Text(texto,
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: destaque ? FontWeight.w400 : FontWeight.w400,
                      color: destaque ? _principal : Colors.white)),
            ],
          ]),
        ),
      ),
    );
  }

  Widget _centroModo(BuildContext context) {
    // A altura real que sobrou entre cabecalho, area inferior e
    // rodape manda no tamanho do personagem no celular: com tamanho
    // fixo pela largura, as funcoes Camera, Leis e Transcricao
    // caiam abaixo da dobra da rolagem e o toque nelas batia no
    // campo de texto, funcao visivel mas intocavel.
    return LayoutBuilder(
      builder: (context, limites) => SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: ConstrainedBox(
          constraints: BoxConstraints(
              minHeight: limites.maxHeight.isFinite
                  ? limites.maxHeight
                  : math.max(0, MediaQuery.sizeOf(context).height - 430)),
          child: Center(
            child: switch (_modo) {
              ModoProfessor.camera => _centroCamera(context),
              ModoProfessor.livre => _centroLivre(context, limites.maxHeight),
              ModoProfessor.leis => _centroLeis(context),
              ModoProfessor.escolha => const SizedBox.shrink(),
            },
          ),
        ),
      ),
    );
  }

  Widget _centroCamera(BuildContext context) {
    if (_ativo) return const SizedBox.shrink();
    return IgnorePointer(
      child: ConstrainedBox(
        constraints: BoxConstraints(
            maxWidth: math.min(384, MediaQuery.sizeOf(context).width * .82)),
        child: CustomPaint(
          painter: _BordaTracejadaProfessor(
              cor: Colors.white.withValues(alpha: .40), raio: 24, largura: 2),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: .20),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.photo_camera_outlined, size: 32, color: _ambar),
              const SizedBox(height: 12),
              const Text('Aponte para o livro, slide ou caderno',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w400,
                      color: Colors.white)),
              const SizedBox(height: 4),
              Text(
                'Toque na tela para focar${_zoomMax > 1 ? ' e use dois dedos para zoom' : ''}. Depois toque no botão abaixo para o professor explicar ao vivo.',
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: 12,
                    height: 1.35,
                    color: Colors.white.withValues(alpha: .70)),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _funcaoLateral(
      String chave, IconData icone, String rotulo, VoidCallback aoTocar) {
    // Circulo e rotulo formam um alvo so: tocar no texto Camera ou
    // Leis tambem abre a funcao, nao so tocar no circulo.
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Semantics(
        button: true,
        label: rotulo,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            key: Key(chave),
            borderRadius: BorderRadius.circular(16),
            onTap: aoTocar,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              _botaoCirculo(
                  icone: icone,
                  rotulo: rotulo,
                  tamanho: 44,
                  iconeTamanho: 19,
                  aoTocar: aoTocar),
              const SizedBox(height: 3),
              SizedBox(
                  width: 56,
                  child: Text(rotulo,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      style: TextStyle(
                          fontSize: 9,
                          height: 1.1,
                          color: Colors.white.withValues(alpha: .75)))),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _centroLivre(BuildContext context, double alturaDisponivel) {
    final largura = MediaQuery.sizeOf(context).width;
    final desktop = largura >= 640;
    // Desktop mantem o personagem central grande. No celular ele
    // encolhe o necessario para baloes, titulo, status, onda e a
    // fileira de funcoes caberem na altura que sobrou, sem rolagem
    // escondendo Camera, Leis e Transcricao atras do campo de
    // texto. Reserva de 295 cobre o restante da coluna com dois
    // baloes curtos e margem; o personagem tem altura de 1,14 vez
    // a largura.
    final tamanhoProfessor = desktop
        ? 350.0
        : math.min(
            (largura * .80).clamp(260.0, 320.0),
            alturaDisponivel.isFinite
                ? math.max(170.0, (alturaDisponivel - 295) / 1.14)
                : 320.0,
          );
    final bolhas = _falas.length > 2 ? _falas.sublist(_falas.length - 2) : _falas;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              if (bolhas.isEmpty)
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: _zinc900.withValues(alpha: .94), borderRadius: BorderRadius.circular(14), border: Border.all(color: _zinc800)),
                  child: Text(_ativo ? 'Estou ouvindo você…' : 'Toque em Falar agora e fale comigo.', textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, height: 1.35, color: Color(0xFFE4E4E7))),
                ),
              for (final fala in bolhas)
                Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                  decoration: BoxDecoration(color: fala.quem == 'professor' ? _zinc900.withValues(alpha: .95) : _principal.withValues(alpha: .92), borderRadius: BorderRadius.circular(14), border: fala.quem == 'professor' ? Border.all(color: _zinc800) : null),
                  child: PesoNormalSemNegritoForcadoEstudos(
                    child: fala.quem == 'professor'
                        // Motion studio: fala do professor chegando
                        // em fluxo enquanto ele explica.
                        ? TextoFluxoMotion(
                            texto: fala.texto,
                            fluxo:
                                _status == StatusProfessorLive.falando &&
                                    !_pausado,
                            estilo: const TextStyle(
                                fontSize: 12,
                                height: 1.35,
                                fontWeight: FontWeight.w400,
                                color: Colors.white),
                          )
                        : Text(fala.texto,
                            maxLines: 4,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                                fontSize: 12,
                                height: 1.35,
                                fontWeight: FontWeight.w400,
                                color: Colors.white)),
                  ),
                ),
            ]),
          ),
          const SizedBox(height: 4),
          AnimatedSlide(
            offset: _despedindo ? const Offset(.35, -.12) : Offset.zero,
            duration: const Duration(milliseconds: 1200),
            curve: Curves.easeInOutCubic,
            child: AnimatedOpacity(
              opacity: _despedindo ? 0 : 1,
              duration: const Duration(milliseconds: 1200),
              child: PersonagemProfessor2D(
                key: const Key('professor-personagem-central'),
                falando: _status == StatusProfessorLive.falando && !_pausado,
                ouvindo: _status == StatusProfessorLive.ouvindo && !_pausado,
                tamanho: tamanhoProfessor,
              ),
            ),
          ),
          const Text('Professor Jurídico IA', textAlign: TextAlign.center, style: TextStyle(fontFamily: 'PlusJakartaSans', fontSize: 20, fontWeight: FontWeight.w700, color: Colors.white)),
          const SizedBox(height: 4),
          _pausado ? const Text('Conversa pausada', textAlign: TextAlign.center, style: TextStyle(fontSize: 13, color: _zinc400)) : _statusLivre(),
          if (_aoVivo && !_pausado) ...[
            const SizedBox(height: 8),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              OrbeVozMotion(
                tamanho: 64,
                estado: _status == StatusProfessorLive.falando
                    ? EstadoOrbeVozEstudos.falando
                    : _status == StatusProfessorLive.ouvindo
                        ? EstadoOrbeVozEstudos.ouvindo
                        : _status == StatusProfessorLive.conectando
                            ? EstadoOrbeVozEstudos.pensando
                            : EstadoOrbeVozEstudos.pronta,
              ),
              const SizedBox(width: 12),
              const _OndaSonoraProfessor(),
            ]),
          ],
          if (_anexoNome != null) ...[
            const SizedBox(height: 8),
            Chip(avatar: const Icon(Icons.attach_file, size: 14, color: Colors.white), label: Text(_anexoNome!, style: const TextStyle(fontSize: 11, color: Colors.white)), backgroundColor: _zinc900, side: const BorderSide(color: _zinc800)),
          ],
          const SizedBox(height: 14),
          Wrap(alignment: WrapAlignment.center, spacing: 10, runSpacing: 4, children: [
            _funcaoLateral('professor-funcao-camera', Icons.photo_camera_outlined, 'Câmera', () => _trocarModo(ModoProfessor.camera)),
            _funcaoLateral('professor-funcao-arquivo', Icons.attach_file, 'Imagem ou PDF', _enviarArquivo),
            _funcaoLateral('professor-funcao-leis', Icons.balance_outlined, 'Leis', _abrirSeletorLeis),
            _funcaoLateral('professor-funcao-transcricao', Icons.description_outlined, 'Transcrição', _abrirTranscricao),
          ]),
        ]),
      ),
    );
  }

  Widget _statusLivre() {
    final estilo = const TextStyle(fontSize: 13, fontWeight: FontWeight.w400);
    return switch (_status) {
      StatusProfessorLive.falando => Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.volume_up_outlined, size: 16, color: _principal),
            const SizedBox(width: 6),
            Flexible(
              child: Text('Explicando em voz alta…',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: estilo.copyWith(
                      color: _principal, fontWeight: FontWeight.w400)),
            ),
          ],
        ),
      StatusProfessorLive.ouvindo => Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            const MedidorNivelVoz(
                cor: _verdeClaro, rotulo: 'Ouvindo você no Professor'),
            const SizedBox(width: 8),
            Flexible(
              child: Text('Ouvindo sua dúvida…',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: estilo.copyWith(
                      color: _verdeClaro, fontWeight: FontWeight.w400)),
            ),
          ],
        ),
      StatusProfessorLive.conectando => Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: _principal)),
            const SizedBox(width: 6),
            Flexible(
              child: Text('Conectando com o professor…',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: estilo.copyWith(color: _principal)),
            ),
          ],
        ),
      _ => Text('Converse por voz ou envie sua dúvida sobre qualquer tema',
          textAlign: TextAlign.center, style: estilo.copyWith(color: _zinc400)),
    };
  }

  Widget _centroLeis(BuildContext context) {
    final largura = MediaQuery.sizeOf(context).width;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 512),
      child: Container(
        padding: EdgeInsets.all(largura >= 640 ? 20 : 16),
        decoration: BoxDecoration(
          color: _zinc900.withValues(alpha: .90),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: _zinc800),
          boxShadow: const [
            BoxShadow(
                color: Color(0x80000000),
                blurRadius: 32,
                offset: Offset(0, 16)),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: _principal.withValues(alpha: .20),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: _principal.withValues(alpha: .30)),
                ),
                child: const Icon(Icons.menu_book_outlined,
                    size: 16, color: _principal),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${_leiAtiva.nome} (${_leiAtiva.sigla})',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontFamily: 'PlusJakartaSans',
                            fontSize: 14,
                            fontWeight: FontWeight.w400,
                            height: 1.2,
                            color: Colors.white)),
                    Text('Artigo $_artigoNumero',
                        style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w400,
                            color: _principal)),
                  ],
                ),
              ),
              TextButton(
                onPressed: _abrirSeletorLeis,
                style: TextButton.styleFrom(
                  foregroundColor: _zinc400,
                  backgroundColor: _zinc800.withValues(alpha: .80),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  minimumSize: const Size(0, 48),
                  tapTargetSize: MaterialTapTargetSize.padded,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                      side: BorderSide(
                          color:
                              const Color(0xFF3F3F46).withValues(alpha: .60))),
                ),
                child: const Text('Alterar Artigo',
                    style:
                        TextStyle(fontSize: 11, fontWeight: FontWeight.w400)),
              ),
            ]),
            const Divider(color: Color(0xCC27272A), height: 21),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 144),
              child: SingleChildScrollView(
                child: Text(
                  _artigoTexto == null || _artigoTexto!.isEmpty
                      ? 'Carregando o texto da norma…'
                      : _artigoTexto!,
                  style: TextStyle(
                      fontSize: largura >= 640 ? 13 : 12,
                      height: 1.6,
                      color: const Color(0xFFE4E4E7)),
                ),
              ),
            ),
            if (_aoVivo) ...[
              const Divider(color: Color(0xCC27272A), height: 21),
              Row(children: [
                const Icon(Icons.volume_up_outlined,
                    size: 16, color: _principal),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _status == StatusProfessorLive.falando
                        ? 'Professor explicando em voz alta…'
                        : 'Ouvindo sua dúvida…',
                    style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w400,
                        color: _principal),
                  ),
                ),
                const _OndaSonoraProfessor(pequena: true),
              ]),
            ],
          ],
        ),
      ),
    );
  }

  Widget _areaInferior(BuildContext context, List<String> sugestoes) {
    // No livre os baloes a direita ja mostram as falas; repetir a
    // ultima no card inferior duplicava a mesma frase na tela.
    final ultima =
        _modo == ModoProfessor.livre || _falas.isEmpty ? null : _falas.last;
    final erro = _erro ?? (_modo == ModoProfessor.camera ? _erroCamera : null);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 512),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            if (ultima != null) ...[
              Container(
                width: double.infinity,
                constraints: const BoxConstraints(maxHeight: 128),
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: ultima.quem == 'professor'
                      ? _zinc900.withValues(alpha: .95)
                      : _principal.withValues(alpha: .90),
                  borderRadius: BorderRadius.circular(16),
                  border: ultima.quem == 'professor'
                      ? Border.all(color: _zinc800)
                      : null,
                ),
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        ultima.quem == 'professor' ? 'PROFESSOR' : 'VOCÊ',
                        style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            letterSpacing: .8,
                            color: Colors.white.withValues(alpha: .70)),
                      ),
                      const SizedBox(height: 2),
                      PesoNormalSemNegritoForcadoEstudos(
                        child: Text(ultima.texto,
                            style: TextStyle(
                                fontSize: 13,
                                height: 1.5,
                                fontWeight: ultima.quem == 'professor'
                                    ? FontWeight.w400
                                    : FontWeight.w400,
                                color: ultima.quem == 'professor'
                                    ? const Color(0xFFF4F4F5)
                                    : Colors.white)),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
            ],
            if (erro != null) ...[
              Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: _principal.withValues(alpha: .90),
                  borderRadius: BorderRadius.circular(16),
                  border:
                      Border.all(color: Colors.white.withValues(alpha: .20)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(erro,
                        style: const TextStyle(
                            fontSize: 13, height: 1.4, color: Colors.white)),
                    if (_erro != null &&
                        _sessao == null &&
                        (_erro!.contains('Permitir microfone') ||
                            _erro!.contains('permissão do microfone') ||
                            _erro!.contains('câmera e microfone'))) ...[
                      const SizedBox(height: 8),
                      _botaoErro(
                        icone: Icons.mic_outlined,
                        texto: 'Permitir microfone',
                        fundo: Colors.white.withValues(alpha: .20),
                        cor: Colors.white,
                        aoTocar: () => _iniciar(modo: _modo),
                      ),
                    ],
                    if (_erro == erroReproducaoVozProfessor &&
                        _sessao != null) ...[
                      const SizedBox(height: 8),
                      _botaoErro(
                        icone: Icons.volume_up_outlined,
                        texto: 'Ouvir a voz',
                        fundo: Colors.white.withValues(alpha: .20),
                        cor: Colors.white,
                        aoTocar: () async {
                          final sessao = _sessao;
                          if (sessao == null) return;
                          final tocou = await sessao.tentarOuvirVoz();
                          if (tocou && mounted) {
                            setState(() => _erro = null);
                          }
                        },
                      ),
                    ],
                    if (_erroCamera != null &&
                        _erro == null &&
                        _modo == ModoProfessor.camera) ...[
                      const SizedBox(height: 8),
                      Wrap(spacing: 8, runSpacing: 8, children: [
                        _botaoErro(
                          icone: Icons.refresh,
                          texto: 'Tentar de novo',
                          fundo: Colors.white.withValues(alpha: .20),
                          cor: Colors.white,
                          aoTocar: () {
                            _fecharCamera();
                            _abrirPreview();
                          },
                        ),
                        _botaoErro(
                          icone: Icons.chat_bubble_outline,
                          texto: 'Conversar sem câmera',
                          fundo: _principal,
                          cor: Colors.white,
                          aoTocar: () => _trocarModo(ModoProfessor.livre),
                        ),
                      ]),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 8),
            ],
            if (_modo == ModoProfessor.livre) ...[
              Container(
                padding: const EdgeInsets.fromLTRB(14, 6, 6, 6),
                decoration: BoxDecoration(
                  color: _zinc900.withValues(alpha: .90),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: _zinc800),
                ),
                child: Row(children: [
                  Expanded(
                    child: TextField(
                      controller: _textoDigitado,
                      onSubmitted: _perguntar,
                      textInputAction: TextInputAction.send,
                      style: const TextStyle(fontSize: 13, color: Colors.white),
                      decoration: const InputDecoration(
                        isDense: true,
                        filled: false,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        hintText: 'Digite uma dúvida para o professor…',
                        hintStyle: TextStyle(fontSize: 13, color: _zinc500),
                        contentPadding: EdgeInsets.symmetric(vertical: 8),
                      ),
                    ),
                  ),
                  ValueListenableBuilder<TextEditingValue>(
                    valueListenable: _textoDigitado,
                    builder: (_, valor, __) => Material(
                      color: _principal.withValues(
                          alpha: valor.text.trim().isEmpty ? .40 : 1),
                      shape: const CircleBorder(),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: valor.text.trim().isEmpty
                            ? null
                            : () => _perguntar(_textoDigitado.text),
                        child: const SizedBox(
                          width: 32,
                          height: 32,
                          child:
                              Icon(Icons.send, size: 14, color: Colors.white),
                        ),
                      ),
                    ),
                  ),
                ]),
              ),
              const SizedBox(height: 8),
            ],
            SizedBox(
              height: 34,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: sugestoes.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (_, i) => Material(
                  color: _zinc900.withValues(alpha: .90),
                  shape: StadiumBorder(side: const BorderSide(color: _zinc800)),
                  child: InkWell(
                    customBorder: const StadiumBorder(),
                    onTap: () => _perguntar(sugestoes[i]),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        const Icon(Icons.chat_bubble_outline,
                            size: 12, color: _principal),
                        const SizedBox(width: 6),
                        Text(sugestoes[i],
                            style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w400,
                                color: Color(0xFFE4E4E7))),
                      ]),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 4),
          ]),
        ),
      ),
    );
  }

  Widget _botaoErro({
    required IconData icone,
    required String texto,
    required Color fundo,
    required Color cor,
    required VoidCallback aoTocar,
  }) {
    return Material(
      color: fundo,
      shape: const StadiumBorder(),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: aoTocar,
        child: Container(
          height: 36,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(icone, size: 14, color: cor),
            const SizedBox(width: 6),
            Flexible(
              child: Text(texto,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: 12, fontWeight: FontWeight.w400, color: cor)),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _rodapeModo(BuildContext context) {
    final baixo = MediaQuery.paddingOf(context).bottom;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 448),
        child: Padding(
          padding: EdgeInsets.fromLTRB(16, 12, 16, baixo + 16),
          child: _ativo ? _rodapeAtivo() : _rodapeInativo(context),
        ),
      ),
    );
  }

  Widget _rodapeAtivo() {
    return Row(children: [
      _botaoCirculo(
        icone: _micAtivo ? Icons.mic_outlined : Icons.mic_off_outlined,
        rotulo: _micAtivo ? 'Desligar microfone' : 'Ligar microfone',
        tamanho: 48,
        fundo: _micAtivo ? _zinc900.withValues(alpha: .90) : Colors.white,
        borda: _micAtivo ? const Color(0xFF3F3F46) : Colors.white,
        corIcone: _micAtivo ? Colors.white : const Color(0xFFDC2626),
        aoTocar: () {
          final sessao = _sessao;
          if (sessao == null) return;
          HapticFeedback.lightImpact();
          setState(() => _micAtivo = sessao.alternarMicrofone());
        },
      ),
      const SizedBox(width: 12),
      Expanded(
        child: SizedBox(
          height: 48,
          child: FilledButton(
            onPressed: () {
              HapticFeedback.mediumImpact();
              _encerrar();
            },
            style: FilledButton.styleFrom(
              backgroundColor: _verde,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(999)),
              textStyle:
                  const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
            ),
            child: _status == StatusProfessorLive.conectando
                ? const Row(mainAxisSize: MainAxisSize.min, children: [
                    SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white)),
                    SizedBox(width: 8),
                    Flexible(
                        child: Text('Conectando…',
                            maxLines: 1, overflow: TextOverflow.ellipsis)),
                  ])
                : const Row(mainAxisSize: MainAxisSize.min, children: [
                    _PontoPulsanteProfessor(tamanho: 10),
                    SizedBox(width: 8),
                    Flexible(
                        child: Text('Ao vivo · encerrar',
                            maxLines: 1, overflow: TextOverflow.ellipsis)),
                  ]),
          ),
        ),
      ),
    ]);
  }

  Widget _rodapeInativo(BuildContext context) {
    final largura = MediaQuery.sizeOf(context).width;
    final erroOuEncerrado = _status == StatusProfessorLive.erro ||
        _status == StatusProfessorLive.encerrado;
    return Row(mainAxisAlignment: MainAxisAlignment.center, children: [
      Flexible(
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 150, maxWidth: 320),
          child: SizedBox(
            height: 48,
            width: double.infinity,
            child: FilledButton(
              onPressed: _iniciando
                  ? null
                  : () {
                      HapticFeedback.lightImpact();
                      _iniciar(modo: _modo);
                    },
              style: FilledButton.styleFrom(
                backgroundColor: _principal,
                foregroundColor: Colors.white,
                padding:
                    EdgeInsets.symmetric(horizontal: largura >= 640 ? 32 : 24),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999)),
                textStyle: TextStyle(
                    fontSize: largura >= 640 ? 16 : 15,
                    fontWeight: FontWeight.w400),
              ),
              child: _iniciando
                  ? const Row(mainAxisSize: MainAxisSize.min, children: [
                      SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white)),
                      SizedBox(width: 8),
                      Flexible(
                          child: Text('Conectando…',
                              maxLines: 1, overflow: TextOverflow.ellipsis)),
                    ])
                  : Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(
                          erroOuEncerrado
                              ? Icons.refresh
                              : _modo == ModoProfessor.livre
                                  ? Icons.mic_outlined
                                  : Icons.auto_awesome_outlined,
                          size: 16),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                            erroOuEncerrado
                                ? 'Tentar de novo'
                                : _modo == ModoProfessor.livre
                                    ? 'Falar agora'
                                    : 'Me explique',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis),
                      ),
                    ]),
            ),
          ),
        ),
      ),
    ]);
  }
}

class _BordaTracejadaProfessor extends CustomPainter {
  const _BordaTracejadaProfessor(
      {required this.cor, required this.raio, this.largura = 2});
  final Color cor;
  final double raio;
  final double largura;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = cor
      ..style = PaintingStyle.stroke
      ..strokeWidth = largura;
    final caminho = Path()
      ..addRRect(RRect.fromRectAndRadius(
          Offset(largura / 2, largura / 2) &
              Size(size.width - largura, size.height - largura),
          Radius.circular(raio)));
    const traco = 7.0;
    const falha = 5.0;
    for (final metrica in caminho.computeMetrics()) {
      var distancia = 0.0;
      while (distancia < metrica.length) {
        final fim = math.min(distancia + traco, metrica.length);
        canvas.drawPath(metrica.extractPath(distancia, fim), paint);
        distancia = fim + falha;
      }
    }
  }

  @override
  bool shouldRepaint(_BordaTracejadaProfessor antigo) =>
      cor != antigo.cor || raio != antigo.raio || largura != antigo.largura;
}

class _PontoPulsanteProfessor extends StatefulWidget {
  const _PontoPulsanteProfessor({this.tamanho = 8});
  final double tamanho;
  @override
  State<_PontoPulsanteProfessor> createState() =>
      _PontoPulsanteProfessorState();
}

class _PontoPulsanteProfessorState extends State<_PontoPulsanteProfessor>
    with SingleTickerProviderStateMixin {
  late final _controle = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1000));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Reducao de movimento para o controlador de verdade, nao
    // so esconde o efeito, regra 613.
    if (MediaQuery.disableAnimationsOf(context)) {
      _controle.stop();
      _controle.value = 1;
    } else if (!_controle.isAnimating) {
      _controle.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween(begin: .45, end: 1.0).animate(_controle),
      child: Container(
        width: widget.tamanho,
        height: widget.tamanho,
        decoration:
            const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
      ),
    );
  }
}

class _AnelPulsanteProfessor extends StatefulWidget {
  const _AnelPulsanteProfessor({required this.tamanho});
  final double tamanho;
  @override
  State<_AnelPulsanteProfessor> createState() => _AnelPulsanteProfessorState();
}

class _AnelPulsanteProfessorState extends State<_AnelPulsanteProfessor>
    with SingleTickerProviderStateMixin {
  late final _controle = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1400));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controle.stop();
      _controle.value = 1;
    } else if (!_controle.isAnimating) {
      _controle.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween(begin: .25, end: .70).animate(_controle),
      child: Container(
        width: widget.tamanho,
        height: widget.tamanho,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: _principal.withValues(alpha: .20),
        ),
      ),
    );
  }
}

class _OndaSonoraProfessor extends StatefulWidget {
  const _OndaSonoraProfessor({this.pequena = false});
  final bool pequena;
  @override
  State<_OndaSonoraProfessor> createState() => _OndaSonoraProfessorState();
}

class _OndaSonoraProfessorState extends State<_OndaSonoraProfessor>
    with SingleTickerProviderStateMixin {
  late final _controle = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 900));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controle.stop();
      _controle.value = .5;
    } else if (!_controle.isAnimating) {
      _controle.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final alturas = widget.pequena
        ? const [10.0, 16.0, 12.0, 8.0]
        : const [12.0, 24.0, 32.0, 20.0, 12.0];
    return AnimatedBuilder(
      animation: _controle,
      builder: (_, __) => Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          for (var i = 0; i < alturas.length; i++) ...[
            if (i > 0) const SizedBox(width: 6),
            Container(
              width: widget.pequena ? 4 : 6,
              height: alturas[i] *
                  (0.55 +
                      0.45 * math.sin((_controle.value + i * .18) * math.pi)),
              decoration: BoxDecoration(
                color: _principal,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Seletor de lei e artigo igual ao LeisSelectorModal real.
class _SeletorLeisProfessor extends StatefulWidget {
  const _SeletorLeisProfessor({
    required this.leiInicial,
    required this.artigoInicial,
    required this.buscarTextoArtigo,
    required this.leisCatalogo,
  });
  final LeiProfessor leiInicial;
  final String artigoInicial;
  final BuscarTextoArtigoProfessor buscarTextoArtigo;
  final List<LeiProfessor> leisCatalogo;

  @override
  State<_SeletorLeisProfessor> createState() => _SeletorLeisProfessorState();
}

class _SeletorLeisProfessorState extends State<_SeletorLeisProfessor> {
  late LeiProfessor _lei = widget.leiInicial;
  late final _artigo = TextEditingController(text: widget.artigoInicial);
  final _busca = TextEditingController();
  String _texto = '';
  bool _carregandoTexto = false;
  int _geracaoBusca = 0;

  @override
  void initState() {
    super.initState();
    _carregarTexto();
  }

  @override
  void dispose() {
    _artigo.dispose();
    _busca.dispose();
    super.dispose();
  }

  Future<void> _carregarTexto() async {
    final geracao = ++_geracaoBusca;
    setState(() => _carregandoTexto = true);
    final texto = await widget.buscarTextoArtigo(_lei, _artigo.text.trim());
    if (!mounted || geracao != _geracaoBusca) return;
    setState(() {
      _texto = texto;
      _carregandoTexto = false;
    });
  }

  List<LeiProfessor> get _filtradas {
    final q = _busca.text.trim().toLowerCase();
    if (q.isEmpty) return leisPrincipaisProfessor;
    return widget.leisCatalogo
        .where((l) =>
            l.nome.toLowerCase().contains(q) ||
            l.sigla.toLowerCase().contains(q) ||
            l.descricao.toLowerCase().contains(q) ||
            l.tags.any((t) => t.toLowerCase().contains(q)))
        .take(15)
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final largura = MediaQuery.sizeOf(context).width;
    final sugeridos = artigosNotaveisProfessor[_lei.id] ??
        const ['1º', '2º', '3º', '4º', '5º'];
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 576,
          maxHeight: MediaQuery.sizeOf(context).height * .90,
        ),
        child: Container(
          margin: EdgeInsets.fromLTRB(
              largura >= 640 ? 16 : 0, 16, largura >= 640 ? 16 : 0, 0),
          decoration: BoxDecoration(
            color: _zinc950,
            borderRadius: BorderRadius.vertical(
              top: const Radius.circular(24),
              bottom: Radius.circular(largura >= 640 ? 24 : 0),
            ),
            border: Border.all(color: _zinc800),
          ),
          padding: EdgeInsets.fromLTRB(
              largura >= 640 ? 24 : 20,
              20,
              largura >= 640 ? 24 : 20,
              20 + MediaQuery.paddingOf(context).bottom),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Row(children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: _principal.withValues(alpha: .20),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: _principal.withValues(alpha: .30)),
                ),
                child: const Icon(Icons.balance_outlined,
                    size: 16, color: _principal),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Me Explique de Leis',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontFamily: 'PlusJakartaSans',
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: Colors.white)),
                    Text(
                        'Selecione a lei e o artigo para ouvir o professor explicar',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12, color: _zinc400)),
                  ],
                ),
              ),
              Material(
                color: _zinc900,
                shape: const CircleBorder(side: BorderSide(color: _zinc800)),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => Navigator.pop(context),
                  child: const SizedBox(
                      width: 32,
                      height: 32,
                      child: Icon(Icons.close, size: 16, color: _zinc400)),
                ),
              ),
            ]),
            const Divider(color: Color(0xCC27272A), height: 25),
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      const Expanded(
                        child: Text('1. ESCOLHA A LEI',
                            style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                letterSpacing: .8,
                                color: _zinc400)),
                      ),
                      Flexible(
                        child: Text('${_lei.sigla} · ${_lei.nome}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.end,
                            style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w400,
                                color: _principal)),
                      ),
                    ]),
                    const SizedBox(height: 8),
                    TextField(
                      key: const Key('professor-leis-busca'),
                      controller: _busca,
                      onChanged: (_) => setState(() {}),
                      style: const TextStyle(fontSize: 14, color: Colors.white),
                      decoration: _decoracaoCampo(
                        dica:
                            'Pesquise por nome, sigla ou tema (ex: Código Penal, CLT...)',
                        icone: Icons.search,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(spacing: 6, runSpacing: 6, children: [
                      for (final lei in _filtradas)
                        Material(
                          color: lei.id == _lei.id ? _principal : _zinc900,
                          shape: StadiumBorder(
                              side: BorderSide(
                                  color: lei.id == _lei.id
                                      ? _principal
                                      : _zinc800)),
                          child: InkWell(
                            customBorder: const StadiumBorder(),
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setState(() => _lei = lei);
                              _carregarTexto();
                            },
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 6),
                              child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (lei.id == _lei.id) ...[
                                      const Icon(Icons.check,
                                          size: 12, color: Colors.white),
                                      const SizedBox(width: 6),
                                    ],
                                    Text(lei.sigla,
                                        style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: lei.id == _lei.id
                                                ? FontWeight.w400
                                                : FontWeight.w400,
                                            color: lei.id == _lei.id
                                                ? Colors.white
                                                : const Color(0xFFD4D4D8))),
                                  ]),
                            ),
                          ),
                        ),
                    ]),
                    const Divider(color: _zinc900, height: 25),
                    const Text('2. QUAL ARTIGO DESEJA ENTENDER?',
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            letterSpacing: .8,
                            color: _zinc400)),
                    const SizedBox(height: 8),
                    TextField(
                      key: const Key('professor-leis-artigo'),
                      controller: _artigo,
                      onChanged: (_) {
                        setState(() {});
                        _carregarTexto();
                      },
                      style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w400,
                          color: Colors.white),
                      decoration: _decoracaoCampo(
                        dica: 'Ex: 5º, 121, 157, 186...',
                        prefixo: 'Art.',
                        altura: 44,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text('Artigos mais estudados:',
                        style: TextStyle(fontSize: 11, color: _zinc500)),
                    const SizedBox(height: 4),
                    Wrap(spacing: 6, runSpacing: 6, children: [
                      for (final artigo in sugeridos)
                        Material(
                          color: _artigo.text == artigo
                              ? _principal.withValues(alpha: .20)
                              : _zinc900,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                            side: BorderSide(
                                color: _artigo.text == artigo
                                    ? _principal.withValues(alpha: .40)
                                    : _zinc800),
                          ),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(8),
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setState(() => _artigo.text = artigo);
                              _carregarTexto();
                            },
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 4),
                              child: Text('Art. $artigo',
                                  style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: _artigo.text == artigo
                                          ? FontWeight.w400
                                          : FontWeight.w400,
                                      color: _artigo.text == artigo
                                          ? _principal
                                          : _zinc400)),
                            ),
                          ),
                        ),
                    ]),
                    if (_texto.isNotEmpty || _carregandoTexto) ...[
                      const SizedBox(height: 16),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: _zinc900.withValues(alpha: .70),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: _zinc800),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(children: [
                              const Icon(Icons.menu_book_outlined,
                                  size: 14, color: _principal),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                    '${_lei.sigla} · Artigo ${_artigo.text}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w400,
                                        color: Color(0xFFD4D4D8))),
                              ),
                            ]),
                            const SizedBox(height: 6),
                            if (_carregandoTexto)
                              const Row(children: [
                                SizedBox(
                                    width: 14,
                                    height: 14,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2, color: _zinc500)),
                                SizedBox(width: 8),
                                Flexible(
                                  child: Text('Carregando redação do artigo…',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                          fontSize: 12, color: _zinc500)),
                                ),
                              ])
                            else
                              Text('"$_texto"',
                                  maxLines: 3,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      fontSize: 12,
                                      height: 1.6,
                                      fontStyle: FontStyle.italic,
                                      color: _zinc400)),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const Divider(color: Color(0xCC27272A), height: 25),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton(
                onPressed: _artigo.text.trim().isEmpty
                    ? null
                    : () {
                        HapticFeedback.mediumImpact();
                        Navigator.pop(
                          context,
                          SelecaoLeiProfessor(
                            lei: _lei,
                            artigoNumero: _artigo.text.trim(),
                            artigoTexto: _texto.isEmpty ? null : _texto,
                          ),
                        );
                      },
                style: FilledButton.styleFrom(
                  backgroundColor: _principal,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                  textStyle: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w700),
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.auto_awesome_outlined, size: 16),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      'Explicar Art. ${_artigo.text.trim().isEmpty ? '...' : _artigo.text.trim()} da ${_lei.sigla}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ]),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  InputDecoration _decoracaoCampo({
    required String dica,
    IconData? icone,
    String? prefixo,
    double altura = 40,
  }) {
    return InputDecoration(
      isDense: true,
      filled: true,
      fillColor: _zinc900,
      hintText: dica,
      hintStyle: const TextStyle(fontSize: 14, color: _zinc500),
      prefixIcon: icone == null ? null : Icon(icone, size: 16, color: _zinc500),
      prefixText: prefixo == null ? null : '$prefixo  ',
      prefixStyle: const TextStyle(
          fontSize: 12, fontWeight: FontWeight.w400, color: _zinc500),
      contentPadding:
          EdgeInsets.symmetric(horizontal: 12, vertical: (altura - 20) / 2),
      border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: _zinc800)),
      enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: _zinc800)),
      focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: _principal.withValues(alpha: .60))),
    );
  }
}

/// Folha de transcricao igual ao TranscricaoSheet real: titulo
/// Explicacao salva, contagem de falas, baloes, Baixar PDF, TXT e
/// copiar. No celular baixar vira compartilhar o arquivo, que e a
/// rota do sistema para salvar ou mandar.
class _FolhaTranscricaoProfessor extends StatelessWidget {
  const _FolhaTranscricaoProfessor({required this.falas});
  final List<FalaProfessor> falas;

  String _hora(int em) {
    final d = DateTime.fromMillisecondsSinceEpoch(em);
    return '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
  }

  String get _nomeBase {
    final hoje = DateTime.now();
    String dois(int n) => n.toString().padLeft(2, '0');
    return 'me-explique-${hoje.year}-${dois(hoje.month)}-${dois(hoje.day)}';
  }

  Future<void> _compartilharArquivo(
      BuildContext context, Uint8List bytes, String nome, String tipo) async {
    try {
      HapticFeedback.lightImpact();
      await SharePlus.instance.share(ShareParams(
        files: [XFile.fromData(bytes, name: nome, mimeType: tipo)],
        // Regra 87: XFile.fromData ignora name, override nomeia.
        fileNameOverrides: [nome],
        subject: 'Transcrição do Me Explique',
      ));
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Não consegui gerar o arquivo.')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Fundo e texto do tema do aplicativo, igual ao bg-background e
    // text-foreground do real, com os baloes muted e primary a 10%.
    final fundo = Theme.of(context).scaffoldBackgroundColor;
    const textoPrincipal = Color(0xFFFAFAFA);
    const textoMuted = Color(0xFF9E9E9E);
    const fundoMuted = Color(0xFF242424);
    return Container(
      constraints:
          BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .85),
      decoration: BoxDecoration(
        color: fundo,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          child: Row(children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Explicação salva',
                      style: TextStyle(
                          fontFamily: 'PlusJakartaSans',
                          fontSize: 16,
                          fontWeight: FontWeight.w400,
                          height: 1.25,
                          color: textoPrincipal)),
                  Text(
                      '${falas.length} ${falas.length == 1 ? 'fala registrada' : 'falas registradas'}',
                      style: const TextStyle(fontSize: 13, color: textoMuted)),
                ],
              ),
            ),
            Material(
              color: fundoMuted,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () => Navigator.pop(context),
                child: const SizedBox(
                    width: 44,
                    height: 44,
                    child: Icon(Icons.close, size: 20, color: textoPrincipal)),
              ),
            ),
          ]),
        ),
        const Divider(height: 1, color: Color(0xFF333333)),
        Flexible(
          child: falas.isEmpty
              ? const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16, vertical: 32),
                  child: Text(
                      'Nada gravado ainda. Inicie o “Me explique” e a conversa aparece aqui.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 14, color: textoMuted)),
                )
              : ListView.separated(
                  shrinkWrap: true,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                  itemCount: falas.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (_, i) {
                    final fala = falas[i];
                    final professor = fala.quem == 'professor';
                    return Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(
                        color: professor
                            ? fundoMuted
                            : _principal.withValues(alpha: .10),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                              '${professor ? 'Professor' : 'Você'} · ${_hora(fala.em)}'
                                  .toUpperCase(),
                              style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: .5,
                                  color: textoMuted)),
                          const SizedBox(height: 4),
                          PesoNormalSemNegritoForcadoEstudos(
                            child: Text(fala.texto,
                                style: const TextStyle(
                                    fontSize: 15,
                                    height: 1.6,
                                    fontWeight: FontWeight.w400,
                                    color: textoPrincipal)),
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
        const Divider(height: 1, color: Color(0xFF333333)),
        Padding(
          padding: EdgeInsets.fromLTRB(
              16, 12, 16, 12 + MediaQuery.paddingOf(context).bottom),
          child: Row(children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: falas.isEmpty
                    ? null
                    : () => _compartilharArquivo(
                        context,
                        pdfTranscricaoProfessor(falas),
                        '$_nomeBase.pdf',
                        'application/pdf'),
                icon: const Icon(Icons.description_outlined, size: 20),
                label: const Text('Baixar PDF'),
                style: FilledButton.styleFrom(
                  backgroundColor: _principal,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: _principal.withValues(alpha: .60),
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(999)),
                  textStyle: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w700),
                ),
              ),
            ),
            const SizedBox(width: 8),
            FilledButton.icon(
              onPressed: falas.isEmpty
                  ? null
                  : () => _compartilharArquivo(
                      context,
                      Uint8List.fromList(
                          utf8.encode(montarTranscricaoProfessor(falas))),
                      '$_nomeBase.txt',
                      'text/plain'),
              icon: const Icon(Icons.download_outlined, size: 20),
              label: const Text('TXT'),
              style: FilledButton.styleFrom(
                backgroundColor: fundoMuted,
                foregroundColor: textoPrincipal,
                minimumSize: const Size(0, 48),
                padding: const EdgeInsets.symmetric(horizontal: 20),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999)),
                textStyle:
                    const TextStyle(fontSize: 15, fontWeight: FontWeight.w400),
              ),
            ),
            const SizedBox(width: 8),
            Material(
              color: fundoMuted,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: falas.isEmpty
                    ? null
                    : () async {
                        HapticFeedback.lightImpact();
                        await Clipboard.setData(ClipboardData(
                            text: montarTranscricaoProfessor(falas)));
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                  content: Text('Transcrição copiada.')));
                        }
                      },
                child: const SizedBox(
                    width: 48,
                    height: 48,
                    child: Icon(Icons.copy_outlined,
                        size: 20, color: textoPrincipal)),
              ),
            ),
          ]),
        ),
      ]),
    );
  }
}
