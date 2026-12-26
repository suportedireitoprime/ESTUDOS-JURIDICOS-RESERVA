import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('regra 644 Inicio Licoes Resumos Lei Seca e cards so titulo', () {
    final secoes = File('lib/secoes_inicio.dart').readAsStringSync();
    expect(secoes, contains("Key('inicio-licoes-dia')"));
    expect(secoes, contains("chave: 'inicio-resumos'"));
    expect(secoes, contains("chave: 'inicio-lei-seca-sancoes'"));
    expect(secoes, contains('faixaInicial: 32'));
    expect(secoes, contains('faixaFinal: 95'));
    expect(secoes, contains("chave: 'inicio-lei-seca-direitos'"));
    expect(secoes, contains('faixaInicial: 5'));
    expect(secoes, contains('faixaFinal: 17'));
    expect(secoes, isNot(contains('SecaoResumosInicioVacatio(')));
    final ferramentas =
        File('lib/ferramentas_carrossel.dart').readAsStringSync();
    expect(ferramentas, isNot(contains('descCurta.toUpperCase()')));
    final inicio = File('lib/inicio.dart').readAsStringSync();
    expect(inicio, isNot(contains("Key('\$chave-descricao\$sufixoChave')")));
    final leiSeca = File('lib/lei_seca_audio.dart').readAsStringSync();
    expect(leiSeca, contains('faixaInicial'));
    expect(leiSeca, contains('numero >= widget.faixaInicial!'));
  });
}
