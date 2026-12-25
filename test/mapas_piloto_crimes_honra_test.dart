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
/// biblioteca/estudos/direito-penal/28-crimes-contra-a-honra.pdf.
/// Titulo de artigo no lugar do titulo do capitulo nao volta.
/// Sem narracao nesta rodada, ordem de Mason em 2026-12-19.
const capitulosPdfCrimesHonra = <String>[
  '1. Introdução aos Crimes Contra a Honra',
  '2. Calúnia: Tipo Penal',
  '3. Calúnia: Formas, Consumação e Tentativa',
  '4. Exceção da Verdade na Calúnia',
  '5. Difamação',
  '6. Injúria: Parte I',
  '7. Injúria: Parte II',
  '8. Sujeitos nos Crimes Contra a Honra',
  '9. Concurso de Crimes e Causas de Aumento Pena nos Crimes Contra a Honra',
  '10. Excludentes de Ilicitude e Retratação',
  '11. Pedido de Explicações de Ação Penal',
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('catalogo mostra os capitulos do PDF, sem titulo de artigo', () async {
    final catalogo = await carregarCatalogoResumosPrime();
    final tema =
        temaCatalogoPrime(catalogo, 'Direito Penal', 'Crimes Contra a Honra');
    expect(tema, isNotNull);
    expect(
      tema!.subtemas.map((s) => s.subtema).toList(),
      capitulosPdfCrimesHonra,
    );
    for (final subtema in tema.subtemas) {
      expect(subtema.subtema, isNot(contains('ART.')));
      expect(subtema.id, startsWith('direito-penal_crimes-contra-a-honra_cap'));
    }
  });

  test('piloto Crimes Contra a Honra tem 11 capitulos x 4 formatos', () async {
    final prontos = (await carregarMapasPilotoDoDisco())
        .where((v) => v.itemKey.contains('tema-crimes-contra-a-honra-'))
        .toList();
    expect(prontos, hasLength(44));
    final chaves = prontos.map((v) => v.itemKey).toSet();
    expect(chaves, hasLength(11));
    for (final chave in chaves) {
      final tipos =
          prontos.where((v) => v.itemKey == chave).map((v) => v.tipo).toSet();
      expect(tipos, {'mapa_mental', 'infografico', 'fluxograma', 'diagrama'});
    }
    for (final visual in prontos) {
      expect(capitulosPdfCrimesHonra, contains(visual.titulo));
      expect(visual.fonte, contains('28. Crimes Contra a Honra'));
      expect(visual.conteudo['personagem'], isNotEmpty);
      expect(
        caminhoMapaPrime(visual),
        startsWith('Direito Penal › Crimes Contra a Honra › '),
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
      chaveMapaPrime(item, 'Crimes Contra a Honra 5. Difamação', 'tema'),
      'materia:direito-penal#tema-crimes-contra-a-honra-5-difamacao',
    );
    expect(
      chaveMapaPrime(
        item,
        'Crimes Contra a Honra 11. Pedido de Explicações de Ação Penal',
        'tema',
      ),
      'materia:direito-penal#tema-crimes-contra-a-honra-11-pedido-de-explicacoes-de-acao-penal',
    );
  });

  test('exportar PDF v2 com caminho e personagem nos 44 visuais', () async {
    final prontos = (await carregarMapasPilotoDoDisco())
        .where((v) => v.itemKey.contains('tema-crimes-contra-a-honra-'))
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
      expect(texto, contains('Direito Penal > Crimes Contra a Honra >'));
      expect(texto, contains('/MediaBox [0 0 842 595]'));
      expect(texto, isNot(contains('PDF - versao 2')));
      expect(texto, contains('/Subtype /Image'));
      expect(texto, contains('/Filter /DCTDecode'));
      expect(texto, contains('/Im1 Do'));
      expect(bytes.length, greaterThan(imagem.length));
    }
  });

  testWidgets('44 visuais sem overflow em celular e desktop, fonte 1.3',
      (tester) async {
    // Carga em tempo real: timer de respiro entre lotes nao anda
    // no relogio falso enquanto o teste espera o await.
    final prontos = await tester.runAsync(
      () async => (await carregarMapasPilotoDoDisco())
          .where((v) => v.itemKey.contains('tema-crimes-contra-a-honra-'))
          .toList(),
    );
    for (final tamanho in const [Size(412, 915), Size(1366, 768)]) {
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
        expect(tester.takeException(), isNull,
            reason: '${visual.titulo} ${visual.tipo} em $tamanho');
      }
    }
  });
}
