// Trava da regra 705 B, auditoria de performance do
// catalogo global: busca de Pilulas com limite visual de 60
// e termo normalizado uma vez, capitulos da lei aberta
// memoizados com limite de 60, busca de leis em builder com
// contagens em uma passagem e leis pre-normalizadas, fila
// de audioaulas em builder, concluidas de sumulas agrupadas
// uma vez, deputados do Radar filtrados uma vez com nome
// pre-normalizado e imagens do Radar com cacheWidth.
// Teto global de shrinkWrap nao sobe.
import 'dart:io';

import 'package:estudos_juridicos_flutter/pilulas.dart';
import 'package:estudos_juridicos_flutter/radar.dart';
import 'package:estudos_juridicos_flutter/tela_busca_leis.dart'
    show TelaOffline;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

String _fonte(String caminho) => File(caminho).readAsStringSync();

void main() {
  test('pilulas busca limitada, termo uma vez e mapa por id', () {
    final tela = _fonte('lib/pilulas_tela.dart');
    final dados = _fonte('lib/pilulas_dados.dart');
    expect(tela, contains('final termoBusca = normalizarBuscaPilulas(_busca);'));
    expect(tela, contains('leiCasaBuscaPilulasTermos(lei, termosBusca)'));
    expect(tela, contains('alvoBuscaPilulaNormalizado(pilula, area)'));
    expect(tela, contains('pilulasEncontradas.take(_limite)'));
    expect(tela, contains("Key('pilulas-busca-mostrar-mais')"));
    expect(tela, contains('_gradeLista(context, resultados, limite: _limite)'));
    expect(tela, contains('SliverGrid.builder('));
    expect(tela, isNot(contains('shrinkWrap: true')));
    expect(dados, contains('leiPilulasPorId'));
    expect(dados, contains('_alvoBuscaLeiPilulasCache'));
    expect(dados, contains('_alvoBuscaPilulaCache'));
    // Termo nao e mais normalizado dentro da varredura.
    expect(
      tela,
      isNot(contains(').contains(normalizarBuscaPilulas(_busca))')),
    );
  });

  test('pilulas busca por termos e mapa por id funcionam', () {
    final cp = leiPilulasPorId('cp');
    expect(cp, isNotNull);
    expect(cp!.id, 'cp');
    expect(leiPilulasPorId('lei-que-nao-existe'), isNull);
    expect(leiCasaBuscaPilulasTermos(cp, const ['penal']), isTrue);
    expect(leiCasaBuscaPilulasTermos(cp, const ['penal', 'xyz']), isFalse);
    expect(leiCasaBuscaPilulasTermos(cp, const []), isTrue);
    expect(leiCasaBuscaPilulas(cp, 'Código Penal'), isTrue);
    // Alvo pre-normalizado sai do cache, mesma instancia.
    expect(
      identical(alvoBuscaLeiPilulas(cp), alvoBuscaLeiPilulas(cp)),
      isTrue,
    );
  });

  test('capitulos memoizados e limite inicial de 60', () {
    final fonte = _fonte('lib/tela_lei_aberta.dart');
    expect(fonte, contains('_gruposCapitulosMemo'));
    expect(fonte, contains('identical(_gruposCapitulosFonteMemo, fonte)'));
    expect(fonte, contains('static final _reEstruturalCapitulos'));
    expect(fonte, contains('_artigosCapituloLimitados('));
    expect(fonte, contains('final limite = _limiteCapitulosAbertos[chave] ?? 60;'));
    expect(fonte, contains('artigos.take(limite)'));
    expect(fonte, contains('capitulo-mostrar-mais-'));
    // Capitulo aberto nao monta a lista inteira em Column.
    expect(fonte, isNot(contains('for (final (posicao, a)\n                                      in cap.artigos.indexed)')));
  });

  test('busca de leis em builder, contagens uma passagem', () {
    final fonte = _fonte('lib/tela_busca_leis.dart');
    expect(fonte, contains('_buscaLeiPreNormalizadaCache'));
    expect(fonte, contains('_contagensCategoriasNumero'));
    expect(fonte, contains('final listaNumero = ListView.builder('));
    expect(fonte, contains('final listaPalavra = ListView.builder('));
    expect(fonte, isNot(contains('_contagemCategoria(')));
    expect(fonte, isNot(contains('leiCasaBusca(l, _busca)')));
    // Tela offline com o catalogo inteiro em builder.
    final offline = fonte.substring(fonte.indexOf('class TelaOffline'));
    expect(offline, contains('ListView.builder('));
    expect(offline, contains('itemCount: catalogoInicial.length + 1'));
  });

  test('fila de audioaulas em builder com altura maxima', () {
    final fonte = _fonte('lib/audioaulas.dart');
    final fila = fonte.substring(
      fonte.indexOf('void _mostrarFila()'),
      fonte.indexOf('void _detalhesAula'),
    );
    expect(fila, contains('ListView.builder('));
    expect(fila, contains('itemCount: _fila.length'));
    expect(fila, contains('maxHeight: MediaQuery.sizeOf(contexto).height * .82'));
    expect(fila, isNot(contains('shrinkWrap: true')));
  });

  test('sumulas concluidas agrupadas uma vez memoizado', () {
    final fonte = _fonte('lib/sumulas_audio.dart');
    expect(fonte, contains('_agruparConcluidasSumulas('));
    expect(fonte, contains('_concluidasPorCategoriaMemo'));
    expect(
      fonte,
      contains('int _concluidasCategoria(CategoriaSumulasAudio categoria) =>'),
    );
    // Nenhuma varredura de progresso por card restou.
    expect(
      fonte,
      isNot(contains('_categoriaDaChaveSumula(e.key)?.id == categoria.id')),
    );
    expect(
      fonte,
      isNot(
        contains('_categoriaDaChaveSumula(e.key)?.id == widget.categoria.id'),
      ),
    );
  });

  test('radar deputados uma vez e imagens com cacheWidth', () {
    final paineis = _fonte('lib/radar_paineis.dart');
    expect(paineis, contains('_nomesSemAcento'));
    expect(paineis, contains('_filtradosMemo'));
    expect(paineis, contains('final filtrados = _filtrados;'));
    // Nome normalizado so na carga, uma vez por deputado.
    expect('_semAcento(d.nome)'.allMatches(paineis).length, 1);
    expect(paineis, isNot(contains('_filtrados.length')));
    expect(paineis, isNot(contains('_filtrados.take')));
    final radar = _fonte('lib/radar.dart');
    expect(radar, contains('cacheWidth: _larguraCacheImagemRadar(context)'));
    final resenha = _fonte('lib/radar_resenha.dart');
    expect(resenha, contains('cacheWidth: 120'));
    expect(resenha, contains('cacheWidth: 192'));
  });

  test('teto global de shrinkWrap nao sobe', () {
    var total = 0;
    for (final entidade in Directory('lib').listSync(recursive: true)) {
      if (entidade is File && entidade.path.endsWith('.dart')) {
        total += 'shrinkWrap: true'
            .allMatches(entidade.readAsStringSync())
            .length;
      }
    }
    expect(total, lessThanOrEqualTo(42), reason: 'shrinkWrap total: $total');
  });

  testWidgets('offline abre em builder com cabecalho e leis', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: TelaOffline()));
    await tester.pump();
    expect(find.text('Leis salvas no aparelho'), findsOneWidget);
    expect(find.byType(ListView), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('deputados filtra por nome sem acento e limita a 60',
      (tester) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final deputados = <DeputadoRadar>[
      for (var i = 0; i < 513; i++)
        DeputadoRadar(
          id: '$i',
          nome: i == 512 ? 'José Áureo' : 'Deputado Número $i',
          partido: 'PT',
          uf: 'SP',
        ),
    ];
    await tester.pumpWidget(
      MaterialApp(
        home: TelaRadarDeputados(
          carregar: (busca, uf) async => deputados,
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    expect(find.text('Deputado Número 0'), findsOneWidget);
    expect(find.textContaining('Mostrar mais (60 de 513)'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'jose aureo');
    await tester.pump();
    expect(find.text('José Áureo'), findsOneWidget);
    expect(find.textContaining('Mostrar mais'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
