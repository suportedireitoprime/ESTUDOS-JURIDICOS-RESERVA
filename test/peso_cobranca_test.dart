import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:estudos_juridicos_flutter/lei_seca_audio.dart';
import 'package:estudos_juridicos_flutter/peso_cobranca.dart';
import 'package:estudos_juridicos_flutter/questoes_comentadas_audio.dart';
import 'package:estudos_juridicos_flutter/sumulas_audio.dart';

void main() {
  test('peso em tres niveis nas categorias das listas de audio', () {
    expect(categoriasSumulasAudioEstudos.first.peso, 3);
    expect(
      categoriasSumulasAudioEstudos.every((c) => c.peso >= 1 && c.peso <= 3),
      isTrue,
    );
    expect(leisLeiSecaAudioEstudos.first.peso, 3);
    expect(leisLeiSecaAudioEstudos.last.peso, 1);
    expect(
      categoriasQuestoesComentadasEstudos
          .every((c) => c.peso >= 1 && c.peso <= 3),
      isTrue,
    );
    expect(rotuloCorPesoCobranca(3).$1, 'Peso alto');
    expect(rotuloCorPesoCobranca(2).$1, 'Peso médio');
    expect(rotuloCorPesoCobranca(1).$1, 'Peso baixo');
  });

  test('listas com barra Todos, Por peso e Favoritos e favorito', () {
    for (final arquivo in const [
      'lib/sumulas_audio.dart',
      'lib/questoes_comentadas_audio.dart',
    ]) {
      final fonte = File(arquivo).readAsStringSync();
      // Barra padrao FiltrosListaAudioEstudos com Todos, Por peso
      // e Favoritos; favorito mora no item da lista.
      expect(fonte, contains('FiltrosListaAudioEstudos'), reason: arquivo);
      expect(fonte, contains("('todos', 'Todos')"), reason: arquivo);
      expect(fonte, contains("('peso', 'Por peso')"), reason: arquivo);
      expect(fonte, contains("('favoritos', 'Favoritos')"), reason: arquivo);
      expect(fonte, contains('TagPesoCobranca'), reason: arquivo);
      expect(fonte, contains('onFavorito:'), reason: arquivo);
      expect(fonte, contains('FavoritosAudioEstudos'), reason: arquivo);
    }
    final sumulas = File('lib/sumulas_audio.dart').readAsStringSync();
    expect(sumulas, contains('peso_cobranca'));
    // Lei Seca regra 465: sem a barra de ordenacao, a lista ja
    // nasce ordenada por peso e a folha alterna Todos,
    // Concluidos e Favoritos. Tag, favorito e favoritos ficam.
    final leiSeca = File('lib/lei_seca_audio.dart').readAsStringSync();
    expect(leiSeca, isNot(contains("('peso', 'Por peso')")));
    expect(leiSeca, contains('TagPesoCobranca'));
    expect(leiSeca, contains('onFavorito:'));
    expect(leiSeca, contains('FavoritosAudioEstudos'));
    expect(leiSeca, contains('b.peso.compareTo(a.peso)'));
    expect(leiSeca, contains('Todos, Concluidos e Favoritos'));
  });
}
