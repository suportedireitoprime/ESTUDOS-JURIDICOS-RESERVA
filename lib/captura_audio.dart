// Base nativa compartilhada de captura de audio, sem custo, ordem de
// Mason em 2026-12-20: Professor, Horus, Chat Juridico, Dicionario,
// Leitura Google e grifo por voz usam a mesma base. Fala baixa nao pode
// exigir grito: normalizacao medida com teto, deteccao de voz local,
// medidor de nivel visivel e correcao de termo juridico falado errado.
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

/// Nivel de voz 0 a 1 da captura ativa, para o medidor visivel em
/// todas as telas que ouvem. Quem captura atualiza, quem mostra le.
final ValueNotifier<double> nivelVozCaptura = ValueNotifier<double>(0);

/// Fala detectada localmente na captura ativa, para a tela mostrar
/// que esta ouvindo a pessoa e nao so o ambiente.
final ValueNotifier<bool> falaDetectadaCaptura = ValueNotifier<bool>(false);

void limparNivelVozCaptura() {
  nivelVozCaptura.value = 0;
  falaDetectadaCaptura.value = false;
}

/// Normalizador de PCM16 mono com ganho automatico medido.
///
/// Cada fabricante decide ganho e processamento por fonte de audio, e
/// efeito ligado no codigo nao prova efeito ativo no aparelho. Por
/// isso o ganho e medido aqui, quadro a quadro: piso de ruido
/// adaptativo, alvo de volume de fala, ganho suavizado com teto e
/// limitador suave para fala alta nao estourar. Silencio nao vira
/// ruido amplificado, porque quadro abaixo do piso nao ganha.
class NormalizadorPcm16 {
  NormalizadorPcm16({
    this.alvoRms = 0.16,
    this.ganhoMaximo = 8,
    this.teto = 0.95,
  });

  /// Volume medio alvo da fala, fracao do fundo de escala.
  final double alvoRms;

  /// Teto de ganho, para fala muito baixa nao virar ruido.
  final double ganhoMaximo;

  /// Teto de amplitude depois do ganho, com limitador suave.
  final double teto;

  double _pisoRuido = 0.004;
  double _ganho = 1;
  double _nivel = 0;
  bool _falando = false;
  int _quadrosSilencio = 0;

  double get nivel => _nivel;
  bool get falando => _falando;
  double get ganhoAtual => _ganho;
  double get pisoRuido => _pisoRuido;

  /// Processa um quadro PCM16 little endian e devolve o quadro
  /// normalizado, do mesmo tamanho.
  Uint8List processar(Uint8List pcm) {
    final amostras = pcm.length ~/ 2;
    if (amostras == 0) return pcm;
    final dados = ByteData.sublistView(pcm);
    var somaQuadrados = 0.0;
    for (var i = 0; i < amostras; i++) {
      final v = dados.getInt16(i * 2, Endian.little) / 32768.0;
      somaQuadrados += v * v;
    }
    final rms = math.sqrt(somaQuadrados / amostras);

    // Deteccao de voz local com histerese: abre acima do piso com
    // folga, fecha so depois de alguns quadros de silencio, para nao
    // picotar a fala entre silabas.
    final limiarAbre = math.max(0.012, _pisoRuido * 3.2);
    final limiarFecha = math.max(0.007, _pisoRuido * 1.8);
    if (rms >= limiarAbre) {
      _falando = true;
      _quadrosSilencio = 0;
    } else if (rms < limiarFecha) {
      _quadrosSilencio++;
      if (_quadrosSilencio >= 6) _falando = false;
      // Piso aprende devagar com o ambiente, so no silencio.
      _pisoRuido = (_pisoRuido * 0.97 + rms * 0.03).clamp(0.0015, 0.05);
    } else {
      _quadrosSilencio = 0;
    }

    // Ganho so para fala detectada. Sobe rapido para fala baixa,
    // desce devagar para nao bombear o volume entre palavras.
    if (_falando && rms > 0.001) {
      final desejado = (alvoRms / rms).clamp(0.35, ganhoMaximo);
      final passo = desejado > _ganho ? 0.35 : 0.12;
      _ganho += (desejado - _ganho) * passo;
    }

    final saida = Uint8List(pcm.length);
    final dadosSaida = ByteData.sublistView(saida);
    var somaSaida = 0.0;
    for (var i = 0; i < amostras; i++) {
      final v = dados.getInt16(i * 2, Endian.little) / 32768.0;
      var ampliado = v * _ganho;
      // Limitador suave: comprime perto do teto em vez de cortar seco.
      final modulo = ampliado.abs();
      if (modulo > teto) {
        ampliado = ampliado.sign *
            (teto + (1 - teto) * (1 - math.exp(-(modulo - teto))));
      }
      somaSaida += ampliado * ampliado;
      dadosSaida.setInt16(
        i * 2,
        (ampliado.clamp(-1, 1) * 32767).round(),
        Endian.little,
      );
    }
    final rmsSaida = math.sqrt(somaSaida / amostras);
    // Nivel do medidor em escala perceptivel, com queda suave.
    final alvoNivel = (rmsSaida / 0.30).clamp(0.0, 1.0);
    _nivel = alvoNivel > _nivel ? alvoNivel : _nivel * 0.72 + alvoNivel * 0.28;
    nivelVozCaptura.value = _nivel;
    falaDetectadaCaptura.value = _falando;
    return saida;
  }

  void reiniciar() {
    _pisoRuido = 0.004;
    _ganho = 1;
    _nivel = 0;
    _falando = false;
    _quadrosSilencio = 0;
    limparNivelVozCaptura();
  }
}

/// Vocabulario juridico da captura, para correcao local sem custo e
/// para contexto de reconhecedor quando a plataforma aceitar.
const vocabularioJuridicoCaptura = <String>[
  'habeas corpus',
  'habeas data',
  'mandado de segurança',
  'mandado de injunção',
  'usucapião',
  'jurisprudência',
  'súmula vinculante',
  'inconstitucionalidade',
  'devido processo legal',
  'ampla defesa',
  'contraditório',
  'coisa julgada',
  'tutela de urgência',
  'agravo de instrumento',
  'embargos de declaração',
  'recurso especial',
  'recurso extraordinário',
  'litisconsórcio',
  'reconvenção',
  'prescrição',
  'decadência',
  'parágrafo único',
  'Código de Processo Civil',
  'Código Penal',
  'Código Civil',
  'Constituição Federal',
  'artigo',
  'inciso',
  'alínea',
];

/// Correcoes de termo juridico que o reconhecedor costuma ouvir
/// errado. So troca a forma errada conhecida, nunca reescreve a fala
/// da pessoa por conta propria.
const _correcoesJuridicas = <String, String>{
  'abeas corpus': 'habeas corpus',
  'abeas corpos': 'habeas corpus',
  'rábeas corpus': 'habeas corpus',
  'uso campeão': 'usucapião',
  'uso capião': 'usucapião',
  'usucapiao': 'usucapião',
  'juris prudência': 'jurisprudência',
  'jurisprudencia': 'jurisprudência',
  'mandado de seguranca': 'mandado de segurança',
  'mandado de injuncao': 'mandado de injunção',
  'sumula vinculante': 'súmula vinculante',
  'tutela de urgencia': 'tutela de urgência',
  'agravo de instrumento': 'agravo de instrumento',
  'embargos de declaracao': 'embargos de declaração',
  'recurso extraordinario': 'recurso extraordinário',
  'litisconsorcio': 'litisconsórcio',
  'reconvencao': 'reconvenção',
  'prescricao': 'prescrição',
  'decadencia': 'decadência',
  'paragrafo unico': 'parágrafo único',
  'codigo de processo civil': 'Código de Processo Civil',
  'codigo penal': 'Código Penal',
  'codigo civil': 'Código Civil',
  'constituicao federal': 'Constituição Federal',
  'inconstitucionalidade': 'inconstitucionalidade',
};

String corrigirTranscricaoJuridica(String texto) {
  var saida = texto;
  for (final entrada in _correcoesJuridicas.entries) {
    saida = saida.replaceAllMapped(
      RegExp(r'\b' + RegExp.escape(entrada.key) + r'\b',
          caseSensitive: false),
      (m) {
        final achado = m.group(0)!;
        final maiuscula = achado.isNotEmpty &&
            achado[0].toUpperCase() == achado[0] &&
            achado[0].toLowerCase() != achado[0];
        if (!maiuscula) return entrada.value;
        return entrada.value[0].toUpperCase() +
            entrada.value.substring(1);
      },
    );
  }
  return saida;
}

/// Medidor de nivel de voz visivel, igual em todas as telas que
/// ouvem. Mostra a fala chegando, para a pessoa saber que nao
/// precisa gritar e que o microfone esta captando.
class MedidorNivelVoz extends StatelessWidget {
  const MedidorNivelVoz({
    super.key,
    this.cor = const Color(0xFFEF4444),
    this.rotulo = 'Ouvindo',
  });

  final Color cor;
  final String rotulo;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      label: '$rotulo, medidor de nível da voz',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ValueListenableBuilder<bool>(
            valueListenable: falaDetectadaCaptura,
            builder: (context, falando, _) => Icon(
              falando ? Icons.graphic_eq : Icons.mic_none,
              size: 16,
              color: cor,
            ),
          ),
          const SizedBox(width: 6),
          SizedBox(
            width: 72,
            height: 6,
            child: ValueListenableBuilder<double>(
              valueListenable: nivelVozCaptura,
              builder: (context, nivel, _) => LinearProgressIndicator(
                  value: nivel.clamp(0.0, 1.0),
                  minHeight: 6,
                  backgroundColor: cor.withValues(alpha: .18),
                  valueColor: AlwaysStoppedAnimation<Color>(cor),
                  borderRadius: BorderRadius.circular(999),
                ),
            ),
          ),
        ],
      ),
    );
  }
}
