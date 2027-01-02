import 'dart:io';

import 'package:estudos_juridicos_flutter/catalogo_ferramentas.dart';
import 'package:flutter_test/flutter_test.dart';

// Regra 677, ordem de Wesley em 2026-12-30 pelo print do Inicio
// da build 183 sem o carrossel: Ferramentas volta ao Inicio como
// era antes da regra 665, so o carrossel. Menu desktop, buscas,
// Todas as funcoes e tutoriais seguem sem Ferramentas.
void main() {
  test('regra 677 carrossel de Ferramentas de volta ao Inicio', () {
    String ler(String p) => File(p).readAsStringSync();

    // Catalogo de 8 itens na ordem de antes da regra 665, sem
    // repetir funcao do rodape, Início, Vade Mecum, Aulas,
    // Biblioteca e Tutoriais.
    expect(
      catalogoFerramentas.map((f) => f.id).toList(),
      [
        'dicionario',
        'documentos',
        'noticias',
        'boletins',
        'radar-juridico',
        'tematica',
        'blog',
        'locais-juridicos',
        'desktop',
      ],
    );
    expect(
      catalogoFerramentas.map((f) => f.labelCurto).toList(),
      [
        'Dicionário',
        'Documentos',
        'Notícias',
        'Boletins',
        'Radar Jurídico',
        'Temática',
        'Blog',
        'Locais Jurídicos',
        'Desktop',
      ],
    );
    // Regra 678: Desktop escondido tambem no celular, 7
    // visiveis nas duas larguras, catalogo de 8 por dentro.
    expect(ferramentasVisiveis(390).length, 8); // regra 706
    expect(ferramentasVisiveis(1280).length, 8);
    expect(
      ferramentasVisiveis(390).map((f) => f.id),
      isNot(contains('desktop')),
    );
    expect(
      ferramentasVisiveis(1280).map((f) => f.id),
      isNot(contains('desktop')),
    );

    // Carrossel montado no Inicio entre a parte de cima, Pratique
    // e Aprenda em audio, e o restante, Audiobooks, igual antes
    // da regra 665, no celular e no desktop.
    final main = ler('lib/main.dart');
    expect(main, contains('child: const FerramentasVacatio()'));
    final topo = main.indexOf("secoesInicio('pratique')");
    final carrossel = main.indexOf('child: const FerramentasVacatio()');
    final restante = main.indexOf("secoesInicio('restante')", carrossel);
    expect(topo, greaterThanOrEqualTo(0));
    expect(carrossel, greaterThan(topo));
    expect(restante, greaterThan(carrossel));
    // Destinos de cada card vivos no toque.
    for (final destino in [
      "case 'Dicionário':",
      "case 'Notícias':",
      "case 'Boletins':",
      "case 'Radar Jurídico':",
      "case 'Blog':",
      "case 'Temática':",
      "case 'Locais Jurídicos':",
      "case 'Desktop':",
    ]) {
      expect(main, contains(destino), reason: destino);
    }
    expect(main, contains("'/ferramentas':"));

    // O resto da regra 665 segue escondido: chave falsa, menu
    // desktop, buscas, Todas as funcoes e tutoriais sem entrada.
    expect(ferramentasVisivelEstudos, isFalse);
    expect(ler('lib/desktop_vacatio.dart'),
        isNot(contains("'Ferramentas', Icons.build_outlined")));
    expect(ler('lib/busca_universal.dart'),
        isNot(contains("titulo: 'Ferramentas'")));
    expect(ler('lib/tela_todas_funcoes.dart'),
        isNot(contains("'Ferramentas'")));
    expect(ler('lib/tutoriais.dart'),
        isNot(contains('Usar as Ferramentas')));

    // Pilulas em Aprenda do seu jeito e Simulados em Pratique e
    // fixe seguem com acesso garantido no Inicio.
    final secoes = ler('lib/secoes_inicio.dart');
    expect(secoes, contains('TelaPilulasVacatioDeferred'));
    expect(secoes, contains('TelaSimuladosPrimePagina'));
  });
}
