import 'dart:async';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:estudos_juridicos_flutter/questoes_flashcards_prime.dart';

String fontePartes(String prefixo) => Directory('lib')
    .listSync()
    .whereType<File>()
    .where((f) => f.path.contains(prefixo))
    .map((f) => f.readAsStringSync())
    .join('\n');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('sessao nasce em esqueleto e entra a questao da busca do toque',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final busca = Completer<List<QuestaoPrime>>();
    await tester.pumpWidget(
      MaterialApp(
        home: TelaQuestoesPrime(
          carregarIniciais: () => busca.future,
          favoritasIniciais: const {},
          filtroInicial: const FiltroQuestoesPrime(
            disciplinas: ['Direito Penal'],
          ),
        ),
      ),
    );
    await tester.pump();
    // Esqueleto imediato, sem rodinha sozinha e sem painel inicial.
    expect(find.byKey(const Key('esqueleto-lista-estudos')), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    busca.complete(const [
      QuestaoPrime(
        id: 'q-fluidez',
        enunciado: 'Pergunta que ja vinha buscando na contagem',
        alternativas: {'a': 'Errada', 'b': 'Certa'},
        gabarito: 'b',
        disciplina: 'Direito Penal',
      ),
    ]);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(
      find.textContaining('Pergunta que ja vinha buscando'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('esqueleto-lista-estudos')), findsNothing);
  });

  test('busca do toque roda durante a contagem, nao antes dela', () {
    final pagina = File(
      'lib/questoes_prime_pagina_tela.dart',
    ).readAsStringSync();
    final disparo = pagina.indexOf('primeiraBusca = buscar();');
    final abertura = pagina.indexOf(
      'await Navigator.of(context).push(',
      disparo,
    );
    expect(disparo, greaterThan(-1));
    expect(abertura, greaterThan(disparo));
    expect(pagina, contains('carregarIniciais: prontas == null'));
    expect(pagina, contains('favoritasIniciais: _favoritas'));
  });

  test('filtro avancado baixa pool do uso, nao 1000 questoes inteiras', () {
    final gateway = fontePartes('questoes_flashcards_prime_gateway');
    expect(gateway, contains('_questoesFiltrarRpc'));
    expect(gateway, contains('.limit(pool)'));
    expect(gateway, contains('colunasQuestaoPrimeEstudos'));
    expect(gateway, contains('min(max(f.quantidade * 4, 100), 1000)'));
  });

  test('artigo exato para na primeira consulta que acha', () {
    final gateway = fontePartes('questoes_flashcards_prime_gateway');
    expect(gateway, contains('pararAoAchar: true'));
    expect(gateway, contains('pararAoResponder: true'));
    expect(gateway, contains('_variantesSlugLeiPrime(f.leiSlug!)'));
  });

  test('historico agrupa gravacao e contagem fresca nao volta ao banco', () {
    final pagina = File(
      'lib/questoes_prime_pagina_tela.dart',
    ).readAsStringSync();
    expect(pagina, contains('_gravarHistoricoTimer'));
    expect(pagina, contains('Duration(milliseconds: 700)'));
    expect(pagina, contains('_contagensFrescasNestaAbertura'));
    // Trilhas abre com esqueleto no toque, sem esperar a contagem.
    expect(pagina, contains('EsqueletoListaEstudos(linhas: 6)'));
    expect(pagina, contains('_etapasTrilhaQuestao(nome, totalArea)'));
  });
}
