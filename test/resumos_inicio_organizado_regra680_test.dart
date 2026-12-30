import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('regra 680 Resumos em destaque organizado no Inicio', () {
    final secoes = File('lib/secoes_inicio.dart').readAsStringSync();

    // Hierarquia propria, sem o card azul largo e vazio.
    expect(secoes, contains("titulo: 'Resumos em destaque'"));
    expect(secoes, contains("texto: '8 métodos para fixar o artigo'"));
    expect(secoes, contains("chave: 'inicio-resumos'"));
    expect(secoes, contains("'Abrir todos os resumos'"));
    expect(secoes, isNot(contains('cardRecorte')));
    expect(secoes, isNot(contains('height: 104')));
    expect(secoes, isNot(contains('SecaoResumosInicioVacatio(')));

    // Os 8 metodos canonicos, com rotulo, cor e chave proprios.
    const metodos = <(String, String, String)>[
      ('conceituais', 'Conceitual', '0xFF10B981'),
      ('cornell', 'Cornell', '0xFF2563EB'),
      ('feynman', 'Feynman', '0xFFF59E0B'),
      ('sq3r', 'SQ3R', '0xFF0891B2'),
      ('comparativas', 'Tabelas Comparativas', '0xFFDB2777'),
      ('fluxograma', 'Fluxograma', '0xFF65A30D'),
      ('mapas', 'Mapas Mentais', '0xFF8A2BE2'),
      ('palacio', 'Palácio da Memória', '0xFF6D28D9'),
    ];
    for (final (metodo, rotulo, cor) in metodos) {
      expect(secoes, contains("'$metodo'"), reason: metodo);
      expect(secoes, contains("'inicio-resumos-metodo-$metodo'"),
          reason: metodo);
      expect(secoes, contains("'$rotulo'"), reason: metodo);
      expect(secoes, contains(cor), reason: metodo);
    }
    expect(
        "'inicio-resumos-metodo-".allMatches(secoes).length, metodos.length);

    // Toque direto no metodo, com os mesmos parametros de
    // legislacao ja usados na abertura de Resumos.
    expect(secoes, contains('metodoInicial: metodo'));
    expect(secoes, contains('onTap: () => abrirResumos(metodo)'));
    expect(secoes, contains('contagensLegislacao: contagensCatalogoVade'));
    expect(secoes, contains('onAbrirLegislacao: (categoria)'));
    expect(
        secoes,
        contains(
            'abrirCategoriaLegislacaoEstudos(context, categoria)'));
    expect(secoes, contains('onVerTodaLegislacao: ()'));
    expect(secoes, contains('abrirCatalogoLegislacaoEstudos(context)'));

    // Superficie de lista com borda, grade 4 por linha no
    // celular e fonte ampliada sem estourar.
    expect(secoes, contains('Color(0xFF2E3036)'));
    expect(secoes, contains('Color(0xFF444852)'));
    expect(
        secoes,
        contains(
            'largura >= 1024 ? metodosResumosInicio.length : 4'));
    expect(secoes, contains('MediaQuery.withClampedTextScaling'));
    expect(secoes, contains('maxScaleFactor: 1.3'));
  });
}
