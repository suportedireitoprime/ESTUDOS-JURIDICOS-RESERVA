import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('funcoes do artigo seguem a ordem de uso provavel', () {
    final main = File('lib/tela_artigo_aberto.dart').readAsStringSync();
    final inicio = main.indexOf('void _abrirFuncoes()');
    final fim = main.indexOf('void _abrirPraticar()', inicio);
    expect(inicio, greaterThanOrEqualTo(0));
    expect(fim, greaterThan(inicio));
    final funcoes = main.substring(inicio, fim);

    int posicao(String rotulo) {
      final indice = funcoes.indexOf("'$rotulo'");
      expect(indice, greaterThanOrEqualTo(0), reason: rotulo);
      return indice;
    }

    // A vaga de aprendizagem em video pode estar como Aula do
    // artigo ou ja como Videoaula, conforme a frente paralela.
    final vagasVideo = [
      funcoes.indexOf("'Videoaulas'"),
      funcoes.indexOf("'Videoaula'"),
      funcoes.indexOf("'Aula do artigo'"),
    ].where((indice) => indice >= 0).toList()
      ..sort();
    expect(vagasVideo, isNotEmpty);

    final ordem = <int>[
      posicao('Escutar pílula do artigo'),
      // Fazer aula e a aula nossa em paginas do artigo, entra
      // antes da Videoaula, que e video de fora do tema.
      posicao('Fazer aula'),
      vagasVideo.first,
      posicao('Mapa Mental'),
      posicao('Resumo'),
      posicao('Perguntar'),
      posicao('Jurisprudência'),
      posicao('Grafo de conexões'),
      posicao('Copiar artigo'),
    ];
    expect(ordem, orderedEquals([...ordem]..sort()));

    // Anotacao fica so no rodape e Diferencas saiu de Funcoes,
    // ordem de Mason em 2026-12-20.
    expect(funcoes, isNot(contains("'Anotação'")));
    expect(funcoes, isNot(contains("'Diferenças'")));
  });
}
