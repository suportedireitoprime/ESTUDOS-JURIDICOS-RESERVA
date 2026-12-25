// Trava regra 564: Continuar e Ver todos na mesma linha,
// Continuar grande com reflexo, Ver todos compacto. Desafio
// feito some o card grande e fica faixa compacta com selo,
// pontuacao, contagem ate meia-noite de Brasilia e Ver todos.
import 'dart:io';

import 'package:estudos_juridicos_flutter/praticar_padrao_estudos.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('contagem ate meia-noite de Brasilia', () {
    // 23:25 em Brasilia e 02:25 UTC do dia seguinte, faltam 35 min.
    expect(
      duracaoAteMeiaNoiteBrasilia(DateTime.utc(2026, 12, 24, 2, 25)),
      const Duration(minutes: 35),
    );
    // Meio-dia de Brasilia, 15:00 UTC, faltam 12 horas.
    expect(
      duracaoAteMeiaNoiteBrasilia(DateTime.utc(2026, 12, 23, 15)),
      const Duration(hours: 12),
    );
    expect(formatarContagemDesafio(const Duration(hours: 4, minutes: 2, seconds: 3)),
        '04:02:03');
  });

  testWidgets('pendente botoes mesma linha, feito compacto', (tester) async {
    tester.view.physicalSize = const Size(390, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DesafioHojePraticarEstudos(
            cor: Colors.blue,
            meta: 20,
            feitoHoje: 3,
            unidade: 'cards',
            onComecar: () {},
            onVerTodos: () {},
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    final comecar = tester.getRect(find.text('Continuar desafio'));
    final verTodos = tester.getRect(find.text('Ver todos'));
    expect((comecar.center.dy - verTodos.center.dy).abs(), lessThan(4));
    expect(find.byKey(const Key('desafio-botao-reflexo')), findsOneWidget);
    expect(find.byKey(const Key('desafio-feito-compacto')), findsNothing);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DesafioHojePraticarEstudos(
            cor: Colors.blue,
            meta: 20,
            feitoHoje: 20,
            unidade: 'cards',
            onComecar: () {},
            onVerTodos: () {},
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byKey(const Key('desafio-feito-compacto')), findsOneWidget);
    expect(find.text('Feito'), findsOneWidget);
    expect(find.textContaining('250 pts'), findsOneWidget);
    expect(find.textContaining('Próximo desafio em'), findsOneWidget);
    expect(find.text('Ver todos'), findsOneWidget);
    expect(find.text('Continuar desafio'), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  test('fonte regra 564 nas tres telas', () {
    final padrao = File('lib/praticar_padrao_estudos.dart').readAsStringSync();
    final licoes = File('lib/licoes_estrutura.dart').readAsStringSync();
    expect(padrao, contains('BotaoDesafioReflexoEstudos'));
    expect(padrao, contains('CardDesafioFeitoCompactoEstudos'));
    expect(padrao, contains('duracaoAteMeiaNoiteBrasilia'));
    expect(licoes, contains('BotaoDesafioReflexoEstudos'));
    expect(licoes, contains('CardDesafioFeitoCompactoEstudos'));
    expect(licoes, contains("'Continuar desafio'"));
    expect(licoes, contains("'Fazer desafio'"));
    expect(licoes, isNot(contains("child: const Text('Ver todos os desafios')")));
  });
}
