// Trava regra 568: trilha da lei em ordem do artigo 1 ao fim,
// faixa animada do capitulo real, cards do mesmo tamanho, sem
// descricao de quantidade e continuar onde parou no topo.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:estudos_juridicos_flutter/licoes_estrutura.dart';

void main() {
// Regra 598: arquivo gigante quebrado em partes da mesma
// biblioteca. A trava le a biblioteca inteira, cabecalho mais
// partes, nunca so o arquivo principal.
String _lerComPartes(String caminho) {
  final fonte = File(caminho).readAsStringSync();
  final buffer = StringBuffer(fonte);
  for (final parte
      in RegExp(r"^part '([^']+)';", multiLine: true).allMatches(fonte)) {
    buffer.writeln(
      File('${File(caminho).parent.path}/${parte.group(1)}')
          .readAsStringSync(),
    );
  }
  return buffer.toString();
}

  LicaoCatalogo item(int ordem, String artigo, {String? capitulo}) =>
      LicaoCatalogo(
        chave: 'lei:cp:$ordem',
        tipo: 'lei',
        trilhaSlug: 'lei:cp',
        trilhaNome: 'Código Penal',
        titulo: 'Art. $artigo',
        subtitulo: 'Tema do artigo $artigo',
        ordem: ordem,
        status: 'estrutura',
        etapasProntas: const {},
        artigoNumero: artigo,
        capitulo: capitulo,
      );

  test('regra 568 ordem crescente comecando do artigo 1', () {
    final ordenados = ordenarItensTrilhaLicoes([
      item(517, '361'),
      item(900, '1'),
      item(2, '12'),
    ]);
    expect(ordenados.map((e) => e.artigoNumero), ['1', '12', '361']);
  });

  test('regra 568 grupo e o capitulo real, fallback pelo artigo', () {
    expect(
      grupoCapituloLicao(item(40, '32', capitulo: 'Capítulo I · Das Penas')),
      'Capítulo I · Das Penas',
    );
    // Ordem interna 517 nao vira Artigos 511 a 520.
    expect(grupoCapituloLicao(item(517, '361')), 'Artigos 361 a 370');
  });

  test('regra 568 faixa animada, card igual e sem descricao', () {
    final licoes = _lerComPartes('lib/licoes_estrutura.dart');
    final trilha = _lerComPartes('lib/trilha_praticar.dart');
    final questoes = _lerComPartes('lib/questoes_prime_pagina.dart');
    for (final trecho in [
      'licoes-faixa-capitulo',
      'licoes-trilha-continuar',
      'Buscar capítulo ou artigo',
      'licoes-capitulos',
      '_abrirCapituloLicoes',
      'capitulo_ordem',
    ]) {
      expect(licoes, contains(trecho), reason: trecho);
    }
    expect(licoes, isNot(contains('comece pelo capítulo anterior')));
    for (final trecho in [
      'trilha-praticar-capitulo',
      'trilha-praticar-continuar',
      'trilha-praticar-busca',
      'agruparEtapasTrilhaPraticar',
    ]) {
      expect(trilha, contains(trecho), reason: trecho);
    }
    expect(questoes, contains('numeroAssunto'));
  });
}
