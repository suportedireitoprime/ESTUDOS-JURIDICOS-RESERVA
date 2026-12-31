import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('regra 688 rolagem do Inicio sem lagada em Resumos', () {
    final secoes = File('lib/secoes_inicio.dart').readAsStringSync();
    final main = File('lib/main.dart').readAsStringSync();
    final ferramentas =
        File('lib/ferramentas_carrossel.dart').readAsStringSync();
    final rolagem = File('lib/rolagem_fluida.dart').readAsStringSync();
    final audiobooks =
        File('lib/audiobooks_secao_inicio.dart').readAsStringSync();
    // Cada secao com fronteira de pintura propria e parte
    // nomeada, sem bloco unico gigante na lista da home.
    expect(secoes.contains("Key('inicio-secao-\$nome')"), isTrue);
    expect(secoes.contains("'licoes-resumos'"), isTrue);
    expect(main.contains("secoesInicio('pratique')"), isTrue);
    expect(main.contains("secoesInicio('aprenda')"), isTrue);
    expect(main.contains("secoesInicio('licoes-resumos')"), isTrue);
    expect(main.contains("secoesInicio('topo')"), isFalse);
    // Card estatico fora do AnimatedBuilder nos 4 carrosseis:
    // so escala e opacidade remontam por quadro.
    expect(ferramentas.contains('child: cartaoEstatico'), isTrue);
    expect(rolagem.contains('child: card,'), isTrue);
    expect(audiobooks.contains('child: conteudo,'), isTrue);
  });
}
