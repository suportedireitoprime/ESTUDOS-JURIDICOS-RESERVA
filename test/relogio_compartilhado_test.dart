import 'package:estudos_juridicos_flutter/tema_estudos.dart';
import 'package:flutter_test/flutter_test.dart';

// Regra 623: contagens iguais dividem um relogio so, cada
// assinatura mantem o prazo e cancelar uma nao para a outra.
void main() {
  test('relogio compartilhado dispara e cancela por assinatura', () async {
    var batidasA = 0;
    var batidasB = 0;
    final a = RelogioCompartilhadoEstudos.aCada(
      const Duration(milliseconds: 20),
      (_) => batidasA++,
    );
    final b = RelogioCompartilhadoEstudos.aCada(
      const Duration(milliseconds: 20),
      (assinatura) {
        batidasB++;
        if (batidasB == 2) assinatura.cancel();
      },
    );
    expect(RelogioCompartilhadoEstudos.assinaturasAtivas, 2);

    await Future<void>.delayed(const Duration(milliseconds: 95));
    a.cancel();

    expect(batidasA, greaterThanOrEqualTo(3));
    expect(batidasB, 2);
    expect(a.ativa, isFalse);
    expect(b.ativa, isFalse);
    expect(RelogioCompartilhadoEstudos.assinaturasAtivas, 0);
  });
}
