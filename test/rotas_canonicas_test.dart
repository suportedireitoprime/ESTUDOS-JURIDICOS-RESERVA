import 'dart:io';

import 'package:estudos_juridicos_flutter/rotas_canonicas.dart';
import 'package:flutter_test/flutter_test.dart';

/// Regra 597, limpa da auditoria de rotas de 2026-12-24, etapa
/// por etapa: alias redireciona para a canonica com parametro,
/// referencia Admin abre tela real, dinamica abre pelo item e
/// os tetos de repeat, shrinkWrap, resquicio Vacatio e arquivo
/// gigante so podem cair, nunca subir sem frente nomeada.
void main() {
  test('regra 597 alias vai para a canonica com parametro', () {
    expect(canonicalizarRotaEstudos('/legislacao'), '/vade-mecum');
    expect(canonicalizarRotaEstudos('/legislacao/codigos'),
        '/vade-mecum?categoria=codigos');
    expect(canonicalizarRotaEstudos('/legislacao/estatutos'),
        '/vade-mecum?categoria=estatutos');
    expect(canonicalizarRotaEstudos('/tutorial'), '/tutoriais');
    expect(canonicalizarRotaEstudos('/audio-aulas'), '/audioaulas');
    expect(canonicalizarRotaEstudos('/ajustes/horus'), '/horus?aba=ajustes');
    expect(canonicalizarRotaEstudos('/pessoal/tematicas'),
        '/filmes-juridicos?aba=favoritos');
    expect(canonicalizarRotaEstudos('/meus-lembretes'), '/ajustes/lembretes');
    // + na query e espaco e continua +, %2B e o sinal literal.
    expect(canonicalizarRotaEstudos('/chat?pergunta=artigo+5'),
        '/chat-juridico?pergunta=artigo+5');
    expect(canonicalizarRotaEstudos('/chat?pergunta=artigo%2B5'),
        '/chat-juridico?pergunta=artigo%2B5');
    expect(canonicalizarRotaEstudos('/vade-mecum/'), '/vade-mecum');
    expect(canonicalizarRotaEstudos('/boletins'), '/boletins');
    expect(canonicalizarRotaEstudos('/normas/decretos'), '/normas/decretos');
  });

  test('regra 597 referencia Admin abre tela real nomeada', () {
    expect(referenciaAdminRotasEstudos.length, 15);
    for (final destino in referenciaAdminRotasEstudos.values) {
      expect(referenciaAdminRotasEstudos.containsKey(destino), isFalse,
          reason: 'destino $destino ainda e referencia');
      expect(canonicalizarRotaEstudos(destino), destino);
    }
    expect(canonicalizarRotaEstudos('/admin-tutorial'), '/tutoriais');
    expect(canonicalizarRotaEstudos('/admin-feedbacks'), '/admin-suporte');
  });

  test('regra 597 catalogo sem rota duplicada e alias marcado', () {
    final fonte = File('lib/tela_todas_funcoes.dart').readAsStringSync();
    final rotas = RegExp(r"r\(Icons\.[a-z0-9_]+,\s*'[^']+',\s*'([^']+)'")
        .allMatches(fonte)
        .map((m) => m.group(1)!)
        .toList();
    expect(rotas.length, 166); // regra 706, rota /documentos // regra 665, Ferramentas fora do catalogo visivel
    expect(rotas.toSet().length, rotas.length, reason: 'rota duplicada');
    // Sem tela direta: 30 dinamicas que abrem pelo item e a
    // redefinicao de senha pelo link do e-mail. Checkout e as
    // 15 referencias Admin agora abrem tela real.
    expect('dinamica: true'.allMatches(fonte).length, 30);
    expect(fonte.contains("obs: 'abre pelo link do e-mail, com token'"),
        isTrue);
  });

  test('regra 597 tetos da auditoria so caem', () {
    var repeat = 0;
    var shrinkWrap = 0;
    var vacatio = 0;
    for (final arquivo in Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))) {
      final fonte = arquivo.readAsStringSync();
      repeat += 'repeat()'.allMatches(fonte).length;
      shrinkWrap += 'shrinkWrap: true'.allMatches(fonte).length;
      vacatio += 'Vacatio'.allMatches(fonte).length;
    }
    expect(repeat, lessThanOrEqualTo(31));
    expect(shrinkWrap, lessThanOrEqualTo(45));
    // Base nova das regras 672 a 675: Praticar do artigo,
    // Pilulas sem travar, Chat rapido e cache funcao por
    // funcao reusam nomes Vacatio ja existentes da fundacao,
    // contagem real 4279 na build 188 regras 684 a 692 reusando PlayerGlobal e premium da fundacao. Daqui o teto volta a so cair.
    expect(vacatio, lessThanOrEqualTo(4279));
    // Regra 598: gigantes quebrados em partes da mesma biblioteca,
    // teto do principal e de cada parte so cai. Base nova das
    // partes de Questoes e Flashcards na regra 682, fluidez com
    // esqueleto, busca em paralelo e registro em segundo plano,
    // contagem real medida na correcao do erro 2 da build 186.
    final gigantes = <String, int>{
      'lib/mapas_mentais_prime.dart': 50,
      'lib/mapas_mentais_prime_dados.dart': 1376, // regra 664, contagem real
      'lib/mapas_mentais_prime_funcoes.dart': 527, // regra 664
      'lib/mapas_mentais_prime_componentes.dart': 281,
      'lib/mapas_mentais_prime_tela.dart': 4007,
      'lib/mapas_mentais_prime_visualizador.dart': 1220,
      'lib/mapas_mentais_prime_folha_pdf.dart': 943,
      'lib/mapas_mentais_prime_diagrama.dart': 446,
      'lib/pilulas.dart': 76, // regra 664
      'lib/pilulas_dados.dart': 1274,
      'lib/pilulas_catalogo_leis.dart': 1882,
      'lib/pilulas_areas.dart': 1035,
      'lib/pilulas_disponiveis.dart': 1939,
      'lib/pilulas_tela.dart': 2093,
      'lib/pilulas_atalho.dart': 248,
      'lib/questoes_flashcards_prime.dart': 36,
      'lib/questoes_flashcards_prime_dados.dart': 768, // regra 682, contagem real
      'lib/questoes_flashcards_prime_gateway.dart': 1357, // regras 707 e 708, contagem real
      'lib/questoes_flashcards_prime_componentes.dart': 440,
      'lib/questoes_flashcards_prime_tela_questoes.dart': 2616, // regras 707 e 708, contagem real
      'lib/questoes_flashcards_prime_tela_flashcards.dart': 1054, // regra 682, contagem real
      'lib/questoes_prime_pagina.dart': 35,
      'lib/questoes_prime_pagina_apoio.dart': 267,
      'lib/questoes_prime_pagina_tela.dart': 3411, // regras 707 e 708, contagem real
      'lib/questoes_prime_pagina_atalhos.dart': 37,
      'lib/questoes_prime_pagina_filtro.dart': 1784,
      'lib/resumos.dart': 74,
      'lib/resumos_dados.dart': 818,
      'lib/resumos_markdown.dart': 371,
      'lib/resumos_tela.dart': 2624, // regras 707 e 708, contagem real
      'lib/resumos_atalhos.dart': 390,
      'lib/resumos_leitor.dart': 1353,
    };
    gigantes.forEach((arquivo, teto) {
      final linhas = File(arquivo).readAsLinesSync().length;
      expect(linhas, lessThanOrEqualTo(teto),
          reason: '$arquivo cresceu, quebrar por tela, lista e player');
    });
  });
}
