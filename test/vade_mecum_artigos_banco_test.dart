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
    expect(tela, isNot(contains('widget.lei.artigos')));
    // Vade instantaneo, regra nova: carregando nao mostra
    // texto de espera, a lista nasce direto quando chega.
    expect(tela, isNot(contains('Carregando artigos desta lei')));
    expect(tela, contains("? ''"));
    expect(tela, contains('Tentar de novo'));
  });
}
