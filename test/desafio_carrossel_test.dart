// Trava regras 567, 573 e 575: desafio diario centralizado so
// com o dia de hoje, laterais vazias discretas sem conteudo
// de ontem ou amanha, sem sobrepor a linha de cima, sem
// overflow em tela estreita e fonte ampliada, botao Fazer
// desafio sem comecar e Continuar desafio comecado.
import 'dart:io';

import 'package:estudos_juridicos_flutter/praticar_padrao_estudos.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget _app(int feito, {double fonte = 1}) => MaterialApp(
      home: Scaffold(
        body: MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(fonte)),
          child: ListView(children: [
            const Text('0 de 23675 lições concluídas'),
            const SizedBox(height: 16),
            DesafioHojePraticarEstudos(
              cor: Colors.blue,
              meta: 20,
              feitoHoje: feito,
              unidade: 'cards',
              onComecar: () {},
              onVerTodos: () {},
              sequencia: const SequenciaDesafioEstudos(
                atual: 0,
                recorde: 0,
                hojeFeito: false,
                quebrou: false,
                semana: [false, false, false, false, false, false, false],
              ),
            ),
          ]),
        ),
      ),
    );

void main() {
  testWidgets('so hoje centro, laterais vazias sem vizinho', (tester) async {
    tester.view.physicalSize = const Size(390, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_app(0));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byKey(const Key('desafio-carrossel')), findsOneWidget);
    expect(find.byKey(const Key('desafio-carrossel-hoje')), findsOneWidget);
    expect(find.text('Fazer desafio'), findsOneWidget);
    expect(find.text('Continuar desafio'), findsNothing);
    // Hoje centralizado, laterais vazias discretas.
    expect(find.byKey(const Key('desafio-lateral-esquerda-vazia')),
        findsOneWidget);
    expect(find.byKey(const Key('desafio-lateral-direita-vazia')),
        findsOneWidget);
    expect(find.byKey(const Key('desafio-carrossel-ontem')), findsNothing);
    expect(find.byKey(const Key('desafio-carrossel-amanha')), findsNothing);
    expect(find.text('Ontem'), findsNothing);
    expect(find.text('Amanhã'), findsNothing);
    final carrossel =
        tester.getRect(find.byKey(const Key('desafio-carrossel')));
    expect(carrossel.height, lessThanOrEqualTo(230));
    expect(find.byKey(const Key('desafio-sequencia')), findsOneWidget);
    expect(find.textContaining('recorde'), findsOneWidget);
    final hoje = tester.getRect(find.byKey(const Key('desafio-carrossel-hoje')));
    expect((hoje.center.dx - 195).abs(), lessThan(2));
    expect(hoje.left, greaterThan(0));
    expect(hoje.right, lessThan(390));
    // Sem sobreposicao com a linha de cima.
    final linha = tester.getRect(find.textContaining('lições concluídas'));
    expect(hoje.top, greaterThan(linha.bottom));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('comecado vira Continuar, fonte ampliada sem erro',
      (tester) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_app(3, fonte: 1.6));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Continuar desafio'), findsOneWidget);
    expect(find.text('Fazer desafio'), findsNothing);
    expect(find.byKey(const Key('desafio-sequencia')), findsOneWidget);
    expect(find.textContaining('recorde'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  test('fonte regra 567 nas tres telas', () {
    final padrao = File('lib/praticar_padrao_estudos.dart').readAsStringSync();
    final licoes = File('lib/licoes_estrutura.dart').readAsStringSync();
    expect(padrao, contains('CarrosselDesafioDiarioEstudos'));
    expect(padrao, contains('desafio-lateral-esquerda-vazia'));
    expect(padrao, isNot(contains('desafio-carrossel-amanha')));
    expect(padrao, isNot(contains('viewportFraction: .86')));
    expect(padrao, contains("'Fazer desafio'"));
    expect(padrao, contains("'Continuar desafio'"));
    expect(padrao, isNot(contains('Começar desafio')));
    expect(licoes, contains('CarrosselDesafioDiarioEstudos'));
    expect(licoes, contains("'Fazer desafio'"));
    // Regra 575: alturas compactas nas tres telas.
    expect(padrao, contains('alturaBase: sequencia == null ? 192 : 230'));
    expect(padrao, contains('alturaBase: 126'));
    expect(padrao, contains('alturaMinima: 44'));
    expect(licoes, contains('alturaBase: 238')); // regra 681, cartao compacto escondido
    expect(licoes, contains('alturaBase: 138'));
    expect(padrao, isNot(contains('alturaBase: sequencia == null ? 210 : 254')));
    expect(licoes, isNot(contains('alturaBase: 288')));
    // Regra 681: cartao vivo por dentro, fora da interface,
    // sem chamada na tela de Licoes.
    expect(licoes, contains('class _CartaoDesafioDiarioLicoes'));
    expect(licoes, contains('regra 681 desafios escondidos'));
  });
}
