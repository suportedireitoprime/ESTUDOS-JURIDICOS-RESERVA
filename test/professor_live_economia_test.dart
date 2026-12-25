import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:estudos_juridicos_flutter/professor_live_economia.dart';

void main() {
  test('setup economico trava modelo voz idioma thinking e compressao', () {
    expect(setupProfessorLiveEconomico(setupEconomicoProfessorLive), isTrue);
    expect(modeloProfessorLive, 'gemini-live-1');
    expect(vozProfessorLive, 'Charon');
    expect(idiomaProfessorLive, 'pt-BR');
    expect(intervaloFrameCameraProfessor, const Duration(seconds: 5));
    final geracao =
        setupEconomicoProfessorLive['generationConfig'] as Map<String, dynamic>;
    expect(geracao['thinkingConfig'], {'thinkingLevel': 'MINIMAL'});
    expect(geracao['maxOutputTokens'], 1250);
  });

  test('porteira local nao envia silencio e fecha fluxo uma vez', () {
    final porteira = PorteiraVozProfessor();
    Uint8List quadro(int valor) => Uint8List.fromList([valor, 0]);
    expect(porteira.processar(quadro(1), falando: false).enviar, isEmpty);
    expect(porteira.processar(quadro(2), falando: false).enviar, isEmpty);
    expect(porteira.processar(quadro(3), falando: true).enviar, isEmpty);
    expect(
      porteira.processar(quadro(4), falando: true).enviar.map((q) => q.first),
      [1, 2, 3, 4],
    );
    var fechamentos = 0;
    for (var i = 5; i < 20; i++) {
      if (porteira.processar(quadro(i), falando: false).fecharFluxo) {
        fechamentos++;
      }
    }
    expect(fechamentos, 1);
    expect(mensagemFimAudioProfessor(), {
      'realtimeInput': {'audioStreamEnd': true},
    });
  });

  test('custo usa cache e nao soma foto repetida', () {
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
  });

  test('cliente liga porteira fim de audio pausa camera e teto', () {
    final fonte = File('lib/professor.dart').readAsStringSync();
    expect(fonte, contains('PorteiraVozProfessor'));
    expect(fonte, contains('mensagemFimAudioProfessor'));
    expect(fonte, contains('definirPausa'));
    expect(fonte, contains('intervaloFrameCameraProfessor'));
    expect(fonte, contains('ResolutionPreset.medium'));
    expect(fonte, contains('usageMetadata'));
    expect(fonte, contains('teto_custo'));
    expect(fonte, isNot(contains('gemini-3.1-flash-live-preview')));
  });
}
