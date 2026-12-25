// Ditado por voz do Vacatio, igual ao useVoiceInput do real:
// reconhecimento do aparelho em pt-BR, transcricao parcial em tempo
// real dentro do campo e texto final ao parar. Usado no Chat
// Juridico e na busca do Dicionario. Sem chave e sem cota: quem
// reconhece e o sistema do aparelho, como no speechRecognition do
// real (Web Speech no navegador, servico nativo no celular).
import 'package:speech_to_text/speech_to_text.dart';

import 'captura_audio.dart';

class VozVacatioException implements Exception {
  const VozVacatioException(this.mensagem);
  final String mensagem;
  @override
  String toString() => mensagem;
}

/// Contrato injetavel para teste, sem tocar o microfone.
abstract class DitadoVozVacatio {
  bool get ouvindo;
  Future<void> alternar({
    required void Function(String parcial) aoParcial,
    required void Function(String textoFinal) aoFinal,
    required void Function(String mensagem) aoErro,
  });
  Future<void> parar();
}

/// Implementacao real com o reconhecedor do aparelho.
class DitadoVozAparelho implements DitadoVozVacatio {
  DitadoVozAparelho([SpeechToText? reconhecedor])
      : _reconhecedor = reconhecedor ?? SpeechToText();

  final SpeechToText _reconhecedor;
  bool _ouvindo = false;
  bool _disponivel = false;
  void Function(String)? _aoFinal;
  void Function(String)? _aoErro;
  String _ultimoParcial = '';

  @override
  bool get ouvindo => _ouvindo;

  @override
  Future<void> alternar({
    required void Function(String parcial) aoParcial,
    required void Function(String textoFinal) aoFinal,
    required void Function(String mensagem) aoErro,
  }) async {
    if (_ouvindo) {
      await parar();
      return;
    }
    _aoFinal = aoFinal;
    _aoErro = aoErro;
    _ultimoParcial = '';
    if (!_disponivel) {
      _disponivel = await _reconhecedor.initialize(
        // Ditado usa o microfone do aparelho. Sem esta opcao o
        // plugin pede BLUETOOTH_CONNECT junto, permissao que o
        // aplicativo nao declara nem precisa para ditar.
        options: [SpeechToText.androidNoBluetooth],
        onError: (erro) {
          _ouvindo = false;
          // Sem fala detectada nao e erro para a pessoa, igual ao
          // real, que so avisa permissao negada ou indisponivel.
          if (erro.errorMsg.contains('error_no_match') ||
              erro.errorMsg.contains('error_speech_timeout')) {
            if (_ultimoParcial.trim().isNotEmpty) {
              _aoFinal?.call(_ultimoParcial.trim());
            }
            return;
          }
          _aoErro?.call('Permissão de microfone negada ou indisponível');
        },
        onStatus: (status) {
          if (status == 'done' || status == 'notListening') {
            _ouvindo = false;
            limparNivelVozCaptura();
          }
        },
      );
      if (!_disponivel) {
        throw const VozVacatioException(
            'Permissão de microfone negada ou indisponível');
      }
    }
    _ouvindo = true;
    await _reconhecedor.listen(
      onResult: (resultado) {
        // Correcao local de termo juridico ouvido errado, sem custo,
        // valendo parcial e final nos 4 lugares de ditado.
        final texto = corrigirTranscricaoJuridica(resultado.recognizedWords);
        _ultimoParcial = texto;
        aoParcial(texto);
        if (resultado.finalResult) {
          _ouvindo = false;
          limparNivelVozCaptura();
          if (texto.trim().isNotEmpty) {
            aoFinal(texto.trim());
          }
        }
      },
      // Medidor de nivel visivel: o reconhecedor do aparelho entrega
      // o nivel do som, a tela mostra a fala chegando.
      onSoundLevelChange: (nivel) {
        // Nivel do Android vem em dB aproximado, de -2 a 10 na
        // pratica. Escala para 0 a 1 sem exigir grito.
        final normalizado = ((nivel + 2) / 12).clamp(0.0, 1.0);
        nivelVozCaptura.value = normalizado;
        falaDetectadaCaptura.value = normalizado > 0.18;
      },
      listenOptions: SpeechListenOptions(
        localeId: 'pt_BR',
        partialResults: true,
        cancelOnError: true,
        listenMode: ListenMode.dictation,
        // Pausa generosa para fala baixa e frase juridica longa nao
        // cortarem no meio. Teto de escuta para nao ficar aberto.
        pauseFor: const Duration(seconds: 4),
        listenFor: const Duration(minutes: 2),
      ),
    );
  }

  @override
  Future<void> parar() async {
    _ouvindo = false;
    limparNivelVozCaptura();
    await _reconhecedor.stop();
    if (_ultimoParcial.trim().isNotEmpty) {
      _aoFinal?.call(_ultimoParcial.trim());
      _ultimoParcial = '';
    }
  }
}
