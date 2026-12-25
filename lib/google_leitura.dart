// Leitura por foto com ML Kit, traducao no aparelho, ditado por voz,
// narracao reserva por TTS e YouTube dentro do aplicativo.
import 'dart:async';
import 'tema_estudos.dart' show leadingBotaoVoltarEstudos, larguraLeadingBotaoVoltarEstudos;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts_heyteacher/flutter_tts_heyteacher.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:google_mlkit_translation/google_mlkit_translation.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';

import 'google_servicos.dart';
import 'captura_audio.dart';
import 'voz_vacatio.dart';

const _fundo = Color(0xFF181819);
const _card = Color(0xFF2E3036);
const _borda = Color(0xFF444852);
const _muted = Color(0xFF9E9E9E);
const _vermelho = Color(0xFFE61942);

/// Narracao reserva do aparelho, para artigo ou texto sem audio
/// gravado. Quebra em frases para o navegador nao cortar fala longa.
class NarracaoReservaEstudos {
  NarracaoReservaEstudos._();
  static final _tts = FlutterTts();
  static bool _preparado = false;

  static Future<void> falar(String texto) async {
    if (texto.trim().isEmpty) return;
    if (!_preparado) {
      _preparado = true;
      await _tts.setLanguage('pt-BR');
      await _tts.setSpeechRate(kIsWeb ? .95 : .48);
      await _tts.setPitch(1);
      await _tts.awaitSpeakCompletion(true);
    }
    await _tts.stop();
    final frases = texto
        .replaceAll(RegExp(r'\s+'), ' ')
        .split(RegExp(r'(?<=[.!?;:])\s+'))
        .where((f) => f.trim().isNotEmpty);
    for (final frase in frases) {
      await _tts.speak(frase.trim());
    }
    unawaited(ServicosGoogleEstudos.registrarEvento('tts_reserva'));
  }

  static Future<void> parar() => _tts.stop();
}

/// YouTube dentro do aplicativo, sem sair para o navegador. Video com
/// incorporacao desativada pelo dono continua sem tocar, regra do
/// YouTube, e a tela oferece abrir fora nesse caso pelo menu.
class TelaYouTubeInternoEstudos extends StatefulWidget {
  const TelaYouTubeInternoEstudos({
    super.key,
    required this.videoId,
    required this.titulo,
  });
  final String videoId;
  final String titulo;

  @override
  State<TelaYouTubeInternoEstudos> createState() =>
      _TelaYouTubeInternoEstudosState();
}

/// Player embutido na própria página da aula. Nasce tocando, sem
/// botão iniciar e sem abrir outra página. O botão de girar alterna
/// retrato e paisagem e a orientação volta ao normal ao sair.
class PlayerYouTubeInlineEstudos extends StatefulWidget {
  const PlayerYouTubeInlineEstudos({
    super.key,
    required this.videoId,
    required this.titulo,
  });
  final String videoId;
  final String titulo;

  /// Troca só a superfície do player em teste de widget, onde não
  /// existe WebView de verdade. Produção nunca define isto.
  static Widget Function(String videoId)? superficieParaTeste;

  @override
  State<PlayerYouTubeInlineEstudos> createState() =>
      _PlayerYouTubeInlineEstudosState();
}

class _PlayerYouTubeInlineEstudosState
    extends State<PlayerYouTubeInlineEstudos> {
  // Nulo com superficie de teste: criar o controlador sem
  // WebView da plataforma estoura antes do build e a pagina
  // da aula nasce sem player nenhum.
  YoutubePlayerController? _controlador;
  bool _paisagem = false;

  @override
  void initState() {
    super.initState();
    if (PlayerYouTubeInlineEstudos.superficieParaTeste != null) return;
    _controlador = YoutubePlayerController.fromVideoId(
      videoId: widget.videoId,
      autoPlay: true,
      params: const YoutubePlayerParams(
        mute: false,
        enableCaption: true,
        captionLanguage: 'pt',
        interfaceLanguage: 'pt',
      ),
    );
    unawaited(ServicosGoogleEstudos.registrarEvento('youtube_interno'));
  }

  Future<void> _girarTela() async {
    _paisagem = !_paisagem;
    await SystemChrome.setPreferredOrientations(
      _paisagem
          ? const [
              DeviceOrientation.landscapeLeft,
              DeviceOrientation.landscapeRight,
            ]
          : const [DeviceOrientation.portraitUp],
    );
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    unawaited(SystemChrome.setPreferredOrientations(
        const [DeviceOrientation.portraitUp]));
    final controlador = _controlador;
    controlador?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      key: const Key('videoaulas-player-inline'),
      children: [
        PlayerYouTubeInlineEstudos.superficieParaTeste
                ?.call(widget.videoId) ??
            YoutubePlayer(controller: _controlador!),
        Positioned(
          right: 10,
          bottom: 10,
          child: Material(
            color: Colors.black.withValues(alpha: .62),
            shape: const CircleBorder(),
            child: IconButton(
              key: const Key('videoaulas-girar-tela'),
              tooltip: _paisagem ? 'Voltar a tela em pé' : 'Girar a tela',
              onPressed: _girarTela,
              icon: Icon(
                _paisagem
                    ? Icons.screen_lock_portrait_outlined
                    : Icons.screen_rotation_outlined,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _TelaYouTubeInternoEstudosState extends State<TelaYouTubeInternoEstudos> {

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _fundo,
      appBar: AppBar(
        leadingWidth: Navigator.canPop(context) ? larguraLeadingBotaoVoltarEstudos : null,
        leading: Navigator.canPop(context)
            ? leadingBotaoVoltarEstudos(
                onPressed: () => Navigator.maybePop(context))
            : null,
        backgroundColor: _fundo,
        foregroundColor: Colors.white,
        title:
            Text(widget.titulo, maxLines: 1, overflow: TextOverflow.ellipsis),
        actions: [
          IconButton(
            tooltip: 'Compartilhar aula',
            icon: const Icon(Icons.share_outlined),
            onPressed: () => ServicosGoogleEstudos.compartilhar(
                '${widget.titulo}\nhttps://www.youtube.com/watch?v=${widget.videoId}'),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 960),
          child: ListView(children: [
            PlayerYouTubeInlineEstudos(
                videoId: widget.videoId, titulo: widget.titulo),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(widget.titulo,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w700)),
            ),
          ]),
        ),
      ),
    );
  }
}

/// Foto de documento ou livro vira texto, traduz, dita por voz, le em
/// voz alta, copia e compartilha. ML Kit roda no aparelho, Android e
/// iOS; na web a tela avisa e mantem ditado, TTS e texto manual.
class TelaLerFotoEstudos extends StatefulWidget {
  const TelaLerFotoEstudos({super.key});

  @override
  State<TelaLerFotoEstudos> createState() => _TelaLerFotoEstudosState();
}

class _TelaLerFotoEstudosState extends State<TelaLerFotoEstudos> {
  final _texto = TextEditingController();
  final _traduzido = TextEditingController();
  final _voz = DitadoVozAparelho();
  bool _trabalhando = false;
  bool _ouvindo = false;
  String _estado = kIsWeb
      ? 'Na web, dite ou cole o texto. A leitura de foto pelo ML Kit fica no Android e iOS.'
      : 'Escolha uma foto de documento, livro ou prova para ler o texto.';
  TranslateLanguage _origem = TranslateLanguage.english;
  TranslateLanguage _destino = TranslateLanguage.portuguese;

  @override
  void dispose() {
    _texto.dispose();
    _traduzido.dispose();
    unawaited(_voz.parar());
    unawaited(NarracaoReservaEstudos.parar());
    super.dispose();
  }

  Future<void> _lerFoto() async {
    if (kIsWeb) return;
    setState(() {
      _trabalhando = true;
      _estado = 'Escolha a foto...';
    });
    TextRecognizer? reconhecedor;
    try {
      final escolha = await FilePicker.pickFile(type: FileType.image);
      final caminho = escolha?.path;
      if (caminho == null) {
        setState(() => _estado = 'Nenhuma foto escolhida.');
        return;
      }
      reconhecedor = TextRecognizer(script: TextRecognitionScript.latin);
      final resultado =
          await reconhecedor.processImage(InputImage.fromFilePath(caminho));
      _texto.text = resultado.text;
      setState(() => _estado = resultado.text.trim().isEmpty
          ? 'Nenhum texto encontrado nesta foto. Tente mais perto e com luz.'
          : 'Texto lido da foto. Confira antes de usar.');
      unawaited(ServicosGoogleEstudos.registrarEvento('mlkit_ocr'));
    } catch (e) {
      setState(() => _estado = 'Não foi possível ler a foto agora. $e');
    } finally {
      await reconhecedor?.close();
      if (mounted) setState(() => _trabalhando = false);
    }
  }

  Future<void> _traduzir() async {
    if (_texto.text.trim().isEmpty) return;
    if (kIsWeb) {
      setState(() => _estado =
          'A tradução no aparelho fica no Android e iOS. Na web, copie o texto para traduzir.');
      return;
    }
    setState(() {
      _trabalhando = true;
      _estado = 'Traduzindo no aparelho. Na primeira vez, o modelo baixa.';
    });
    OnDeviceTranslator? tradutor;
    try {
      final modelos = OnDeviceTranslatorModelManager();
      await modelos.downloadModel(_origem.bcpCode);
      await modelos.downloadModel(_destino.bcpCode);
      tradutor =
          OnDeviceTranslator(sourceLanguage: _origem, targetLanguage: _destino);
      _traduzido.text = await tradutor.translateText(_texto.text);
      setState(() => _estado = 'Tradução pronta.');
      unawaited(ServicosGoogleEstudos.registrarEvento('mlkit_traducao'));
    } catch (e) {
      setState(() => _estado = 'Não foi possível traduzir agora. $e');
    } finally {
      await tradutor?.close();
      if (mounted) setState(() => _trabalhando = false);
    }
  }

  Future<void> _ditar() async {
    try {
      setState(() => _ouvindo = !_ouvindo);
      await _voz.alternar(
        aoParcial: (parcial) {
          if (mounted) setState(() => _estado = 'Ouvindo: $parcial');
        },
        aoFinal: (texto) {
          if (!mounted) return;
          _texto.text = _texto.text.trim().isEmpty
              ? texto
              : '${_texto.text.trim()} $texto';
          setState(() {
            _ouvindo = false;
            _estado = 'Ditado pronto.';
          });
        },
        aoErro: (mensagem) {
          if (mounted) {
            setState(() {
              _ouvindo = false;
              _estado = mensagem;
            });
          }
        },
      );
    } catch (e) {
      if (mounted) {
        setState(() {
          _ouvindo = false;
          _estado = e.toString();
        });
      }
    }
  }

  Widget _idioma(String rotulo, TranslateLanguage valor,
      ValueChanged<TranslateLanguage> onChanged) {
    const opcoes = <(TranslateLanguage, String)>[
      (TranslateLanguage.portuguese, 'Português'),
      (TranslateLanguage.english, 'Inglês'),
      (TranslateLanguage.spanish, 'Espanhol'),
      (TranslateLanguage.french, 'Francês'),
      (TranslateLanguage.german, 'Alemão'),
      (TranslateLanguage.italian, 'Italiano'),
    ];
    return Expanded(
      child: DropdownButtonFormField<TranslateLanguage>(
        initialValue: valor,
        dropdownColor: _card,
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(
          labelText: rotulo,
          labelStyle: const TextStyle(color: _muted),
          filled: true,
          fillColor: _card,
          border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: _borda)),
        ),
        items: [
          for (final opcao in opcoes)
            DropdownMenuItem(value: opcao.$1, child: Text(opcao.$2)),
        ],
        onChanged: (v) {
          if (v != null) onChanged(v);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!ServicosGoogleEstudos.funcaoAtiva('ler_foto')) {
      return const TelaFuncaoDesligadaGoogle(nome: 'Ler foto e traduzir');
    }
    return Scaffold(
      backgroundColor: _fundo,
      appBar: AppBar(
        leadingWidth: Navigator.canPop(context) ? larguraLeadingBotaoVoltarEstudos : null,
        leading: Navigator.canPop(context)
            ? leadingBotaoVoltarEstudos(
                onPressed: () => Navigator.maybePop(context))
            : null,
        backgroundColor: _fundo,
        foregroundColor: Colors.white,
        title: const Text('Ler foto e traduzir'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
            children: [
              Semantics(
                liveRegion: true,
                child: Text(_estado,
                    style: const TextStyle(color: _muted, fontSize: 15)),
              ),
              const SizedBox(height: 16),
              Wrap(spacing: 10, runSpacing: 10, children: [
                FilledButton.icon(
                  onPressed: _trabalhando || kIsWeb ? null : _lerFoto,
                  style: FilledButton.styleFrom(backgroundColor: _vermelho),
                  icon: const Icon(Icons.document_scanner_outlined),
                  label: const Text('Escolher foto'),
                ),
                OutlinedButton.icon(
                  onPressed: _ditar,
                  icon: Icon(_ouvindo ? Icons.stop : Icons.mic_none),
                  label: Text(_ouvindo ? 'Parar ditado' : 'Ditar por voz'),
                ),
                OutlinedButton.icon(
                  onPressed: () => NarracaoReservaEstudos.falar(_texto.text),
                  icon: const Icon(Icons.volume_up_outlined),
                  label: const Text('Ouvir texto'),
                ),
                OutlinedButton.icon(
                  onPressed: NarracaoReservaEstudos.parar,
                  icon: const Icon(Icons.volume_off_outlined),
                  label: const Text('Parar voz'),
                ),
              ]),
              if (_ouvindo) ...[
                const SizedBox(height: 12),
                const MedidorNivelVoz(rotulo: 'Ouvindo o ditado'),
              ],
              const SizedBox(height: 16),
              TextField(
                controller: _texto,
                minLines: 7,
                maxLines: 14,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  labelText: 'Texto lido, ditado ou colado',
                  labelStyle: const TextStyle(color: _muted),
                  filled: true,
                  fillColor: _card,
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(color: _borda)),
                ),
              ),
              const SizedBox(height: 16),
              Row(children: [
                _idioma('De', _origem, (v) => setState(() => _origem = v)),
                const SizedBox(width: 12),
                _idioma('Para', _destino, (v) => setState(() => _destino = v)),
              ]),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: _trabalhando ? null : _traduzir,
                style: FilledButton.styleFrom(backgroundColor: _vermelho),
                icon: const Icon(Icons.translate_outlined),
                label: const Text('Traduzir'),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _traduzido,
                readOnly: true,
                minLines: 5,
                maxLines: 12,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  labelText: 'Tradução',
                  labelStyle: const TextStyle(color: _muted),
                  filled: true,
                  fillColor: _card,
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(color: _borda)),
                ),
              ),
              const SizedBox(height: 16),
              Wrap(spacing: 10, runSpacing: 10, children: [
                OutlinedButton.icon(
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(
                        text: _traduzido.text.isEmpty
                            ? _texto.text
                            : _traduzido.text));
                    if (mounted) {
                      setState(() => _estado = 'Texto copiado.');
                    }
                  },
                  icon: const Icon(Icons.copy_outlined),
                  label: const Text('Copiar'),
                ),
                OutlinedButton.icon(
                  onPressed: () => ServicosGoogleEstudos.compartilhar(
                      _traduzido.text.isEmpty ? _texto.text : _traduzido.text),
                  icon: const Icon(Icons.share_outlined),
                  label: const Text('Compartilhar'),
                ),
              ]),
              if (_trabalhando) ...[
                const SizedBox(height: 20),
                const Center(
                    child: CircularProgressIndicator(color: _vermelho)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
