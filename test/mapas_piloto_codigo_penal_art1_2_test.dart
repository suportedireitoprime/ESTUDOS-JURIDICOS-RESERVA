import 'dart:convert';
import 'dart:io';


import 'package:flutter/services.dart';

import 'package:estudos_juridicos_flutter/mapa_pdf_export.dart';
import 'package:estudos_juridicos_flutter/mapas_mentais_prime.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'apoio_mapas_piloto.dart';
import 'package:estudos_juridicos_flutter/conteudo_remoto.dart';

/// Codigo Penal na lista de artigos, ordem de Mason em
/// 2026-12-19: numero dos artigos em lista e mapa pronto dos
/// todos os 429 artigos no mesmo estilo versao 2 dos pilotos,
/// 4 formatos por artigo, 1716 visuais, sem narracao.
/// A chave e a mesma que _linhaArtigo monta via chaveMapaPrime.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('chave do piloto casa com a chave da lista de artigos', () {
    const item = ItemMapaPrime(
      key: 'lei:cp',
      label: 'Código Penal',
      categoria: 'codigos',
      slug: 'cp',
    );
    expect(chaveMapaPrime(item, '1', 'artigo'), 'lei:cp#art-1');
    expect(chaveMapaPrime(item, '2', 'artigo'), 'lei:cp#art-2');
    expect(chaveMapaPrime(item, '359-M-A', 'artigo'), 'lei:cp#art-359-m-a');
  });

  test('Vade Mecum reaproveita o mapa e abre direto o principal', () async {
    // Ordem de Mason em 2026-12-19: mapa gerado nos Mapas
    // Mentais aparece em Funcoes do artigo no Vade Mecum e
    // abre direto so o Mapa Mental principal, sem escolha de
    // formato. A chave sai do id da lei e do numero como o
    // Vade mostra, Art. 1º, e casa com a chave do piloto.
    expect(
      chaveMapaArtigoLeiPrime(leiId: 'cp', numeroArtigo: 'Art. 1º'),
      'lei:cp#art-1',
    );
    expect(
      chaveMapaArtigoLeiPrime(leiId: 'cp', numeroArtigo: 'Art. 359-M-A'),
      'lei:cp#art-359-m-a',
    );
    await semearCacheMapasDoDisco(chaves: {'lei:cp#art-1', 'lei:cp#art-4'});
    final principal = await carregarMapaPrincipalArtigoPrime(
      leiId: 'cp',
      numeroArtigo: 'Art. 1º',
    );
    expect(principal, isNotNull);
    expect(principal!.tipo, 'mapa_mental');
    expect(principal.itemKey, 'lei:cp#art-1');
    final art4 = await carregarMapaPrincipalArtigoPrime(
      leiId: 'cp',
      numeroArtigo: 'Art. 4º',
    );
    expect(art4, isNotNull);
    expect(art4!.itemKey, 'lei:cp#art-4');
    final fonteMapas = _fonteComPartes('lib/mapas_mentais_prime.dart');
    expect(fonteMapas, contains('abrirMapaMentalArtigoPrime'));
    expect(
      fonteMapas,
      contains('VisualizadorMapaPrime(visual: visual)'),
    );
    final fonteMain = File('lib/tela_artigo_aberto.dart').readAsStringSync();
    expect(fonteMain, contains("'Mapa Mental'"));
    expect(fonteMain, contains('abrirMapaMentalArtigoPrimeDeferred('));
    expect(fonteMain, contains('leiId: widget.lei.id'));
    expect(fonteMain, contains('numeroArtigo: _artigo.numero'));
    // Abertura direta sem decodificar todos os pilotos nem
    // esperar o banco com mapa embutido, correcao do art. 4.
    expect(fonteMapas, contains('buscarMapasConteudo'));
    expect(fonteMapas, contains('mapas_conteudo/'));
    expect(fonteMapas, contains('_cacheMapaPrincipalArtigoPrime'));
    expect(fonteMapas, isNot(contains('_pilotoReaproveitamentoMapa')));
  });

  test('lista de artigos e leve, com cache e texto sob demanda', () {
    // Correcao de Mason em 2026-12-19: Codigo Penal travava no
    // spinner baixando o texto de todos os artigos. A lista nasce
    // da base embutida com cache, a descricao do artigo voltou
    // para a lista e a reserva do banco traz o texto junto para
    // a descricao nao sumir; o texto de um artigo so continua
    // sendo buscado ao tocar em Gerar.
    final fonte = _fonteComPartes('lib/mapas_mentais_prime.dart');
    expect(
      fonte,
      contains('buscarArtigosLeiRemota'),
    );
    expect(fonte, contains('_cacheArtigosMapaPrime'));
    expect(fonte, contains('artigosMapaPrimeEmCache(item)'));
    expect(fonte, contains('carregarTextoArtigoMapaPrime(artigo.id)'));
  });

  test('CP todos os artigos tem 429 artigos x 4 formatos', () async {
    final prontos = (await carregarMapasPilotoDoDisco())
        .where((v) => v.itemKey.startsWith('lei:cp#art-'))
        .toList();
    expect(prontos, hasLength(1716));
    expect(prontos.map((v) => v.itemKey).toSet(), hasLength(429));
    for (final chave in [
      'lei:cp#art-1',
      'lei:cp#art-2',
      'lei:cp#art-3',
      'lei:cp#art-121',
      'lei:cp#art-155',
      'lei:cp#art-240',
      'lei:cp#art-359-m-a',
      'lei:cp#art-359-m-b',
      'lei:cp#art-361',
    ]) {
      final tipos =
          prontos.where((v) => v.itemKey == chave).map((v) => v.tipo).toSet();
      expect(tipos, {'mapa_mental', 'infografico', 'fluxograma', 'diagrama'});
    }
    for (final visual in prontos) {
      expect(visual.categoria, 'codigos');
      expect(visual.conteudo['personagem'], isNotEmpty);
      expect(visual.conteudo['selo'], isNotEmpty);
      expect(caminhoMapaPrime(visual), startsWith('Código Penal › Art. '));
    }
    final centrais = prontos
        .where((v) => v.tipo == 'mapa_mental')
        .map((v) => v.conteudo['central'])
        .toSet();
    expect(centrais, contains('Anterioridade da Lei\nArt. 1º do CP'));
    expect(centrais, contains('Lei Penal no Tempo\nArt. 2º do CP'));
    expect(centrais, contains('Homicídio simples\nArt. 121 do CP'));
    expect(centrais, contains('Furto\nArt. 155 do CP'));
  });

  test('regra 62 imagem propria e exclusiva por artigo do CP', () async {
    final prontos = (await carregarMapasPilotoDoDisco())
        .where((v) => v.itemKey.startsWith('lei:cp#art-'))
        .toList();
    final porArtigo = <String, String>{};
    for (final visual in prontos) {
      final personagem = visual.conteudo['personagem'] as String;
      final anterior = porArtigo[visual.itemKey];
      if (anterior != null) expect(personagem, anterior);
      porArtigo[visual.itemKey] = personagem;
    }
    expect(porArtigo, hasLength(429));
    expect(porArtigo.values.toSet(), hasLength(429),
        reason: 'nenhum artigo reaproveita personagem de outro');
    final assets = porArtigo.values.map(assetImagemPersonagemMapa).toList();
    expect(assets.whereType<String>(), hasLength(429));
    expect(assets.toSet(), hasLength(429),
        reason: 'nenhum artigo reaproveita arquivo de imagem');
    final assinaturas = <String>{};
    for (final asset in assets.whereType<String>()) {
      final bytes = await File(caminhoDiscoDeUrlR2(asset)).readAsBytes();
      expect(bytes.length, greaterThan(8000), reason: asset);
      var hash = 2166136261;
      for (final byte in bytes) {
        hash = ((hash ^ byte) * 16777619) & 0xffffffff;
      }
      assinaturas.add('${bytes.length}:$hash');
    }
    expect(assinaturas, hasLength(429),
        reason: 'nenhuma imagem repetida com selo trocado');
  });

  test('exportar PDF v2 com caminho, imagem e selo em amostra do lote', () async {
    final prontos = (await carregarMapasPilotoDoDisco())
        .where(
          (v) => const {
            'lei:cp#art-1',
            'lei:cp#art-121',
            'lei:cp#art-155',
            'lei:cp#art-240',
            'lei:cp#art-359-m-a',
            'lei:cp#art-361',
          }.contains(v.itemKey),
        )
        .toList();
    expect(prontos, hasLength(24));
    for (final visual in prontos) {
      final asset = assetImagemPersonagemMapa(
        visual.conteudo['personagem'] as String,
      );
      expect(asset, isNotNull, reason: visual.titulo);
      final imagem = await File(caminhoDiscoDeUrlR2(asset!)).readAsBytes();
      expect(imagem.length, greaterThan(20000), reason: asset);
      final bytes = gerarPdfMapa(
        titulo: visual.titulo,
        formato: formatosMapaPrime[visual.tipo]!.$1,
        rotulo: caminhoMapaPrime(visual),
        conteudo: visual.conteudo,
        fonte: visual.fonte,
        imagemPersonagemJpeg: imagem,
      );
      final texto = latin1.decode(bytes);
      expect(texto.startsWith('%PDF-1.4'), isTrue, reason: visual.tipo);
      expect(texto, contains('/MediaBox [0 0 842 595]'));
      expect(texto, isNot(contains('PDF - versao 2')));
      expect(texto, contains('/Subtype /Image'));
      expect(texto, contains('/Filter /DCTDecode'));
      expect(bytes.length, greaterThan(imagem.length));
    }
  });

  testWidgets('amostra do lote sem overflow e sem player de narracao',
      (tester) async {
    // Piloto em NDJSON com respiro entre lotes usa timer de
    // verdade: runAsync le no relogio real, aguardar no relogio
    // falso trava ate o timeout e contamina o arquivo inteiro.
    final prontos = (await tester.runAsync(carregarMapasPilotoDoDisco))!
        .where(
          (v) =>
              v.tipo == 'mapa_mental' &&
              const {
                'lei:cp#art-3',
                // Art. 7: palavra mais longa do lote,
                // Extraterritorialidade, overflow lateral
                // do print de Mason em 2026-12-19.
                'lei:cp#art-7',
                'lei:cp#art-102',
                'lei:cp#art-121',
                'lei:cp#art-155',
                'lei:cp#art-240',
                // Art. 266: titulo central mais longo do lote.
                'lei:cp#art-266',
                'lei:cp#art-359-m-a',
                'lei:cp#art-361',
              }.contains(v.itemKey),
        )
        .toList();
    expect(prontos, hasLength(9));
    for (final tamanho in const [
      Size(360, 740),
      Size(412, 915),
      Size(834, 1112),
      Size(1366, 768),
    ]) {
      tester.view.physicalSize = tamanho;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      for (final visual in prontos) {
        await tester.pumpWidget(
          MaterialApp(
            builder: (contexto, filho) => MediaQuery(
              data: MediaQuery.of(contexto).copyWith(
                textScaler: const TextScaler.linear(1.3),
                disableAnimations: true,
              ),
              child: filho!,
            ),
            home: VisualizadorMapaPrime(visual: visual),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(tester.takeException(), isNull,
            reason: '${visual.titulo} ${visual.tipo} em $tamanho');
        // Folha nunca mais larga que a tela, nem cortando o
        // selo a esquerda com overflow a direita.
        expect(
          tester.getSize(find.byKey(const Key('folha-mapa-pdf-v2'))).width,
          tamanho.width,
          reason: 'folha ${visual.titulo} em $tamanho',
        );
        // Rotulo no cabecalho do visualizador e selo do formato
        // dentro da folha: os dois de proposito.
        expect(find.text('MAPA MENTAL'), findsNWidgets(2));
        expect(
          find.byKey(const Key('player-narracao-mapa')),
          findsNothing,
          reason: 'sem narracao por enquanto: ${visual.titulo}',
        );
      }
    }
  });

  testWidgets('imagem gerada nos arts. 1 e 2 no mapa mental', (tester) async {
    final prontos = (await tester.runAsync(carregarMapasPilotoDoDisco))!
        .where(
          (v) => const {'lei:cp#art-1', 'lei:cp#art-2'}.contains(v.itemKey),
        )
        .where((v) => v.tipo == 'mapa_mental')
        .toList();
    expect(prontos, hasLength(2));
    const descricoes = <String>[
      'pessoa protegida por escudo ao lado de livro da lei',
      'pessoa caminhando na linha do tempo com calendarios',
    ];
    for (var i = 0; i < prontos.length; i++) {
      await tester.pumpWidget(
        MaterialApp(
          builder: (contexto, filho) => MediaQuery(
            data: MediaQuery.of(contexto).copyWith(disableAnimations: true),
            child: filho!,
          ),
          home: VisualizadorMapaPrime(visual: prontos[i]),
        ),
      );
      await tester.pump();
      expect(
        find.bySemanticsLabel(RegExp(RegExp.escape(descricoes[i]))),
        findsOneWidget,
        reason: prontos[i].titulo,
      );
      final imagens = tester
          .widgetList<ImagemConteudoRemoto>(find.byType(ImagemConteudoRemoto))
          .toList();
      expect(imagens, hasLength(1), reason: prontos[i].titulo);
      expect(
        imagens.single.url,
        assetImagemPersonagemMapa(
          prontos[i].conteudo['personagem'] as String,
        ),
      );
    }
  });

  testWidgets('infografico sem zero e fluxograma sem chave duplicada',
      (tester) async {
    // Erros de Mason em 2026-12-19 no Art. 12: cartao
    // Paragrafos 0 e Incisos 0 sem sentido e tela vermelha
    // Duplicate keys found no fluxograma, Entrada e Decisao 1
    // dividindo a mesma GlobalKey no passo zero.
    final prontos = (await tester.runAsync(carregarMapasPilotoDoDisco))!
        .where((v) => v.itemKey == 'lei:cp#art-12')
        .toList();
    final infografico = prontos.singleWhere((v) => v.tipo == 'infografico');
    final cards = (infografico.conteudo['cards'] as List)
        .cast<Map<String, dynamic>>();
    expect(cards, hasLength(4));
    expect(
      cards.where((c) => cartaoInfograficoZeroMapaPrime(c)),
      isEmpty,
      reason: 'nenhum cartao de contagem zero no lote',
    );
    // Dado antigo vindo do banco tambem nao mostra zero.
    final antigo = infografico.copiarConteudo({
      ...infografico.conteudo,
      'cards': [
        ...cards,
        {
          'destaque': '0',
          'titulo': 'Parágrafos',
          'texto': 'Desdobramentos que detalham a regra.',
        },
        {
          'destaque': '0',
          'titulo': 'Incisos',
          'texto': 'Hipóteses listadas no artigo.',
        },
      ],
    });
    final linhas = linhasPdfMapa(
      titulo: antigo.titulo,
      formato: 'Infográfico',
      rotulo: caminhoMapaPrime(antigo),
      conteudo: antigo.conteudo,
      fonte: antigo.fonte,
    ).map((l) => l.$1).join('\n');
    expect(linhas, isNot(contains('0 - Parágrafos')));
    expect(linhas, isNot(contains('0 - Incisos')));
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    for (final visual in [
      antigo,
      prontos.singleWhere((v) => v.tipo == 'fluxograma'),
    ]) {
      await tester.pumpWidget(
        MaterialApp(
          builder: (contexto, filho) => MediaQuery(
            data: MediaQuery.of(contexto).copyWith(disableAnimations: true),
            child: filho!,
          ),
          home: VisualizadorMapaPrime(visual: visual),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull, reason: visual.tipo);
      expect(find.text('0'), findsNothing, reason: visual.tipo);
    }
    expect(find.text('ENTRADA'), findsWidgets);
  });
}

// Fonte com as parts: a biblioteca foi dividida em arquivos
// part nas regras 640 a 657, a trava le a biblioteca inteira.
String _fonteComPartes(String caminho) {
  final fonte = File(caminho).readAsStringSync();
  final pasta = caminho.substring(0, caminho.lastIndexOf('/') + 1);
  final partes = RegExp(r"^part '([^']+)';", multiLine: true)
      .allMatches(fonte)
      .map((m) => File('$pasta${m.group(1)}').readAsStringSync());
  return [fonte, ...partes].join('\n');
}
