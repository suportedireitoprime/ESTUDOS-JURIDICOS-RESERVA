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
/// biblioteca/estudos/direito-penal/38-crimes-contra-a-fe-publica.pdf.
/// Titulo de artigo no lugar do titulo do capitulo nao volta.
/// Sem narracao por enquanto, ordem de Mason em 2026-12-19:
/// o player narrado continua so nos pilotos anteriores.
const capitulosPdfCrimesFePublica = <String>[
  '1. Moeda Falsa',
  '2. Falsificação de Documento Público',
  '3. Falsificação de Documento Particular e Falsidade do Atestado Médico',
  '4. Falsidade Ideológica',
  '5. Certidão ou Atestado Ideologicamente Falso',
  '6. Uso de Documento Falso e Falsa Identidade',
  '7. Adulteração de Sinal Identificador de Veículo',
  '8. Fraudes em Certames de Interesse Público',
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('catalogo mostra os capitulos do PDF, sem titulo de artigo', () async {
    final catalogo = await carregarCatalogoResumosPrime();
    final tema =
        temaCatalogoPrime(catalogo, 'Direito Penal', 'Crimes Contra a Fe Publica');
    expect(tema, isNotNull);
    expect(
      tema!.subtemas.map((s) => s.subtema).toList(),
      capitulosPdfCrimesFePublica,
    );
    for (final subtema in tema.subtemas) {
      expect(subtema.subtema, isNot(contains('ART.')));
      expect(
        subtema.id,
        startsWith('direito-penal_crimes-contra-a-fe-publica_cap'),
      );
    }
  });

  test('piloto Crimes Contra a Fe Publica tem 8 capitulos x 4 formatos',
      () async {
    final prontos = (await carregarMapasPilotoDoDisco())
        .where((v) => v.itemKey.contains('tema-crimes-contra-a-fe-publica-'))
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
      expect(capitulosPdfCrimesFePublica, contains(visual.titulo));
      expect(visual.fonte, contains('38. Crimes Contra a Fé Pública'));
      expect(visual.conteudo['personagem'], isNotEmpty);
      expect(
        caminhoMapaPrime(visual),
        startsWith('Direito Penal › Crimes Contra a Fé Pública › '),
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
      chaveMapaPrime(item, 'Crimes Contra a Fe Publica 1. Moeda Falsa', 'tema'),
      'materia:direito-penal#tema-crimes-contra-a-fe-publica-1-moeda-falsa',
    );
    expect(
      chaveMapaPrime(
        item,
        'Crimes Contra a Fe Publica 8. Fraudes em Certames de Interesse Público',
        'tema',
      ),
      'materia:direito-penal#tema-crimes-contra-a-fe-publica-8-fraudes-em-certames-de-interesse-publico',
    );
  });

  test('exportar PDF v2 com caminho e imagem nos 32 visuais', () async {
    final prontos = (await carregarMapasPilotoDoDisco())
        .where((v) => v.itemKey.contains('tema-crimes-contra-a-fe-publica-'))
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
      expect(texto, contains('Direito Penal > Crimes Contra a F'));
      expect(texto, contains('/MediaBox [0 0 842 595]'));
      expect(texto, isNot(contains('PDF - versao 2')));
      expect(texto, contains('/Subtype /Image'));
      expect(texto, contains('/Filter /DCTDecode'));
      expect(texto, contains('/Im1 Do'));
      expect(bytes.length, greaterThan(imagem.length));
    }
  });

  testWidgets('32 visuais sem overflow e sem player de narracao',
      (tester) async {
    // Asset pelo relogio real, senao trava no relogio falso.
    final prontos = (await tester.runAsync(carregarMapasPilotoDoDisco))!
        .where((v) => v.itemKey.contains('tema-crimes-contra-a-fe-publica-'))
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
        expect(
          find.byKey(const Key('player-narracao-mapa')),
          findsNothing,
          reason: 'sem narracao por enquanto: ${visual.titulo}',
        );
      }
    }
  });

  testWidgets('imagem gerada por capitulo no mapa mental', (tester) async {
    final prontos = (await tester.runAsync(carregarMapasPilotoDoDisco))!
        .where((v) => v.itemKey.contains('tema-crimes-contra-a-fe-publica-'))
        .where((v) => v.tipo == 'mapa_mental')
        .toList();
    const descricoes = <String>[
      'pessoa conferindo cedula com lupa',
      'documento publico, selo e carimbo no cartorio',
      'contrato particular, cartao generico e prancheta medica',
      'certidao verdadeira com campo destacado',
      'funcionario entregando certidao com selo',
      'pessoa apresentando habilitacao conferida com lupa',
      'carro com fita cobrindo parte da placa',
      'envelope lacrado de provas com cadeado',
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
    }
  });
}
