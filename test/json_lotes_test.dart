import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:estudos_juridicos_flutter/json_lotes.dart';

void main() {
  test('decodifica NDJSON em lotes ignorando linha vazia', () async {
    final objetos = await decodificarObjetosEmLotes(
      '{"a":1}\n\n{"a":2}\n{"a":3}\n',
      tamanhoLote: 2,
    );
    expect(objetos.map((o) => o['a']).toList(), [1, 2, 3]);
  });

  test('catalogos grandes em NDJSON com cache e lotes, regra 185', () {
    // Assets grandes nao voltam a JSON unico decodificado na
    // transicao de entrada.
    for (final asset in const [
      'assets/mapas/codigo_civil_todos_artigos_piloto.ndjson',
      'assets/mapas/codigo_penal_todos_artigos_piloto.ndjson',
      'assets/mapas/estatuto_oab_todos_artigos_piloto.ndjson',
      'assets/mapas/estatuto_idoso_todos_artigos_piloto.ndjson',
      'assets/aulas-interativas/catalogo.ndjson',
      'assets/audioaulas/catalogo.ndjson',
      'assets/resumos/catalogo_reserva.ndjson',
    ]) {
      expect(File(asset).existsSync(), isTrue, reason: asset);
      expect(
        File(asset.replaceAll('.ndjson', '.json')).existsSync(),
        isFalse,
        reason: 'JSON unico antigo fora: $asset',
      );
    }
    final mapas = [
      'lib/mapas_mentais_prime_funcoes.dart',
      'lib/mapas_mentais_prime_tela.dart',
    ].map((a) => File(a).readAsStringSync()).join('\n');
    expect(mapas, contains('_prontosRemotosMapaEmCache'));
    expect(mapas, contains('buscarMapasConteudo'));
    // Regra 675: catalogo nao aprofunda todos os visuais ao
    // abrir, aprofunda so o item aberto. A versao em lotes
    // segue definida em dados para quem carrega acervo inteiro.
    expect(mapas, contains('aprofundarVisuaisMapaPrime('));
    final dadosMapas =
        File('lib/mapas_mentais_prime_dados.dart').readAsStringSync();
    expect(dadosMapas, contains('aprofundarVisuaisMapaPrimeEmLotes'));
    final audio = File('lib/audioaulas.dart').readAsStringSync();
    expect(audio, contains('catalogo.ndjson'));
    expect(audio, contains('decodificarObjetosEmLotes'));
    final aulas = File('lib/aulas_interativas.dart').readAsStringSync();
    expect(aulas, contains('catalogo.ndjson'));
    expect(aulas, contains('decodificarObjetosEmLotes'));
    final resumos =
        File('lib/resumos_catalogo_prime.dart').readAsStringSync();
    expect(resumos, contains('catalogo_reserva.ndjson'));
    final main = File('lib/main.dart').readAsStringSync();
    expect(main, contains('buscarArtigosLeiRemota'));
    final remoto = File('lib/conteudo_remoto.dart').readAsStringSync();
    expect(remoto, contains('.range(inicio, inicio + tamanhoPagina - 1)'));
  });
}
