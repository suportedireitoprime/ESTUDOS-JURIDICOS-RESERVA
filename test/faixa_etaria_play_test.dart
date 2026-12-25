import 'package:estudos_juridicos_flutter/faixa_etaria_play.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class FakeFaixa implements FaixaEtariaGateway {
  FakeFaixa(this.valor);
  final FaixaEtariaPlay valor;
  @override
  Future<FaixaEtariaPlay> consultar() async => valor;
}

void main() {
  test('faixas oficiais e menor de idade', () {
    expect(const FaixaEtariaPlay(status: StatusFaixaEtaria.compartilhada, minima: 0, maxima: 12).menorDeIdade, isTrue);
    expect(const FaixaEtariaPlay(status: StatusFaixaEtaria.compartilhada, minima: 13, maxima: 15).rotulo, contains('13 a 15'));
    expect(const FaixaEtariaPlay(status: StatusFaixaEtaria.compartilhada, minima: 16, maxima: 17).menorDeIdade, isTrue);
    expect(const FaixaEtariaPlay(status: StatusFaixaEtaria.compartilhada, minima: 18).menorDeIdade, isFalse);
  });
  testWidgets('verificacao exigida mostra caminho Play Store', (tester) async {
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: CartaoFaixaEtariaPlay(gateway: FakeFaixa(const FaixaEtariaPlay(status: StatusFaixaEtaria.verificacaoExigida))))));
    await tester.pump();
    expect(find.text('Resolver na Play Store'), findsOneWidget);
  });
  testWidgets('sem sinal nao bloqueia', (tester) async {
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: CartaoFaixaEtariaPlay(gateway: FakeFaixa(const FaixaEtariaPlay(status: StatusFaixaEtaria.naoCompartilhada))))));
    await tester.pump();
    expect(find.textContaining('não compartilhada'), findsOneWidget);
  });
}
