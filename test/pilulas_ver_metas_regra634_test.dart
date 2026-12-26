import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:estudos_juridicos_flutter/design_vacatio.dart'
    show
        ItemTituloAudioEstudos,
        ProgressoListaAudioEstudos,
        TitulosCapitulosAudioEstudos,
        corFundoBrancoEstudos;
import 'package:estudos_juridicos_flutter/pilulas.dart'
    show areasPilulas, catalogoLeisPilulas;

/// Trava da regra 634, ordens de Wesley em 2026-12-25 as
/// 17:50 e 17:51: sem botao Estrutura da lei, Ver metas com
/// setinha, respiro do painel, primeiro card na margem
/// esquerda, muito mais metas em escada, Constituicao verde,
/// Administrativo amarelo e branco legivel em todas as cores.
void main() {
  testWidgets('Ver metas com setinha e primeiro card na margem', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var metas = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              children: [
                ProgressoListaAudioEstudos(
                  texto: 'Você ouviu 0 de 10 pílulas',
                  fracao: 0,
                  percentual: 0,
                  cor: const Color(0xFF10B981),
                  rotuloMetas: 'Ver metas',
                  onMetas: () => metas++,
                ),
                TitulosCapitulosAudioEstudos(
                  cor: const Color(0xFF10B981),
                  margemEsquerda: 24,
                  margemDireita: 24,
                  itens: [
                    ItemTituloAudioEstudos(
                      chave: const Key('titulo-card-634'),
                      nome: 'Título I',
                      faixa: 'Arts. 1º a 4',
                      ativo: true,
                      onTap: () {},
                    ),
                    ItemTituloAudioEstudos(
                      nome: 'Título II',
                      faixa: 'Arts. 5º a 17',
                      ativo: false,
                      onTap: () {},
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
    expect(find.text('Ver metas'), findsOneWidget);
    expect(find.byIcon(Icons.chevron_right), findsOneWidget);
    expect(find.text('Estrutura da lei'), findsNothing);
    expect(tester.getRect(find.byKey(const Key('titulo-card-634'))).left, 24);
    await tester.tap(find.text('Ver metas'));
    expect(metas, 1);
    expect(tester.takeException(), isNull);
  });

  test('Constituicao verde, Administrativo amarelo, contraste ok', () {
    final cf = catalogoLeisPilulas.firstWhere((l) => l.id == 'cf88');
    expect(cf.cor, const Color(0xFF10B981));
    for (final id in ['l8112', 'lia', 'nll', 'lpaf']) {
      final lei = catalogoLeisPilulas.firstWhere((l) => l.id == id);
      expect(lei.cor, const Color(0xFFF59E0B), reason: id);
    }
    final constitucional = areasPilulas.firstWhere(
      (a) => a.id == 'constitucional',
    );
    expect(constitucional.cor, const Color(0xFF10B981));
    final administrativo = areasPilulas.firstWhere(
      (a) => a.id == 'administrativo',
    );
    expect(administrativo.cor, const Color(0xFFF59E0B));
    // Fundo com texto branco em 4,5 para 1 ou mais em todas
    // as cores de lei e de area das Pilulas.
    for (final cor in [
      for (final lei in catalogoLeisPilulas) lei.cor,
      for (final area in areasPilulas) area.cor,
    ]) {
      final fundo = corFundoBrancoEstudos(cor);
      final contraste = 1.05 / (fundo.computeLuminance() + 0.05);
      expect(contraste, greaterThanOrEqualTo(4.5), reason: '$cor');
    }
  });

  test('tela sem estrutura, respiro e escada de metas', () {
    final tela = File('lib/pilulas_tela.dart').readAsStringSync();
    expect(tela, contains("rotuloMetas: 'Ver metas'"));
    expect(tela, isNot(contains("rotuloEstrutura: 'Estrutura da lei'")));
    expect(tela, isNot(contains('_abrirFolhaLei')));
    expect(tela, contains('Respiro do painel de cima, regra 634'));
    for (final grupo in [
      'Pílulas escutadas',
      'Minutos escutados',
      'Títulos fechados',
      'Ritmo para zerar',
    ]) {
      expect(tela, contains(grupo), reason: grupo);
    }
    expect(tela, contains('[1, 3, 5, 10, 15, 25, 50, 75, 100]'));
    expect(
      tela,
      contains('[5, 10, 15, 20, 30, 45, 60, 90, 120, 180, 240, 360]'),
    );
    expect(tela, contains('[30, 14, 7, 3]'));
  });
}
