import 'dart:convert';
import 'dart:io';

import 'package:estudos_juridicos_flutter/artigo_grifo_pronto_cp.dart';
import 'package:estudos_juridicos_flutter/artigo_texto_vacatio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'apoio_leis_disco.dart';

Future<Map<int, String>> _textosCp1a5() async {
  final bruto = await File('assets/leis/cp.json').readAsString();
  final dados = jsonDecode(bruto) as Map<String, dynamic>;
  final textos = <int, String>{};
  for (final artigo in dados['artigos'] as List) {
    if (artigo is! List || artigo.length < 3) continue;
    final numero = int.tryParse('${artigo[0]}');
    if (numero != null && numero >= 1 && numero <= 5) {
      textos[numero] = '${artigo[2]}';
    }
  }
  return textos;
}

void main() {
  test('grifo pronto resolve os 33 termos dos arts. 1 a 5 do CP', () async {
    final textos = await _textosCp1a5();
    expect(textos.keys.toSet(), {1, 2, 3, 4, 5});
    const esperado = {1: 5, 2: 8, 3: 5, 4: 3, 5: 12};
    var total = 0;
    for (var numero = 1; numero <= 5; numero++) {
      expect(temGrifoProntoCp('CP', 'Art. $numero'), isTrue);
      expect(marcasGrifoProntoCp('CP', '$numero'), hasLength(esperado[numero]));
      for (final mostrarRedacao in [false, true]) {
        final resolvidos = resolverGrifoProntoCp(
          siglaLei: 'CP',
          numeroArtigo: '$numero',
          textoArtigo: textos[numero]!,
          mostrarRedacao: mostrarRedacao,
        );
        expect(resolvidos, hasLength(esperado[numero]),
            reason: 'art. $numero, mostrarRedacao=$mostrarRedacao');
        final linhas = linhasArtigoVacatio(textos[numero]!,
            mostrarRedacao: mostrarRedacao);
        for (final resolvido in resolvidos) {
          final plano =
              textoPlanoLinhaArtigoVacatio(linhas[resolvido.grifo.linha].texto);
          expect(
            plano.substring(resolvido.grifo.inicio, resolvido.grifo.fim),
            resolvido.marca.termo,
          );
          expect(resolvido.grifo.origem, 'pronto');
          expect(resolvido.grifo.anotacao, resolvido.marca.anotacao);
          expect(resolvido.marca.anotacao.trim(), isNotEmpty);
          expect(resolvido.grifo.tags, [
            resolvido.marca.tipo.rotulo,
            resolvido.marca.importancia.rotulo,
          ]);
        }
      }
      total += esperado[numero]!;
    }
    expect(total, 33);
  });

  test('grifo pronto expandido e fora dele nao inventa', () async {
    // Grifo pronto deixou de ser piloto dos arts. 1 a 5: os codigos
    // inteiros tem marcas no asset, CP art. 6 inclusive, com 4
    // termos conferidos do lugar do crime.
    TestWidgetsFlutterBinding.ensureInitialized();
    await semearCacheGrifoDoDisco(['cp', 'cc']);
    await carregarGrifoProntoCpc('cp');
    await carregarGrifoProntoCpc('cc');
    expect(temGrifoProntoCp('CP', '6'), isTrue);
    expect(temGrifoProntoCp('CC', '1'), isTrue);
    expect(marcasGrifoProntoCp('CP', '6'), hasLength(4));
    expect(
      marcasGrifoProntoCp('CP', '6').map((m) => m.termo),
      contains('no lugar em que ocorreu a ação ou omissão'),
    );
    // Fora dos codigos com grifo, nada e inventado.
    expect(temGrifoProntoCp('XX', '1'), isFalse);
    expect(temGrifoProntoCp('CP', '0'), isFalse);
    expect(marcasGrifoProntoCp('XX', '1'), isEmpty);
    expect(
      resolverGrifoProntoCp(
        siglaLei: 'XX',
        numeroArtigo: '1',
        textoArtigo: 'Art. 1º. Texto qualquer do artigo.',
      ),
      isEmpty,
    );
  });

  test('grifo manual vence a sobreposicao sem apagar o pronto', () {
    const linha = 'lei anterior que o defina';
    final spans = spansLinhaComGrifosVacatio(
      linha,
      const Color(0xFFEB4768),
      const [
        GrifoTrechoVacatio(
          linha: 0,
          inicio: 0,
          fim: 12,
          cor: 'amarelo',
          texto: 'lei anterior',
          origem: 'pronto',
        ),
        GrifoTrechoVacatio(
          linha: 0,
          inicio: 4,
          fim: 12,
          cor: 'verde',
          texto: 'anterior',
          origem: 'manual',
        ),
      ],
    );
    expect(spans.map((s) => s.text).join(), linha);
    expect(
      spans.firstWhere((s) => s.text == 'lei ').style?.backgroundColor,
      GrifoTrechoVacatio.cores['amarelo'],
    );
    expect(
      spans.firstWhere((s) => s.text == 'anterior').style?.backgroundColor,
      GrifoTrechoVacatio.cores['verde'],
    );
  });

  test('caput grifado nao deixa o resto vermelho nem em negrito', () {
    // Print de Mason no art. 1: os dois "sem", fora do grifo,
    // apareciam vermelhos, maiores e em negrito porque a linha
    // comum inteira era tratada como marcador.
    const linha =
        'Não há crime sem lei anterior que o defina. Não há pena sem prévia cominação legal.';
    final spans = spansLinhaComGrifosVacatio(
      linha,
      const Color(0xFFEB4768),
      const [
        GrifoTrechoVacatio(
          linha: 0,
          inicio: 0,
          fim: 12,
          cor: 'verde',
          texto: 'Não há crime',
          origem: 'pronto',
        ),
        GrifoTrechoVacatio(
          linha: 0,
          inicio: 17,
          fim: 29,
          cor: 'amarelo',
          texto: 'lei anterior',
          origem: 'pronto',
        ),
      ],
    );
    expect(spans.map((s) => s.text).join(), linha);
    final fora = spans.firstWhere((s) => s.text == ' sem ');
    expect(fora.style?.backgroundColor, isNull);
    expect(fora.style?.color, isNull,
        reason: 'fora do grifo herda o branco do corpo, nunca o vermelho do marcador');
    expect(fora.style?.fontWeight, FontWeight.w400);
    final dentro = spans.firstWhere((s) => s.text == 'Não há crime');
    expect(dentro.style?.fontWeight, FontWeight.w400,
        reason: 'trecho grifado tambem nao fica em negrito');
    expect(dentro.style?.color, Colors.white);
  });

  testWidgets('interruptor e lista mostram tipo, importancia e anotacao',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    // Leitura de arquivo real dentro de testWidgets precisa de
    // runAsync, senao o relogio falso segura o IO e a trava trava.
    final textos = await tester.runAsync(_textosCp1a5);
    final resolvidos = resolverGrifoProntoCp(
      siglaLei: 'CP',
      numeroArtigo: '4',
      textoArtigo: textos![4]!,
    );
    var toquesBotao = 0;
    GrifoProntoResolvido? tocado;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              InterruptorGrifoProntoCp(
                ativo: true,
                aoTocar: () => toquesBotao++,
              ),
              const SizedBox(height: 16),
              ListaGrifoProntoCp(
                resolvidos: resolvidos,
                aoTocar: (pronto) => tocado = pronto,
              ),
            ],
          ),
        ),
      ),
    ));
    expect(
        find.byKey(const Key('interruptor-grifo-pronto')), findsOneWidget);
    expect(find.byKey(const Key('chavinha-grifo-pronto')), findsOneWidget);
    expect(find.text('Grifo pronto'), findsOneWidget);
    expect(find.text('Grifo pronto (3)'), findsOneWidget);
    expect(find.byKey(const Key('lista-grifo-pronto')), findsOneWidget);
    expect(find.byKey(const Key('painel-grifo-pronto')), findsNothing);
    // Com o asset generalizado carregado pelo teste anterior, o
    // CP art. 4 vem dele, nao da curadoria embutida: os tres
    // termos resolvidos sao de alcance, com essencial e alta.
    expect(find.text('Alcance'), findsWidgets);
    expect(find.text('Essencial'), findsWidgets);
    expect(find.text('Alta'), findsWidgets);
    expect(find.textContaining('Resultado depois: o efeito pode vir'),
        findsOneWidget);
    await tester.tap(find.byKey(const Key('interruptor-grifo-pronto')));
    expect(toquesBotao, 1);
    await tester.ensureVisible(find.byKey(const Key('grifo-pronto-item-2')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('grifo-pronto-item-2')));
    expect(tocado?.marca.tipo, TipoGrifoPronto.alcance);
    expect(tester.takeException(), isNull);
  });
}
