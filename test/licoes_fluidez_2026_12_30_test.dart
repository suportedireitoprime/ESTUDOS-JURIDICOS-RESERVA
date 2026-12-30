// Trava de fluidez das Licoes, ordem de Wesley em
// 2026-12-30, depois da regra 679: o que sobrou na rota
// toque, trilhas, titulo, licao, responder e voltar nao
// volta. Toque por chave com esqueleto imediato, exercicios
// montados uma vez so, lista de artigos preguicosa, busca
// sem baixar 1000 para usar 300 e voltar sem refazer
// progresso inteiro.
import 'dart:io';

import 'package:estudos_juridicos_flutter/licoes_lei_seca_exercicios.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('licao montada volta do cache na mesma chave e texto', () {
    const texto =
        'Art. 1º Ninguém pode ser compelido a fazer ou deixar de '
        'fazer alguma coisa senão em virtude de lei. A liberdade '
        'protege a pessoa contra a obrigação sem fundamento legal '
        'e garante a segurança jurídica de todos os cidadãos.';
    final primeira = licaoLeiSecaInterativa(
      chave: 'lei:teste-fluidez:1',
      leiNome: 'Lei de Teste',
      numero: '1',
      titulo: 'Art. 1',
      texto: texto,
    );
    final segunda = licaoLeiSecaInterativa(
      chave: 'lei:teste-fluidez:1',
      leiNome: 'Lei de Teste',
      numero: '1',
      titulo: 'Art. 1',
      texto: texto,
    );
    expect(primeira, isNotNull);
    expect(identical(primeira, segunda), isTrue);
    expect(primeira!.licao.exercicios.length, greaterThanOrEqualTo(3));
  });

  test('rota das licoes sem os travamentos que sobraram', () {
    final licoes = File('lib/licoes_estrutura.dart').readAsStringSync();
    final exercicios =
        File('lib/licoes_lei_seca_exercicios.dart').readAsStringSync();

    // Toque por chave reage no toque, esqueleto na mesma rota.
    expect(licoes, contains('_AberturaLicaoPorChave'));
    expect(licoes, contains('licoes-abertura-chave-esqueleto'));

    // Exercicios montados uma vez, termos com teto.
    expect(exercicios, contains('_cacheLicaoMontada'));
    expect(exercicios, contains('termosTodos.take(60)'));

    // Artigos do titulo em lista preguicosa, primeira pagina
    // aparece sem esperar as seguintes.
    expect(licoes, contains('SliverList.builder'));
    expect(licoes, contains('aoChegarParcial'));

    // Busca na trilha pede pagina de 300, nao 1000.
    expect(licoes, contains('busca.trim().isEmpty ? 1000 : 300'));

    // Voltar nao refaz progresso e atividade a cada vez, e
    // abertura nao redesenha a tela atras da transicao.
    expect(licoes, contains('forcarProgresso'));
    expect(licoes, contains('redesenhar: false'));
    expect(licoes, contains('_salvarLocalTimer'));

    // Categorias memoizadas, mostrar leis de 45 em 45.
    expect(licoes, contains('_memoTrilhas'));
    expect(licoes, contains('_limiteLeis + 45'));
  });
}
