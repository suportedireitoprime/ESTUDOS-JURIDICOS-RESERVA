import 'dart:convert';
import 'dart:io';

import 'package:estudos_juridicos_flutter/artigo_grifo_pronto_cp.dart';
import 'package:estudos_juridicos_flutter/artigo_texto_vacatio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'apoio_leis_disco.dart';

Future<Map<int, String>> _textosCpc1a28() async {
  final bruto = await File('assets/leis/cpc.json').readAsString();
  final dados = jsonDecode(bruto) as Map<String, dynamic>;
  final textos = <int, String>{};
  for (final artigo in dados['artigos'] as List) {
    if (artigo is! List || artigo.length < 3) continue;
    final numero = int.tryParse('${artigo[0]}');
    if (numero != null && numero >= 1 && numero <= 28) {
      textos[numero] = '${artigo[2]}';
    }
  }
  return textos;
}

void main() {
  test('grifo automatico resolve os 165 termos do CPC arts. 1 a 28', () async {
    final textos = await _textosCpc1a28();
    expect(textos.keys.toSet(), {for (var i = 1; i <= 28; i++) i});
    const esperado = {
      1: 5,
      2: 6,
      3: 11,
      4: 5,
      5: 4,
      6: 5,
      7: 7,
      8: 10,
      9: 6,
      10: 5,
      11: 5,
      12: 20,
      13: 5,
      14: 5,
      15: 4,
      16: 4,
      17: 3,
      18: 4,
      19: 3,
      20: 2,
      21: 6,
      22: 7,
      23: 6,
      24: 4,
      25: 5,
      26: 8,
      27: 6,
      28: 4,
    };
    var total = 0;
    for (var numero = 1; numero <= 28; numero++) {
      expect(temGrifoPronto('CPC', 'Art. $numero'), isTrue);
      expect(marcasGrifoPronto('CPC', '$numero'), hasLength(esperado[numero]));
      for (final mostrarRedacao in [false, true]) {
        final resolvidos = resolverGrifoPronto(
          siglaLei: 'CPC',
          numeroArtigo: '$numero',
          textoArtigo: textos[numero]!,
          mostrarRedacao: mostrarRedacao,
        );
        expect(
          resolvidos,
          hasLength(esperado[numero]),
          reason: 'CPC art. $numero, mostrarRedacao=$mostrarRedacao',
        );
        final linhas = linhasArtigoVacatio(
          textos[numero]!,
          mostrarRedacao: mostrarRedacao,
        );
        for (final resolvido in resolvidos) {
          final plano = textoPlanoLinhaArtigoVacatio(
            linhas[resolvido.grifo.linha].texto,
          );
          expect(
            plano.substring(resolvido.grifo.inicio, resolvido.grifo.fim),
            resolvido.marca.termo,
          );
          expect(
            resolvido.grifo.origem,
            'pronto',
            reason: 'camada separada, nunca grifo da pessoa',
          );
          expect(resolvido.marca.anotacao.trim(), isNotEmpty);
          expect(resolvido.grifo.tags, [
            resolvido.marca.tipo.rotulo,
            resolvido.marca.importancia.rotulo,
          ]);
        }
      }
      total += esperado[numero]!;
    }
    expect(total, 165);
  });

  test('CPC completo 1073 artigos e grifo fora da build', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await semearCacheGrifoDoDisco(['cpc', 'cp', 'cc']);
    await carregarGrifoProntoCpc();
    await carregarGrifoProntoCpc('cc');
    expect(temGrifoPronto('CPC', '1072'), isTrue);
    expect(temGrifoPronto('CPC', '945'), isFalse);
    expect(marcasGrifoPronto('CPC', '699-A'), isNotEmpty);
    expect(marcasGrifoPronto('CPC', '664'), isNotEmpty);
  });

  test('fora do CPC nao inventa grifo automatico', () {
    expect(temGrifoPronto('CPC', '1073'), isFalse);
    // Grifo pronto generalizado para os codigos: o CC art. 1
    // tem grifo proprio, nao e invencao fora do CPC. Sigla que
    // nao e codigo conhecido continua sem grifo.
    expect(temGrifoPronto('CC', '1'), isTrue);
    expect(temGrifoPronto('XYZ', '1'), isFalse);
    expect(marcasGrifoPronto('XYZ', '1'), isEmpty);
    expect(marcasGrifoPronto('CPC', '1073'), isEmpty);
    expect(
      resolverGrifoPronto(
        siglaLei: 'CPC',
        numeroArtigo: '1073',
        textoArtigo: 'Art. 21. Para postular em juízo é necessário ter interesse e legitimidade.',
      ),
      isEmpty,
    );
    // CP continua no mesmo mecanismo, sem regressao. Com o
    // asset generalizado carregado, o CP art. 1 tem as 4 marcas
    // dele, nao as 5 da curadoria embutida.
    expect(temGrifoPronto('CP', '1'), isTrue);
    expect(marcasGrifoPronto('CP', '1'), hasLength(4));
  });

  test('corpo fora do grifo sem vermelho nem negrito, CP e CPC', () async {
    // Print de Mason em 2026-12-20: com o grifo pronto ligado, o
    // E do paragrafo 1, o O do paragrafo 2 e o A do paragrafo 3
    // do CPC art. 3 ficavam vermelhos em negrito fora do grifo.
    const corMarcador = Color(0xFFEB4768);
    final marcador = RegExp(
      r'^(§ \d+º |Parágrafo único\. |[IVXLCDM]+| - |[a-z]\) )$',
    );
    Future<Map<int, String>> textos(String slug, int ate) async {
      final dados = jsonDecode(
        await File('assets/leis/$slug.json').readAsString(),
      ) as Map<String, dynamic>;
      return {
        for (final artigo in dados['artigos'] as List)
          if (artigo is List &&
              int.tryParse('${artigo[0]}') != null &&
              int.parse('${artigo[0]}') >= 1 &&
              int.parse('${artigo[0]}') <= ate)
            int.parse('${artigo[0]}'): '${artigo[2]}',
      };
    }

    for (final (sigla, slug, ate) in [('CP', 'cp', 5), ('CPC', 'cpc', 12)]) {
      final porNumero = await textos(slug, ate);
      expect(porNumero, hasLength(ate), reason: sigla);
      for (var numero = 1; numero <= ate; numero++) {
        final resolvidos = resolverGrifoPronto(
          siglaLei: sigla,
          numeroArtigo: '$numero',
          textoArtigo: porNumero[numero]!,
        );
        expect(resolvidos, isNotEmpty, reason: '$sigla art. $numero');
        final linhas = linhasArtigoVacatio(porNumero[numero]!);
        for (var i = 0; i < linhas.length; i++) {
          final grifosDaLinha = [
            for (final r in resolvidos)
              if (r.grifo.linha == i) r.grifo,
          ];
          // Ligado e desligado: desligado e a lista vazia.
          for (final grifos in [grifosDaLinha, const <GrifoTrechoVacatio>[]]) {
            final spans = spansLinhaComGrifosVacatio(
              linhas[i].texto,
              corMarcador,
              grifos,
            );
            for (final span in spans) {
              final textoSpan = span.text ?? '';
              if (marcador.hasMatch(textoSpan)) continue;
              expect(
                span.style?.color,
                isNot(corMarcador),
                reason: '$sigla art. $numero linha $i: "$textoSpan"',
              );
              expect(
                span.style?.fontWeight,
                FontWeight.w400,
                reason: '$sigla art. $numero linha $i: "$textoSpan"',
              );
            }
          }
        }
      }
    }

    // O caso exato do print, letra por letra.
    final textosCpc = await _textosCpc1a28();
    final resolvidos = resolverGrifoPronto(
      siglaLei: 'CPC',
      numeroArtigo: '3',
      textoArtigo: textosCpc[3]!,
    );
    final linhas = linhasArtigoVacatio(textosCpc[3]!);
    for (final (linha, letra) in [(1, 'É '), (2, 'O '), (3, 'A ')]) {
      final spans = spansLinhaComGrifosVacatio(
        linhas[linha].texto,
        corMarcador,
        [
          for (final r in resolvidos)
            if (r.grifo.linha == linha) r.grifo,
        ],
      );
      final daLetra = spans.singleWhere((s) => s.text == letra);
      expect(daLetra.style?.color, isNull, reason: 'letra $letra');
      expect(
        daLetra.style?.fontWeight,
        FontWeight.w400,
        reason: 'letra $letra',
      );
      expect(
        daLetra.style?.backgroundColor,
        isNull,
        reason: 'letra $letra fora do grifo',
      );
      // O marcador continua vermelho em negrito, como antes.
      expect(spans.first.style?.color, corMarcador);
      expect(spans.first.style?.fontWeight, FontWeight.w700);
    }

    // Grifo manual passa pela mesma funcao e nao vaza igual.
    const linhaManual = '§ 1º É permitida a arbitragem, na forma da lei.';
    final inicioManual = linhaManual.indexOf('arbitragem');
    final spansManual = spansLinhaComGrifosVacatio(linhaManual, corMarcador, [
      GrifoTrechoVacatio(
        linha: 0,
        inicio: inicioManual,
        fim: inicioManual + 'arbitragem'.length,
        cor: 'amarelo',
        texto: 'arbitragem',
      ),
    ]);
    final eManual = spansManual.singleWhere(
      (s) => (s.text ?? '').startsWith('É '),
    );
    expect(eManual.style?.color, isNull);
    expect(eManual.style?.fontWeight, FontWeight.w400);
  });

  testWidgets(
    'interruptor e lista do CPC art. 3 em 360 com fonte 1.3, detalhe ao tocar',
    (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final textos = await tester.runAsync(_textosCpc1a28);
      final resolvidos = resolverGrifoPronto(
        siglaLei: 'CPC',
        numeroArtigo: '3',
        textoArtigo: textos![3]!,
      );
      expect(resolvidos, hasLength(11));
      var ativo = true;
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(1.3)),
            child: child!,
          ),
          home: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  InterruptorGrifoPronto(
                    ativo: ativo,
                    aoTocar: () => ativo = !ativo,
                  ),
                  const SizedBox(height: 16),
                  ListaGrifoPronto(
                    resolvidos: resolvidos,
                    aoTocar: (pronto) => abrirDetalheGrifoPronto(
                      tester.element(
                        find.byKey(const Key('lista-grifo-pronto')),
                      ),
                      pronto,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      expect(find.byKey(const Key('interruptor-grifo-pronto')), findsOneWidget);
      expect(find.text('Grifo pronto (11)'), findsOneWidget);
      expect(find.text('ameaça ou lesão a direito'), findsOneWidget);
      expect(
        find.text('Exceção'),
        findsNothing,
        reason: 'art. 3 nao tem termo de excecao, sem selo inventado',
      );
      await tester.tap(find.byKey(const Key('interruptor-grifo-pronto')));
      expect(ativo, isFalse);
      await tester.ensureVisible(find.byKey(const Key('grifo-pronto-item-2')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('grifo-pronto-item-2')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Ameaça já basta'), findsWidgets);
      expect(find.textContaining('Importância essencial'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
