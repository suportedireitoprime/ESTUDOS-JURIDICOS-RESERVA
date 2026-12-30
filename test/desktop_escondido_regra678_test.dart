import 'dart:io';

import 'package:estudos_juridicos_flutter/catalogo_ferramentas.dart';
import 'package:flutter_test/flutter_test.dart';

// Regra 678, ordem de Wesley em 2026-12-30 pelos prints da
// build 185 versao 1.63: tirar as duas funcoes Desktop da
// interface, botao no painel vermelho do Inicio e card
// Desktop do carrossel Ferramentas. Escondido de forma
// reversivel, sem apagar funcao nem rota por dentro.
void main() {
  test('regra 678 desktop fora do painel, carrossel e busca', () {
    String ler(String p) => File(p).readAsStringSync();

    // Carrossel e tela de Ferramentas: 7 visiveis no celular
    // e no desktop, catalogo de 8 vivo por dentro.
    expect(catalogoFerramentas, hasLength(8));
    expect(
      catalogoFerramentas.map((f) => f.id),
      contains('desktop'),
    );
    for (final largura in [390.0, 412.0, 1024.0, 1366.0]) {
      expect(ferramentasVisiveis(largura), hasLength(7));
      expect(
        ferramentasVisiveis(largura).map((f) => f.id),
        isNot(contains('desktop')),
      );
      expect(
        ferramentasCarrosselAbertura(largura, semente: 251)
            .map((f) => f.id),
        isNot(contains('desktop')),
      );
    }

    // Painel vermelho: sem botao Desktop no padrao nem nas
    // acoes do Inicio, sino e menu intactos.
    final design = ler('lib/design_vacatio.dart');
    expect(design, isNot(contains("'Versão para Computador'")));
    expect(design, contains("'Notificações'"));
    expect(design, contains("'Abrir menu'"));
    final main = ler('lib/main.dart');
    expect(main, isNot(contains("Icons.monitor_outlined,\n                'Desktop'")));
    expect(main, contains("'Notificações'"));

    // Busca geral nao oferece a mesma funcao escondida.
    final busca = ler('lib/busca_geral_inicio.dart');
    expect(busca, contains("f.\$1 != 'Versão Desktop'"));
    expect(
      busca,
      isNot(contains('width < 1024 ||\n                f.\$1')),
    );

    // Funcao e rota vivas por dentro para voltar.
    expect(main, contains("case 'Desktop':"));
    expect(main, contains("nome == '/desktop'"));
    expect(
      ler('lib/ferramentas.dart'),
      contains("'desktop': (_) => const TelaDesktopPromoVacatio()"),
    );
    expect(
      ler('lib/desktop_promo.dart'),
      contains('class TelaDesktopPromoVacatio'),
    );
    // Todas as funcoes ja listava Desktop oculta.
    expect(
      ler('lib/tela_todas_funcoes.dart'),
      contains("'Desktop', '/desktop', 'Início',\n          oculta: true"),
    );
    // Menu lateral e tutoriais sem entrada da funcao Desktop.
    expect(
      ler('lib/tela_menu_lateral.dart'),
      isNot(contains('TelaDesktopPromo')),
    );
    expect(ler('lib/tutoriais.dart'), isNot(contains('Versão Desktop')));
  });
}
