import 'dart:io';

import 'package:estudos_juridicos_flutter/artigo_lista_animacao_vacatio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('cascata usa FadeTransition e ScaleTransition nativos',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: CascataArtigoVacatio(
            indice: 0,
            child: SizedBox(width: 300, height: 84, child: Text('Art. 1')),
          ),
        ),
      ),
    );
    // Escopo na cascata: a rota do MaterialApp tambem monta
    // FadeTransition propria e nao e a animacao do artigo.
    final cascata = find.byType(CascataArtigoVacatio);
    expect(
        find.descendant(of: cascata, matching: find.byType(FadeTransition)),
        findsOneWidget);
    expect(
        find.descendant(of: cascata, matching: find.byType(ScaleTransition)),
        findsOneWidget);
    expect(find.descendant(of: cascata, matching: find.byType(Opacity)),
        findsNothing);
    await tester.pump(const Duration(milliseconds: 500));
    expect(tester.takeException(), isNull);
  });

  test('desempenho nativo travado nos arquivos compartilhados', () {
    String ler(String caminho) => File(caminho).readAsStringSync();

    final design = ler('lib/design_vacatio.dart');
    expect(design, isNot(contains('Opacity(')));
    expect('RepaintBoundary'.allMatches(design).length,
        greaterThanOrEqualTo(3));

    final indice = ler('lib/indice_lei_desktop.dart');
    expect(indice, contains('ListView.builder'));
    expect(indice, isNot(contains('for (final item in grupo.itens)\n                  InkWell')));

    final busca = ler('lib/busca_buraco_negro.dart');
    expect(busca, contains('RepaintBoundary'));
    expect(busca, contains('Visibility('));
    expect(busca, isNot(contains('Opacity(')));

    for (final caminho in ['lib/compartilhado.dart', 'lib/newsletter.dart']) {
      final fonte = ler(caminho);
      expect(fonte, contains('AnimatedSwitcher'), reason: caminho);
      expect(fonte, contains('FadeTransition'), reason: caminho);
    }
    expect(ler('lib/newsletter.dart'), contains('AnimatedOpacity'));
  });

  test('callback de visibilidade nao le dependencia herdada', () {
    // Erro Galaxy 2026-12-23: _dependents.isEmpty repetido.
    // SomenteVisivel avisa o pai em pos-quadro; o pai lia
    // TickerMode e MediaQuery nesse callback, fora de build e
    // didChangeDependencies. Cache lido em didChangeDependencies
    // e callback so usa campo, igual cenas ja corrigidas.
    // Regra 628: secoes do Inicio nao tem mais callback de
    // visibilidade proprio, a trava prova a ausencia em vez de
    // exigir um sincronizador que nao existe mais.
    final secoes = File('lib/secoes_inicio.dart').readAsStringSync();
    expect(secoes, isNot(contains('_sincronizar')));
    expect(secoes, isNot(contains('SomenteVisivel')));
    for (final caminho in [
      'lib/design_vacatio.dart',
      'lib/biblioteca.dart',
      'lib/boletins.dart',
      'lib/busca_buraco_negro.dart',
      'lib/chat_juridico.dart',
      'lib/grafo_explicacao.dart',
    ]) {
      final fonte = File(caminho).readAsStringSync();
      final sincronizadores = RegExp(
        r'void _sincronizar(?:Ken|Fluxo)?\(\[bool\? visivel\]\) \{([\s\S]*?)\n  \}',
      ).allMatches(fonte);
      expect(sincronizadores, isNotEmpty, reason: caminho);
      for (final trecho in sincronizadores) {
        expect(trecho.group(1), isNot(contains('context')), reason: caminho);
      }
    }
    final card = File('lib/card_animacao_elegante.dart').readAsStringSync();
    // Regra 587, mais nova: card do Inicio parado, sem
    // pressao nem callback de visibilidade para ler
    // dependencia herdada. A trava prova a ausencia e os
    // valores parados, nao um sincronizador que nao existe.
    expect(card, isNot(contains('_pressionar')));
    expect(card, isNot(contains('_reduzirMovimento')));
    expect(card, isNot(contains('SomenteVisivel')));
    expect(card, contains('static const duracaoPressao = Duration.zero;'));
    expect(card, contains('static const escalaPressao = 1.0;'));
    expect(card, contains('Widget build(BuildContext context) => child;'));
  });
}
