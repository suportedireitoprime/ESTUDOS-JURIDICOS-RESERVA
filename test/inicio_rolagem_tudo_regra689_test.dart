import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('regra 689 Inicio inteiro sem erro igual ao de Resumos', () {
    final main = File('lib/main.dart').readAsStringSync();
    final audiobooks =
        File('lib/audiobooks_secao_inicio.dart').readAsStringSync();
    final secoes = File('lib/secoes_inicio.dart').readAsStringSync();
    final ferramentas =
        File('lib/ferramentas_carrossel.dart').readAsStringSync();
    // Painel vermelho, busca e fileira de acoes isolados,
    // igual as secoes da regra 688.
    expect(main.contains("Key('inicio-painel-busca-isolado')"), isTrue);
    expect(main.contains("Key('inicio-acoes-isoladas')"), isTrue);
    // Audiobooks: indice montado na carga, card sem varrer
    // o catalogo recalculando slug a cada montagem.
    expect(audiobooks.contains('_indiceLivros'), isTrue);
    expect(audiobooks.contains('livroDoAudiobookInicio(_livros, a)'),
        isFalse);
    // Fronteira de pintura dentro do zoom do card, igual
    // Pratique.
    expect(audiobooks.contains("Key('audiobooks-card-isolado-\$index')"),
        isTrue);
    // Secoes e carrosseis seguem isolados da regra 688.
    expect(secoes.contains("Key('inicio-secao-\$nome')"), isTrue);
    expect(ferramentas.contains('child: cartaoEstatico'), isTrue);
  });
}
