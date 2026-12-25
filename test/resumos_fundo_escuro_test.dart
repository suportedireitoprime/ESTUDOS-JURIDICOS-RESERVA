// Regra 604, ordem de Wesley em 2026-12-24 pelo print do
// Resumo Cornell branco no player: resumo na tela usa a
// superficie padrao escura do aplicativo, texto claro com
// contraste, sem folha branca nem creme. Exportar PDF continua
// branco para leitura e impressao.
import 'dart:convert';
import 'dart:io';

import 'package:estudos_juridicos_flutter/player_transcricao.dart';
import 'package:estudos_juridicos_flutter/resumos_cornell_cp.dart';
import 'package:estudos_juridicos_flutter/resumos_feynman_cp.dart';
import 'package:estudos_juridicos_flutter/resumos_sq3r_comparativas_cp.dart';
import 'package:estudos_juridicos_flutter/tema_estudos.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('Cornell do player na superficie escura com texto claro',
      (tester) async {
    final segundos = ValueNotifier<double>(0);
    addTearDown(segundos.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: SecaoTranscricaoPlayerEstudos(
              segundos: segundos,
              cor: const Color(0xFF38BDF8),
              fonteTitulo: 'Artigo',
              fonteTexto: 'Texto integral do artigo.',
              fonteEhArtigo: true,
              estudo: const EstudoAudioPlayerEstudos(
                ideiaCentral: 'Ideia central.',
                cornellPerguntas: ['Qual é a regra?'],
                cornellAnotacoes: ['A anotação da regra.'],
                cornellSintese: 'Síntese do artigo.',
              ),
            ),
          ),
        ),
      ),
    );
    await tester.ensureVisible(find.byKey(const Key('player-aba-cornell')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('player-aba-cornell')));
    await tester.pumpAndSettle();

    final cartao =
        tester.widget<Container>(find.byKey(const Key('player-resumo-cornell')));
    final decoracao = cartao.decoration! as BoxDecoration;
    expect(decoracao.color, corSuperficieLista);
    expect(decoracao.color, isNot(Colors.white));
    final anotacao = tester.widget<Text>(find.text('A anotação da regra.'));
    expect(anotacao.style?.color, corTexto);
    final sintese = tester.widget<Text>(find.text('Síntese do artigo.'));
    expect(sintese.style?.color, corTexto);
    expect(tester.takeException(), isNull);
  });

  test('metodos de resumo sem folha clara na tela, PDF branco', () {
    const arquivos = [
      'lib/player_transcricao.dart',
      'lib/artigo_resumos.dart',
      'lib/resumos_cornell_cp.dart',
      'lib/resumos_feynman_cp.dart',
      'lib/resumos_sq3r_comparativas_cp.dart',
    ];
    const clarosProibidos = [
      'folhaBranca',
      '0xFFFFFFFF',
      '0xFFFFF7E6',
      '0xFFFFF3D6',
      '0xFFEFF6FF',
      '0xFFFEF2F2',
      '0xFFFFFBEB',
      '0xFFFFF7ED',
      '0xFFECFEFF',
      '0xFFFDF2F8',
      '0xFFF9FAFB',
      '0xFFF3F4F6',
    ];
    for (final arquivo in arquivos) {
      final fonte = File(arquivo).readAsStringSync();
      for (final claro in clarosProibidos) {
        expect(fonte, isNot(contains(claro)), reason: '$arquivo $claro');
      }
      expect(fonte, contains('corSuperficieLista'), reason: arquivo);
    }

    final pdfs = [
      gerarPdfCornellCp([artigosCornellCodigoPenal.first]),
      gerarPdfFeynmanCp([artigosFeynmanCodigoPenal.first]),
      gerarPdfSq3rCp([artigosSq3rCodigoPenal.first]),
      gerarPdfComparativasCp([artigosComparativasCodigoPenal.first]),
    ];
    for (final pdf in pdfs) {
      expect(latin1.decode(pdf), contains('1 1 1 rg 0 0 595 842 re f'));
    }
  });
}
