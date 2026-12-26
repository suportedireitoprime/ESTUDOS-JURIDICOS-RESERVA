import 'dart:io';

import 'package:estudos_juridicos_flutter/trilha_praticar.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('estrelas da etapa pelo acerto', () {
    expect(estrelasEtapaTrilha(0, 0), 0);
    expect(estrelasEtapaTrilha(20, 20), 3);
    expect(estrelasEtapaTrilha(20, 18), 3);
    expect(estrelasEtapaTrilha(20, 14), 2);
    expect(estrelasEtapaTrilha(20, 5), 1);
  });

  testWidgets('trilha bolinha estrelas porcentagem e fundo escuro',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      MaterialApp(
        home: TelaTrilhaPraticar(
          titulo: 'Trilhas · Civil',
          subtitulo: 'Siga as etapas.',
          cor: const Color(0xFFE11D48),
          chaveProgresso: 'trilha_teste_v1',
          rotuloItem: 'questões',
          etapas: const [
            EtapaTrilhaPraticar(id: 'a', titulo: 'Contratos', total: 20),
            EtapaTrilhaPraticar(id: 'b', titulo: 'Posse', total: 20),
          ],
          onEtapa: (_) async =>
              const ResultadoEtapaTrilha(feitos: 20, acertos: 20),
        ),
      ),
    );
    await tester.pump();
    expect(find.byKey(const Key('trilha-praticar-bolinha-1')), findsOneWidget);
    final faixa = tester.widget<Container>(
        find.byKey(const Key('trilha-praticar-faixa-1')));
    final decoracao = faixa.decoration! as BoxDecoration;
    expect(decoracao.gradient, isA<LinearGradient>());
    expect((decoracao.gradient! as LinearGradient).colors,
        contains(const Color(0xFFE11D48)));
    expect(
        tester.getSize(find.byKey(const Key('trilha-praticar-faixa-1'))).width,
        52);
    expect(find.text('0 de 40 questões · 0%'), findsOneWidget);
    await tester.tap(find.byKey(const Key('trilha-praticar-etapa-1')));
    await tester.pumpAndSettle();
    // Acertou tudo: 3 estrelas cheias na etapa e 50% da trilha.
    expect(find.byIcon(Icons.star), findsWidgets);
    expect(find.text('20 de 40 questões · 50%'), findsOneWidget);
    expect(find.text('20 de 20 questões · 100%'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('listas sem cinza claro e filtro sem pre-preenchimento', () {
    for (final arquivo in [
      'lib/questoes_prime_pagina_tela.dart',
      'lib/flashcards_prime_pagina.dart',
      'lib/artigo_praticar_cp.dart',
      'lib/trilha_praticar.dart',
    ]) {
      final fonte = File(arquivo).readAsStringSync();
      expect(fonte, isNot(contains('corCard')), reason: arquivo);
      expect(fonte, contains('corFundoPraticar'), reason: arquivo);
    }
    final questoes =
        File('lib/questoes_prime_pagina_tela.dart').readAsStringSync();
    expect(questoes, isNot(contains('já marcado')));
    expect(questoes, contains('questoes-area-trilhas'));
    expect(questoes, contains('questoes-area-filtro'));
    expect(questoes, contains('TelaTrilhaPraticar'));
    final flashcards =
        File('lib/flashcards_prime_pagina.dart').readAsStringSync();
    expect(flashcards, contains('TelaTrilhaPraticar'));
  });

  test('lista descricao abaixo do titulo e barra abaixo, regra 368', () {
    final flashcards =
        File('lib/flashcards_prime_pagina.dart').readAsStringSync();
    final trechoF = flashcards.substring(flashcards.indexOf('Widget _linhaArea'));
    expect(trechoF, contains('CardAreaPraticarEstudos('));
    expect(trechoF.indexOf('linhaProgresso:'),
        lessThan(trechoF.indexOf('chaveBarra:')));
    final questoes =
        File('lib/questoes_prime_pagina_tela.dart').readAsStringSync();
    final trechoQ =
        questoes.substring(questoes.indexOf('Widget _cardAreaQuestao'));
    expect(trechoQ, contains('CardAreaPraticarEstudos('));
    expect(trechoQ.indexOf('linhaProgresso:'),
        lessThan(trechoQ.indexOf('chaveBarra:')));
    // Descricao abaixo do titulo e barra abaixo da descricao
    // moram no deck unico das duas listas.
    final padrao =
        File('lib/praticar_padrao_estudos.dart').readAsStringSync();
    final deck = padrao.substring(
        padrao.indexOf('class CardAreaPraticarEstudos'));
    expect(deck.indexOf('linhaProgresso'),
        lessThan(deck.indexOf('LinearProgressIndicator')));
  });
}
