// Trava regra 576: trilha grande mostra primeiro os
// capitulos reais com faixa de artigos, contagem e progresso,
// tocar abre folha de 90% com os artigos do capitulo, consulta
// leve sem baixar a lei inteira e carregando honesto.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:estudos_juridicos_flutter/licoes_estrutura.dart';
import 'package:estudos_juridicos_flutter/trilha_praticar.dart';

void main() {
  test('regra 576 capitulo com faixa de artigos e fracao', () {
    final cap = CapituloTrilhaLicoes.fromJson({
      'capitulo_chave': 'ord:3',
      'capitulo': 'Capítulo I · Da Personalidade E Da Capacidade',
      'capitulo_ordem': 3,
      'total': 10,
      'artigo_inicio': '1',
      'artigo_fim': '10',
      'etapas_feitas': 30,
      'concluidas': 5,
      'favoritos': 1,
    });
    expect(cap.faixaArtigos, 'Arts. 1 a 10 · 10 lições');
    expect(cap.fracao, .5);
    expect(estrelasLicoes(cap.fracao), 1);
  });

  test('regra 576 agrupamento capitulo real e bloco de 10', () {
    EtapaTrilhaPraticar etapa(int i, String capitulo) => EtapaTrilhaPraticar(
      id: '$i',
      titulo: 'Etapa $i',
      capitulo: capitulo,
      total: 20,
    );
    final grupos = agruparEtapasTrilhaPraticar([
      etapa(1, 'Capítulo I'),
      etapa(2, 'Capítulo I'),
      etapa(3, 'Capítulo II'),
      for (var i = 4; i <= 25; i++) etapa(i, ''),
    ]);
    expect(grupos.first.nome, 'Capítulo I');
    expect(grupos.first.indices, [0, 1]);
    expect(grupos[1].nome, 'Capítulo II');
    expect(grupos[2].nome, 'Etapas 4 a 13');
    expect(grupos[2].indices.length, 10);
    // 22 etapas sem capitulo: dois blocos cheios de 10 e o
    // resto de 2 no fim, nunca bloco inventado para fechar 10.
    expect(grupos[3].nome, 'Etapas 14 a 23');
    expect(grupos[3].indices.length, 10);
    expect(grupos.last.nome, 'Etapas 24 a 25');
    expect(grupos.last.indices.length, 2);
  });

  test('regra 576 consulta leve, folha 90 e carregando honesto', () {
    final licoes = File('lib/licoes_estrutura.dart').readAsStringSync();
    final trilha = File('lib/trilha_praticar.dart').readAsStringSync();
    final sql = File('docs/sql/licoes_capitulos_2026_12_23.sql')
        .readAsStringSync();
    for (final trecho in [
      'licoes_capitulos_resumo',
      'licoes_itens_capitulo',
      'licoes-capitulos',
      'licoes-capitulo-cartao-',
      'Carregando capítulos da lei',
      'Carregando artigos do capítulo',
      'abrirFolhaAtalhoEstudos',
      'Buscar capítulo ou artigo',
      'Buscar artigo neste capítulo',
    ]) {
      expect(licoes, contains(trecho), reason: trecho);
    }
    // A abertura da trilha nao baixa mais a lei inteira.
    expect(licoes, isNot(contains('await _servico.itensTrilha(trilha.slug)')));
    for (final trecho in [
      'agruparEtapasTrilhaPraticar',
      'trilha-praticar-grupo-',
      'abrirFolhaAtalhoEstudos',
      'widget.etapas.length > 30',
    ]) {
      expect(trilha, contains(trecho), reason: trecho);
    }
    expect(sql, contains('licoes_capitulos_resumo'));
    expect(sql, contains('security invoker'));
    expect(sql, contains('grant execute'));
    expect(sql, contains('to authenticated'));
  });

  test('capitulo nulo do hot reload vira texto vazio em todo uso', () {
    const etapa = EtapaTrilhaPraticar(
      id: 'nula',
      titulo: 'Etapa antiga',
      capitulo: null,
      total: 20,
    );
    expect(etapa.capituloTexto, '');
    expect(etapa.capituloTexto.toLowerCase().contains('capitulo'), isFalse);
    expect(agruparEtapasTrilhaPraticar([etapa]).single.nome, 'Etapas 1 a 1');
    final trilha = File('lib/trilha_praticar.dart').readAsStringSync();
    expect(trilha, isNot(contains('.capitulo.toLowerCase()')));
    expect(trilha, isNot(contains('.capitulo.isNotEmpty')));
    expect(
      trilha,
      isNot(contains('_faixaCapitulo(i, widget.etapas[i].capitulo)')),
    );
  });
}
