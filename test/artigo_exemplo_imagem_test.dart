import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:estudos_juridicos_flutter/artigo_exemplo_imagem.dart';
import 'package:estudos_juridicos_flutter/artigo_folha_mapa_cp.dart';
import 'package:estudos_juridicos_flutter/artigo_piloto_cp_1_20.dart';
import 'apoio_mapas_piloto.dart';
import 'package:estudos_juridicos_flutter/conteudo_remoto.dart';

void main() {
  test('arts 1 a 20 tem imagem propria e existente no exemplo', () {
    final imagens = <String>{};

    for (var numero = 1; numero <= 20; numero++) {
      final imagem = imagemExemploArtigoCp(numero);
      expect(imagem, isNotEmpty, reason: 'art $numero sem imagem');
      expect(
        File(caminhoDiscoDeUrlR2(imagem)).existsSync(),
        isTrue,
        reason: 'asset ausente no art $numero: $imagem',
      );
      expect(
        imagens.add(imagem),
        isTrue,
        reason: 'imagem repetida no art $numero: $imagem',
      );
    }

    expect(imagens, hasLength(20));
    expect(imagemExemploArtigoCp(0), isEmpty);
    expect(imagemExemploArtigoCp(21), isEmpty);
  });

  test(
    'arquivo da cena e o JPG do mapa mental, sobre fundo branco completo',
    () {
      // Ordem nova de Mason em 2026-12-20 as 14:14, a partir do
      // print Disparo hoje, morte depois: a Cena do Exemplo volta
      // ao fundo branco de antes, completando todo o quadro para
      // nao ficar vazada sobre o fundo escuro, substituindo essa
      // parte da regra 244. Correcao de Mason em 2026-12-20 as
      // 15:43 a partir do print da personagem pixelada generica:
      // a cena usa o mesmo JPG branco do mapa mental do artigo,
      // mesmo estilo e qualidade, nunca variante vazada, capa da
      // lei nem desenho generico repetido.
      final hashes = <String>{};
      for (var numero = 1; numero <= 20; numero++) {
        final imagem = imagemExemploArtigoCp(numero);
        expect(
          imagem,
          endsWith('.jpg'),
          reason: 'art $numero fora do JPG do mapa: $imagem',
        );
        expect(
          assetPersonagemArtigoCp(numero),
          imagem,
          reason: 'personagem do art $numero diferente do exemplo',
        );
        final bytes = File(caminhoDiscoDeUrlR2(imagem)).readAsBytesSync();
        expect(
          bytes.length,
          greaterThan(10000),
          reason: 'imagem do mapa vazia no art $numero',
        );
        expect(bytes[0], 0xff, reason: 'art $numero nao e jpg');
        expect(bytes[1], 0xd8, reason: 'art $numero nao e jpg');
        var hash = 0;
        for (final byte in bytes) {
          hash = (hash * 31 + byte) & 0x3fffffff;
        }
        expect(
          hashes.add('$hash-${bytes.length}'),
          isTrue,
          reason: 'imagem do mapa repetida no art $numero',
        );
      }
      expect(hashes, hasLength(20));
    },
  );

  test('exemplos generico e pilotos usam a imagem compartilhada', () {
    final generico = File('lib/artigo_piloto_cp_1_20.dart').readAsStringSync();
    final pilotos = File('lib/artigo_piloto_cp_art1.dart').readAsStringSync();

    expect(generico, contains("import 'artigo_exemplo_imagem.dart';"));
    expect(generico, contains('ImagemExemploArtigoCp('));
    expect(generico, contains('numero: conteudo.numero'));
    expect(pilotos, contains("import 'artigo_exemplo_imagem.dart';"));
    expect(pilotos, contains('numero: 1,'));
    expect(pilotos, contains('numero: 7,'));
  });

  Future<void> montarExemplo(WidgetTester tester, String numero) async {
    tester.view.physicalSize = const Size(360, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(
            size: Size(360, 1000),
            textScaler: TextScaler.linear(1.3),
            disableAnimations: true,
          ),
          child: Scaffold(
            body: SingleChildScrollView(
              child: ConteudoPilotoCp1a20(
                numeroArtigo: numero,
                aba: 'Exemplo',
                fonte: 18,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    final chave = Key('exemplo-imagem-cp-art$numero');
    expect(find.byKey(chave), findsOneWidget, reason: 'art $numero');
    expect(find.text('CENA DO EXEMPLO'), findsOneWidget);

    final imagem = tester.widget<ImagemConteudoRemoto>(
      find.descendant(
        of: find.byKey(chave),
        matching: find.byType(ImagemConteudoRemoto),
      ),
    );
    expect(imagem.url, imagemExemploArtigoCp(int.parse(numero)));
    expect(imagem.fit, BoxFit.contain);

    // Trava do fundo branco completo da Cena do Exemplo, ordem
    // de Mason em 2026-12-20: o branco preenche todo o quadro
    // da imagem, sem vazado sobre o fundo escuro e sem buraco
    // vazio nas bordas.
    final fundoBranco = find.byKey(Key('exemplo-fundo-branco-cp-art$numero'));
    expect(fundoBranco, findsOneWidget, reason: 'art $numero sem fundo');
    expect(tester.widget<ColoredBox>(fundoBranco).color, Colors.white);
    final tamanhoFundo = tester.getSize(fundoBranco);
    final tamanhoCard = tester.getSize(find.byKey(chave));
    // Regra 298: moldura com respiro de 8 em volta da cena.
    expect(
      find.byKey(Key('moldura-cena-exemplo-cp-art$numero')),
      findsOneWidget,
      reason: 'art $numero sem moldura da cena',
    );
    expect(
      tamanhoFundo.width,
      closeTo(tamanhoCard.width - 18.4, 2.1),
      reason: 'fundo branco nao completa a moldura no art $numero',
    );
    expect(
      tamanhoFundo.height,
      greaterThanOrEqualTo(220),
      reason: 'fundo branco nao completa a altura no art $numero',
    );
    expect(
      tester.takeException(),
      isNull,
      reason: 'exemplo do art $numero estreito com fonte ampliada',
    );
  }

  testWidgets('imagem aparece nos pilotos e no formato generico', (
    tester,
  ) async {
    for (final numero in ['1', '7', '8', '20']) {
      await montarExemplo(tester, numero);
    }
  });

  test('micro animacoes elegantes ligadas na folha e no exemplo', () {
    final exemplo = File('lib/artigo_exemplo_imagem.dart').readAsStringSync();
    final folha = File('lib/artigo_folha_mapa_cp.dart').readAsStringSync();
    final micro = File('lib/artigo_micro_animacao.dart').readAsStringSync();
    // A flutuacao saiu e o zoom de entrada da imagem assumiu o
    // destaque, na folha e no exemplo, com entrada e pulso.
    expect(exemplo, contains('ZoomEntradaImagemFolha('));
    expect(exemplo, contains('EntradaElegante('));
    expect(exemplo, contains('PulsoSuave('));
    expect(folha, contains('ZoomEntradaImagemFolha('));
    expect(folha, contains('EntradaElegante('));
    expect(folha, contains('PulsoSuave('));
    expect(micro, contains('disableAnimationsOf'));
  });
}
