// Trava regra 554: desafio diario com brilho indigo, data
// grande, Ver todos os desafios com calendario e pontuacao,
// carrossel Constituicao e codigos, Estatutos e Sumulas.
import 'dart:io';

import 'package:estudos_juridicos_flutter/licoes_estrutura.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('categoria das trilhas e pontuacao do dia', () {
    TrilhaLicoes t(String slug, String nome, [String tipo = 'lei']) =>
        TrilhaLicoes(slug: slug, nome: nome, tipo: tipo, total: 10);
    expect(categoriaTrilhaLicoes(t('lei:cf', 'Constituição Federal')),
        'constituicao');
    expect(categoriaTrilhaLicoes(t('lei:cp', 'Código Penal')), 'codigos');
    expect(categoriaTrilhaLicoes(t('lei:estatuto-eca', 'ECA')),
        'estatutos');
    expect(
        categoriaTrilhaLicoes(t('sumula:STF', 'Súmulas STF', 'sumula')),
        'sumulas');
    final dia = AtividadeDiaLicoes(
      dia: _dia,
      etapas: 6,
      licoesConcluidas: 1,
    );
    expect(dia.desafioFeito, isTrue);
    expect(dia.pontos, 110);
  });

  testWidgets('desafio com data, ver todos e carrosseis', (tester) async {
    tester.view.physicalSize = const Size(390, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: TelaLicoesEstrutura(
          hojeInicial: DateTime(2026, 12, 23),
          trilhasIniciais: const [
            TrilhaLicoes(
                slug: 'lei:cf',
                nome: 'Constituição Federal',
                tipo: 'lei',
                total: 293),
            TrilhaLicoes(
                slug: 'lei:cp',
                nome: 'Código Penal',
                tipo: 'lei',
                total: 427),
            TrilhaLicoes(
                slug: 'lei:estatuto-eca',
                nome: 'ECA',
                tipo: 'lei',
                total: 328),
            TrilhaLicoes(
                slug: 'sumula:STF',
                nome: 'Súmulas STF',
                tipo: 'sumula',
                total: 800),
          ],
          progressoInicial: const {},
          atividadeInicial: [
            AtividadeDiaLicoes(
                dia: DateTime(2026, 12, 23), etapas: 3),
            AtividadeDiaLicoes(
                dia: DateTime(2026, 12, 22),
                etapas: 6,
                licoesConcluidas: 1),
          ],
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.drag(find.byType(ListView).first, const Offset(0, -650));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const Key('licoes-desafio-data-dia')), findsOneWidget);
    expect(find.text('23'), findsWidgets);
    expect(find.text('Pendente'), findsOneWidget);
    expect(find.byKey(const Key('licoes-carrossel-categorias')),
        findsOneWidget);
    expect(find.byKey(const Key('licoes-deck-codigos')), findsOneWidget);
    await tester.tap(
        find.byKey(const Key('licoes-desafio-ver-todos')));
    // Transicao de pagina padrao dura 450 ms e a tela nova fica
    // fora de cena ate ela terminar: esperar 400 ms, ou um unico
    // quadro de 600 ms, achava zero tela mesmo com a navegacao
    // certa, build 176 erro 4. Quadros seguidos ate assentar.
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byKey(const Key('tela-desafios-licoes')), findsOneWidget);
    expect(find.text('140 pontos'), findsOneWidget);
    expect(find.textContaining('1 desafios feitos'), findsOneWidget);
  });

  test('fonte regra 554 sem negrito forte', () {
    final fonte = File('lib/licoes_estrutura.dart').readAsStringSync();
    for (final trecho in [
      'fundoBrilhoLicoes',
      'licoes-desafio-ver-todos',
      'licoes-carrossel-',
      'Ver todos os desafios',
      'atividadeDiaria',
    ]) {
      expect(fonte, contains(trecho), reason: trecho);
    }
    expect(fonte, isNot(contains('FontWeight.w900')));
    expect(fonte, isNot(contains('FontWeight.w800')));
    expect(fonte, isNot(contains('FontWeight.w700')));
  });
}

final _dia = DateTime(2026, 12, 23);
