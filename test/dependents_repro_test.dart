// Reproducao da assertion framework.dart '_dependents.isEmpty'
// vista no Galaxy em 2026-12-23 (tela vermelha na abertura).
//
// Cada cenario isola uma hipotese. Rodar um por vez:
//   flutter test test/dependents_repro_test.dart --plain-name '<nome>'
// O cenario que falhar nomeia o widget na stack da assertion.
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:estudos_juridicos_flutter/main.dart';
import 'package:estudos_juridicos_flutter/onboarding.dart';
import 'package:estudos_juridicos_flutter/splash.dart';
import 'package:estudos_juridicos_flutter/transicoes_pagina.dart';
import 'package:estudos_juridicos_flutter/design_vacatio.dart';

void _semErro(WidgetTester tester, String etapa) {
  final erro = tester.takeException();
  expect(erro, isNull, reason: 'assertion na etapa: $etapa -> $erro');
}

void main() {
  // Hipotese 1: abertura real completa, splash saindo, Início com
  // carrosséis infinitos, troca das 5 abas e volta, resize e
  // teclado (MediaQuery muda e o builder do MaterialApp reconstrói
  // o Overlay que envolve o Navigator com GlobalKey).
  testWidgets('repro abertura real abas resize teclado', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(
      home: SplashVacatio(
        child: PortaoAuthVacatio(
          testeSemLogin: true,
          child: TelaPrincipal(),
        ),
      ),
    ));
    await tester.pump();
    _semErro(tester, 'primeiro quadro');
    await tester.pump(const Duration(seconds: 4));
    _semErro(tester, 'splash saiu');
    await tester.pump(const Duration(seconds: 3));
    _semErro(tester, 'inicio assentado carrosseis andando');

    // Rola o Início até o fim e volta: monta e desmonta seções
    // com SomenteVisivelEstudos dentro dos carrosséis.
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -2400));
    await tester.pump(const Duration(seconds: 2));
    _semErro(tester, 'rolou inicio ate embaixo');
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 2400));
    await tester.pump(const Duration(seconds: 2));
    _semErro(tester, 'voltou ao topo');

    // Troca as 5 abas pelo rodapé e volta ao Início: reordena o
    // Stack da TransicaoAbasEstudos com as abas vivas.
    for (final rotulo in ['Vade Mecum', 'Aulas', 'Biblioteca', 'Tutoriais', 'Início']) {
      await tester.tap(find.text(rotulo).last);
      await tester.pump(const Duration(milliseconds: 600));
      _semErro(tester, 'aba $rotulo');
      await tester.pump(const Duration(seconds: 2));
      _semErro(tester, 'aba $rotulo assentada');
    }

    // Resize e teclado: MediaQuery muda, builder reconstrói.
    tester.view.physicalSize = const Size(2400, 1080);
    await tester.pump(const Duration(seconds: 1));
    _semErro(tester, 'resize paisagem');
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.viewInsets = const FakeViewPadding(bottom: 900);
    await tester.pump(const Duration(seconds: 1));
    _semErro(tester, 'teclado abriu');
    tester.view.viewInsets = FakeViewPadding.zero;
    await tester.pump(const Duration(seconds: 1));
    _semErro(tester, 'teclado fechou');

    await tester.pumpWidget(const SizedBox.shrink());
    _semErro(tester, 'desmontagem total');
  });

  // Hipotese 2: Overlay no builder envolvendo o Navigator com
  // GlobalKey, e o filho trocando de forma (PortaoGoogleEstudos
  // trocando o aplicativo pela tela de bloqueio e voltando).
  // GlobalKey reparentado no mesmo quadro em que InheritedWidgets
  // do ramo antigo desativam é o gatilho clássico da assertion.
  testWidgets('repro overlay navigator globalkey troca de forma',
      (tester) async {
    final nav = GlobalKey<NavigatorState>();
    var bloqueado = false;
    late StateSetter trocar;
    await tester.pumpWidget(MaterialApp(
      navigatorKey: nav,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(padding: EdgeInsets.zero),
        child: Overlay(initialEntries: [
          OverlayEntry(
            builder: (_) => StatefulBuilder(builder: (context, setState) {
              trocar = setState;
              return bloqueado
                  ? const ColoredBox(color: Colors.black)
                  : (child ?? const SizedBox.shrink());
            }),
          ),
        ]),
      ),
      home: Scaffold(
        body: Builder(
          builder: (context) => Text(
            Theme.of(context).brightness.name,
            textDirection: TextDirection.ltr,
          ),
        ),
      ),
    ));
    await tester.pump();
    _semErro(tester, 'montou');
    trocar(() => bloqueado = true);
    await tester.pump();
    _semErro(tester, 'bloqueou, navigator desativado');
    trocar(() => bloqueado = false);
    await tester.pump();
    _semErro(tester, 'desbloqueou, navigator reparentado');
    await tester.pumpWidget(const SizedBox.shrink());
    _semErro(tester, 'desmontagem');
  });

  // Hipotese 3: TransicaoAbasEstudos reordenando o Stack com
  // filhos que dependem de InheritedWidget (SomenteVisivelEstudos
  // depende de ModalRoute, MediaQuery e Scrollable) e troca
  // rápida de aba no meio da animação de 420 ms.
  testWidgets('repro transicao abas troca rapida', (tester) async {
    var indice = 0;
    late StateSetter trocar;
    Widget aba(int i) => ListView(
          children: [
            for (var j = 0; j < 20; j++)
              SomenteVisivelEstudos(
                aoMudar: (_) {},
                child: SizedBox(height: 120, child: Text('aba $i item $j')),
              ),
          ],
        );
    await tester.pumpWidget(MaterialApp(
      home: StatefulBuilder(builder: (context, setState) {
        trocar = setState;
        return TransicaoAbasEstudos(
          index: indice,
          children: [aba(0), aba(1), aba(2), aba(3), aba(4)],
        );
      }),
    ));
    await tester.pump(const Duration(seconds: 1));
    _semErro(tester, 'montou');
    for (final destino in [1, 2, 3, 4, 0, 3, 1, 0]) {
      trocar(() => indice = destino);
      // Troca de novo no meio do deslize, sem assentar.
      await tester.pump(const Duration(milliseconds: 120));
      _semErro(tester, 'meio do deslize para $destino');
    }
    await tester.pump(const Duration(seconds: 2));
    _semErro(tester, 'assentou');
    await tester.pumpWidget(const SizedBox.shrink());
    _semErro(tester, 'desmontagem');
  });
}
