import 'package:estudos_juridicos_flutter/videoaula_artigo.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('consulta junta artigo, lei, tema e videoaula', () {
    final consulta = consultaVideoAulaArtigo(
      leiNome: 'Código Penal',
      siglaLei: 'CP',
      numeroArtigo: 'Art. 4º',
      tituloArtigo: 'Tempo do Crime',
    );

    expect(consulta, 'Art. 4º Código Penal Tempo do Crime videoaula');
  });

  test('selecao deduplica, ranqueia o tema e corta em tres', () {
    const videos = [
      VideoSugeridoArtigo(
        videoId: 'generico',
        titulo: 'Direito Penal para iniciantes',
        duracaoSegundos: 900,
      ),
      VideoSugeridoArtigo(
        videoId: 'tema',
        titulo: 'Art. 4 do Código Penal, Tempo do Crime, videoaula',
        canal: 'Professor de Penal',
        duracaoSegundos: 720,
      ),
      VideoSugeridoArtigo(
        videoId: 'tema',
        titulo: 'Duplicado do mesmo video',
        duracaoSegundos: 720,
      ),
      VideoSugeridoArtigo(
        videoId: 'curto',
        titulo: 'Tempo do crime em 30 segundos',
        duracaoSegundos: 30,
      ),
      VideoSugeridoArtigo(
        videoId: 'outro',
        titulo: 'Tempo do crime e lugar do crime no Direito Penal',
        duracaoSegundos: 600,
      ),
    ];

    final tres = selecionarTresVideosArtigo(
      videos,
      consulta: 'Art. 4º Código Penal Tempo do Crime videoaula',
      numeroArtigo: 'Art. 4º',
      leiNome: 'Código Penal',
      siglaLei: 'CP',
      tituloArtigo: 'Tempo do Crime',
    );

    expect(tres, hasLength(3));
    expect(tres.first.videoId, 'tema');
    expect(tres.map((video) => video.videoId).toSet(), hasLength(3));
  });

  testWidgets('tela mostra tres opcoes para a pessoa escolher', (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        home: TelaVideoAulaArtigo(
          leiNome: 'Código Penal',
          siglaLei: 'CP',
          numeroArtigo: 'Art. 4º',
          tituloArtigo: 'Tempo do Crime',
          buscador: () async => const ResultadoVideoAulaArtigo(
            consulta: 'Art. 4º Código Penal Tempo do Crime videoaula',
            fonte: 'youtube_api',
            videos: [
              VideoSugeridoArtigo(
                videoId: 'video-um',
                titulo: 'Tempo do crime explicado',
                canal: 'Canal Um',
                duracaoSegundos: 600,
              ),
              VideoSugeridoArtigo(
                videoId: 'video-dois',
                titulo: 'Art. 4 do Código Penal em aula completa',
                canal: 'Canal Dois',
                duracaoSegundos: 900,
              ),
              VideoSugeridoArtigo(
                videoId: 'video-tres',
                titulo: 'Teoria da atividade e tempo do crime',
                canal: 'Canal Três',
                duracaoSegundos: 480,
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Videoaula'), findsOneWidget);
    expect(find.text('Tempo do Crime'), findsOneWidget);
    expect(find.text('Busca no YouTube'), findsOneWidget);
    expect(find.text('3 opções'), findsOneWidget);
    expect(find.byKey(const Key('videoaula-artigo-video-um')), findsOneWidget);

    await tester.scrollUntilVisible(
      find.byKey(const Key('videoaula-artigo-video-tres')),
      500,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump();
    expect(
      find.byKey(const Key('videoaula-artigo-video-tres')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
}
