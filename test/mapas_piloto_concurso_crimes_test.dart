import 'dart:io';
import 'dart:convert';

import 'package:flutter/services.dart';

import 'package:estudos_juridicos_flutter/mapa_pdf_export.dart';
import 'package:estudos_juridicos_flutter/mapas_mentais_prime.dart';
import 'package:estudos_juridicos_flutter/resumos_catalogo_prime.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'apoio_mapas_piloto.dart';

/// Capitulos igualzinho ao sumario do PDF original
/// biblioteca/estudos/direito-penal/19-concurso-de-crimes.pdf.
/// Titulo de artigo no lugar do titulo do capitulo e erro ja
/// corrigido por ordem de Mason em 2026-12-19, nao volta.
const capitulosPdfConcursoCrimes = <String>[
  '1. Noções Introdutórias',
  '2. Concurso Material',
  '3. Concurso Formal',
  '4. Continuidade Delitiva ou Crime Continuado',
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // Trava do print de 2026-12-19: circulo roxo ja numera a linha,
  // entao o titulo exibido nao repete a enumeracao em nenhum tema.
  // O dado original continua completo para chave e busca.
  test('titulo do subtema exibido sem numero duplicado', () {
    expect(
      tituloSubtemaMapaSemNumero('1. Noções Introdutórias'),
      'Noções Introdutórias',
    );
    expect(tituloSubtemaMapaSemNumero('01. Introducao'), 'Introducao');
    expect(tituloSubtemaMapaSemNumero('12) Peculato'), 'Peculato');
    expect(tituloSubtemaMapaSemNumero('Art. 69 do CP'), 'Art. 69 do CP');
    expect(
      tituloSubtemaMapaSemNumero('2024. Marco temporal'),
      '2024. Marco temporal',
    );
  });

  test('caminho do mapa com setinha materia tema capitulo', () async {
    final prontos = await carregarMapasPilotoDoDisco();
    final visual = prontos.firstWhere(
      (v) => v.tipo == 'fluxograma' && v.titulo == '2. Concurso Material',
    );
    expect(
      caminhoMapaPrime(visual),
      'Direito Penal › Concurso de Crimes › 2. Concurso Material',
    );
  });

  test('formatos so os 4 v2, descricao de uso em uma linha', () {
    expect(formatosMapaPrime.keys, [
      'mapa_mental',
      'infografico',
      'fluxograma',
      'diagrama',
    ]);
    for (final formato in formatosMapaPrime.values) {
      expect(formato.$2, startsWith('Para '));
      expect(formato.$2, isNot(contains('Pronto')));
      expect(formato.$2.length, lessThan(52));
    }
  });

  test('catalogo mostra os capitulos do PDF, sem titulo de artigo', () async {
    final catalogo = await carregarCatalogoResumosPrime();
    final tema = temaCatalogoPrime(
      catalogo,
      'Direito Penal',
      'Concurso de Crimes',
    );
    expect(tema, isNotNull);
    expect(
      tema!.subtemas.map((s) => s.subtema).toList(),
      capitulosPdfConcursoCrimes,
    );
    for (final subtema in tema.subtemas) {
      expect(subtema.subtema, isNot(contains('ART.')));
      expect(subtema.subtema, isNot(contains('ARTS.')));
      expect(subtema.id, startsWith('direito-penal_concurso-de-crimes_cap'));
    }
  });

  test(
    'piloto Concurso de Crimes tem 4 capitulos x 4 formatos prontos',
    () async {
      final prontos = (await carregarMapasPilotoDoDisco())
          .where((v) => v.itemKey.contains('tema-concurso-de-crimes-'))
          .toList();
      expect(prontos, hasLength(16));
      final chaves = prontos.map((v) => v.itemKey).toSet();
      expect(chaves, hasLength(4));
      for (final chave in chaves) {
        expect(
          chave,
          startsWith('materia:direito-penal#tema-concurso-de-crimes-'),
        );
        expect(chave, isNot(contains('arts-69')));
        final tipos = prontos
            .where((v) => v.itemKey == chave)
            .map((v) => v.tipo)
            .toSet();
        expect(tipos, {
          'mapa_mental',
          'infografico',
          'fluxograma',
          'diagrama',
        }, reason: 'capitulo $chave com os 4 formatos v2, sem botao Gerar');
      }
      for (final visual in prontos) {
        expect(capitulosPdfConcursoCrimes, contains(visual.titulo));
        expect(visual.conteudo, isNotEmpty);
        expect(visual.fonte, contains('19. Concurso de Crimes'));
      }
      final mapaCap2 = prontos.firstWhere(
        (v) => v.tipo == 'mapa_mental' && v.titulo == '2. Concurso Material',
      );
      final ramos = (mapaCap2.conteudo['ramos'] as List)
          .map((r) => (r as Map)['titulo'])
          .toList();
      expect(
        ramos,
        containsAll(<String>[
          'O que é?',
          'Consequências jurídicas',
          'Concurso material benéfico e pena de multa',
          'Quadro sinóptico das modalidades',
        ]),
      );
    },
  );

  test('chave do piloto casa com a chave que a tela monta', () {
    const item = ItemMapaPrime(
      key: 'materia:direito-penal',
      label: 'Direito Penal',
      categoria: 'materias',
      area: 'Direito Penal',
    );
    expect(
      chaveMapaPrime(
        item,
        'Concurso de Crimes 1. Noções Introdutórias',
        'tema',
      ),
      'materia:direito-penal#tema-concurso-de-crimes-1-nocoes-introdutorias',
    );
    expect(
      chaveMapaPrime(
        item,
        'Concurso de Crimes 4. Continuidade Delitiva ou Crime Continuado',
        'tema',
      ),
      'materia:direito-penal#tema-concurso-de-crimes-4-continuidade-delitiva-ou-crime-continuado',
    );
  });

  test('exportar PDF gera documento valido com o conteudo do mapa', () async {
    final prontos = (await carregarMapasPilotoDoDisco())
        .where((v) => v.itemKey.contains('tema-concurso-de-crimes-'))
        .toList();
    expect(prontos, hasLength(16));
    for (final visual in prontos) {
      final bytes = gerarPdfMapa(
        titulo: visual.titulo,
        formato: formatosMapaPrime[visual.tipo]!.$1,
        rotulo: caminhoMapaPrime(visual),
        conteudo: visual.conteudo,
        fonte: visual.fonte,
      );
      final texto = latin1.decode(bytes);
      expect(texto.startsWith('%PDF-1.4'), isTrue, reason: visual.tipo);
      expect(texto.trimRight().endsWith('%%EOF'), isTrue, reason: visual.tipo);
      expect(texto, contains('Concurso'), reason: visual.tipo);
      // Exportado sabe qual mapa e: caminho com setinha.
      expect(
        texto,
        contains('Direito Penal > Concurso de Crimes >'),
        reason: visual.tipo,
      );
      expect(bytes.length, greaterThan(1200), reason: visual.tipo);
      // Todos os formatos exportam na mesma folha, sem rotulo
      // de versao escrito, correcao de Mason em 2026-12-19.
      expect(texto, contains('/MediaBox [0 0 842 595]'));
      expect(texto, isNot(contains('PDF - versao 2')));
      expect(visual.conteudo['personagem'], isNotEmpty);
    }
  });

  // Padrao Crimes Contra a Vida aplicado ao Concurso de
  // Crimes, ordem de Mason em 2026-12-19: os 4 capitulos usam
  // imagem gerada caprichada, nao desenho 2D em codigo, mesma
  // imagem na tela e embutida em JPEG no PDF, selo do artigo.
  test('imagem gerada nos 4 capitulos, tela e PDF', () async {
    const esperado = <String, (String, String)>{
      'pluralidade': (
        'https://pub-2253df1d9e164219b3c862e4877c6f3f.r2.dev/mapas/personagem-concurso-crimes-pluralidade.jpg',
        '69-71',
      ),
      'duas_condutas': (
        'https://pub-2253df1d9e164219b3c862e4877c6f3f.r2.dev/mapas/personagem-concurso-crimes-duas_condutas.jpg',
        '69',
      ),
      'uma_conduta': (
        'https://pub-2253df1d9e164219b3c862e4877c6f3f.r2.dev/mapas/personagem-concurso-crimes-uma_conduta.jpg',
        '70',
      ),
      'continuacao': (
        'https://pub-2253df1d9e164219b3c862e4877c6f3f.r2.dev/mapas/personagem-concurso-crimes-continuacao.jpg',
        '71',
      ),
    };
    final prontos = (await carregarMapasPilotoDoDisco())
        .where((v) => v.itemKey.contains('tema-concurso-de-crimes-'))
        .toList();
    expect(prontos, hasLength(16));
    for (final visual in prontos) {
      final personagem = visual.conteudo['personagem'] as String;
      final (asset, selo) = esperado[personagem]!;
      expect(
        assetImagemPersonagemMapa(personagem),
        asset,
        reason: visual.titulo,
      );
      expect(selosPersonagemMapa[personagem], selo, reason: visual.titulo);
      final imagem = await File(caminhoDiscoDeUrlR2(asset)).readAsBytes();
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
      expect(texto, contains('/Subtype /Image'), reason: visual.titulo);
      expect(texto, contains('/Filter /DCTDecode'), reason: visual.titulo);
      expect(texto, contains('/Im1 Do'), reason: visual.titulo);
      expect(bytes.length, greaterThan(imagem.length), reason: visual.titulo);
    }
  });

  // Trava do erro do print de 2026-12-19: BOTTOM OVERFLOWED BY
  // 53 PIXELS no ramo do mapa com altura fixa. Os 16 visuais, os
  // 4 formatos v2, abrem em celular, tablet e desktop com fonte
  // ampliada, rolam ate o fim e nao podem estourar nem cortar.
  testWidgets('16 visuais sem overflow em 4 tamanhos, fonte 1.3', (
    tester,
  ) async {
    final prontos = await tester.runAsync(
      () async => (await carregarMapasPilotoDoDisco())
          .where((v) => v.itemKey.contains('tema-concurso-de-crimes-'))
          .toList(),
    );
    const tamanhos = <Size>[
      Size(360, 740),
      Size(412, 915),
      Size(834, 1112),
      Size(1366, 768),
    ];
    for (final tamanho in tamanhos) {
      tester.view.physicalSize = tamanho;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      for (final visual in prontos!) {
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
        expect(
          tester.takeException(),
          isNull,
          reason: '${visual.tipo} ${visual.titulo} em $tamanho',
        );
        expect(find.text('Exportar PDF'), findsOneWidget);
        // Trava da tela preta do print de 2026-12-19: Center sem
        // heightFactor na barra inferior expandia para a tela toda,
        // espremia o corpo a zero e sobrava so o botao no meio.
        // Titulo visivel, lista com altura real e botao colado
        // embaixo provam que o corpo nao foi espremido.
        expect(
          find.text(visual.titulo),
          findsWidgets,
          reason: 'titulo visivel ${visual.tipo} em $tamanho',
        );
        final retanguloLista = tester.getRect(find.byType(ListView));
        expect(
          retanguloLista.height,
          greaterThan(tamanho.height * 0.5),
          reason: 'corpo visivel ${visual.tipo} em $tamanho',
        );
        final retanguloBotao = tester.getRect(find.text('Exportar PDF'));
        expect(
          retanguloBotao.top,
          greaterThan(tamanho.height - 110),
          reason: 'botao embaixo ${visual.tipo} em $tamanho',
        );
        expect(find.text('Gerar em outro formato'), findsNothing);
        // Fonte no rodape do visualizador continua proibida. No
        // Mapa Mental PDF ela fica dentro da folha, igual ao
        // arquivo do Drive, e so nesse formato.
        // Folha v2 em todos os formatos: selo do formato,
        // personagem do capitulo, sem pegada e largura toda.
        expect(find.textContaining('Fonte:'), findsNothing);
        // Sem rotulo de versao e selo fora da imagem, correcao
        // de Mason em 2026-12-19: selo abaixo da cena, nunca
        // por cima do personagem.
        expect(find.text('PDF · versão 2'), findsNothing);
        final retanguloImagem = tester.getRect(
          find.byKey(const Key('imagem-personagem-mapa')),
        );
        final retanguloSelo = tester.getRect(
          find.byKey(const Key('selo-personagem-mapa')),
        );
        expect(
          retanguloSelo.top,
          greaterThanOrEqualTo(retanguloImagem.bottom),
          reason: 'selo abaixo da imagem ${visual.tipo} em $tamanho',
        );
        expect(
          find.bySemanticsLabel(RegExp(r'Personagem do mapa:')),
          findsOneWidget,
        );
        expect(find.byIcon(Icons.pets), findsNothing);
        final folha = tester.getRect(
          find.byKey(const Key('folha-mapa-pdf-v2')),
        );
        expect(folha.left, 0, reason: 'folha sem margem esquerda');
        expect(folha.width, tamanho.width, reason: 'folha largura toda');
        expect(folha.right, tamanho.width, reason: 'folha sem margem direita');
        if (visual.tipo == 'mapa_mental') {
          // Selo do formato uma vez dentro da folha. O
          // cabecalho do visualizador tambem nomeia o formato
          // fora da folha, por isso a trava e no escopo dela.
          expect(
            find.descendant(
              of: find.byKey(const Key('folha-mapa-pdf-v2')),
              matching: find.text('MAPA MENTAL'),
            ),
            findsOneWidget,
          );
          // Regra 298: foto emoldurada abaixo do titulo.
          expect(find.byKey(const Key('moldura-foto-mapa')), findsOneWidget);
          expect(find.text('Cena ilustrativa do mapa'), findsOneWidget);
        }
        final lista = find.byType(ListView);
        for (var i = 0; i < 6; i++) {
          await tester.drag(lista, const Offset(0, -600));
          await tester.pump(const Duration(milliseconds: 120));
          expect(
            tester.takeException(),
            isNull,
            reason: 'rolagem ${visual.tipo} ${visual.titulo} em $tamanho',
          );
        }
      }
    }
  });

  // Ordens de Mason em 2026-12-19: fluxograma desce sozinho
  // ate a decisao atual ao responder, rodape com Copiar,
  // Compartilhar e Exportar PDF do mesmo tamanho e nada de
  // copiar e compartilhar no topo, caminho com setinha na
  // folha para saber qual mapa e.
  testWidgets('fluxograma acompanha, rodape tres botoes, caminho', (
    tester,
  ) async {
    // Mesmo cuidado do teste dos 16 visuais: carga em tempo real,
    // timer de respiro entre lotes nao anda no relogio falso.
    final prontos = await tester.runAsync(
      () => carregarMapasPilotoDoDisco(),
    );
    final visual = prontos!.firstWhere(
      (v) => v.tipo == 'fluxograma' && v.titulo == '2. Concurso Material',
    );
    tester.view.physicalSize = const Size(412, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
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
    expect(find.text('Direito Penal'), findsOneWidget);
    expect(find.text('Concurso de Crimes'), findsOneWidget);
    expect(find.byIcon(Icons.chevron_right), findsNWidgets(2));
    expect(find.byTooltip('Copiar'), findsNothing);
    expect(find.byTooltip('Compartilhar'), findsNothing);
    final tamanhos = [
      for (final rotulo in ['Copiar', 'Compartilhar', 'Exportar PDF'])
        tester.getSize(
          find.ancestor(
            of: find.text(rotulo),
            matching: find.byType(FilledButton),
          ),
        ),
    ];
    expect(tamanhos[0].width, closeTo(tamanhos[1].width, 0.1));
    expect(tamanhos[1].width, closeTo(tamanhos[2].width, 0.1));
    expect(tamanhos[0].height, tamanhos[1].height);
    expect(tamanhos[1].height, tamanhos[2].height);
    expect(find.text('Copiar'), findsOneWidget);
    expect(find.text('Compartilhar'), findsOneWidget);
    expect(find.text('Exportar PDF'), findsOneWidget);
    // Menu flutuante de rodape, ordem de Mason em 2026-12-19:
    // pilula destacada das bordas com os tres botoes dentro,
    // nunca barra fixa colada de ponta a ponta, e sem cobrir o
    // corpo, que continua com altura real acima do menu.
    final menuFlutuante = find.byKey(const Key('menu-flutuante-mapa'));
    expect(menuFlutuante, findsOneWidget);
    final retanguloMenu = tester.getRect(menuFlutuante);
    expect(retanguloMenu.left, greaterThanOrEqualTo(14));
    expect(retanguloMenu.right, lessThanOrEqualTo(412 - 14));
    expect(retanguloMenu.bottom, lessThan(740));
    expect(retanguloMenu.top, greaterThan(740 - 110));
    for (final rotulo in ['Copiar', 'Compartilhar', 'Exportar PDF']) {
      final retanguloBotao = tester.getRect(
        find.ancestor(
          of: find.text(rotulo),
          matching: find.byType(FilledButton),
        ),
      );
      expect(retanguloBotao.left, greaterThanOrEqualTo(retanguloMenu.left));
      expect(retanguloBotao.right, lessThanOrEqualTo(retanguloMenu.right));
      expect(retanguloBotao.top, greaterThanOrEqualTo(retanguloMenu.top));
      expect(retanguloBotao.bottom, lessThanOrEqualTo(retanguloMenu.bottom));
    }
    await tester.ensureVisible(find.text('Sim'));
    await tester.pump(const Duration(milliseconds: 700));
    await tester.tap(find.text('Sim'));
    await tester.pump(const Duration(milliseconds: 700));
    // O acompanhar da lib roda no postFrame e o salto da
    // rolagem so aparece no quadro seguinte: sem este pump a
    // medicao pega a posicao antiga, com o Sim abaixo da tela.
    await tester.pump();
    await tester.pump();
    expect(tester.takeException(), isNull);
    final decisao2 = tester.getRect(find.textContaining('DECISÃO 2 DE'));
    expect(decisao2.top, greaterThanOrEqualTo(0));
    expect(decisao2.bottom, lessThan(740));
    final sim = tester.getRect(find.text('Sim'));
    expect(sim.bottom, lessThan(740));
    await tester.tap(find.text('Sim'));
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pump();
    await tester.pump();
    final decisao3 = tester.getRect(find.textContaining('DECISÃO 3 DE'));
    expect(decisao3.top, greaterThanOrEqualTo(0));
    expect(decisao3.bottom, lessThan(740));
  });
}
