import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:estudos_juridicos_flutter/audioaulas.dart';

void main() {
  testWidgets('regra 701 nome da area em uma linha inteira', (tester) async {
    for (final nome in [
      'Direito Constitucional',
      'Direito Administrativo',
      'Teoria e Filosofia do Direito',
      'Direito Processual do Trabalho',
    ]) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 150,
              height: 160,
              child: CapaNormalAudioaula(nome, nomeNaCapa: true),
            ),
          ),
        ),
      );
      final texto = tester.widget<Text>(find.byType(Text).last);
      expect(texto.maxLines, 1, reason: nome);
      expect(texto.softWrap, isFalse, reason: nome);
      expect(find.byType(FittedBox), findsOneWidget, reason: nome);
    }
  });

  test('regra 701 transcricao liga catalogo e faixa sem inventar', () {
    final com = AulaAudioVacatio.fromJson({
      'id': 1,
      'area': 'Direito Penal',
      'tema': 'Crimes',
      'sequencia': 1,
      'titulo': 'Aula',
      'descricao': '',
      'url_audio': 'https://exemplo.invalid/a.mp3',
      'transcricao': 'Texto real da narracao.',
    });
    expect(com.faixa().transcricaoTexto, 'Texto real da narracao.');
    final sem = AulaAudioVacatio.fromJson({
      'id': 2,
      'area': 'Direito Penal',
      'tema': 'Crimes',
      'sequencia': 2,
      'titulo': 'Aula',
      'descricao': '',
      'url_audio': 'https://exemplo.invalid/b.mp3',
    });
    expect(sem.transcricao, isEmpty);
    expect(sem.faixa().transcricaoTexto, isNull);
  });

  test('regra 701 catalogo contado, areas e transcricao', () {
    final linhas = File('assets/audioaulas/catalogo.ndjson')
        .readAsLinesSync()
        .where((l) => l.trim().isNotEmpty)
        .map((l) => jsonDecode(l) as Map<String, dynamic>)
        .toList();
    expect(linhas.length, 2234);
    expect(linhas.map((l) => l['area']).toSet().length, 19);
    final comTexto = linhas
        .where((l) => '${l['transcricao'] ?? ''}'.trim().isNotEmpty)
        .length;
    // Contagem honesta de 2026-12-31: nenhuma pronta ainda.
    expect(comTexto, 0);
    expect(linhas.length - comTexto, 2234);
  });
}
