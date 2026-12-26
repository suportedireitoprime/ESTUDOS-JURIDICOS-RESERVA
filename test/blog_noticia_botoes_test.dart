import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

import 'package:estudos_juridicos_flutter/blog.dart';
import 'package:estudos_juridicos_flutter/feed.dart';

/// Regra 609: botao desenhado sobre a capa recebe toque no
/// centro inteiro, nao so na metade que sobra dentro do layout.
/// Wesley clicou fonte, comentario, compartilhar, externo,
/// favorito e abaixar na noticia e nada acontecia.
/// Home do Blog com carrosseis por tipo: o card pode nascer
/// abaixo da dobra e nem ser montado pelo sliver. Rola a tela
/// principal ate o texto aparecer e ficar tocavel, com teto.
Future<void> _rolarAteTexto(WidgetTester tester, String texto) async {
  for (var i = 0; i < 30; i++) {
    final achado = find.textContaining(texto);
    if (achado.evaluate().isNotEmpty) {
      await tester.ensureVisible(achado.first);
      await tester.pump(const Duration(milliseconds: 350));
      final centro = tester.getCenter(achado.first);
      final altura = tester.getSize(find.byType(CustomScrollView)).height;
      if (centro.dy > 0 && centro.dy < altura) return;
    }
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -520));
    await tester.pump(const Duration(milliseconds: 350));
  }
}

void main() {
  testWidgets('noticia botoes da capa funcionam no centro', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final chamadas = <String>[];
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    for (final canal in [
      'dev.fluttercommunity.plus/share',
      'plugins.flutter.io/url_launcher',
    ]) {
      messenger.setMockMethodCallHandler(MethodChannel(canal), (call) async {
        chamadas.add('$canal:${call.method}');
        return true;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(MethodChannel(canal), null),
      );
    }

    final agora = DateTime.now();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TelaFeed(
            carregar: () async => [
              NoticiaFeed(
                id: 'migalhas:1',
                titulo: 'Noticia dos botoes',
                resumo: 'Resumo da noticia dos botoes.',
                categoria: 'STF',
                link: 'https://example.com/noticia',
                dataPublicacao: DateTime(
                  agora.year,
                  agora.month,
                  agora.day,
                  10,
                ),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Noticia dos botoes'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byKey(const Key('feed-folha-noticia')), findsOneWidget);

    // Fonte: abre o ajuste e aumenta e diminui de verdade.
    await tester.tap(find.byIcon(Icons.text_fields));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byIcon(Icons.add), findsOneWidget);
    expect(find.text('17px'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.add));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('19px'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.remove));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('17px'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.text_fields));
    await tester.pump(const Duration(milliseconds: 300));

    // Favorito alterna no centro do coracao.
    await tester.tap(find.byIcon(Icons.favorite_border));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byIcon(Icons.favorite), findsOneWidget);

    // Comentario abre a folha.
    await tester.tap(find.byIcon(Icons.chat_bubble_outline));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Comentários'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.close));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    // Compartilhar e abrir externo chamam o sistema.
    await tester.tap(find.byIcon(Icons.share_outlined));
    await tester.pump(const Duration(milliseconds: 300));
    expect(
      chamadas.any((c) => c.startsWith('dev.fluttercommunity.plus/share')),
      isTrue,
    );
    await tester.tap(find.byIcon(Icons.open_in_new));
    await tester.pump(const Duration(milliseconds: 300));
    expect(
      chamadas.any((c) => c.startsWith('plugins.flutter.io/url_launcher')),
      isTrue,
    );

    // Abaixar fecha a folha.
    await tester.tap(find.byIcon(Icons.keyboard_arrow_down));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byKey(const Key('feed-folha-noticia')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('blog play elevado voltar e abaixar funcionam', (tester) async {
    SharedPreferences.setMockInitialValues({
      'blog_home_cache_v4': jsonEncode([
        {
          'id': 'blog-teste-botoes',
          'titulo': 'Artigo teste dos botoes do Blog',
          'resumo': 'Resumo do artigo teste.',
          'imagem_url': '',
          'categoria': 'Filósofos do Direito',
          'tempo_leitura_min': '8',
          'audio_url': '',
        },
      ]),
    });
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: TelaBlog())),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await _rolarAteTexto(tester, 'Artigo teste dos botoes');
    await tester.tap(find.textContaining('Artigo teste dos botoes').first);
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 120));
    }
    expect(find.byKey(const Key('menu-flutuante-blog')), findsOneWidget);

    // Centro do play elevado: a area de toque integral cobre o
    // icone, tocar nela e tocar no centro do play. Sem audio
    // gravado, o aviso honesto prova que o toque chegou.
    await tester.tap(find.byKey(const Key('area-toque-ouvir-blog')));
    await tester.pump(const Duration(milliseconds: 400));
    expect(
      find.text('A narração gravada deste artigo ainda está sendo gerada.'),
      findsOneWidget,
    );
    // Aviso do play sai da fila antes do proximo toque, senao o
    // aviso do voltar nasce atras dele e nao aparece no pump curto.
    await tester.pump(const Duration(seconds: 5));

    // Voltar na primeira tela avisa em vez de ficar morto.
    await tester.tap(find.byKey(const Key('voltar-tela-blog')));
    await tester.pump(const Duration(milliseconds: 400));
    expect(
      find.text('Você já está na primeira tela do artigo.'),
      findsOneWidget,
    );

    // Abaixar fecha a folha do artigo.
    await tester.tap(find.byKey(const Key('abaixar-folha-blog')));
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 120));
    }
    expect(find.byKey(const Key('menu-flutuante-blog')), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
