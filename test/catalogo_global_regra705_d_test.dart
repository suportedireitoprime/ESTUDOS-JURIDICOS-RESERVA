import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:estudos_juridicos_flutter/chat_praticar.dart';
import 'package:estudos_juridicos_flutter/feed.dart';
import 'package:estudos_juridicos_flutter/meu_espaco.dart';
import 'package:estudos_juridicos_flutter/notificacoes_central.dart';

String _fonte(String caminho) => File(caminho).readAsStringSync();

int _ocorrencias(String texto, String trecho) =>
    trecho.allMatches(texto).length;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('regra 705 frente D, fonte', () {
    test('busca geral achatada em builder com relevancia precomputada', () {
      final busca = _fonte('lib/busca_geral_inicio.dart');
      expect(busca, contains('class _LinhaBuscaGeral'));
      expect(busca, contains('void _definirResultados('));
      expect(busca, contains('ListView.builder('));
      expect(busca, contains('_ordenarPorRelevancia'));
      expect(busca, contains('static final _posicaoGrupo'));
      // Nenhum comparador chama relevancia nem varre grupos.
      expect(busca, isNot(contains('_ordemGrupos.indexOf')));
      expect(
        RegExp(r'\.\.sort\(\(a, b\) =>\s*_relevancia').hasMatch(busca),
        isFalse,
      );
      // Agrupamento fora do build: o build nao monta o mapa.
      final build = busca.substring(busca.indexOf('Widget build('));
      expect(build, isNot(contains('grupos.putIfAbsent')));
    });

    test('notificacoes com limite visual, cabecalhos e memo', () {
      final central = _fonte('lib/notificacoes_central.dart');
      expect(central, contains('class _LinhaNotificacao'));
      expect(central, contains('void _atualizarMemo()'));
      expect(central, contains('_limiteLinhas'));
      expect(central, contains("Key('notificacoes-mostrar-mais')"));
      expect(central, isNot(contains('final filhos = <Widget>[]')));
      expect(
        _ocorrencias(central, '_itens.where('),
        0,
        reason: 'contagens e visiveis numa passagem memoizada so',
      );
    });

    test('feed em sliver builder, sem IntrinsicHeight, com memo', () {
      final feed = _fonte('lib/feed.dart');
      expect(feed, contains('CustomScrollView('));
      expect(feed, contains('SliverList.builder('));
      expect(feed, contains('void _atualizarMemo(DateTime agora)'));
      expect(feed, contains('_contagensMemo'));
      expect(feed, isNot(contains('IntrinsicHeight(')));
      expect(_ocorrencias(feed, 'doDia.where(area.aceita)'), 1,
          reason: 'contagem uma vez no memo, nao por build');
    });

    test('meu espaco com mapa de leis e listas em builder', () {
      final meu = _fonte('lib/meu_espaco.dart');
      expect(meu, contains('_leiPorChaveContaVacatio'));
      expect(meu, contains('putIfAbsent(lei.tabela.toLowerCase()'));
      expect(meu, contains('putIfAbsent(lei.id.toLowerCase()'));
      expect(meu, contains('putIfAbsent(lei.sigla.toLowerCase()'));
      expect(_ocorrencias(meu, 'ListView.builder('), 1);
      expect(meu, contains('_limiteAtividade'));
      expect(meu, contains('meu-espaco-mostrar-mais'));
      expect(_ocorrencias(meu, 'shrinkWrap: true'), 1,
          reason: 'so a grade fixa de 11 atalhos que ja existia');
      // Resolucao por tabela, id e sigla continua igual.
      expect(leiDoItemContaVacatio('CP_CODIGO_PENAL')?.id, 'cp');
      expect(leiDoItemContaVacatio('cp')?.sigla, 'CP');
      expect(leiDoItemContaVacatio('CP')?.id, 'cp');
      expect(leiDoItemContaVacatio('nao-existe'), isNull);
    });

    test('pessoal organizar com conjunto uma vez e builder nas abas', () {
      final pessoal = _fonte('lib/pessoal.dart');
      expect(pessoal, contains('final adicionadas = _conjuntoAdicionadas();'));
      expect(pessoal, contains('adicionadas.contains(lei.id)'));
      expect(pessoal, isNot(contains('_adicionadas.contains')));
      expect(pessoal, contains('static final _alvoBuscaLei'));
      expect(pessoal, contains('_catalogoMemo'));
      final organizar =
          pessoal.substring(pessoal.indexOf('class _FolhaOrganizarLeisVacatio'));
      expect(_ocorrencias(organizar, 'ListView.builder('), 2);
      expect(organizar, isNot(contains('return ListView(')));
    });

    test('herois de tutoriais e boletins com cacheWidth', () {
      final tutoriais = _fonte('lib/tutoriais.dart');
      final boletins = _fonte('lib/boletins.dart');
      for (final (fonte, chave) in [
        (tutoriais, "Key('tutoriais-capa-hero')"),
        (tutoriais, "Key('tutorial-vade-mecum-capa')"),
        (boletins, "Key('boletins-capa-hero')"),
      ]) {
        final trecho = fonte.substring(fonte.indexOf(chave));
        expect(trecho.substring(0, 600), contains('cacheWidth:'),
            reason: chave);
      }
      // Nenhuma imagem dos dois arquivos sem cacheWidth.
      for (final fonte in [tutoriais, boletins]) {
        expect(_ocorrencias(fonte, 'cacheWidth:'),
            greaterThanOrEqualTo(_ocorrencias(fonte, 'Image.asset(')));
      }
    });

    test('chat praticar pontua uma vez e consulta em paralelo limitado', () {
      final chat = _fonte('lib/chat_praticar.dart');
      expect(chat, contains('List<Map<String, dynamic>> _ordenarPorPontos('));
      expect(chat, contains('Future.wait(['));
      expect(chat, contains('i < 4 && i < tarefas.length'));
      expect(chat, contains('resultados[indice]'));
      // Pontuacao fora de comparador.
      expect(
        RegExp(r'sort\(\(a, b\)[^)]*_pontos').hasMatch(chat),
        isFalse,
      );
      expect(_ocorrencias(chat, 'RegExp('), 8,
          reason: 'padroes criados uma vez no topo do arquivo');
    });

    test('teto global de shrinkWrap nao sobe', () {
      var total = 0;
      for (final arquivo in Directory('lib')
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart'))) {
        total += _ocorrencias(arquivo.readAsStringSync(), 'shrinkWrap: true');
      }
      expect(total, lessThanOrEqualTo(42));
    });
  });

  group('regra 705 frente D, comportamento', () {
    test('tema e termos do chat praticar preservados', () {
      expect(
        temaPraticaChatJuridico('O que é habeas corpus?', ''),
        'habeas corpus',
      );
      expect(
        termosPraticaChatJuridico('princípio da legalidade penal'),
        ['principio', 'legalidade', 'penal'],
      );
    });

    testWidgets('central com 320 itens monta so perto da tela',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final agora = DateTime(2026, 12, 19, 12);
      final itens = [
        for (var i = 0; i < 320; i++)
          ItemNotificacaoEstudos(
            id: 'noticia:$i',
            tipo: 'noticia',
            titulo: 'Notícia número $i',
            subtitulo: 'Resumo $i',
            dataIso: agora.subtract(Duration(minutes: i)).toIso8601String(),
            destinoId: '$i',
            fonteLabel: 'Migalhas',
          ),
      ];
      await tester.pumpWidget(MaterialApp(
        home: TelaCentralNotificacoes(
          agora: agora,
          carregarItens: () async => itens,
        ),
      ));
      for (var i = 0;
          i < 50 && find.text('Notícia número 0').evaluate().isEmpty;
          i++) {
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 50)));
        await tester.pump();
      }
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('HOJE'), findsOneWidget);
      expect(find.text('Notícia número 0'), findsOneWidget);
      expect(find.text('Notícia número 319'), findsNothing);
      final montados = find
          .byWidgetPredicate((w) =>
              w.key is Key &&
              '${w.key}'.contains('notificacao-noticia:'))
          .evaluate()
          .length;
      expect(montados, lessThan(60),
          reason: 'builder monta uma fracao dos 320 cards');
      expect(find.text('Todas · 320'), findsOneWidget);
      final rolagemCentral = tester.state<ScrollableState>(find.descendant(
          of: find.byType(ListView).first,
          matching: find.byType(Scrollable)));
      // A altura estimada muda conforme os cards entram, rola
      // em ciclos ate o fim real da lista limitada.
      for (var i = 0; i < 5; i++) {
        rolagemCentral.position
            .jumpTo(rolagemCentral.position.maxScrollExtent);
        await tester.pump(const Duration(milliseconds: 200));
      }
      expect(find.byKey(const Key('notificacoes-mostrar-mais')),
          findsOneWidget);
      await tester.tap(find.byKey(const Key('notificacoes-mostrar-mais')));
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('Notícia número 40'), findsWidgets);
    });

    testWidgets('feed com 60 noticias monta so perto da tela',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final agora = DateTime.now();
      final noticias = [
        for (var i = 0; i < 60; i++)
          NoticiaFeed(
            id: 'migalhas:$i',
            titulo: 'Manchete jurídica número $i',
            resumo: 'Resumo $i',
            link: 'https://example.com/$i',
            dataPublicacao: agora.subtract(Duration(minutes: i)),
          ),
      ];
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(body: TelaFeed(carregar: () async => noticias)),
      ));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump();
      expect(find.text('Manchete jurídica número 0'), findsOneWidget);
      expect(find.text('Manchete jurídica número 59'), findsNothing);
      final montados = find
          .byWidgetPredicate(
              (w) => w.key is ValueKey && '${w.key}'.contains('feed-item-'))
          .evaluate()
          .length;
      expect(montados, lessThan(30),
          reason: 'sliver builder monta uma fracao das 60 noticias');
      expect(find.text('Todas'), findsWidgets);
    });

    testWidgets('meu espaco com 200 itens monta atividade com limite',
        (tester) async {
      tester.view.physicalSize = const Size(800, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final itens = [
        for (var i = 0; i < 200; i++)
          ItemContaVacatio(
            tipo: TipoItemMeuEspaco.favorito,
            id: 'fav-$i',
            tabela: 'CP_CODIGO_PENAL',
            numeroArtigo: '${i + 1}',
            preview: 'Trecho $i',
            data: DateTime(2026, 12, 19).subtract(Duration(minutes: i)),
          ),
      ];
      await tester.pumpWidget(MaterialApp(
        home: TelaMeuEspacoVacatio(iniciais: itens),
      ));
      await tester.pump();
      expect(find.text('ACESSO RÁPIDO'), findsOneWidget);
      expect(find.text('200 favoritos'), findsOneWidget);
      await tester.drag(
          find.byType(ListView).first, const Offset(0, -1600));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      final montados = find.byType(ListTile).evaluate().length;
      expect(montados, greaterThan(0));
      expect(montados, lessThan(60),
          reason: 'atividade monta uma fracao dos 200 itens');
      final rolagemMeu = tester.state<ScrollableState>(find.descendant(
          of: find.byType(ListView).first,
          matching: find.byType(Scrollable)));
      for (var i = 0; i < 5; i++) {
        rolagemMeu.position.jumpTo(rolagemMeu.position.maxScrollExtent);
        await tester.pump(const Duration(milliseconds: 200));
      }
      expect(find.byKey(const Key('meu-espaco-mostrar-mais')),
          findsOneWidget);
      await tester.tap(find.byKey(const Key('meu-espaco-mostrar-mais')));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(ListTile).evaluate().length, greaterThan(30));
    });
  });
}
