import 'dart:io';

import 'package:estudos_juridicos_flutter/conteudo_remoto.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('regra 582 slug do catalogo resolve slug real do banco', () {
    expect(slugBancoLeiEstudos('cpc', tabela: 'CPC_CODIGO_PROCESSO_CIVIL'),
        'cpc');
    expect(slugBancoLeiEstudos('cf88', tabela: 'cf'), 'cf');
    expect(slugBancoLeiEstudos('cp', tabela: 'CP_CODIGO_PENAL'), 'cp');
    expect(slugBancoLeiEstudos('eca'), 'estatuto-eca');
    expect(slugBancoLeiEstudos('lep'), 'lei-lep');
    expect(slugBancoLeiEstudos('cf1969', tabela: 'constituicao-1969'),
        'constituicao-1969');
  });

  test('regra 582 artigos paginados do banco sem amostra embutida', () {
    final remoto = File('lib/conteudo_remoto.dart').readAsStringSync();
    final tela = File('lib/tela_lei_aberta.dart').readAsStringSync();
    expect(remoto, contains(".range(inicio, inicio + tamanhoPagina - 1)"));
    expect(remoto, contains('vade_mecum_artigos_v2'));
    expect(remoto, isNot(contains("('tabela_nome'")));
    expect(tela, isNot(contains('Nenhum artigo embutido')));
    // Build 180: a lista nasce dos artigos ja entregues pelo
    // chamador, para lei ja carregada nao apagar na abertura.
    // Amostra embutida continua proibida: o catalogo inteiro
    // nasce sem artigo e o banco preenche.
    expect(tela,
        contains('late List<Artigo> _artigosBanco = widget.lei.artigos;'));
    final catalogo = File('lib/catalogo_leis.dart').readAsStringSync();
    expect('artigos: []'.allMatches(catalogo).length, 138);
    expect(
        RegExp(r'artigos: \[(?!\])').allMatches(catalogo).length, 0);
    expect(tela, contains('Carregando artigos desta lei'));
    expect(tela, contains('Tentar de novo'));
  });
}
