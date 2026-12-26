import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:estudos_juridicos_flutter/dicionario.dart';

String _norm(String s) => s
    .toLowerCase()
    .replaceAll(RegExp(r'[áàâãä]'), 'a')
    .replaceAll(RegExp(r'[éèêë]'), 'e')
    .replaceAll(RegExp(r'[íìîï]'), 'i')
    .replaceAll(RegExp(r'[óòôõö]'), 'o')
    .replaceAll(RegExp(r'[úùûü]'), 'u')
    .replaceAll('ç', 'c');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'dicionario tem 5000 termos por area com latim e narracao existente',
    () async {
      expect(arquivosLotesTermosDicionario, hasLength(20));
      expect(tamanhoLoteTermosDicionario, 250);
      final termos = <TermoDicionario>[];
      for (final arquivo in arquivosLotesTermosDicionario) {
        final raw = await rootBundle.loadString(arquivo);
        final lote = (jsonDecode(raw) as List)
            .cast<Map<String, dynamic>>()
            .map(TermoDicionario.fromJson)
            .toList();
        expect(lote, hasLength(250), reason: arquivo);
        termos.addAll(lote);
      }

      expect(termos, hasLength(5000));
      expect(termos.map((t) => _norm(t.palavra)).toSet(), hasLength(5000));
      expect(
        termos.every(
          (t) =>
              t.significado.length >= 40 &&
              t.exemplo.length >= 40 &&
              !t.significado.contains('—') &&
              !t.exemplo.contains('—'),
        ),
        isTrue,
      );

      final porArea = <String, int>{};
      for (final termo in termos) {
        porArea[termo.categoria] = (porArea[termo.categoria] ?? 0) + 1;
      }
      expect(porArea, {
        'constitucional': 450,
        'civil': 650,
        'penal': 500,
        'processual-civil': 450,
        'processual-penal': 350,
        'trabalhista': 400,
        'tributario': 350,
        'administrativo': 400,
        'empresarial': 350,
        'consumidor': 250,
        'ambiental': 200,
        'previdenciario': 250,
        'eleitoral': 150,
        'internacional': 150,
        'digital': 100,
      });
      expect(termos.where((t) => t.latim).length, greaterThanOrEqualTo(450));
      expect(
        termos.where((t) => t.latim).every((t) => t.traducaoLatim.isNotEmpty),
        isTrue,
      );
      expect(
        termos.where((t) => t.audioUrl.isNotEmpty).length,
        greaterThanOrEqualTo(297),
      );
      expect(
        termos.where((t) => t.popularidade >= 85).length,
        greaterThanOrEqualTo(100),
      );
    },
  );

  testWidgets('dicionario painel azul busca em alta latim e areas', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: TelaDicionario())),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Dicionário Jurídico'), findsOneWidget);
    expect(find.text('Buscar termo'), findsOneWidget);
    // Alternancia infinita repete os itens na fileira: o rotulo
    // pode nascer mais de uma vez na largura da tela.
    expect(find.textContaining('Em alta'), findsWidgets);
    expect(find.textContaining('Todas'), findsWidgets);
    expect(
      find.byKey(const Key('dicionario-alternancia-infinita')),
      findsOneWidget,
    );
    expect(find.byType(CircularProgressIndicator), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  test('ouvir termo se transforma na barra do player sem duplicar', () {
    final dicionario = File('lib/dicionario.dart').readAsStringSync();
    final player = File('lib/player_global.dart').readAsStringSync();
    // O botao vira a propria capsula no mesmo lugar, com animacao.
    expect(dicionario, contains('_OuvirTermoPlayer'));
    expect(dicionario, contains('AnimatedSwitcher'));
    expect(dicionario, contains("ValueKey('dicionario-player-termo')"));
    expect(dicionario, contains('ignorarOcultacaoGlobal: true'));
    expect(dicionario, contains('recuoHorizontal: 0'));
    // Folha aberta esconde a capsula global duplicada, fechou volta.
    expect(dicionario, contains('OcultarMiniplayerEnquantoRotaAtualEstudos'));
    expect(player, contains('miniplayerGlobalOculto'));
    expect(player, contains('!ignorarOcultacaoGlobal'));
  });

  test('dicionario abre leve em lotes depois da transicao', () {
    final dicionario = File('lib/dicionario.dart').readAsStringSync();
    final busca = File('lib/busca_geral_inicio.dart').readAsStringSync();
    final pubspec = File('pubspec.yaml').readAsStringSync();
    // Reserva dividida, nunca o JSON unico de 2,6 MB de volta.
    expect(dicionario, contains('arquivosLotesTermosDicionario'));
    expect(dicionario, contains('tamanhoLoteTermosDicionario = 250'));
    expect(dicionario, isNot(contains('assets/dicionario/termos.json')));
    expect(busca, contains('carregarTermosDicionarioEmLotes()'));
    expect(pubspec, contains('- assets/dicionario/'));
    // Lotes com respiro, cache em memoria e inicio so depois que a
    // transicao da rota termina, com prazo de seguranca.
    expect(dicionario, contains('Future<void>.delayed(Duration.zero)'));
    expect(dicionario, contains('_cacheTermosDicionario'));
    expect(dicionario, contains('AnimationStatus.completed'));
    expect(dicionario, contains('Duration(milliseconds: 520)'));
    // Contagem e filtro guardados, lista em chunk de 24 e cache curto.
    expect(dicionario, contains('_filtradosCache'));
    expect(dicionario, contains('textoBuscaNormalizado'));
    expect(dicionario, contains('static const _pagina = 24'));
    expect(dicionario, contains('ScrollCacheExtent.pixels(180)'));
    expect(dicionario, contains('addAutomaticKeepAlives: false'));
    // Cache antigo inteiro nao volta; banco so depois da entrada e
    // guarda apenas o delta.
    expect(dicionario, contains('_kCacheDelta'));
    expect(dicionario, contains('Duration(milliseconds: 1200)'));
  });
}
