// Travas das regras 476 e 507, detalhes de design do reel de Wesley:
// pulsar para confirmar, expandir cartao, icone com desfoque,
// elastico, revelar com mascara, escurecer fundo, uso frequente
// primeiro e Lei de Fitts. Itens 9 e 10 nao apareciam no quadro
// conferido, nada inventado para eles.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:estudos_juridicos_flutter/detalhes_design_estudos.dart';

void main() {
  testWidgets('confirmar pulsa, elastico e alvo grande de Fitts', (
    tester,
  ) async {
    var toques = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BotaoConfirmarPulsoEstudos(
            texto: 'Entrar',
            icone: Icons.arrow_forward,
            onPressed: () => toques++,
          ),
        ),
      ),
    );
    expect(find.byKey(const Key('botao-confirmar-pulso')), findsOneWidget);
    expect(find.byKey(const Key('botao-confirmar-elastico')), findsOneWidget);
    final tamanho = tester.getSize(find.byType(FilledButton));
    expect(tamanho.height, 56);
    expect(tamanho.width, greaterThan(300));
    await tester.tap(find.text('Entrar'));
    expect(toques, 1);
  });

  testWidgets('cartao expande elastico revelando com mascara e desfoque', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: CartaoExpansivelElasticoEstudos(
            titulo: 'Detalhe',
            icone: Icons.gavel,
            cor: Colors.amber,
            child: Text('Conteudo revelado'),
          ),
        ),
      ),
    );
    expect(find.text('Conteudo revelado'), findsNothing);
    expect(find.byKey(const Key('icone-desfoque-brilho')), findsOneWidget);
    await tester.tap(find.text('Detalhe'));
    await tester.pumpAndSettle();
    expect(find.text('Conteudo revelado'), findsOneWidget);
    expect(find.byKey(const Key('cartao-expansivel-elastico')), findsOneWidget);
    expect(find.byKey(const Key('cartao-revelar-mascara')), findsOneWidget);
  });

  testWidgets('uso frequente primeiro com alvo maior', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: AtalhosUsoFrequenteEstudos(
            itens: [
              ItemUsoFrequenteEstudos(
                titulo: 'Pouco usado',
                icone: Icons.book,
                cor: Colors.blue,
                usos: 2,
              ),
              ItemUsoFrequenteEstudos(
                titulo: 'Muito usado',
                icone: Icons.gavel,
                cor: Colors.red,
                usos: 40,
              ),
            ],
          ),
        ),
      ),
    );
    final muito = tester.getTopLeft(find.text('Muito usado')).dy;
    final pouco = tester.getTopLeft(find.text('Pouco usado')).dy;
    expect(muito, lessThan(pouco));
    expect(find.text('Mais usado'), findsOneWidget);
    expect(
      tester
          .getSize(find.byKey(const Key('atalho-frequente-Muito usado')))
          .height,
      64,
    );
  });

  test('fundo escurecido e login ligado no componente unico', () {
    final design = File('lib/design_vacatio.dart').readAsStringSync();
    final login = File('lib/login.dart').readAsStringSync();
    expect(design, contains('barrierColor: const Color(0xB8000000)'));
    expect(login, contains('BotaoConfirmarPulsoEstudos'));
    expect(login, contains("import 'detalhes_design_estudos.dart';"));
  });

  testWidgets('reel 20 animacoes erro inline e check com confetes',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Column(children: [
            ErroInlineEstudos(texto: 'Faltou o .com', erro: true),
            ConfirmacaoCheckConfetesEstudos(),
            ProgressoCapsulaEstudos(valor: .85, rotulo: 'enviando'),
            PrecoTrocaAnimadaEstudos(preco: 'R\$ 99,90'),
          ]),
        ),
      ),
    );
    expect(find.byKey(const Key('erro-inline-estudos')), findsOneWidget);
    expect(find.text('Faltou o .com'), findsOneWidget);
    expect(
        find.byKey(const Key('confirmacao-check-confetes')), findsOneWidget);
    expect(find.byKey(const Key('confirmacao-confetes')), findsOneWidget);
    expect(find.text('85%'), findsOneWidget);
    await tester.pumpAndSettle();
  });

  testWidgets('reel 20 animacoes segurar confirma e mais um sobe',
      (tester) async {
    var confirmados = 0;
    var adicionados = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(children: [
            SegurarParaConfirmarEstudos(
              texto: 'Excluir',
              onConfirmado: () => confirmados++,
            ),
            ContadorMaisUmEstudos(
              onTap: () => adicionados++,
              child: const SizedBox(
                  width: 120, height: 48, child: Text('Adicionar')),
            ),
          ]),
        ),
      ),
    );
    final gesto =
        await tester.startGesture(tester.getCenter(find.text('Excluir')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
    await gesto.up();
    expect(confirmados, 1);
    await tester.tap(find.text('Adicionar'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(adicionados, 1);
    expect(find.byKey(const Key('contador-mais-um-selo')), findsOneWidget);
    await tester.pumpAndSettle();
  });

  test('reel 20 animacoes ligado nos lugares reais regra 507', () {
    final login = File('lib/login.dart').readAsStringSync();
    final checkout = File('lib/checkout_vacatio.dart').readAsStringSync();
    final conta = File('lib/conta_planos.dart').readAsStringSync();
    final design = File('lib/design_vacatio.dart').readAsStringSync();
    final agentes = File('AGENTS.md').readAsStringSync();
    expect(login, contains('ErroInlineEstudos'));
    // Regra 657: sucesso do checkout na tela motion em escala.
    expect(checkout, contains('SucessoTelaMotionEstudos'));
    expect(conta, contains("Key('aviso-empilhado-estudos')"));
    expect(design, contains('selo-sino-'));
    expect(agentes, contains('507. Reel 20 animacoes'));
  });
}
