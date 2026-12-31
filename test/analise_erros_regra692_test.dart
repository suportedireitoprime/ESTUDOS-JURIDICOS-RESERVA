import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('regra 692 sem botao morto da analise completa', () {
    final estudos = File('lib/estudos.dart').readAsStringSync();
    final biblioteca = File('lib/biblioteca.dart').readAsStringSync();
    final main = File('lib/main.dart').readAsStringSync();
    final offline = File('lib/offline.dart').readAsStringSync();
    final horus = File('lib/horus.dart').readAsStringSync();
    final checkout = File('lib/checkout_vacatio.dart').readAsStringSync();
    expect(estudos.contains("pushNamed('/videoaulas')") || estudos.contains('TelaVideoaulasDeferred()'), isTrue);
    expect(estudos.contains("pushNamed('/planos')") || estudos.contains('TelaPlanosVacatio()'), isTrue);
    expect(biblioteca.contains('Lembrete de leitura salvo'), isFalse);
    expect(biblioteca.contains("pushNamed('/ajustes/lembretes')"), isTrue);
    expect(main.contains("'/biblioteca':"), isTrue);
    expect(main.contains('Favoritos da Biblioteca.'), isFalse);
    expect(offline.contains("pushNamed('/biblioteca')"), isTrue);
    expect(horus.contains("rotulo: 'Alto-falante'"), isFalse);
    expect(checkout.contains('timeout(const Duration(seconds: 30))'), isTrue);
  });
}
