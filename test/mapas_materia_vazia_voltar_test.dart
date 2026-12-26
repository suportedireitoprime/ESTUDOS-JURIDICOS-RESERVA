import 'dart:async';
import 'dart:io';

import 'package:estudos_juridicos_flutter/mapas_mentais_prime.dart';
import 'package:estudos_juridicos_flutter/resumos_catalogo_prime.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Regra 609: materia da lista reserva clicada durante o
// carregamento resolve a area real do catalogo, Teoria Geral do
// Direito abre os temas de Teoria E Filosofia Do Direito, voltar
// durante a carga nao trava nem remonta o detalhe.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('regra 609 alias da materia para a area do catalogo', () {
    expect(
      areaCatalogoMapaPrime('Teoria Geral do Direito'),
      'Teoria E Filosofia Do Direito',
    );
    expect(
      areaCatalogoMapaPrime('Direito Internacional'),
      'Direito Internacional Privado',
    );
    expect(areaCatalogoMapaPrime('Direito Penal'), 'Direito Penal');
  });

  test('regra 609 voltar invalida carga e sistema segue a escada', () {
    final tela = File('lib/mapas_mentais_prime_tela.dart').readAsStringSync();
    expect(tela, contains('_geracaoDetalhe++'));
    expect(tela, contains('geracao != _geracaoDetalhe'));
    expect(tela, contains('PopScope('));
    expect(tela, contains('areaCatalogoMapaPrime('));
  });

  testWidgets(
    'regra 609 Teoria Geral clicada carregando abre temas e volta',
    (tester) async {
      SharedPreferences.setMockInitialValues(const {});
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final catalogoPendente = Completer<List<AreaCatalogoPrime>>();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TelaMapasMentaisPrime(
              carregarCatalogo: () => catalogoPendente.future,
              carregarLeis: () async => const [],
              carregarProntos: () async => const [],
              podeGerar: false,
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      final card = find.byKey(
        const Key('mapas-area-carrossel-materia:teoria-geral-do-direito'),
      );
      await tester.dragUntilVisible(
        card,
        find.byType(ListView).first,
        const Offset(-240, 0),
      );
      await tester.tap(card);
      await tester.pump();
      expect(find.text('Teoria Geral do Direito'), findsWidgets);

      catalogoPendente.complete(const [
        AreaCatalogoPrime(
          area: 'Teoria E Filosofia Do Direito',
          total: 2,
          temas: [
            TemaCatalogoPrime(
              tema: 'Fontes do Direito',
              total: 2,
              subtemas: [
                SubtemaCatalogoPrime(id: 'f1', subtema: 'Lei e costume'),
                SubtemaCatalogoPrime(id: 'f2', subtema: 'Jurisprudência'),
              ],
            ),
          ],
        ),
      ]);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('Fontes do Direito'), findsOneWidget);
      expect(find.textContaining('Nenhum tópico'), findsNothing);

      await tester.tap(find.byIcon(Icons.arrow_back).first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('Fontes do Direito'), findsNothing);
      await tester.scrollUntilVisible(
        find.text('Áreas do Direito'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Áreas do Direito'), findsWidgets);
    },
  );
}
