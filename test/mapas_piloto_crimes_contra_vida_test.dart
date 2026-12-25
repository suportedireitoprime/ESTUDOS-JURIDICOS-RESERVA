import 'dart:io';
import 'dart:convert';

import 'package:flutter/services.dart';

import 'package:estudos_juridicos_flutter/mapa_pdf_export.dart';
import 'package:estudos_juridicos_flutter/mapas_mentais_prime.dart';
import 'package:estudos_juridicos_flutter/resumos_catalogo_prime.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'apoio_mapas_piloto.dart';
import 'package:estudos_juridicos_flutter/conteudo_remoto.dart';

/// Capitulos igualzinho ao sumario do PDF original
/// biblioteca/estudos/direito-penal/27-crimes-contra-a-vida.pdf.
/// Titulo de artigo no lugar do titulo do capitulo nao volta.
const capitulosPdfCrimesContraVida = <String>[
  '1. Introdução',
  '2. Homicídio',
  '3. Homicídio Doloso: Simples e Privilegiado',
  '4. Qualificadoras do Homicídio',
  '5. Homicídio Culposo e Disposições Finais',
  '6. Induzimento, Instigação ou Auxílio ao Suicídio',
  '7. Infanticídio',
  '8. Aborto',
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('catalogo mostra os capitulos do PDF, sem titulo de artigo', () async {
    final catalogo = await carregarCatalogoResumosPrime();
    final tema =
        temaCatalogoPrime(catalogo, 'Direito Penal', 'Crimes Contra a Vida');
    expect(tema, isNotNull);
    expect(
      tema!.subtemas.map((s) => s.subtema).toList(),
      capitulosPdfCrimesContraVida,
    );
    for (final subtema in tema.subtemas) {
      expect(subtema.subtema, isNot(contains('ART.')));
      expect(subtema.id, startsWith('direito-penal_crimes-contra-a-vida_cap'));
    }
  });

  test('piloto Crimes Contra a Vida tem 8 capitulos x 4 formatos', () async {
    final prontos = (await carregarMapasPilotoDoDisco())
        .where((v) => v.itemKey.contains('tema-crimes-contra-a-vida-'))
        .toList();
    expect(prontos, hasLength(32));
    final chaves = prontos.map((v) => v.itemKey).toSet();
    expect(chaves, hasLength(8));
    for (final chave in chaves) {
      final tipos =
          prontos.where((v) => v.itemKey == chave).map((v) => v.tipo).toSet();
      expect(tipos, {'mapa_mental', 'infografico', 'fluxograma', 'diagrama'});
    }
    for (final visual in prontos) {
      expect(capitulosPdfCrimesContraVida, contains(visual.titulo));
      expect(visual.fonte, contains('27. Crimes Contra a Vida'));
      expect(visual.conteudo['personagem'], isNotEmpty);
      expect(
        caminhoMapaPrime(visual),
        startsWith('Direito Penal › Crimes Contra a Vida › '),
      );
    }
  });

  test('chave do piloto casa com a chave que a tela monta', () {
    const item = ItemMapaPrime(
      key: 'materia:direito-penal',
      label: 'Direito Penal',
      categoria: 'materias',
      area: 'Direito Penal',
    );
    expect(
      chaveMapaPrime(item, 'Crimes Contra a Vida 8. Aborto', 'tema'),
      'materia:direito-penal#tema-crimes-contra-a-vida-8-aborto',
    );
    expect(
      chaveMapaPrime(
        item,
        'Crimes Contra a Vida 6. Induzimento, Instigação ou Auxílio ao Suicídio',
        'tema',
      ),
      'materia:direito-penal#tema-crimes-contra-a-vida-6-induzimento-instigacao-ou-auxilio-ao-suicidio',
    );
  });

  test('exportar PDF v2 com caminho e personagem nos 32 visuais', () async {
    final prontos = (await carregarMapasPilotoDoDisco())
        .where((v) => v.itemKey.contains('tema-crimes-contra-a-vida-'))
        .toList();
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
      expect(texto, contains('Direito Penal > Crimes Contra a Vida >'));
      expect(texto, contains('/MediaBox [0 0 842 595]'));
      expect(texto, isNot(contains('PDF - versao 2')));
      expect(texto, contains('/Subtype /Image'));
      expect(texto, contains('/Filter /DCTDecode'));
      expect(texto, contains('/Im1 Do'));
      expect(bytes.length, greaterThan(imagem.length));
    }
  });

  testWidgets('32 visuais sem overflow em celular e desktop, fonte 1.3',
      (tester) async {
    // Asset pelo relogio real, senao trava no relogio falso.
    final prontos = (await tester.runAsync(carregarMapasPilotoDoDisco))!
        .where((v) => v.itemKey.contains('tema-crimes-contra-a-vida-'))
        .toList();
    for (final tamanho in const [Size(412, 915), Size(1366, 768)]) {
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
      }
    }
  });
  _testePersonagensEBotoes();
}


void _testePersonagensEBotoes() {
  testWidgets('personagens por capitulo e botoes do rodape', (tester) async {
    final prontos = (await tester.runAsync(carregarMapasPilotoDoDisco))!
        .where((v) => v.itemKey.contains('tema-crimes-contra-a-vida-'))
        .where((v) => v.tipo == 'mapa_mental')
        .toList();
    const descricoes = <String>[
      'pessoa protegida por escudo e coracao',
      'pessoa apontando arma e outra pessoa deitada no chao',
      'coracao partido, arma abaixada e outra pessoa deitada no chao',
      'pessoa mascarada apontando arma, sinal de alerta',
      'carro, sinal de alerta e pessoa deitada no chao',
      'uma pessoa falando e outra sentada triste',
      'mae sentada segurando o bebe',
      'gestante com a mao na barriga e calendario',
    ];
    expect(prontos, hasLength(8));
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
      final botoes = tester
          .widgetList<FilledButton>(find.byType(FilledButton))
          .toList();
      expect(botoes, hasLength(3));
      Color corDoBotao(int indice) =>
          botoes[indice].style!.backgroundColor!.resolve(<WidgetState>{})!;
      // Piloto narrado: o primeiro lugar do rodape e o player
      // Ouvir mapa azul, o Copiar sobe para o cabecalho.
      // Compartilhar cinza e Exportar PDF vermelho ficam.
      expect(find.byKey(const Key('player-narracao-mapa')), findsOneWidget);
      expect(find.text('Ouvir mapa'), findsOneWidget);
      expect(find.byKey(const Key('copiar-mapa-topo')), findsOneWidget);
      expect(corDoBotao(0), const Color(0xFF005BFF));
      expect(corDoBotao(1), const Color(0xFFDDE2EA));
      expect(corDoBotao(2), const Color(0xFFD7193F));
      final tamanhos = find
          .byType(FilledButton)
          .evaluate()
          .map((e) => tester.getSize(find.byWidget(e.widget)))
          .toList();
      // Os tres lugares do menu tem a mesma altura e largura:
      // o player ocupa o terco dele com 52 de altura, igual aos
      // botoes, mesmo o botao interno sendo menor.
      final tamanhoPlayer =
          tester.getSize(find.byKey(const Key('player-narracao-mapa')));
      expect(tamanhoPlayer.height, tamanhos[1].height);
      expect(tamanhos[1].height, tamanhos[2].height);
      expect(tamanhoPlayer.width, closeTo(tamanhos[1].width, 0.1));
      expect(tamanhos[1].width, closeTo(tamanhos[2].width, 0.1));
    }
  });
}
