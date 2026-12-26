import 'dart:io';

import 'package:estudos_juridicos_flutter/aulas_interativas.dart';
import 'package:flutter_test/flutter_test.dart';

// Regra 653, prints de Wesley em 2026-12-26: aula de Direito
// Penal com texto corrido. Corpo da etapa em blocos visuais
// padrao, paragrafo em cartao dividido, titulo em faixa com
// seta, topicos agrupados, passos em fluxo com seta, placas
// de atencao, exemplo e para guardar, tabela com cabecalho.
void main() {
  test('corpo misto vira blocos na ordem, sem perder texto', () {
    const corpo = '<p>Primeiro paragrafo da aula.</p>'
        '<h3>Como funciona</h3>'
        '<ul><li>Item um</li><li>Item dois</li></ul>'
        '<ol><li>Passo um</li><li>Passo dois</li></ol>'
        '<p>Atencao, isso cai em prova.</p>'
        '<table><tr><th>A</th><th>B</th></tr>'
        '<tr><td>1</td><td>2</td></tr></table>';
    final blocos = blocosMarkdownDoCorpo(corpo);
    expect(
      blocos.map((b) => b.tipo).toList(),
      [
        TipoBlocoAula.paragrafo,
        TipoBlocoAula.titulo,
        TipoBlocoAula.topico,
        TipoBlocoAula.topico,
        TipoBlocoAula.numerado,
        TipoBlocoAula.numerado,
        TipoBlocoAula.paragrafo,
        TipoBlocoAula.tabela,
      ],
    );
    expect(blocos[6].texto, contains('cai em prova'));
    expect(blocos.last.linhas.length, 2);
  });

  test('renderizador tem cartao, seta, fluxo e placas padrao', () {
    final fonte = File('lib/aulas_interativas.dart').readAsStringSync();
    for (final marca in [
      '_paragrafoVisual',
      '_placaAula',
      "rotulo: 'ATENÇÃO'",
      "rotulo: 'EXEMPLO'",
      "rotulo: 'PARA GUARDAR'",
      "rotulo: 'CITAÇÃO'",
      'Icons.arrow_forward',
      'Icons.arrow_downward',
      'Icons.table_chart_outlined',
      "'TABELA'",
      'Icons.check_circle',
      'Icons.warning_amber_rounded',
    ]) {
      expect(fonte, contains(marca), reason: marca);
    }
    // Paragrafo longo dividido em partes de ate duas frases.
    expect(fonte, contains('texto.length > 300'));
    // Sem travessao no texto novo da tela.
    final trecho = fonte.substring(fonte.indexOf('regra 653'));
    expect(trecho.substring(0, 4000), isNot(contains('—')));
  });
}
