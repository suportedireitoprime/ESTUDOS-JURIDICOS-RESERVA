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
    // Regra 598: o carrossel de Ferramentas saiu de
    // explorar.dart para ferramentas_carrossel.dart e o
    // sincronizador dele se chama _sincronizarAnimacoes,
    // sem parametro. A trava segue o codigo real.
    for (final caminho in [
      'lib/design_vacatio.dart',
      'lib/ferramentas_carrossel.dart',
      'lib/biblioteca.dart',
      'lib/boletins.dart',
      'lib/busca_buraco_negro.dart',
      'lib/chat_juridico.dart',
      'lib/grafo_explicacao.dart',
    ]) {
      final fonte = File(caminho).readAsStringSync();
      final sincronizadores = RegExp(
        r'void _sincronizar(?:Ken|Fluxo|Animacoes)?\((?:\[bool\? visivel\])?\) \{([\s\S]*?)\n  \}',
      ).allMatches(fonte);
      expect(sincronizadores, isNotEmpty, reason: caminho);
      for (final trecho in sincronizadores) {
        expect(trecho.group(1), isNot(contains('context')), reason: caminho);
      }
    }
    // Regra 587: card do Inicio parado, sem animacao de
    // pressao. O _pressionar antigo saiu junto com o
    // controlador, entao nao ha callback para ler
    // dependencia herdada fora de hora.
    final card = File('lib/card_animacao_elegante.dart').readAsStringSync();
    expect(card, isNot(contains('_pressionar')));
    expect(card, isNot(contains('AnimationController')));
    expect(card, contains('Widget build(BuildContext context) => child;'));
  });
}
