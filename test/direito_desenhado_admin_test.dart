import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:estudos_juridicos_flutter/direito_desenhado_admin.dart';

void main() {
  test('Direito Desenhado admin tem areas e Penal com Noçoes Gerais', () {
    expect(areasDireitoDesenhado.length, 22);
    final penal = areasDireitoDesenhado.first;
    expect(penal.nome, 'Direito Penal');
    expect(penal.materias.single.titulo,
        'Noções Gerais de Direito Penal');
    expect(penal.materias.single.aulas.length, 10);
    expect(penal.materias.single.aulas.first.titulo,
        'Aula 1 · Direito Penal');
    expect(penal.materias.single.aulas.last.titulo,
        'Aula 10 · Culpabilidade');
    for (var n = 1; n <= 10; n++) {
      final html = File(
              'assets/direito-desenhado/penal-nocoes-gerais-aula-$n/index.html')
          .readAsStringSync();
      expect(html, contains('pub-2253df1d9e164219b3c862e4877c6f3f.r2.dev'),
          reason: 'aula $n com midia no R2');
      expect(html, isNot(contains('src="assets/')));
    }
    expect(
        areasDireitoDesenhado.skip(1).every((a) => a.materias.isEmpty),
        isTrue);
    final admin = File('lib/admin_funcoes.dart').readAsStringSync();
    expect(admin, contains("'/admin-direito-desenhado'"));
    // Troca de Mason em 2026-12-23: a categoria Aulas saiu das
    // Funcoes Admin e o Direito Desenhado ficou no lugar dela,
    // logo depois do Laboratorio e antes do Tutorial.
    expect(admin, isNot(contains('Aula do artigo em ajuste')));
    final posLaboratorio = admin.indexOf("_CategoriaAdmin('Laboratório'");
    final posDesenhado = admin.indexOf("_CategoriaAdmin('Direito Desenhado'");
    final posTutorial = admin.indexOf("_CategoriaAdmin('Tutorial'");
    expect(posLaboratorio, greaterThanOrEqualTo(0));
    expect(posDesenhado, greaterThan(posLaboratorio));
    expect(posTutorial, greaterThan(posDesenhado));
    final rotas = File('lib/rotas_deferred.dart').readAsStringSync();
    expect(rotas, contains('TelaDireitoDesenhadoAdminDeferred'));
    expect(
        File('assets/direito-desenhado/penal-nocoes-gerais-aula-1/index.html')
            .existsSync(),
        isTrue);
  });
}
