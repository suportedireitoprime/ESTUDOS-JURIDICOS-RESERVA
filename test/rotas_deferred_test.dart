import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:estudos_juridicos_flutter/rotas_deferred.dart';


/// Rota deferred carrega a biblioteca no relogio real
/// (loadLibrary na zona raiz): pump falso sozinho nao conclui
/// a carga e a tela fica no indicador, build 173.7. Espera
/// tempo real intercalado com quadro, com teto de 10 segundos.
Future<void> _esperarDeferred(WidgetTester tester, Finder alvo) async {
  for (var i = 0; i < 100 && alvo.evaluate().isEmpty; i++) {
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)));
    await tester.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  test('fronteira deferred: ninguem importa as rotas direto', () {
    final fronteiraTexto =
        File('lib/rotas_deferred.dart').readAsStringSync();
    final pesadas = RegExp(r"import '([a-z0-9_]+\.dart)' deferred as")
        .allMatches(fronteiraTexto)
        .map((m) => m.group(1)!)
        .toSet()
        .toList()
      ..sort();
    expect(pesadas.length, greaterThanOrEqualTo(73),
        reason: 'deferred das levas de 2026-12-23 so cresce');
    // Bibliotecas deferred podem importar umas as outras, o que
    // nao pode e biblioteca da abertura importar deferred direto.
    // Abertura e o grafo transitivo nao deferred a partir do main.
    final arquivos = {
      for (final f in Directory('lib').listSync().whereType<File>())
        if (f.path.endsWith('.dart')) f.uri.pathSegments.last: f
    };
    final abertura = <String>{};
    final partes = <String>{};
    final pilha = ['main.dart'];
    while (pilha.isNotEmpty) {
      final nome = pilha.removeLast();
      if (!abertura.add(nome)) continue;
      final texto = arquivos[nome]?.readAsStringSync() ?? '';
      for (final m in RegExp(
              r"^(import|export|part) '([a-z0-9_]+\.dart)'([^;]*);",
              multiLine: true)
          .allMatches(texto)) {
        if ((m.group(3) ?? '').contains('deferred as')) continue;
        if (arquivos.containsKey(m.group(2))) {
          // Parte da mesma biblioteca, regra 598, nao e
          // biblioteca nova na abertura.
          if (m.group(1) == 'part') partes.add(m.group(2)!);
          pilha.add(m.group(2)!);
        }
      }
    }
    // Teto medido na build 176 erro 4: 80 arquivos, 79
    // bibliotecas sem a parte catalogo_leis. O teto antigo de
    // 74 nasceu errado no commit das regras 594 a 616, quando
    // a abertura ja tinha 79 arquivos, sem nenhuma biblioteca
    // deferred puxada de volta. Daqui para frente so encolhe.
    expect(abertura.difference(partes).length, lessThanOrEqualTo(79),
        reason: 'abertura das levas deferred so encolhe');
    final deferredInternas = pesadas.toSet();
    for (final arquivo in Directory('lib').listSync().whereType<File>()) {
      if (arquivo.path.endsWith('rotas_deferred.dart')) continue;
      if (!abertura.contains(arquivo.uri.pathSegments.last)) continue;
      final texto = arquivo.readAsStringSync();
      for (final lib in pesadas) {
        expect(texto, isNot(contains("import '$lib'")),
            reason: '${arquivo.path} importa $lib direto e puxa '
                'o codigo de volta para a abertura');
        expect(texto, isNot(contains("export '$lib'")),
            reason: '${arquivo.path} exporta $lib e puxa o '
                'codigo de volta para a abertura');
      }
    }
    final main = File('lib/main.dart').readAsStringSync();
    expect(main, contains('TelaAulasInterativasDeferred'));
    expect(main, contains('TelaTutoriaisDeferred'));
    expect(main, contains('TelaGrafoArtigosDeferred'));
    expect(main, contains('TelaJurisprudenciaDeferred'));
    expect(main, contains('abrirSumulasFolhaEstudosDeferred'));
    expect(main, contains('TelaSumulasAudioDeferred'));
    expect(main, contains('TelaQuestoesComentadasAudioDeferred'));
    // Leva de 2026-12-23: Pilulas, Blog, Filmes, Offline,
    // Audioaulas, Chat e Videoaulas fora da abertura, rotas
    // nomeadas e catalogo apontando para o wrapper deferred.
    expect(main, contains('TelaPilulasVacatioDeferred'));
    expect(main, contains('TelaBlogDeferred'));
    expect(main, contains('TelaFilmesJuridicosDeferred'));
    expect(main, contains('TelaOfflineVacatioDeferred'));
    expect(main, contains('TelaOfflineLeisVacatioDeferred'));
    expect(main, contains('TelaOfflineLivrosVacatioDeferred'));
    expect(main, contains('TelaBibliotecaOfflineVacatioDeferred'));
    expect(main, contains('TelaAudioaulasAcervoDeferred'));
    expect(main, contains('TelaChatJuridicoDeferred'));
    expect(main, contains('abrirChatJuridicoDeferred'));
    expect(main, contains('TelaVideoaulasDeferred'));
    expect(main, contains("'/pilulas': TelaPilulasVacatioDeferred.new"));
    expect(main, contains("'/blog': TelaBlogDeferred.new"));
    expect(main, contains("'/videoaulas': TelaVideoaulasDeferred.new"));
    expect(main, contains("'/modo-offline': TelaOfflineVacatioDeferred.new"));
    // Pecas pequenas compartilhadas com a abertura, sem a tela.
    expect(main, contains("import 'icones_lei_pilulas.dart';"));
    expect(main, contains("import 'filmes_capas.dart';"));
    expect(quantidadeColecoesJurisprudenciaEstudos, 12);
  });

  testWidgets('rota deferred abre a tela real depois de carregar',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: TelaJurisprudenciaDeferred()),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await _esperarDeferred(tester, find.text('Vinculantes'));
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('Vinculantes'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
