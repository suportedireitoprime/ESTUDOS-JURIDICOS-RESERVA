import 'dart:io';

import 'package:estudos_juridicos_flutter/desktop_vacatio.dart';
import 'package:estudos_juridicos_flutter/janela_desktop.dart';
import 'package:estudos_juridicos_flutter/main.dart' hide TelaRadarLegislativo;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:estudos_juridicos_flutter/radar.dart';

void main() {
  test('rotas diretas e URL sincronizada ficam ligadas no codigo', () {
    final main = File('lib/main.dart').readAsStringSync();
    final urlWeb = File('lib/url_estrategia_web.dart').readAsStringSync();
    expect(urlWeb, contains('usePathUrlStrategy()'));
    expect(main, contains('onGenerateInitialRoutes'));
    expect(main, isNot(contains('home: const SplashVacatio')));
    expect(main, contains('TelaRotaNaoEncontradaEstudos'));
    expect(caminhoItemEstudos('biblioteca'), '/biblioteca');
    expect(caminhoItemEstudos('chat'), '/chat-juridico');
    expect(caminhoItemEstudos('inicio'), '/');
  });

  test('Biblioteca nao promete total inventado', () {
    final biblioteca = File('lib/biblioteca.dart').readAsStringSync();
    expect(biblioteca, isNot(contains('?? 2000')));
    expect(biblioteca, contains('totalReservaBiblioteca = 544'));
    expect(biblioteca, isNot(contains("+\${total")));
  });

  test('chat aceita alias, pergunta e segunda janela', () {
    final rota = analisarDeepLinkVacatio('/chat?pergunta=posse');
    expect(rota?.tipo, TipoRotaVacatio.chat);
    expect(rota?.parametros['pergunta'], 'posse');
    expect(rota?.caminhoInterno, '/chat-juridico?pergunta=posse');
    final janela = urlJanelaDesktopEstudos(
        Uri.parse('https://direitoprime.com.br/'),
        '/chat-juridico?pergunta=posse');
    expect(janela?.queryParameters['pergunta'], 'posse');
    expect(janela?.queryParameters['janela'], '1');
  });

  testWidgets('menu desktop tem rotulo, botao, selecionado e titulo inteiro',
      (tester) async {
    tester.view.physicalSize = const Size(1366, 768);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Row(children: [
          MenuLateralDesktopVacatio(
            itemAtivo: 'biblioteca',
            onSelecionar: (_) {},
            nomePerfil: 'Mason',
          ),
          const Expanded(child: SizedBox()),
        ]),
      ),
    ));
    expect(find.text('Estudos Jurídicos'), findsOneWidget);
    expect(
      tester.getSemantics(find.bySemanticsLabel('Biblioteca')),
      matchesSemantics(
        label: 'Biblioteca',
        isButton: true,
        hasSelectedState: true,
        isSelected: true,
        hasTapAction: true,
      ),
    );
    handle.dispose();
  });

  testWidgets('Radar com falha mostra erro e tentar de novo, sem zero falso',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      home: TelaRadarLegislativo(
        carregar: (_) async => throw StateError('sem rede'),
      ),
    ));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('Não foi possível carregar o Radar'), findsOneWidget);
    expect(find.text('Tentar de novo'), findsOneWidget);
    expect(find.text('Nenhuma proposição encontrada'), findsNothing);
  });
}
