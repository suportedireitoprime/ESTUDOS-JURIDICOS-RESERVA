import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('regra 679 licao abre leve com esqueleto imediato', () {
    final licoes = File('lib/licoes_estrutura.dart').readAsStringSync();
    final conteudo = File('lib/conteudo_remoto.dart').readAsStringSync();
    final rotas = File('lib/rotas_deferred.dart').readAsStringSync();

    // Nunca a lei inteira para abrir uma licao.
    expect(licoes.contains('buscarArtigosLeiRemota'), isFalse);
    expect(licoes.contains('buscarTextoArtigoLeiRemota'), isTrue);
    expect(conteudo.contains("select('numero,texto')"), isTrue);
    expect(conteudo.contains('vade_mecum_artigo_texto_v1'), isTrue);

    // Esqueleto imediato no toque e abertura progressiva.
    expect(licoes.contains('licoes-abertura-esqueleto'), isTrue);
    expect(licoes.contains('_AberturaLicaoInterativa'), isTrue);
    expect(licoes.contains('Future.wait<dynamic>'), isFalse);

    // Biblioteca de Licoes aquece na fila ociosa.
    expect(rotas.contains('regra 679'), isTrue);
  });
}
