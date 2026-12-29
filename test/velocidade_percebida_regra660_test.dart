import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:estudos_juridicos_flutter/login.dart'
    show validarEmailVacatio;
import 'package:estudos_juridicos_flutter/velocidade_percebida_estudos.dart';

void main() {
  group('regra 660, Lei de Postel e validacao na hora', () {
    test('email digitado do jeito da pessoa e arrumado sozinho', () {
      expect(
        normalizarEmailEstudos('  Maria.Silva@Gmail,com '),
        'maria.silva@gmail.com',
      );
      expect(normalizarEmailEstudos('maria@@gmail.com'), 'maria@gmail.com');
      expect(emailValidoEstudos(' Maria@Gmail,com '), isTrue);
      expect(validarEmailVacatio(' Maria@Gmail,com '), isNull);
    });

    test('erro diz o que falta, antes de enviar', () {
      expect(erroEmailEstudos('maria'), contains('Falta o @'));
      expect(erroEmailEstudos('maria@gmail'), contains('Falta o ponto'));
      expect(erroEmailEstudos('maria@gmial.com'), contains('gmail.com'));
      expect(erroEmailEstudos('maria@gmail.com'), isNull);
      expect(erroSenhaEstudos('123'), contains('6 caracteres'));
      expect(erroSenhaEstudos('123456'), isNull);
    });
  });

  testWidgets('etapas, esqueleto, selo e mostrar aos poucos', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListView(
            children: const [
              ProgressoEtapasEstudos(
                etapas: ['Procurando nas leis', 'Organizando'],
                etapaAtual: 1,
                detalhe: '12 resultados já achados.',
                prazoTexto: 'Costuma levar poucos segundos.',
              ),
              SizedBox(height: 12),
              EsqueletoListaEstudos(linhas: 2),
              SizedBox(height: 12),
              SeloPadraoEstudos(),
              MostrarAosPoucosEstudos(
                filhos: [
                  Text('Opção 1'),
                  Text('Opção 2'),
                  Text('Opção 3'),
                  Text('Opção 4'),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    expect(find.text('Organizando'), findsWidgets);
    expect(find.text('12 resultados já achados.'), findsOneWidget);
    expect(find.byKey(const Key('esqueleto-lista-estudos')), findsOneWidget);
    expect(find.text('Mais escolhido'), findsOneWidget);
    expect(find.text('Opção 4'), findsNothing);
    await tester.tap(find.byKey(const Key('mostrar-aos-poucos-botao')));
    await tester.pump();
    expect(find.text('Opção 4'), findsOneWidget);
    expect(find.text('Mostrar menos'), findsOneWidget);
  });
}
