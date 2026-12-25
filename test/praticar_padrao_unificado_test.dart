import 'dart:io';

import 'package:estudos_juridicos_flutter/praticar_padrao_estudos.dart';
import 'package:estudos_juridicos_flutter/tema_estudos.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('regra 538 Flashcards e Questoes no mesmo padrao', () {
    final flash = File('lib/flashcards_prime_pagina.dart').readAsStringSync();
    // Regra 598: Questoes quebrada em parts da mesma biblioteca.
    final questoes = [
      'lib/questoes_prime_pagina.dart',
      'lib/questoes_prime_pagina_apoio.dart',
      'lib/questoes_prime_pagina_tela.dart',
      'lib/questoes_prime_pagina_filtro.dart',
    ].map((f) => File(f).readAsStringSync()).join('\n');
    final simulados =
        File('lib/simulados_prime_pagina.dart').readAsStringSync();
    final padrao = File('lib/praticar_padrao_estudos.dart').readAsStringSync();

    // Cabecalho com Filtro Rapido so em Questoes: em
    // Flashcards ele saiu nas regras 552 e 558, mais novas
    // que a 538, e o filtro segue no Filtro avancado.
    // Regra 624.
    expect(flash, isNot(contains('CabecalhoHubPraticarEstudos(')));
    // Mesmo componente nas duas telas, so muda a cor da funcao.
    // CabecalhoHub so em Questoes hoje: Flashcards trocou pelo
    // Desafio de hoje (regra 558) com Filtro avancado em texto, e
    // o ChipGrupo ficou sem uso nas duas depois do filtro novo.
    for (final fonte in [flash, questoes]) {
      expect(fonte, contains("import 'praticar_padrao_estudos.dart';"));
      expect(fonte, contains('AtalhoPraticarEstudos('));
      expect(fonte, contains('TituloListaPraticarEstudos('));
      expect(fonte, contains('BuscaPraticarEstudos('));
      // Chip de grupo unico nas duas telas, regra 624, sem
      // ChoiceChip solto no criar deck e nas abas de desafios.
      expect(fonte, contains('ChipGrupoPraticarEstudos('));
      expect(fonte, contains('CardAreaPraticarEstudos('));
      expect(fonte, contains('BotaoAreaPraticarEstudos('));
      expect(fonte, contains('DesafioHojePraticarEstudos('));
    }
    expect(questoes, contains('CabecalhoHubPraticarEstudos('));
    expect(flash, contains('flashcards-filtro-avancado'));
    expect(padrao, contains('class ChipGrupoPraticarEstudos'));
    expect(flash, contains('corFuncao: _azulClaro'));
    expect(questoes, contains('corQuestoesEstudos'));

    // Icone de area solto, sem quadrado atras, regras 387 e 538.
    expect(questoes, isNot(contains('width: 48,\n                    height: 48')));
    expect(padrao, contains('Icon(icone,'));
    expect(padrao, contains('tamanhoIconeAreaPraticarEstudos = 30.0'));
    expect(padrao, contains('raioCardPraticarEstudos = 16.0'));

    // Linha de progresso inteira, sem o Ver temas cortado.
    expect(questoes, isNot(contains('Ver temas e filtros')));

    // Nomes alinhados onde a funcao e a mesma, diferentes onde nao e.
    expect(flash, contains("'Desempenho', _progressoPagina"));
    expect(flash, contains("'Decks', _decksPagina"));
    expect(questoes, contains("'Cadernos'"));

    // Simulados, terceiro irmao, no mesmo atalho e icone solto.
    expect(simulados, contains('AtalhoPraticarEstudos('));
    expect(simulados, isNot(contains('_roxo.withValues(alpha: .16)')));
  });

  testWidgets('card de area igual nas duas cores, icone sem quadrado',
      (tester) async {
    Widget card(Color cor, String percentual) => CardAreaPraticarEstudos(
          titulo: 'Administrativo',
          icone: Icons.apartment_outlined,
          corIcone: const Color(0xFFEAB308),
          corFuncao: cor,
          linhaProgresso: '17 de 2.452 revisados',
          percentual: percentual,
          fracao: 0.007,
          semanticaProgresso: 'Progresso em Administrativo',
          onTap: () {},
          acao: BotaoAreaPraticarEstudos(
              rotulo: 'Continuar', cor: cor, onTap: () {}),
        );

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Column(children: [
          card(corFlashcardsEstudos, '0,7%'),
          card(corQuestoesEstudos, '0%'),
        ]),
      ),
    ));

    final cards = find.byType(CardAreaPraticarEstudos);
    expect(cards, findsNWidgets(2));
    // Mesma medida nas duas telas.
    expect(tester.getSize(cards.at(0)), tester.getSize(cards.at(1)));
    // Porcentagem na cor da funcao.
    final pctFlash = tester.widget<Text>(find.text('0,7%'));
    final pctQuestoes = tester.widget<Text>(find.text('0%'));
    expect(pctFlash.style?.color, corFlashcardsEstudos);
    expect(pctQuestoes.style?.color, corQuestoesEstudos);
    // Icone solto: nenhum Container quadrado atras dele no card.
    expect(
      find.descendant(
          of: cards.at(0),
          matching: find.byWidgetPredicate((w) =>
              w is Container &&
              w.decoration is BoxDecoration &&
              (w.decoration! as BoxDecoration).color != null &&
              (w.decoration! as BoxDecoration).color != corSuperficieLista)),
      findsNothing,
    );
  });
}
