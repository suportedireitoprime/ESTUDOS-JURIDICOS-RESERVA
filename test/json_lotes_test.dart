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
    // Regra 598: mapas_mentais_prime quebrado em partes da mesma
    // biblioteca, cache e lotes moram nas partes.
    final mapas = [
      'lib/mapas_mentais_prime.dart',
      'lib/mapas_mentais_prime_dados.dart',
      'lib/mapas_mentais_prime_funcoes.dart',
      'lib/mapas_mentais_prime_componentes.dart',
      'lib/mapas_mentais_prime_tela.dart',
      'lib/mapas_mentais_prime_visualizador.dart',
      'lib/mapas_mentais_prime_folha_pdf.dart',
      'lib/mapas_mentais_prime_diagrama.dart',
    ].map((p) => File(p).readAsStringSync()).join('\n');
    expect(mapas, contains('_prontosRemotosMapaEmCache'));
    expect(mapas, contains('buscarMapasConteudo'));
    expect(mapas, contains('aprofundarVisuaisMapaPrimeEmLotes'));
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
    expect(main, contains('tamanhoLote = 6'));
  });
}
