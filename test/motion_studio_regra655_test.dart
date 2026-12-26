import 'dart:io';

import 'package:estudos_juridicos_flutter/motion_studio_estudos.dart';
import 'package:flutter_motion_studio/flutter_motion_studio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

// Regra 655, ordem de Wesley em 2026-12-26: piloto
// flutter_motion_studio 0.5.0 ao pe da letra onde couber,
// LikeButton no favorito do artigo, BookmarkButton no
// marcador do PDF e FlowProgressBar nos progressos, so em
// telas deferred para nao pesar a abertura. Rota com fade do
// pacote fora, pagina do Estudos e solida sem fade.
void main() {
  testWidgets('piloto monta os tres componentes do pacote', (tester) async {
    var favorito = false;
    var salvo = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => Column(children: [
              BotaoFavoritoMotionEstudos(
                favorito: favorito,
                onChanged: (v) => setState(() => favorito = v),
              ),
              BotaoMarcadorMotionEstudos(
                salvo: salvo,
                onChanged: (v) => setState(() => salvo = v),
              ),
              const BarraProgressoMotionEstudos(
                valor: 0.6,
                cor: Color(0xFFE61942),
              ),
            ]),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(LikeButton), findsOneWidget);
    expect(find.byType(BookmarkButton), findsOneWidget);
    expect(find.byType(FlowProgressBar), findsOneWidget);

    await tester.tap(find.byType(LikeButton));
    await tester.pump(const Duration(milliseconds: 100));
    expect(favorito, isTrue);

    await tester.tap(find.byType(BookmarkButton));
    await tester.pump(const Duration(milliseconds: 100));
    expect(salvo, isTrue);
    await tester.pump(const Duration(seconds: 2));
  });

  test('pacote so entra por tela deferred e rota com fade fica fora', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec, contains('flutter_motion_studio: ^0.5.0'));
    final lock = File('pubspec.lock').readAsStringSync();
    expect(lock, contains('flutter_motion_studio:'));
    expect(lock, contains('version: "0.5.0"'));

    final wrapper = File('lib/motion_studio_estudos.dart').readAsStringSync();
    expect(wrapper, contains('LikeButton('));
    expect(wrapper, contains('BookmarkButton('));
    expect(wrapper, contains('FlowProgressBar('));
    expect(wrapper, isNot(contains('SharedAxisRoute(')));

    // So telas deferred importam o piloto, abertura intacta.
    final importadores = Directory('lib')
        .listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .where((f) =>
            f.readAsStringSync().contains("import 'motion_studio_estudos.dart'"))
        .map((f) => f.uri.pathSegments.last)
        .toSet();
    expect(
      importadores,
      {'tela_artigo_aberto.dart', 'aulas_interativas.dart'},
    );
    final rotas = File('lib/rotas_deferred.dart').readAsStringSync();
    expect(rotas, contains("import 'tela_artigo_aberto.dart' deferred"));
    expect(rotas, contains("import 'aulas_interativas.dart' deferred"));
  });
}
