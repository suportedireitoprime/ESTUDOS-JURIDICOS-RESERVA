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
    // Mais literal na pergunta continua mais na canonica; o
    // mais solto da query e espaco e volta como mais.
    expect(canonicalizarRotaEstudos('/chat?pergunta=artigo%2B5'),
        '/chat-juridico?pergunta=artigo%2B5');
    expect(canonicalizarRotaEstudos('/chat?pergunta=artigo+5'),
        '/chat-juridico?pergunta=artigo+5');
    expect(canonicalizarRotaEstudos('/vade-mecum/'), '/vade-mecum');
    expect(canonicalizarRotaEstudos('/boletins'), '/boletins');
    expect(canonicalizarRotaEstudos('/normas/decretos'), '/normas/decretos');
  });

  test('regra 597 referencia Admin abre tela real nomeada', () {
    expect(referenciaAdminRotasEstudos.length, 15);
    for (final destino in referenciaAdminRotasEstudos.values) {
      // Tela Admin real tambem comeca com /admin-: o que nao
      // pode e o destino ser ele mesmo uma referencia.
      expect(ehReferenciaAdminRotaEstudos(destino), isFalse,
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
    // 166 desde a regra 628: Explorar saiu do catalogo.
    expect(rotas.length, 166);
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
    expect(shrinkWrap, lessThanOrEqualTo(42));
    expect(vacatio, lessThanOrEqualTo(4228));
    // Regra 598: gigantes quebrados em partes da mesma biblioteca,
    // teto do principal e de cada parte so cai.
    final gigantes = <String, int>{
      'lib/mapas_mentais_prime.dart': 51,
      'lib/mapas_mentais_prime_dados.dart': 1328,
      'lib/mapas_mentais_prime_funcoes.dart': 453,
      'lib/mapas_mentais_prime_componentes.dart': 282,
      'lib/mapas_mentais_prime_tela.dart': 4007,
      'lib/mapas_mentais_prime_visualizador.dart': 1221,
      'lib/mapas_mentais_prime_folha_pdf.dart': 944,
      'lib/mapas_mentais_prime_diagrama.dart': 447,
      'lib/pilulas.dart': 70,
      'lib/pilulas_dados.dart': 808,
      'lib/pilulas_catalogo_leis.dart': 1810,
      'lib/pilulas_areas.dart': 902,
      'lib/pilulas_disponiveis.dart': 1940,
      'lib/pilulas_tela.dart': 1400,
      'lib/pilulas_atalho.dart': 249,
      'lib/questoes_flashcards_prime.dart': 36,
      'lib/questoes_flashcards_prime_dados.dart': 729,
      'lib/questoes_flashcards_prime_gateway.dart': 1055,
      'lib/questoes_flashcards_prime_componentes.dart': 447,
      'lib/questoes_flashcards_prime_tela_questoes.dart': 2285,
      'lib/questoes_flashcards_prime_tela_flashcards.dart': 1019,
      'lib/questoes_prime_pagina.dart': 36,
      'lib/questoes_prime_pagina_apoio.dart': 266,
      'lib/questoes_prime_pagina_tela.dart': 3254,
      'lib/questoes_prime_pagina_filtro.dart': 1785,
      'lib/resumos.dart': 70,
      'lib/resumos_dados.dart': 800,
      'lib/resumos_markdown.dart': 372,
      'lib/resumos_tela.dart': 2024,
      'lib/resumos_atalhos.dart': 391,
      'lib/resumos_leitor.dart': 1354,
    };
    gigantes.forEach((arquivo, teto) {
      final linhas = File(arquivo).readAsLinesSync().length;
      expect(linhas, lessThanOrEqualTo(teto),
          reason: '$arquivo cresceu, quebrar por tela, lista e player');
    });
  });
}
