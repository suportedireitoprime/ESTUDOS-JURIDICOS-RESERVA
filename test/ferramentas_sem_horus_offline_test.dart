// Horus e Offline fora de Ferramentas, Offline no menu
// lateral esquerdo, ordem de Wesley em 2026-12-23 pelo print
// de Ferramentas com Radar Juridico, Horus e Offline,
// regra 534. Ferramentas fica com 8 funcoes, Horus continua
// na fileira do Inicio, na busca, na rota e nas Funcoes
// Admin, e Offline abre a tela completa pelo menu lateral
// do celular e pelo menu lateral do desktop.
import 'dart:io';

import 'package:estudos_juridicos_flutter/catalogo_ferramentas.dart';
import 'package:estudos_juridicos_flutter/desktop_vacatio.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('ferramentas com 8 funcoes, sem Horus e sem Offline', () {
    expect(catalogoFerramentas.map((f) => f.id), [
      'dicionario',
      'documentos',
      'noticias',
      'boletins',
      'radar-juridico',
      'tematica',
      'blog',
      'locais-juridicos',
      'desktop',
    ]);
    expect(catalogoFerramentas, hasLength(9)); // regra 706, Documentos Prontos
    // Regra 678: Desktop escondido em qualquer largura.
    expect(ferramentasVisiveis(412), hasLength(8));
    expect(ferramentasVisiveis(1366), hasLength(8));
    final tela = File('lib/ferramentas.dart').readAsStringSync();
    expect(tela, isNot(contains("'horus':")));
    expect(tela, isNot(contains("'offline':")));
    expect(tela, contains("'radar-juridico'"));
    final carrossel =
        File('lib/ferramentas_carrossel.dart').readAsStringSync();
    expect(carrossel, isNot(contains("case 'horus':")));
    expect(carrossel, isNot(contains("case 'offline':")));
    expect(carrossel, contains("case 'radar-juridico':"));
    final main = File('lib/main.dart').readAsStringSync();
    // Switch do carrossel sem os dois rotulos removidos.
    expect(main, isNot(contains("case 'Horus':\n              abrir")));
    expect(main, isNot(contains("case 'Offline':\n              abrir")));
    // Rota direta e busca continuam achando o Horus.
    expect(main, contains("'/horus': TelaHorus.new"));
    expect(main, contains("'/modo-offline': TelaOfflineVacatioDeferred.new"));
  });

  test('offline no menu lateral esquerdo, celular e desktop', () {
    final menu = File('lib/tela_menu_lateral.dart').readAsStringSync();
    expect(menu, contains("'Offline'"));
    expect(menu, contains("subtitulo: 'Sem internet'"));
    expect(menu, contains('TelaOfflineVacatioDeferred()'));
    expect(menu, contains("RouteSettings(name: '/modo-offline')"));
    // Suporte, assinatura e perfil continuam no menu.
    expect(menu, contains("'Suporte'"));
    expect(menu, contains("'Perfil'"));
    final idsDesktop = [
      for (final grupo in gruposMenuDesktopVacatio)
        for (final item in grupo.$2) item.id,
    ];
    expect(idsDesktop, contains('offline'));
    expect(idsDesktop, isNot(contains('ferramentas'))); // regra 665
    final rotuloOffline = [
      for (final grupo in gruposMenuDesktopVacatio)
        for (final item in grupo.$2)
          if (item.id == 'offline') item.rotulo,
    ];
    expect(rotuloOffline, ['Offline']);
  });

  test('busca e catalogo sem listar os dois em Ferramentas', () {
    final busca = File('lib/busca_universal.dart').readAsStringSync();
    expect(busca, contains("id: 'horus'"));
    expect(busca, contains("id: 'offline'"));
    expect(busca, contains('No menu lateral, conteúdos salvos'));
    final todas = File('lib/tela_todas_funcoes.dart').readAsStringSync();
    expect(todas, contains("'Horus', '/horus', 'Assistente'"));
    expect(todas, isNot(contains("'Horus', '/horus', 'Ferramentas'")));
    expect(todas, contains("'Menu lateral'"));
    final tutoriais = File('lib/tutoriais.dart').readAsStringSync();
    expect(tutoriais,
        contains('Abra o menu lateral esquerdo e toque em Offline.'));
    expect(tutoriais, isNot(contains('Abra Ferramentas e toque em Offline.')));
    expect(tutoriais, isNot(contains('Dicionário, Horus, Notícias')));
  });
}
