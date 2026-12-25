import 'dart:math' as math;
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:estudos_juridicos_flutter/captura_audio.dart';
import 'package:estudos_juridicos_flutter/professor.dart';

Uint8List tom(double amplitude, {int amostras = 320}) {
  final bytes = Uint8List(amostras * 2);
  final dados = ByteData.sublistView(bytes);
  for (var i = 0; i < amostras; i++) {
    final v = amplitude * math.sin(2 * math.pi * 220 * i / 16000);
    dados.setInt16(i * 2, (v * 32767).round(), Endian.little);
  }
  return bytes;
}

double rmsDe(Uint8List pcm) {
  final dados = ByteData.sublistView(pcm);
  var soma = 0.0;
  for (var i = 0; i < pcm.length ~/ 2; i++) {
    final v = dados.getInt16(i * 2, Endian.little) / 32768.0;
    soma += v * v;
  }
  return math.sqrt(soma / (pcm.length ~/ 2));
}

void main() {
  test('fala baixa ganha volume medido sem exigir grito', () {
    final normalizador = NormalizadorPcm16();
    var saida = tom(0.03);
    for (var i = 0; i < 12; i++) {
      saida = normalizador.processar(tom(0.03));
    }
    expect(normalizador.falando, isTrue);
    expect(normalizador.ganhoAtual, greaterThan(2));
    expect(rmsDe(saida), greaterThan(rmsDe(tom(0.03)) * 2.5));
    expect(normalizador.nivel, greaterThan(0.2));
  });

  test('silencio nao vira ruido amplificado', () {
    final normalizador = NormalizadorPcm16();
    var saida = tom(0.002);
    for (var i = 0; i < 12; i++) {
      saida = normalizador.processar(tom(0.002));
    }
    expect(normalizador.falando, isFalse);
    expect(rmsDe(saida), lessThan(0.01));
  });

  test('fala alta nao estoura o teto', () {
    final normalizador = NormalizadorPcm16();
    var saida = tom(0.95);
    for (var i = 0; i < 12; i++) {
      saida = normalizador.processar(tom(0.95));
    }
    final dados = ByteData.sublistView(saida);
    var pico = 0.0;
    for (var i = 0; i < saida.length ~/ 2; i++) {
      pico = math.max(
          pico, dados.getInt16(i * 2, Endian.little).abs() / 32768.0);
    }
    expect(pico, lessThanOrEqualTo(1.0));
    expect(rmsDe(saida), lessThan(0.45));
  });

  test('correcao juridica local conserta termo ouvido errado', () {
    expect(corrigirTranscricaoJuridica('quero abeas corpus e uso campeão'),
        'quero habeas corpus e usucapião');
    expect(corrigirTranscricaoJuridica('Abeas corpus preventivo'),
        'Habeas corpus preventivo');
    expect(corrigirTranscricaoJuridica('juris prudência do tribunal'),
        'jurisprudência do tribunal');
    expect(corrigirTranscricaoJuridica('fala comum sem termo'),
        'fala comum sem termo');
  });

  test('setup do Professor pede sensibilidade para fala baixa', () {
    final mensagem = mensagemSetupProfessor(
        const TokenProfessor(token: 'x', modelo: 'gemini-teste'));
    final setup = mensagem['setup'] as Map<String, dynamic>;
    final config = setup['realtimeInputConfig'] as Map<String, dynamic>;
    final deteccao =
        config['automaticActivityDetection'] as Map<String, dynamic>;
    expect(deteccao['startOfSpeechSensitivity'], 'START_SENSITIVITY_HIGH');
    expect(deteccao['endOfSpeechSensitivity'], 'END_SENSITIVITY_LOW');
    expect(deteccao['silenceDurationMs'], 800);
  });

  testWidgets('medidor de nivel aparece e reflete o nivel',
      (tester) async {
    nivelVozCaptura.value = 0.7;
    falaDetectadaCaptura.value = true;
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: Center(child: MedidorNivelVoz())),
    ));
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    final indicador =
        tester.widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator));
    expect(indicador.value, 0.7);
    limparNivelVozCaptura();
  });
}
