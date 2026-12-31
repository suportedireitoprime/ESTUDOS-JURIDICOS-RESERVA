// Regra 702: menu principal de Audioaulas com Materias e
// Lei Seca, funcoes linkadas, rota registrada, transcricao
// ligada por padrao e busca por aula_id.
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:estudos_juridicos_flutter/audioaulas.dart';
import 'package:estudos_juridicos_flutter/audioaulas_menu.dart';
import 'package:estudos_juridicos_flutter/audioaulas_transcricao.dart';
import 'package:estudos_juridicos_flutter/player_audio.dart';

void main() {
  testWidgets('regra 702 menu com dois cards e funcoes', (tester) async {
    tester.view.physicalSize = const Size(412, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: TelaAudioaulasMenu()));
    await tester.pump();
    expect(find.text('Audioaulas'), findsOneWidget);
    expect(find.byKey(const Key('audioaulas-menu-materias')), findsOneWidget);
    expect(find.byKey(const Key('audioaulas-menu-lei-seca')), findsOneWidget);
    expect(find.text('Matérias'), findsOneWidget);
    expect(find.text('Lei Seca'), findsOneWidget);
    expect(find.text('2.234 aulas em 19 áreas'), findsOneWidget);
    expect(find.text('20.732 audioaulas em 168 leis'), findsOneWidget);
    for (final chave in [
      'audioaulas-menu-recentes',
      'audioaulas-menu-favoritos',
      'audioaulas-menu-baixados',
      'audioaulas-menu-continuar',
      'audioaulas-menu-estatistica',
    ]) {
      expect(find.byKey(Key(chave)), findsOneWidget, reason: chave);
    }
    for (final nome in [
      'Recentes',
      'Favoritos',
      'Baixados',
      'Continuar ouvindo',
      'Estatística',
    ]) {
      expect(find.text(nome), findsOneWidget, reason: nome);
    }
    // Nome em uma linha, fundo e superficie do padrao.
    final titulo = tester.widget<Text>(find.text('Audioaulas'));
    expect(titulo.maxLines, 1);
    expect(titulo.softWrap, isFalse);
    final menu = File('lib/audioaulas_menu.dart').readAsStringSync();
    expect(menu, contains('Color(0xFF181819)'));
    expect(menu, contains('Color(0xFF2E3036)'));
    // Cada funcao abre destino real ja na secao.
    for (final trecho in [
      "secaoMaterias: 'recentes'",
      "secaoMaterias: 'favoritos'",
      "secaoMaterias: 'continuar'",
      "secaoMaterias: 'estatistica'",
      "atalhoLeiSeca: 'recentes'",
      "atalhoLeiSeca: 'favoritos'",
      "atalhoLeiSeca: 'continuar'",
      "atalhoLeiSeca: 'estatistica'",
      "_abrirMaterias(context, 'baixados')",
      'TelaAudioaulasAcervoDeferred(secaoInicial: secao)',
      'TelaLeiSecaAudioDeferred(atalhoInicial: atalho)',
    ]) {
      expect(menu, contains(trecho), reason: trecho);
    }
  });

  testWidgets('regra 702 recentes pergunta Materias ou Lei Seca', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: TelaAudioaulasMenu()));
    await tester.pump();
    await tester.tap(find.byKey(const Key('audioaulas-menu-recentes')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const Key('audioaulas-menu-escolha-materias')),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('audioaulas-menu-escolha-lei-seca')),
      findsOneWidget,
    );
  });

  test('regra 702 rota registrada e entradas no menu', () {
    final main = File('lib/main.dart').readAsStringSync();
    expect(
      main,
      contains("'/audioaulas-menu': TelaAudioaulasMenuDeferred.new"),
    );
    expect(main, contains("'audioaulas': const TelaAudioaulasMenuDeferred()"));
    expect(main, contains("abrir(const TelaAudioaulasMenuDeferred())"));
    expect(main, contains("'/audioaulas-menu',"));
    final deferred = File('lib/rotas_deferred.dart').readAsStringSync();
    expect(
      deferred,
      contains("import 'audioaulas_menu.dart' deferred as audioaulas_menu;"),
    );
    expect(deferred, contains('class TelaAudioaulasMenuDeferred'));
    final todas = File('lib/tela_todas_funcoes.dart').readAsStringSync();
    expect(todas, contains("'/audioaulas-menu'"));
    expect(todas, contains('TelaAudioaulasMenuDeferred'));
    final busca = File('lib/busca_geral_inicio.dart').readAsStringSync();
    expect(busca, contains('TelaAudioaulasMenuDeferred'));
    expect(busca, contains('Matérias e Lei Seca em áudio'));
    final inicio = File('lib/inicio.dart').readAsStringSync();
    expect(inicio, contains("titulo: 'Audioaulas'"));
    expect(inicio, contains("texto: 'Matérias e Lei Seca para ouvir'"));
    expect(inicio, contains("titulo: 'Lei Seca'"));
    final secoes = File('lib/secoes_inicio.dart').readAsStringSync();
    expect(secoes, contains('TelaAudioaulasMenuDeferred'));
  });

  test('regra 702 transcricao ligada por padrao so nas audioaulas', () {
    final aula = AulaAudioVacatio.fromJson({
      'id': 7,
      'area': 'Direito Penal',
      'tema': 'Crimes',
      'sequencia': 1,
      'titulo': 'Aula',
      'descricao': '',
      'url_audio': 'https://exemplo.invalid/a.mp3',
    });
    expect(aula.faixa().transcricaoLigadaInicial, isTrue);
    expect(aula.faixa().faixaGlobal.transcricaoLigadaInicial, isTrue);
    const outra = FaixaAudioVacatio(
      titulo: 'Outra',
      subtitulo: 'Player comum',
      url: 'https://exemplo.invalid/b.mp3',
    );
    expect(outra.transcricaoLigadaInicial, isFalse);
    expect(outra.faixaGlobal.transcricaoLigadaInicial, isFalse);
    final leiSeca = File('lib/lei_seca_audio.dart').readAsStringSync();
    expect(leiSeca, contains('transcricaoLigadaInicial: true'));
    final folha = File('lib/player_audio.dart').readAsStringSync();
    expect(folha, contains('widget.faixa.transcricaoLigadaInicial'));
    final global = File('lib/player_global.dart').readAsStringSync();
    expect(global, contains('faixa.transcricaoLigadaInicial'));
  });

  test('regra 702 busca por aula_id e frases sincronizadas', () {
    final fonte = File('lib/audioaulas_transcricao.dart').readAsStringSync();
    expect(fonte, contains("from('audioaulas_materias_transcricoes')"));
    expect(fonte, contains(".eq('aula_id', aulaId)"));
    expect(fonte, contains('currentUser == null'));
    final folha = File('lib/player_audio.dart').readAsStringSync();
    expect(folha, contains('buscarTranscricaoMateriasDeferred(aulaId)'));
    expect(folha, contains('atualizarFaixa'));
    expect(folha, contains('comTranscricao'));
    final pronta = transcricaoMateriasDeLinha({
      'frases': {
        'frases': [
          {'paragrafo': 0, 'inicio': 0, 'fim': 2.5, 'texto': 'Primeira frase.'},
          {'paragrafo': 0, 'inicio': 2.5, 'fim': 5, 'texto': 'Segunda frase.'},
        ],
      },
      'texto': 'Primeira frase. Segunda frase.',
    });
    expect(pronta, isNotNull);
    expect(pronta!.frases.length, 2);
    expect(pronta.frases.first.inicio, 0);
    expect(pronta.frases.last.fim, 5);
    expect(pronta.texto, contains('Segunda frase.'));
    expect(transcricaoMateriasDeLinha(null), isNull);
    expect(transcricaoMateriasDeLinha({'frases': null, 'texto': ''}), isNull);
  });

  test('regra 702 continuar da Lei Seca retoma do segundo salvo', () {
    final leiSeca = File('lib/lei_seca_audio.dart').readAsStringSync();
    expect(leiSeca, contains("case 'continuar':"));
    expect(leiSeca, contains('item.posicaoSegundos > 0'));
    expect(leiSeca, contains('posicaoInicialSegundos: item.posicaoSegundos'));
    expect(leiSeca, contains('posicaoInicial: Duration('));
    final materias = File('lib/audioaulas.dart').readAsStringSync();
    expect(materias, contains("case 'continuar':"));
    expect(materias, contains("case 'estatistica':"));
    expect(materias, contains('_abrirTelaContinuarMaterias'));
  });
}
