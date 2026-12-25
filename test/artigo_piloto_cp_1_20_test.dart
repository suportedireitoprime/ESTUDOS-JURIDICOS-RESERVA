import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:estudos_juridicos_flutter/artigo_piloto_cp_1_20.dart';

void main() {
  test('arts 1 a 20 do CP tem piloto, fora disso nao', () {
    for (var numero = 1; numero <= 20; numero++) {
      expect(ehPilotoCp1a20('CP', '$numero'), isTrue, reason: 'art $numero');
      expect(ehPilotoCp1a20('cp', 'Art. $numeroº'), isTrue);
    }
    expect(ehPilotoCp1a20('CP', '21'), isFalse);
    expect(ehPilotoCp1a20('CP', '0'), isFalse);
    expect(ehPilotoCp1a20('CC', '2'), isFalse);
  });

  test('arts novos tem conteudo proprio completo', () {
    for (var numero = 2; numero <= 20; numero++) {
      if (numero == 7) continue;
      final conteudo = conteudoArtigoCp(numero);
      expect(conteudo, isNotNull, reason: 'art $numero');
      expect(conteudo!.ideiaCentral, isNotEmpty);
      expect(conteudo.partes, isNotEmpty);
      expect(conteudo.passos.length, greaterThanOrEqualTo(3));
      expect(conteudo.raioLinhas.length, greaterThanOrEqualTo(4));
      expect(conteudo.termos.length, greaterThanOrEqualTo(4));
      expect(conteudo.diferencas.length, greaterThanOrEqualTo(2));
      expect(conteudo.pegadinhas.length, greaterThanOrEqualTo(3));
      for (final parte in conteudo.partes) {
        expect(
          parte.rotulo,
          isNot(contains('·')),
          reason: 'rotulo abreviado no art $numero',
        );
        expect(parte.ideia, isNotEmpty);
        expect(parte.detalhe, isNotEmpty);
      }
    }
    // Arts. 1 e 7 mantem o piloto proprio ja conferido.
    expect(conteudoArtigoCp(1), isNull);
    expect(conteudoArtigoCp(7), isNull);
  });

  test('main liga a folha aos arts 1 a 20', () {
    final main = File('lib/tela_artigo_aberto.dart').readAsStringSync();
    expect(main, contains("import 'artigo_piloto_cp_1_20.dart';"));
    expect(main, contains('ehPilotoCp1a20('));
    expect(main, contains('ConteudoPilotoCp1a20('));
  });

  Future<void> montar(WidgetTester tester, String numero, String aba) async {
    tester.view.physicalSize = const Size(360, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(
            size: Size(360, 900),
            textScaler: TextScaler.linear(1.3),
            disableAnimations: true,
          ),
          child: Scaffold(
            body: SingleChildScrollView(
              child: ConteudoPilotoCp1a20(
                numeroArtigo: numero,
                aba: aba,
                fonte: 18,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(
      tester.takeException(),
      isNull,
      reason: 'art $numero aba $aba estreita com fonte ampliada',
    );
  }

  testWidgets('ideia so central, sem caput nem outras ideias', (tester) async {
    await montar(tester, '13', 'Ideia');
    expect(find.text('IDEIA CENTRAL'), findsOneWidget);
    expect(find.text('Outras ideias'), findsNothing);
    expect(find.text('Central'), findsNothing);
    expect(find.text('Caput'), findsNothing);
    expect(find.text('Parágrafo 1º'), findsNothing);
    expect(find.text('Parágrafo 2º'), findsNothing);
    expect(find.byKey(const Key('alternancia-partes-cp-art13')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('entenda unificada em folha completa sem alternancia', (
    tester,
  ) async {
    await montar(tester, '9', 'Entenda');
    expect(
      find.byKey(const Key('folha-mapa-artigo-cp-art9-entenda')),
      findsOneWidget,
    );
    expect(find.text('Efeitos civis podem ser exigidos aqui.'), findsOneWidget);
    // A melhor parte do Raio-X mora na mesma folha: desmontagem em
    // pergunta e resposta, sem aba separada.
    expect(find.text('Desmontando o artigo'), findsOneWidget);
    expect(find.text('Dois efeitos, dois caminhos'), findsOneWidget);
    expect(find.text('Passo a passo'), findsOneWidget);

    await montar(tester, '20', 'Entenda');
    expect(
      find.byKey(const Key('folha-mapa-artigo-cp-art20-entenda')),
      findsOneWidget,
    );
    expect(find.text('Errar a pessoa não isenta de pena.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('arts 7 e 8 com ideia so central e folha completa', (
    tester,
  ) async {
    await montar(tester, '7', 'Ideia');
    expect(find.text('IDEIA CENTRAL'), findsOneWidget);
    expect(find.text('OUTRAS IDEIAS'), findsNothing);
    expect(find.text('Caput'), findsNothing);

    final conteudo8 = conteudoArtigoCp(8);
    expect(conteudo8, isNotNull);
    expect(conteudo8!.partes.map((parte) => parte.rotulo).toList(), [
      'Caput',
      'Penas diversas',
      'Penas idênticas',
      'Mesmo crime',
    ]);

    await montar(tester, '8', 'Ideia');
    expect(find.text('IDEIA CENTRAL'), findsOneWidget);
    expect(find.text('Outras ideias'), findsNothing);
    expect(find.text('Caput'), findsNothing);
    expect(find.text('Penas idênticas'), findsNothing);
    expect(tester.takeException(), isNull);

    await montar(tester, '8', 'Entenda');
    expect(
      find.byKey(const Key('folha-mapa-artigo-cp-art8-entenda')),
      findsOneWidget,
    );
    expect(
      find.text('Pena diferente lá fora reduz a pena daqui.'),
      findsOneWidget,
    );

    expect(find.text('Desmontando o artigo'), findsOneWidget);
    expect(find.text('O desconto só vale pelo mesmo crime.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('art 2 no metodo leigo, piloto sem escalar', () {
    final conteudo = conteudoArtigoCp(2);
    expect(conteudo, isNotNull);
    expect(conteudo!.ideiaCentral, contains('lei nova ajuda'));
    for (final texto in [conteudo.ideiaCentral, conteudo.complemento]) {
      expect(texto, isNot(contains('lei posterior')));
      expect(texto, isNot(contains('efeitos penais')));
      expect(texto, isNot(contains('cessam')));
    }
    expect(conteudo.complemento, contains('para de cumprir a pena'));
    expect(conteudo.explicacaoResumo, contains('duas datas'));
    expect(conteudo.explicacaoResumo, isNot(contains('olhar para frente')));
    final titulos = conteudo.passos.map((passo) => passo.titulo).toList();
    expect(titulos.any((titulo) => titulo.contains('Caso 1')), isTrue);
    expect(titulos.any((titulo) => titulo.contains('Caso 2')), isTrue);
    expect(conteudo.exemploTitulo, isNot(contains('Exemplo inventado')));
    expect(conteudo.exemploTexto, contains('Carlos'));
    expect(conteudo.exemploTexto, contains('2020'));
    expect(conteudo.exemploTexto, contains('2026'));
    expect(conteudo.exemploTexto, contains('para de cumprir a pena'));
  });

  testWidgets('todas as abas dos arts novos cabem estreitas', (tester) async {
    for (final numero in ['2', '5', '14', '18']) {
      for (final aba in [
        'Ideia',
        'Entenda',
        'Exemplo',
        'Diferenças',
        'Pegadinhas',
      ]) {
        await montar(tester, numero, aba);
        expect(find.byType(ConteudoPilotoCp1a20), findsOneWidget);
      }
    }
  });
}
