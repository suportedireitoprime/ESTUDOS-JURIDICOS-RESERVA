import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:estudos_juridicos_flutter/card_animacao_elegante.dart';
import 'package:estudos_juridicos_flutter/inicio_personagens.dart';

void main() {
  test('regra 587 fontes do Inicio sem relogio interno de card', () {
    const arquivos = [
      'lib/card_animacao_elegante.dart',
      'lib/inicio_personagens.dart',
      'lib/secoes_inicio.dart',
      'lib/ferramentas_carrossel.dart',
      'lib/audiobooks_secao_inicio.dart',
    ];
    for (final arquivo in arquivos) {
      final fonte = File(arquivo).readAsStringSync();
      expect(fonte, isNot(contains('.repeat()')), reason: arquivo);
      expect(fonte, isNot(contains('.forward()')), reason: arquivo);
    }
    final inicio = File('lib/inicio.dart').readAsStringSync();
    expect(inicio, contains('BrilhoAmbiente(prata: true, animar: false)'));
    expect(inicio, contains('animar: false'));
    final main = File('lib/main.dart').readAsStringSync();
    expect(main, contains("animarCapa: titulo != 'Início'"));
    expect(AnimacaoCardEleganteEstudos.duracaoEntrada, Duration.zero);
    expect(AnimacaoCardEleganteEstudos.duracaoPressao, Duration.zero);
    expect(AnimacaoCardEleganteEstudos.escalaPressao, 1);
  });

  testWidgets('regra 587 card parado preserva clique e imagem', (tester) async {
    var toques = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CardAnimadoEleganteEstudos(
            chaveCard: 'inicio-parado',
            indice: 2,
            raio: 22,
            child: Material(
              color: Colors.blue,
              child: InkWell(
                key: const Key('inicio-parado'),
                onTap: () => toques++,
                child: const PersonagemPilulas2D(tamanho: 120),
              ),
            ),
          ),
        ),
      ),
    );
    expect(find.byType(AnimatedScale), findsNothing);
    expect(find.byType(AnimatedOpacity), findsNothing);
    expect(find.byType(CustomPaint), findsWidgets);
    await tester.tap(find.byKey(const Key('inicio-parado')));
    await tester.pump();
    expect(toques, 1);
  });
}
