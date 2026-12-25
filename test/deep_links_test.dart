import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:estudos_juridicos_flutter/deep_links.dart';
import 'package:estudos_juridicos_flutter/feed_desktop.dart' show PostResumidoFeed;
import 'package:estudos_juridicos_flutter/deep_links_telas.dart';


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
  group('analisarDeepLinkVacatio igual ao nativeDeepLinks real', () {
    test('/ir/lei com artigo resolve para legislacao com artigo', () {
      final rota =
          analisarDeepLinkVacatio('https://vacatio.com.br/ir/lei/cf88/art-5');
      expect(rota?.tipo, TipoRotaVacatio.lei);
      expect(rota?.slug, 'cf88');
      expect(rota?.artigo, '5');
      expect(rota?.caminhoInterno, '/legislacao/cf88?artigo=5');
    });

    test('esquema vacatio e br.com.vacatio.app', () {
      expect(
          analisarDeepLinkVacatio('vacatio://lei/cp/art-121')?.artigo, '121');
      expect(analisarDeepLinkVacatio('br.com.vacatio.app://noticia/abc')?.tipo,
          TipoRotaVacatio.noticia);
      expect(analisarDeepLinkVacatio('vacatio://radar/pl/99')?.caminhoInterno,
          '/radar/pl/99');
      expect(
          analisarDeepLinkVacatio('vacatio://radar/deputado/7')?.caminhoInterno,
          '/radar/deputado/7');
    });

    test('oauth auth-callback nao duplica, devolve null', () {
      expect(
          analisarDeepLinkVacatio(
              'br.com.vacatio.flutter://auth-callback?code=x'),
          isNull);
      expect(analisarDeepLinkVacatio('https://outro.com/ir/lei/cp'), isNull);
      expect(analisarDeepLinkVacatio(''), isNull);
      expect(analisarDeepLinkVacatio(null), isNull);
    });

    test('rotas pedidas: desktop-link, boletins, feed, reset', () {
      final desktop =
          analisarDeepLinkVacatio('https://vacatio.com.br/desktop-link/tok1');
      expect(desktop?.tipo, TipoRotaVacatio.desktopLink);
      expect(desktop?.token, 'tok1');
      expect(desktop?.publica, isTrue);

      expect(analisarDeepLinkVacatio('/boletins/42')?.tipo,
          TipoRotaVacatio.boletins);
      expect(analisarDeepLinkVacatio('/boletins/42')?.id, '42');
      expect(analisarDeepLinkVacatio('/boletins-noticias/43')?.tipo,
          TipoRotaVacatio.boletinsNoticias);
      expect(analisarDeepLinkVacatio('/boletins-noticias')?.id, isNull);

      expect(analisarDeepLinkVacatio('/feed/posts')?.tipo,
          TipoRotaVacatio.feedPosts);
      final post = analisarDeepLinkVacatio('/feed/post/filosofos-1');
      expect(post?.tipo, TipoRotaVacatio.feedPost);
      expect(post?.id, 'filosofos-1');
      expect(analisarDeepLinkVacatio('/feed')?.tipo, TipoRotaVacatio.feed);

      final reset = analisarDeepLinkVacatio(
          'https://vacatio.com.br/reset-password?code=abc');
      expect(reset?.tipo, TipoRotaVacatio.resetPassword);
      expect(reset?.parametros['code'], 'abc');
      final resetHash = analisarDeepLinkVacatio(
          '/reset-password#type=recovery&access_token=xyz');
      expect(resetHash?.parametros['type'], 'recovery');
      expect(resetHash?.parametros['access_token'], 'xyz');
    });

    test('smart links do real: noticia, livro, dicionario, chat', () {
      expect(analisarDeepLinkVacatio('/ir/noticia/9')?.caminhoInterno,
          '/noticias?id=9');
      expect(analisarDeepLinkVacatio('/ir/livro/42')?.caminhoInterno,
          '/biblioteca?livro=42');
      expect(analisarDeepLinkVacatio('/ir/dicionario/habeas')?.caminhoInterno,
          '/dicionario?termo=habeas');
      expect(analisarDeepLinkVacatio('/ir/evelyn')?.caminhoInterno,
          '/chat-juridico');
      expect(
          analisarDeepLinkVacatio('/ir/radar')?.caminhoInterno, '/radar-360');
      expect(analisarDeepLinkVacatio('/ir')?.caminhoInterno, '/');
    });

    test('sem Aprender e sem Legislacao Estadual', () {
      for (final url in [
        '/aprender',
        '/aprender/questoes',
        '/ir/aprender/abc',
        '/legislacao-estadual',
        '/legislacao-estadual/sp/lei/x',
        'vacatio://shortcut/aprender',
      ]) {
        final rota = analisarDeepLinkVacatio(url);
        expect(rota?.tipo, TipoRotaVacatio.inicio, reason: url);
        expect(rota?.caminhoInterno, '/', reason: url);
      }
      expect(urlSmartLinkVacatio('aprender', id: '1'),
          'https://vacatio.com.br/ir');
    });

    test('builders de smart link iguais ao real', () {
      expect(urlArtigoCompartilhavelVacatio('cf88', '5'),
          'https://vacatio.com.br/ir/lei/cf88/art-5');
      expect(urlSmartLinkVacatio('lei', slug: 'cp'),
          'https://vacatio.com.br/ir/lei/cp');
      expect(urlSmartLinkVacatio('noticia', id: '9'),
          'https://vacatio.com.br/ir/noticia/9');
      expect(urlSmartLinkVacatio('radar/pl'),
          'https://vacatio.com.br/ir/radar-360');
    });
  });

  group('destinoPushVacatio pelo deep_link', () {
    test('deep_link do cronograma navega dentro', () {
      expect(destinoPushVacatio({'deep_link': '/radar-360'})?.tipo,
          TipoRotaVacatio.radar);
      expect(destinoPushVacatio({'deep_link': '/noticias'})?.tipo,
          TipoRotaVacatio.noticia);
      expect(
          destinoPushVacatio({'deep_link': '/'})?.tipo, TipoRotaVacatio.inicio);
      expect(destinoPushVacatio({'deep_link': '/boletins/7'})?.id, '7');
    });

    test('url do send-push, externa e do vacatio', () {
      expect(destinoPushVacatio({'url': '/feed/posts'})?.tipo,
          TipoRotaVacatio.feedPosts);
      final externa = destinoPushVacatio({'url': 'https://exemplo.com/promo'});
      expect(externa?.tipo, TipoRotaVacatio.externa);
      expect(externa?.urlExterna, 'https://exemplo.com/promo');
      expect(
          destinoPushVacatio(
              {'url': 'https://vacatio.com.br/ir/lei/cdc/art-19'})?.slug,
          'cdc');
      expect(destinoPushVacatio({'campaign_id': '1'}), isNull);
    });

    test('deep_link tem prioridade sobre url', () {
      final rota = destinoPushVacatio(
          {'deep_link': '/boletins-noticias/3', 'url': '/feed'});
      expect(rota?.tipo, TipoRotaVacatio.boletinsNoticias);
    });
  });

  group('EntregaDeepLinkVacatio', () {
    tearDown(EntregaDeepLinkVacatio.limpar);

    test('guarda antes do login e entrega ao registrar', () async {
      EntregaDeepLinkVacatio.entregar(analisarDeepLinkVacatio('/boletins/9')!);
      RotaDeepLinkVacatio? recebida;
      EntregaDeepLinkVacatio.registrar((r) => recebida = r);
      await Future<void>.delayed(Duration.zero);
      expect(recebida?.id, '9');
    });
  });

  group('TelaDesktopLinkVacatio igual ao DesktopLinkConfirm', () {
    Widget montar(Widget tela) => MaterialApp(home: tela);

    testWidgets('token pendente mostra confirmar e libera', (tester) async {
      var confirmou = false;
      await tester.pumpWidget(montar(TelaDesktopLinkVacatio(
        token: 'tok',
        temSessao: () => true,
        consultar: (_) async => {'status': 'pending'},
        confirmar: (_) async {
          confirmou = true;
          return {'status': 'claimed'};
        },
      )));
      await tester.pump();
      expect(find.text('Login no computador'), findsOneWidget);
      expect(find.text('Liberar login no computador?'), findsOneWidget);
      await tester.tap(find.text('Confirmar login'));
      await tester.pump();
      expect(confirmou, isTrue);
      expect(find.text('Pronto!'), findsOneWidget);
    });

    testWidgets('sem login pede entrar na conta', (tester) async {
      await tester.pumpWidget(montar(TelaDesktopLinkVacatio(
        token: 'tok',
        temSessao: () => false,
        consultar: (_) async => {'status': 'pending'},
      )));
      await tester.pump();
      expect(find.text('Entre na sua conta'), findsOneWidget);
      expect(find.text('Fazer login'), findsOneWidget);
    });

    testWidgets('token expirado mostra codigo expirado', (tester) async {
      await tester.pumpWidget(montar(TelaDesktopLinkVacatio(
        token: 'tok',
        temSessao: () => true,
        consultar: (_) async => {'status': 'expired'},
      )));
      await tester.pump();
      expect(find.text('Código expirado'), findsOneWidget);
    });
  });

  group('TelaResetSenhaDeepLinkVacatio', () {
    testWidgets('link de recuperacao mostra nova senha', (tester) async {
      await tester.pumpWidget(MaterialApp(
        home: TelaResetSenhaDeepLinkVacatio(
          parametros: const {'code': 'abc'},
          prepararSessao: (_) async => true,
          onConcluido: () {},
        ),
      ));
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));
      expect(find.text('Nova Senha'), findsOneWidget);
      expect(find.text('Atualizar Senha'), findsOneWidget);
    });

    testWidgets('link invalido mostra aviso igual ao real', (tester) async {
      await tester.pumpWidget(MaterialApp(
        home: TelaResetSenhaDeepLinkVacatio(
          parametros: const {},
          prepararSessao: (_) async => false,
          onConcluido: () {},
        ),
      ));
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));
      expect(find.text('Link inválido ou expirado.'), findsOneWidget);
      expect(find.text('Voltar ao login'), findsOneWidget);
    });
  });

  group('TelaPostsResumidosVacatio igual ao FeedPosts mobile', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    const posts = [
      PostResumidoFeed(
          id: 'p1', titulo: 'Platão', subtitulo: 'A República', capaUrl: ''),
      PostResumidoFeed(id: 'p2', titulo: 'Aristóteles', capaUrl: ''),
    ];

    testWidgets('lista posts com visto e nao visto', (tester) async {
      await tester.pumpWidget(MaterialApp(
        home: TelaPostsResumidosVacatio(carregarPosts: () async => posts),
      ));
      await tester.pump();
      await tester.pump();
      expect(find.text('POSTS RESUMIDOS'), findsOneWidget);
      expect(find.text('2 conteúdos disponíveis'), findsOneWidget);
      expect(find.text('Platão'), findsOneWidget);
      expect(find.text('Não visto'), findsNWidgets(2));
    });

    testWidgets('/feed/post/:id abre o post direto', (tester) async {
      await tester.pumpWidget(MaterialApp(
        home: TelaPostsResumidosVacatio(
          postIdInicial: 'p2',
          carregarPosts: () async => posts,
        ),
      ));
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      await _esperarDeferred(tester, find.byIcon(Icons.close));
      // Visualizador aberto por cima da lista.
      expect(find.byIcon(Icons.close), findsOneWidget);
    });
  });
}
