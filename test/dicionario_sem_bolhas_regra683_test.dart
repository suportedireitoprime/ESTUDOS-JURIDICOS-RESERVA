// Trava regra 683: Dicionario sem bolhas de categorias
// sobrepostas, chips com nome inteiro e contagem escolhem a area.
// Autocorrecao: Nova anotacao sem bolhas, lista escolhe a categoria.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('regra 683 sem bolhas no dicionario e em anotacoes', () {
    final dicionario = File('lib/dicionario.dart').readAsStringSync();
    final anotacoes = File('lib/anotacoes.dart').readAsStringSync();
    expect(dicionario, isNot(contains('BolhasTemasMotion')));
    expect(dicionario, isNot(contains('TemaBolhaEstudos')));
    expect(anotacoes, isNot(contains('BolhasTemasMotion')));
    expect(anotacoes, isNot(contains('TemaBolhaEstudos')));
    // Seletor que fica: chips rolaveis com nome e contagem.
    expect(dicionario, contains("Key('dicionario-alternancia-infinita')"));
    expect(dicionario, contains(r"'${c.$2} ${contagens[c.$1] ?? 0}'"));
    // Lista de categorias da Nova anotacao intacta.
    expect(anotacoes, contains('Escolha a categoria'));
    expect(anotacoes, contains('title: Text(rotulo)'));
  });
}
