// Trava da regra 684: triagem refeita minimalista e direta,
// campo nenhum gravado e nunca lido, pular sem inventar
// resposta, rascunho que retoma, nome completo sem encolher,
// genero e faixa opcionais, reserva sem apagar campo salvo.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:estudos_juridicos_flutter/onboarding.dart';
import 'package:estudos_juridicos_flutter/triagem_resumo_inicio.dart';

void main() {
  test('nome completo nao encolhe e validacao exige 2 letras', () {
    expect(normalizarNomeTriagemVacatio('  Ana   Souza  '), 'Ana Souza');
    expect(nomeTriagemValidoVacatio('Ana Souza'), isTrue);
    expect(nomeTriagemValidoVacatio('Ágata'), isTrue);
    expect(nomeTriagemValidoVacatio('A'), isFalse);
    expect(nomeTriagemValidoVacatio('123'), isFalse);
    expect(nomeTriagemValidoVacatio('  '), isFalse);
    expect(nomeTriagemValidoVacatio('👩‍⚖️'), isFalse);
  });

  test('genero nao presumido fica rotulo neutro', () {
    expect(rotuloPersonaTriagemVacatio('concurso', null), 'Concurseiro');
    expect(rotuloPersonaTriagemVacatio('concurso', 'unissex'), 'Concurseiro');
    expect(rotuloPersonaTriagemVacatio('concurso', 'f'), 'Concurseira');
    expect(rotuloPersonaTriagemVacatio('advogado', 'm'), 'Advogado');
  });

  test('reserva sem resposta nao apaga whatsapp nem listas salvas', () {
    const r = ResultadoTriagemVacatio(
      persona: 'faculdade',
      categoria: 'faculdade',
      genero: 'unissex',
      personaLabel: 'Faculdade',
      faixa: null,
      nome: '',
      dorId: null,
      dorLabel: null,
      dorSolucao: null,
      dificuldadeId: 'nao_sei',
    );
    final perfil = r.payloadPerfil(DateTime.utc(2026, 12, 31));
    expect(perfil.containsKey('whatsapp_number'), isFalse);
    expect(perfil.containsKey('display_name'), isFalse);
    expect(perfil.containsKey('faixa_etaria'), isFalse);
    expect(perfil.containsKey('interesses'), isFalse);
    expect(perfil.containsKey('areas_interesse'), isFalse);
    expect(perfil.containsKey('objetivo_perfil'), isFalse);
  });

  test('resumo da triagem alimenta Licoes do dia e Resumos', () {
    const resumo = ResumoTriagemInicio(
      objetivoId: 'aprovacao',
      dificuldadeId: 'penal',
      rotinaId: '30min',
    );
    expect(resumo.textoLicoesDia,
        'Sua meta: 30 minutos por dia, com reforço em Penal e Processo Penal');
    expect(resumo.textoResumos,
        'Reforce Penal e Processo Penal com os 8 métodos');
    const vazio = ResumoTriagemInicio(dificuldadeId: 'nao_sei');
    expect(vazio.textoResumos, isNull);
    expect(vazio.textoLicoesDia, isNull);
  });

  testWidgets('pular aparece, recomeçar saiu e faixa é opcional',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var pulou = false;
    ResultadoTriagemVacatio? resultado;
    await tester.pumpWidget(MaterialApp(
      home: TelaOnboardingVacatio(
        nomeInicial: 'Ana Souza',
        onFinished: (r) => resultado = r,
        onPular: () => pulou = true,
      ),
    ));
    await tester.pump();
    expect(find.text('Pular'), findsOneWidget);
    expect(find.textContaining('Recomeçar'), findsNothing);
    await tester.tap(find.text('Pular'));
    await tester.pump();
    expect(pulou, isTrue);
    expect(resultado, isNull);
  });

  test('portao pula sem RPC, premium entra direto e rascunho existe', () {
    final fonte = File('lib/onboarding.dart').readAsStringSync();
    expect(fonte, contains('triagem_rascunho:'));
    expect(fonte, contains('_pularTriagem'));
    expect(fonte, contains('leituras[0].premium'));
    expect(fonte, contains('Prefiro não dizer'));
    expect(fonte, contains('PopScope'));
    expect(fonte, contains('Color(0xFF181819)'));
    final secoes = File('lib/secoes_inicio.dart').readAsStringSync();
    expect(secoes, contains('carregarResumoTriagemInicio()'));
    expect(secoes, contains('textoLicoesDia'));
    expect(secoes, contains('textoResumos'));
  });
}
