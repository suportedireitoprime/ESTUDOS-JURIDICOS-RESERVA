// Regra 707, print de Wesley em 2027-01-02 da tela do metodo
// Feynman no APP.PRIME: topo com voltar e titulo, hero verde
// escuro, numeros reais, migalhas, Continuar Estudando, secao
// Materias de Resumos com busca, abas de pasta e lista
// numerada, igual nos 6 metodos conceituais so trocando o
// nome do metodo.
import 'dart:io';

import 'package:estudos_juridicos_flutter/resumos.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _bombear(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 350));
  await tester.pump(const Duration(milliseconds: 350));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  const metodos = <(String, String)>[
    ('conceituais', 'Conceitual'),
    ('cornell', 'Cornell'),
    ('feynman', 'Feynman'),
    ('sq3r', 'SQ3R'),
    ('comparativas', 'Comparativas'),
    ('fluxograma', 'Fluxograma'),
  ];

  for (final (metodo, nome) in metodos) {
    testWidgets('regra 707 tela do metodo $metodo igual ao print',
        (tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TelaResumosJuridicos(
              metodoInicial: metodo,
              carregarAreas: () async => const [
                AreaResumo(area: 'Direito Administrativo', total: 185),
                AreaResumo(area: 'Direito Ambiental', total: 32),
              ],
              carregarTemas: (area) async => const [
                TemaResumo(tema: 'Atos Administrativos', total: 12),
              ],
              carregarSubtemas: (area, tema) async => const [],
              carregarMetodologias: (id) async =>
                  const MetodologiasResumo(),
            ),
          ),
        ),
      );
      await _bombear(tester);

      // Topo, hero e selo com o nome do metodo.
      expect(find.byKey(const Key('resumos-voltar-metodo')), findsOneWidget);
      expect(find.text('MÉTODO ${nome.toUpperCase()}'), findsWidgets);
      expect(find.textContaining('RESUMOS'), findsWidgets);
      // Numeros reais do Estudos, soma das areas de teste.
      expect(find.text('RESUMOS'), findsWidgets);
      expect(find.text('217'), findsWidgets);
      expect(find.text('MATÉRIAS'), findsOneWidget);
      expect(find.text('2'), findsWidgets);
      expect(find.text('TEMAS'), findsOneWidget);
      // Migalhas metodo e Materias.
      expect(find.byKey(const Key('resumos-migalha-metodo')), findsOneWidget);
      expect(
          find.byKey(const Key('resumos-migalha-categoria')), findsOneWidget);
      expect(find.text(nome), findsWidgets);
      expect(find.text('Matérias'), findsOneWidget);
      // Continuar Estudando com selo.
      expect(find.byKey(const Key('resumos-continuar')), findsOneWidget);
      expect(find.text('CONTINUAR ESTUDANDO'), findsOneWidget);
      expect(find.text('TÓPICO'), findsOneWidget);
      // Secao, busca e abas de pasta com contagem real.
      expect(find.text('MATÉRIAS DE RESUMOS'), findsOneWidget);
      expect(find.text('Acervo completo de temas e tópicos organizados.'),
          findsOneWidget);
      expect(find.byKey(const Key('resumos-busca-preta-padrao')),
          findsOneWidget);
      expect(find.text('TODAS'), findsOneWidget);
      expect(find.text('217'), findsWidgets);
      expect(find.text('ADMINISTRATIVO'), findsOneWidget);
      expect(find.text('185'), findsWidgets);
      // Lista numerada de materias.
      expect(find.byKey(const Key('resumos-area-direito-administrativo')),
          findsOneWidget);
      expect(find.text('01'), findsOneWidget);
      expect(find.text('Direito Administrativo'), findsWidgets);
      expect(find.text('185 resumos'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('regra 707 aba da materia lista temas e card abre a area',
      (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TelaResumosJuridicos(
            metodoInicial: 'feynman',
            carregarAreas: () async => const [
              AreaResumo(area: 'Direito Administrativo', total: 185),
            ],
            carregarTemas: (area) async => const [
              TemaResumo(tema: 'Atos Administrativos', total: 12),
            ],
            carregarSubtemas: (area, tema) async => const [],
            carregarMetodologias: (id) async => const MetodologiasResumo(),
          ),
        ),
      ),
    );
    await _bombear(tester);
    await tester.ensureVisible(
        find.byKey(const Key('resumos-area-direito-administrativo')));
    await _bombear(tester);
    await tester.tap(
        find.byKey(const Key('resumos-area-direito-administrativo')));
    await _bombear(tester);
    expect(find.byKey(const Key('resumos-tema-atos-administrativos')),
        findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('regra 707 sem shrinkWrap novo e entradas do Inicio por metodo', () {
    final tela = File('lib/resumos_tela.dart').readAsStringSync();
    expect(tela, contains('ListView.builder('));
    expect(tela, contains('_heroMetodo()'));
    expect(tela, contains('_migalhasMetodo()'));
    expect(tela, contains('_abasMateriasMetodo()'));
    expect(tela, isNot(contains('_secaoAreasCarrosselResumos')));
    expect(tela, isNot(contains('_painelAreas')));
    // Entradas do Inicio abrem o metodo tocado, grade de 8 com
    // os 6 conceituais dentro.
    final arquivoSecoes = File('lib/secoes_inicio.dart').existsSync()
        ? 'lib/secoes_inicio.dart'
        : 'lib/explorar.dart';
    final secoes = File(arquivoSecoes).readAsStringSync();
    for (final (metodo, _) in metodos) {
      expect(secoes, contains("'inicio-resumos-metodo-$metodo'"),
          reason: metodo);
    }
    expect(secoes, contains('metodoInicial: metodo'));
  });
}
