// Economia da sessao ao vivo do Professor, ordem de Wesley em
// 2026-12-23: modelo gemini-live-1, voz Charon, portugues do Brasil,
// thinking minimal, instrucao curta, compressao de contexto, silencio
// fora da rede e custo medido pelo usageMetadata oficial. Este arquivo
// nao guarda conversa, so numeros de uso e a porteira local de voz.
import 'dart:typed_data';

import 'professor_modelos.dart'
    show
        alertaCustoProfessorLiveUsd,
        limiteSegundosProfessorLive,
        tetoCustoProfessorLiveUsd;
export 'professor_modelos.dart'
    show
        alertaCustoProfessorLiveUsd,
        limiteSegundosProfessorLive,
        tetoCustoProfessorLiveUsd;

const modeloProfessorLive = 'gemini-live-1';
const vozProfessorLive = 'Charon';
const idiomaProfessorLive = 'pt-BR';
const intervaloFrameCameraProfessor = Duration(seconds: 5);
const inatividadeProfessorLive = Duration(seconds: 110);

/// Setup economico esperado do servidor. O token efemero trava este
/// bloco na VPS, o cliente confere antes de abrir o WebSocket para nao
/// gastar sessao com modelo velho, voz errada ou silencio cobrado.
const setupEconomicoProfessorLive = <String, dynamic>{
  'model': 'models/$modeloProfessorLive',
  'generationConfig': {
    'responseModalities': ['AUDIO'],
    'maxOutputTokens': 1250,
    'thinkingConfig': {'thinkingLevel': 'MINIMAL'},
    'speechConfig': {
      'languageCode': idiomaProfessorLive,
      'voiceConfig': {
        'prebuiltVoiceConfig': {'voiceName': vozProfessorLive},
      },
    },
  },
  'systemInstruction': {
    'parts': [
      {
        'text': 'Você é o Professor Jurídico do Estudos Jurídicos. Fale sempre em português do Brasil, com voz masculina, linguagem simples e direta. Responda normalmente em 20 a 40 segundos: ideia central, exemplo curto e uma pergunta ou fechamento. Só alongue se o aluno pedir. Não invente lei, artigo, súmula ou julgado; se não souber, diga que precisa conferir. Em imagem de estudo, diga o tema e explique o que está visível; se não for estudo, peça com bom humor para apontar para livro, slide, caderno ou tela.',
      },
    ],
  },
  'inputAudioTranscription': {
    'languageCodes': [idiomaProfessorLive],
  },
  'outputAudioTranscription': {
    'languageCodes': [idiomaProfessorLive],
  },
  'contextWindowCompression': {
    'triggerTokens': '10000',
    'slidingWindow': {'targetTokens': '5000'},
  },
  'realtimeInputConfig': {
    'automaticActivityDetection': {
      'disabled': false,
      'startOfSpeechSensitivity': 'START_SENSITIVITY_HIGH',
      'endOfSpeechSensitivity': 'END_SENSITIVITY_LOW',
      'prefixPaddingMs': 200,
      'silenceDurationMs': 800,
    },
    'activityHandling': 'START_OF_ACTIVITY_INTERRUPTS',
    'turnCoverage': 'TURN_INCLUDES_ONLY_ACTIVITY',
  },
};

bool setupProfessorLiveEconomico(Map<String, dynamic>? setup) {
  if (setup == null) return false;
  final geracao = setup['generationConfig'];
  if (setup['model'] != 'models/$modeloProfessorLive' || geracao is! Map) {
    return false;
  }
  final fala = geracao['speechConfig'];
  final voz = fala is Map ? fala['voiceConfig'] : null;
  final prebuilt = voz is Map ? voz['prebuiltVoiceConfig'] : null;
  final thinking = geracao['thinkingConfig'];
  final realtime = setup['realtimeInputConfig'];
  final compressao = setup['contextWindowCompression'];
  final instrucao = setup['systemInstruction'];
  return geracao['responseModalities'] is List &&
      (geracao['responseModalities'] as List).contains('AUDIO') &&
      fala is Map &&
      fala['languageCode'] == idiomaProfessorLive &&
      prebuilt is Map &&
      prebuilt['voiceName'] == vozProfessorLive &&
      thinking is Map &&
      thinking['thinkingLevel'] == 'MINIMAL' &&
      realtime is Map &&
      realtime['turnCoverage'] == 'TURN_INCLUDES_ONLY_ACTIVITY' &&
      compressao is Map &&
      instrucao is Map &&
      setup['inputAudioTranscription'] is Map &&
      setup['outputAudioTranscription'] is Map;
}

Map<String, int> _detalhesModalidade(Object? bruto) {
  final saida = <String, int>{};
  if (bruto is! List) return saida;
  for (final item in bruto) {
    if (item is! Map) continue;
    final modalidade = '${item['modality'] ?? ''}'.trim().toUpperCase();
    final tokens = (item['tokenCount'] as num?)?.toInt() ?? 0;
    if (modalidade.isEmpty || tokens <= 0) continue;
    saida[modalidade] = (saida[modalidade] ?? 0) + tokens;
  }
  return saida;
}

/// Numeros de um usageMetadata do Gemini Live. Cada mensagem de uso e
/// tratada como foto acumulada da sessao; a sessao guarda a maior foto,
/// nunca soma fotos repetidas do mesmo turno.
class UsoProfessorLive {
  const UsoProfessorLive({
    this.promptTokens = 0,
    this.cacheTokens = 0,
    this.respostaTokens = 0,
    this.pensamentoTokens = 0,
    this.totalTokens = 0,
    this.promptDetalhes = const {},
    this.cacheDetalhes = const {},
    this.respostaDetalhes = const {},
  });

  final int promptTokens;
  final int cacheTokens;
  final int respostaTokens;
  final int pensamentoTokens;
  final int totalTokens;
  final Map<String, int> promptDetalhes;
  final Map<String, int> cacheDetalhes;
  final Map<String, int> respostaDetalhes;

  bool get vazio =>
      totalTokens <= 0 && promptTokens <= 0 && respostaTokens <= 0;

  static UsoProfessorLive? deJson(Object? bruto) {
    if (bruto is! Map) return null;
    int numero(String chave) => (bruto[chave] as num?)?.toInt() ?? 0;
    final uso = UsoProfessorLive(
      promptTokens: numero('promptTokenCount'),
      cacheTokens: numero('cachedContentTokenCount'),
      respostaTokens: numero('responseTokenCount'),
      pensamentoTokens: numero('thoughtsTokenCount'),
      totalTokens: numero('totalTokenCount'),
      promptDetalhes: _detalhesModalidade(bruto['promptTokensDetails']),
      cacheDetalhes: _detalhesModalidade(bruto['cacheTokensDetails']),
      respostaDetalhes: _detalhesModalidade(bruto['responseTokensDetails']),
    );
    return uso.vazio ? null : uso;
  }

  UsoProfessorLive maior(UsoProfessorLive outro) {
    Map<String, int> maiorMapa(Map<String, int> a, Map<String, int> b) {
      final chaves = {...a.keys, ...b.keys};
      return {
        for (final chave in chaves)
          chave: (a[chave] ?? 0) > (b[chave] ?? 0) ? a[chave]! : b[chave]!,
      };
    }

    int maiorInt(int a, int b) => a > b ? a : b;
    return UsoProfessorLive(
      promptTokens: maiorInt(promptTokens, outro.promptTokens),
      cacheTokens: maiorInt(cacheTokens, outro.cacheTokens),
      respostaTokens: maiorInt(respostaTokens, outro.respostaTokens),
      pensamentoTokens: maiorInt(pensamentoTokens, outro.pensamentoTokens),
      totalTokens: maiorInt(totalTokens, outro.totalTokens),
      promptDetalhes: maiorMapa(promptDetalhes, outro.promptDetalhes),
      cacheDetalhes: maiorMapa(cacheDetalhes, outro.cacheDetalhes),
      respostaDetalhes: maiorMapa(respostaDetalhes, outro.respostaDetalhes),
    );
  }

  /// Precos oficiais pagos do gemini-live-1 em 2026-12-23, por 1 milhao
  /// de tokens: entrada texto 0,75, audio 3,00, imagem ou video 1,00;
  /// cache com 95 por cento de desconto; saida texto 4,50 e audio 12,00.
  double get custoUsd {
    const entrada = <String, double>{
      'TEXT': 0.75,
      'AUDIO': 3.00,
      'IMAGE': 1.00,
      'VIDEO': 1.00,
      'DOCUMENT': 0.75,
    };
    const cache = <String, double>{
      'TEXT': 0.0375,
      'AUDIO': 0.15,
      'IMAGE': 0.05,
      'VIDEO': 0.05,
      'DOCUMENT': 0.0375,
    };
    const saida = <String, double>{
      'TEXT': 4.50,
      'AUDIO': 12.00,
      'IMAGE': 4.50,
      'VIDEO': 4.50,
      'DOCUMENT': 4.50,
    };
    var custo = 0.0;
    final modalidadesPrompt = {...promptDetalhes.keys, ...cacheDetalhes.keys};
    if (modalidadesPrompt.isEmpty) {
      final semCache = promptTokens > cacheTokens
          ? promptTokens - cacheTokens
          : 0;
      custo += semCache * 3.00 / 1000000;
      custo += cacheTokens * 0.15 / 1000000;
    } else {
      for (final modalidade in modalidadesPrompt) {
        final total = promptDetalhes[modalidade] ?? 0;
        final emCache = cacheDetalhes[modalidade] ?? 0;
        final semCache = total > emCache ? total - emCache : 0;
        custo += semCache * (entrada[modalidade] ?? 0.75) / 1000000;
        custo += emCache * (cache[modalidade] ?? 0.0375) / 1000000;
      }
    }
    if (respostaDetalhes.isEmpty) {
      custo += respostaTokens * 12.00 / 1000000;
    } else {
      var detalhado = 0;
      for (final entradaDetalhe in respostaDetalhes.entries) {
        detalhado += entradaDetalhe.value;
        custo +=
            entradaDetalhe.value *
            (saida[entradaDetalhe.key] ?? 4.50) /
            1000000;
      }
      if (respostaTokens > detalhado) {
        custo += (respostaTokens - detalhado) * 4.50 / 1000000;
      }
    }
    // Pensamento so entra separado quando o total prova que ele nao
    // estava dentro da resposta. Thinking minimal deve ficar perto de 0.
    if (pensamentoTokens > 0 &&
        totalTokens >= promptTokens + respostaTokens + pensamentoTokens) {
      custo += pensamentoTokens * 4.50 / 1000000;
    }
    return custo;
  }

  Map<String, dynamic> toJson() => {
    'promptTokenCount': promptTokens,
    'cachedContentTokenCount': cacheTokens,
    'responseTokenCount': respostaTokens,
    'thoughtsTokenCount': pensamentoTokens,
    'totalTokenCount': totalTokens,
    'promptTokensDetails': [
      for (final e in promptDetalhes.entries)
        {'modality': e.key, 'tokenCount': e.value},
    ],
    'cacheTokensDetails': [
      for (final e in cacheDetalhes.entries)
        {'modality': e.key, 'tokenCount': e.value},
    ],
    'responseTokensDetails': [
      for (final e in respostaDetalhes.entries)
        {'modality': e.key, 'tokenCount': e.value},
    ],
  };
}

class ResultadoPorteiraVozProfessor {
  const ResultadoPorteiraVozProfessor({
    this.enviar = const [],
    this.fecharFluxo = false,
  });
  final List<Uint8List> enviar;
  final bool fecharFluxo;
}

/// Porteira local: silencio nao sai do aparelho. Guarda tres quadros
/// antes da fala para nao cortar a primeira silaba, confirma dois
/// quadros de fala para ruido curto nao abrir a porteira e mantem um
/// rabo curto depois da fala para o VAD do servidor fechar o turno.
/// Ao fechar, pede audioStreamEnd uma unica vez.
class PorteiraVozProfessor {
  PorteiraVozProfessor({
    this.quadrosAntes = 3,
    this.quadrosConfirmacao = 2,
    this.quadrosRabo = 5,
  });

  final int quadrosAntes;
  final int quadrosConfirmacao;
  final int quadrosRabo;
  final _antes = <Uint8List>[];
  var _confirmando = 0;
  var _rabo = 0;
  var _aberta = false;
  var _fluxoAberto = false;

  bool get aberta => _aberta;
  bool get fluxoAberto => _fluxoAberto;

  ResultadoPorteiraVozProfessor processar(
    Uint8List pcm, {
    required bool falando,
  }) {
    if (pcm.isEmpty) return const ResultadoPorteiraVozProfessor();
    if (_aberta) {
      if (falando) {
        _rabo = quadrosRabo;
      } else if (_rabo > 0) {
        _rabo--;
      }
      final enviar = [pcm];
      if (!falando && _rabo == 0) {
        _aberta = false;
        _confirmando = 0;
        _antes.clear();
        if (_fluxoAberto) {
          _fluxoAberto = false;
          return ResultadoPorteiraVozProfessor(
            enviar: enviar,
            fecharFluxo: true,
          );
        }
      }
      return ResultadoPorteiraVozProfessor(enviar: enviar);
    }

    _antes.add(pcm);
    while (_antes.length > quadrosAntes + quadrosConfirmacao) {
      _antes.removeAt(0);
    }
    if (!falando) {
      _confirmando = 0;
      while (_antes.length > quadrosAntes) {
        _antes.removeAt(0);
      }
      return const ResultadoPorteiraVozProfessor();
    }
    _confirmando++;
    if (_confirmando < quadrosConfirmacao) {
      return const ResultadoPorteiraVozProfessor();
    }
    _aberta = true;
    _fluxoAberto = true;
    _rabo = quadrosRabo;
    final enviar = List<Uint8List>.of(_antes);
    _antes.clear();
    return ResultadoPorteiraVozProfessor(enviar: enviar);
  }

  bool fecharAgora() {
    final fechar = _fluxoAberto;
    _aberta = false;
    _fluxoAberto = false;
    _confirmando = 0;
    _rabo = 0;
    _antes.clear();
    return fechar;
  }

  void reiniciar() => fecharAgora();
}

Map<String, dynamic> mensagemFimAudioProfessor() => {
  'realtimeInput': {'audioStreamEnd': true},
};
