import 'package:estudos_juridicos_flutter/artigo_grifo_pronto_cp.dart';
import 'package:flutter_test/flutter_test.dart';

import 'apoio_leis_disco.dart';

void main() {
  test('regra 686 interruptor so onde ha marca, CPP art. 3 resolve',
      () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    // Sem marca carregada e fora da reserva, nada de chavinha
    // prometendo grifo que nao aparece, relato do CPP art. 3.
    expect(temGrifoPronto('cpp', '3'), isFalse);
    expect(temGrifoPronto('lei-inexistente', '1'), isFalse);
    await semearCacheGrifoDoDisco(['cpp', 'cc', 'cf88']);
    await carregarGrifoProntoCpc('cpp');
    await carregarGrifoProntoCpc('cc');
    await carregarGrifoProntoCpc('cf88');
    expect(temGrifoPronto('cpp', '3º'), isTrue);
    final resolvidos = resolverGrifoPronto(
      siglaLei: 'cpp',
      numeroArtigo: '3º',
      textoArtigo:
          'Art. 3º. A lei processual penal admitirá interpretação '
          'extensiva e aplicação analógica, bem como o suplemento '
          'dos princípios gerais de direito.',
    );
    expect(resolvidos, isNotEmpty);
    expect(resolvidos.every((r) => r.grifo.origem == 'pronto'), isTrue);
    // Artigo com letra exato, sem misturar com o caput.
    expect(temGrifoPronto('cpp', '3-C'), isTrue);
    expect(
      marcasGrifoPronto('cpp', '3-C').map((m) => m.termo),
      isNot(marcasGrifoPronto('cpp', '3').map((m) => m.termo)),
    );
    // Milhar com ponto casa com a chave sem ponto do banco.
    expect(chaveGrifoPronto('1.000'), '1000');
    expect(temGrifoPronto('cc', '1.000'), isTrue);
    // Slug da lei, nao sigla com barra.
    expect(temGrifoPronto('cf88', '5'), isTrue);
    expect(temGrifoPronto('CF/88', '5'), isTrue);
  });
}
