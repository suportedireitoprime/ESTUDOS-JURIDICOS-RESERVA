// Regra 703, ordem de Wesley em 2027-01-01: resumo pronto
// abre direto, nunca mostra Gerando, metodo nao produzido e
// vazio honesto sem gerar ao vivo e sem menu de alternancia
// entre metodos dentro do resumo.
import 'dart:io';

import 'package:estudos_juridicos_flutter/resumos.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  const resumo = ResumoJuridico(
    id: 'direito-penal_crimes_cap1',
    area: 'Direito Penal',
    tema: 'Crimes Praticados por Funcionário',
    subtema: '01. Introdução',
    markdown: '# Conceito\nTexto conceitual pronto.',
    audioUrl: 'https://exemplo.invalid/resumo.mp3',
  );

  testWidgets('cornell pronto abre direto sem gerando nem alternancia',
      (tester) async {
    tester.view.physicalSize = const Size(412, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      home: LeitorResumoJuridico(
        resumo: resumo,
        metodoInicial: 'cornell',
        carregarMetodologias: (id) async =>
            MetodologiasResumo.deLinhas([
          {
            'metodo': 'cornell',
            'conteudo': {
              'palavras_chave': ['funcionário público'],
              'perguntas': [
                {'pergunta': 'Quem é?', 'resposta': 'Quem exerce cargo.'}
              ],
              'anotacoes': [
                {'topico': 'Conceito', 'conteudo': 'Art. 327 do CP.'}
              ],
              'resumo_geral': 'Síntese pronta do Cornell.',
            },
          },
        ]),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.textContaining('Síntese pronta'), findsWidgets);
    expect(find.textContaining('Gerando'), findsNothing);
    expect(find.text('Gerar com IA'), findsNothing);
    for (final outro in ['Conceitual', 'Feynman', 'Comparativas']) {
      expect(find.text(outro), findsNothing, reason: outro);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('feynman ausente e vazio honesto sem gerar', (tester) async {
    tester.view.physicalSize = const Size(412, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      home: LeitorResumoJuridico(
        resumo: resumo,
        metodoInicial: 'feynman',
        carregarMetodologias: (id) async => const MetodologiasResumo(),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.textContaining('ainda não tem resumo de Feynman produzido'),
        findsOneWidget);
    expect(find.textContaining('Gerando'), findsNothing);
    expect(find.text('Gerar com IA'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('conceitual abre so o seu sem mostrar os outros',
      (tester) async {
    tester.view.physicalSize = const Size(412, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      home: LeitorResumoJuridico(
        resumo: resumo,
        metodoInicial: 'conceituais',
        carregarMetodologias: (id) async => const MetodologiasResumo(),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.textContaining('Texto conceitual pronto'), findsWidgets);
    for (final outro in ['Cornell', 'Feynman', 'Comparativas', 'SQ3R']) {
      expect(find.text(outro), findsNothing, reason: outro);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('secao lei seca sem alternancia de formatos', (tester) async {
    tester.view.physicalSize = const Size(412, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: SecaoResumosLeiSeca(metodoInicial: 'cornell'),
        ),
      ),
    ));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byKey(const Key('resumos-lei-seca-secao')), findsOneWidget);
    for (final metodo in metodosResumosLeiSeca) {
      expect(find.byKey(Key('resumos-lei-seca-formato-$metodo')),
          findsNothing,
          reason: metodo);
    }
    expect(tester.takeException(), isNull);
  });

  test('trava de fonte: sem geracao ao vivo nos resumos', () {
    for (final arquivo in [
      'lib/resumos.dart',
      'lib/resumos_leitor.dart',
      'lib/resumos_dados.dart',
      'lib/resumos_lei_seca.dart',
    ]) {
      final fonte = File(arquivo).readAsStringSync();
      expect(fonte, isNot(contains('Gerar com IA')), reason: arquivo);
      expect(fonte, isNot(contains('assistente-juridica')), reason: arquivo);
      expect(fonte, isNot(contains('gerarMetodologia')), reason: arquivo);
      expect(fonte, isNot(contains('_seletorMetodo')), reason: arquivo);
    }
  });
}
