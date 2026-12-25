import 'package:estudos_juridicos_flutter/google_leitura.dart';
import 'package:estudos_juridicos_flutter/videoaulas.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('catalogos APP.PRIME completos', () {
    expect(catalogosVideoaulas.map((c) => c.tabela), [
      'videoaulas_iniciante',
      'videoaulas_areas_direito',
      'videoaulas_oab_primeira_fase',
      'videoaulas_oab_segunda_fase',
    ]);
  });

  test('areas tem capas proprias Penal e Civil', () {
    expect(areasVideoaulas.first.nome, 'Direito Penal');
    expect(areasVideoaulas.first.capa, 'direito-penal.webp');
    expect(areasVideoaulas[1].nome, 'Direito Civil');
    expect(areasVideoaulas[1].capa, 'direito-civil.webp');
    expect(areasVideoaulas.map((a) => a.capa).toSet().length,
        areasVideoaulas.length);
  });

  testWidgets('capa APP.PRIME arredondada sem personagem 2D', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CapaVideoaulasPrime(
            onVoltar: () {},
          ),
        ),
      ),
    );
    expect(find.byKey(const Key('videoaulas-capa-prime')), findsOneWidget);
    // Mesmo tamanho do painel do Início no celular: 250.
    expect(
        tester.getSize(find.byKey(const Key('videoaulas-capa-prime'))).height,
        250);
    expect(find.text('Videoaulas'), findsOneWidget);
    expect(find.text('em Trilhas'), findsOneWidget);
    // Capa igual a de Resumos: sem funções nem pílulas dentro.
    expect(find.text('100 aulas'), findsNothing);
    expect(find.text('2 concluídas'), findsNothing);
    expect(find.text('3 favoritas'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('areas em lista e clique abre tela da area', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(412, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(home: TelaVideoaulas()),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const Key('videoaulas-busca-padrao-inicio')),
        findsOneWidget);
    // Todas, Continuar, Favoritas e Concluídas na mesma linha.
    expect(find.byKey(const Key('videoaulas-filtros-linha')), findsOneWidget);
    // Mesma linha mede o chip inteiro: o rotulo longo encolhe
    // no FittedBox e o topo do texto muda, mas os quatro
    // chips nascem alinhados na mesma faixa.
    final chips = find.descendant(
        of: find.byKey(const Key('videoaulas-filtros-linha')),
        matching: find.byType(ChoiceChip));
    expect(chips, findsNWidgets(4));
    final yChip = tester.getTopLeft(chips.first).dy;
    for (var i = 1; i < 4; i++) {
      expect(tester.getTopLeft(chips.at(i)).dy, closeTo(yChip, 1));
    }
    expect(find.byKey(const Key('videoaulas-areas-lista')), findsOneWidget);
    expect(find.byKey(const Key('videoaulas-areas-grade')), findsNothing);
    final penal = find.byKey(const Key('videoaulas-area-Direito Penal'));
    await tester.ensureVisible(penal);
    await tester.pump();
    await tester.tap(penal);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byKey(const Key('videoaulas-area-tela-Direito Penal')),
        findsOneWidget);
    expect(find.text('Videoaulas da área'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('descricao do YouTube nunca entra, sobre_aula propria manda', () {
    final aula = AulaVideo.fromJson('iniciante', {
      'id': '1',
      'video_id': 'zI_kiwJ2S2Y',
      'titulo': 'O Papel do Intérprete no Direito',
      'descricao':
          'INSCRIÇÕES pelo site https://exemplo.com.br e vídeos exclusivos para membros',
      'sobre_aula':
          'A aula explica por que interpretar é mais do que aplicar a norma.',
      'duracao_segundos': 516,
      'thumbnail': '',
    });
    expect(aula.descricao,
        'A aula explica por que interpretar é mais do que aplicar a norma.');
    expect(aula.descricao, isNot(contains('https://')));
  });

  test('sem sobre_aula limpa gera descricao da aula', () {
    final aula = AulaVideo.fromJson('iniciante', {
      'id': '1',
      'video_id': 'zI_kiwJ2S2Y',
      'titulo': 'O Papel do Intérprete no Direito - Hermenêutica',
      'descricao': 'Adquira o livro pelo site https://exemplo.com.br',
      'sobre_aula': 'Canal: Exemplo | Inclui resumos, mapa mental, flashcards e questões comentadas.',
      'duracao_segundos': 516,
      'thumbnail': '',
    });
    expect(aula.descricao, contains('O Papel do Intérprete no Direito'));
    expect(aula.descricao, contains('conceito'));
    expect(aula.descricao, isNot(contains('https://')));
    expect(aula.descricao, isNot(contains('Adquira')));
  });

  testWidgets(
      'aula toca na mesma pagina sem comentarios nem proxima e avalia com tags',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    PlayerYouTubeInlineEstudos.superficieParaTeste =
        (videoId) => SizedBox(
              key: const Key('videoaulas-player-teste'),
              height: 220,
              child: Text('tocando $videoId'),
            );
    addTearDown(
        () => PlayerYouTubeInlineEstudos.superficieParaTeste = null);
    tester.view.physicalSize = const Size(412, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: TelaVideoaulas()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    final primeira = find.textContaining('O Papel do Intérprete');
    expect(primeira, findsWidgets);
    await tester.ensureVisible(primeira.first);
    await tester.pump();
    await tester.tap(primeira.first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    // Vídeo já tocando na página da aula, sem Assistir e sem margem.
    expect(find.byKey(const Key('videoaulas-player-inline')), findsOneWidget);
    expect(find.byKey(const Key('videoaulas-player-teste')), findsOneWidget);
    expect(find.byKey(const Key('videoaulas-girar-tela')), findsOneWidget);
    expect(find.text('Assistir agora'), findsNothing);
    expect(
        tester.getTopLeft(find.byKey(const Key('videoaulas-player-inline'))).dx,
        0);
    expect(find.text('Sobre esta aula'), findsOneWidget);
    expect(find.byKey(const Key('videoaulas-compartilhar')), findsOneWidget);
    expect(find.byKey(const Key('videoaulas-favoritar')), findsOneWidget);
    expect(find.byKey(const Key('videoaulas-concluir')), findsOneWidget);
    expect(find.byKey(const Key('videoaulas-comentar')), findsNothing);
    final rolagemPlayer = find.ancestor(
      of: find.byKey(const Key('videoaulas-concluir')),
      matching: find.byType(Scrollable),
    );
    await tester.scrollUntilVisible(
        find.byKey(const Key('videoaulas-avaliacao')), 300,
        scrollable: rolagemPlayer);
    // Cinco estrelas sobe o card de tags positivas.
    await tester.tap(find.byKey(const Key('videoaulas-nota-5')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byKey(const Key('videoaulas-card-opiniao')), findsOneWidget);
    expect(find.text('Foi bem explicado'), findsOneWidget);
    expect(find.text('Hierarquia clara'), findsOneWidget);
    await tester.tap(find.text('Foi bem explicado'));
    await tester.pump();
    // Botao Enviar nasce abaixo da dobra do card de tags:
    // rolar ate ele, igual a pessoa, senao o toque cai fora
    // da tela e a opiniao nunca salva.
    await tester.ensureVisible(
        find.byKey(const Key('videoaulas-opiniao-enviar')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.byKey(const Key('videoaulas-opiniao-enviar')));
    for (var i = 0;
        i < 60 && find.text('Opinião registrada').evaluate().isEmpty;
        i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)));
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.text('Opinião registrada'), findsOneWidget);
    // Abaixo de três, feedback com campo para responder.
    await tester.ensureVisible(find.byKey(const Key('videoaulas-nota-2')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('videoaulas-nota-2')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('O que faltou nesta aula?'), findsOneWidget);
    expect(find.byKey(const Key('videoaulas-feedback-campo')), findsOneWidget);
    expect(find.textContaining('Comentários'), findsNothing);
    expect(find.text('Próxima aula'), findsNothing);
    expect(find.byKey(const Key('videoaulas-proxima')), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
