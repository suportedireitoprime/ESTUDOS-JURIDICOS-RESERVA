import 'dart:io';

import 'package:shared_preferences/shared_preferences.dart';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:estudos_juridicos_flutter/inicio.dart'
    show SecaoAprendaDoSeuJeitoVacatio;
import 'package:estudos_juridicos_flutter/inicio_personagens.dart'
    show PersonagemSumulas2D;
import 'package:estudos_juridicos_flutter/sumulas_audio.dart';

void main() {
  test(
    'categorias de sumulas em audio por importancia, vinculantes primeiro',
    () {
      expect(categoriasSumulasAudioEstudos.map((c) => c.titulo).toList(), [
        'Vinculantes',
        'STF',
        'STJ',
        'TST',
        'TSE',
        'STM',
      ]);
      expect(
        categoriasSumulasAudioEstudos.fold<int>(0, (s, c) => s + c.quantidade),
        2030,
      );
    },
  );

  testWidgets('tela de sumulas em audio lista as categorias', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: TelaSumulasAudioEstudos()));
    await tester.pump();
    // Titulo do painel em duas linhas: Súmulas / em áudio.
    expect(find.text('Súmulas'), findsOneWidget);
    expect(find.text('em áudio'), findsOneWidget);
    expect(
      find.byKey(const Key('sumulas-audio-categoria-vinculantes')),
      findsOneWidget,
    );
    expect(find.text('Vinculantes'), findsOneWidget);
    expect(find.text('64 súmulas'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('card Sumulas no Aprenda em audio abre a rota', (tester) async {
    tester.view.physicalSize = const Size(1366, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var abriu = false;
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: child!,
        ),
        routes: {
          '/sumulas-audio': (_) {
            abriu = true;
            return const Scaffold(body: Text('Tela Súmulas'));
          },
        },
        home: Scaffold(
          body: SecaoAprendaDoSeuJeitoVacatio(
            onAudioaulas: (_) {},
            onResumos: (_) {},
            onBiblioteca: (_) {},
            onAulasInterativas: (_) {},
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.byKey(const Key('inicio-sumulas')), findsWidgets);
    expect(find.byType(PersonagemSumulas2D), findsWidgets);
    await tester.tap(find.byKey(const Key('inicio-sumulas')).first);
    await tester.pumpAndSettle();
    expect(abriu, isTrue);
    expect(find.text('Tela Súmulas'), findsOneWidget);
  });

  test('animacao das sumulas sem brilho nem faisca', () {
    final personagens = File('lib/inicio_personagens.dart').readAsStringSync();
    expect(personagens, contains('class PersonagemSumulas2D'));
    expect(personagens, contains('Martelo bate na base'));
    final inicio = File('lib/inicio.dart').readAsStringSync();
    expect(inicio, contains("titulo: 'Súmulas'"));
    expect(inicio, contains("'/sumulas-audio'"));
  });

  test('painel Aprenda em audio base redonda e busca preta padrao', () {
    final design = File('lib/design_vacatio.dart').readAsStringSync();
    expect(design, contains("Key('\$chave-busca-preta-padrao')"));
    expect(design, contains('fillColor: const Color(0xFF0A0A0C)'));
    expect(design, isNot(contains('buscaTitulo')));
    expect(design, isNot(contains('fundoBranco')));
    final sumulas = File('lib/sumulas_audio.dart').readAsStringSync();
    expect(sumulas, isNot(contains('Ouça súmula por súmula')));
    for (final arquivo in [
      'lib/audioaulas.dart',
      'lib/pilulas.dart',
      'lib/audiobooks_secao_inicio.dart',
    ]) {
      final fonte = File(arquivo).readAsStringSync();
      expect(
        fonte,
        isNot(contains('fillColor: Colors.white')),
        reason: arquivo,
      );
      expect(fonte, isNot(contains('fundoBranco')), reason: arquivo);
    }
  });

  test('icone de lista sem fundo atras, regra 387', () {
    for (final arquivo in [
      'lib/sumulas_audio.dart',
      'lib/lei_seca_audio.dart',
      'lib/questoes_comentadas_audio.dart',
      'lib/jurisprudencia.dart',
    ]) {
      final fonte = File(arquivo).readAsStringSync();
      expect(
        fonte,
        contains('Regra 387: icone da lista sem fundo atras'),
        reason: arquivo,
      );
      expect(
        fonte,
        isNot(contains('cor.withValues(alpha: .18)')),
        reason: arquivo,
      );
    }
    final jurisprudencia = File('lib/jurisprudencia.dart').readAsStringSync();
    expect(
      jurisprudencia,
      isNot(contains('Color.lerp(c.cor, Colors.black, .45)')),
    );
  });
  test('lista sem audio em producao e materia abaixo do titulo', () {
    for (final arquivo in [
      'lib/sumulas_audio.dart',
      'lib/questoes_comentadas_audio.dart',
    ]) {
      expect(
        File(arquivo).readAsStringSync(),
        isNot(contains("'áudio em produção'")),
        reason: arquivo,
      );
    }
    // Lei Seca regra 435: lei sem audio mostra audio em
    // producao sem fingir, aprovado por Wesley em 2026-12-23.
    expect(
      File('lib/lei_seca_audio.dart').readAsStringSync(),
      contains("'áudio em produção'"),
    );
    final sumulas = File('lib/sumulas_audio.dart').readAsStringSync();
    final detalhe = sumulas.substring(sumulas.indexOf('_abrirDetalhe'));
    expect(
      detalhe.indexOf('item.ramo'),
      lessThan(detalhe.indexOf('item.enunciado')),
    );
  });

  test('audio_transcricao do banco alimenta player padrao', () {
    final sumulas = File('lib/sumulas_audio.dart').readAsStringSync();
    expect(sumulas, contains('audio_transcricao,audio_roteiro'));
    expect(sumulas, contains('_frasesTranscricao'));
    expect(sumulas, contains('item.transcricao.isNotEmpty'));
    // Estudo do player, ordem de Mason em 2026-12-23: ideia
    // central, Cornell, formula e termos vem das colunas novas.
    expect(
      sumulas,
      contains(
        'audio_ideia_central,audio_resumo_cornell,audio_formula,audio_termos',
      ),
    );
    expect(sumulas, contains('estudo: item.estudo'));
  });

  testWidgets('categoria com barra de progresso da conta', (tester) async {
    SharedPreferences.setMockInitialValues({
      'estruturas_progresso_sumulas': '{"STF-vinculante-14":{"percentual":100,"concluida":true,"favorito":true,"aberturas":2}}',
    });
    await tester.pumpWidget(const MaterialApp(home: TelaSumulasAudioEstudos()));
    await tester.pump(const Duration(milliseconds: 200));
    expect(
      find.byKey(const Key('sumulas-audio-progresso-vinculantes')),
      findsOneWidget,
    );
    expect(find.text('1 de 64 concluídas'), findsOneWidget);
    // Regra 659: capa sem botao de lista, clique abre tela toda.
    expect(
      find.byKey(const Key('sumulas-audio-lista-vinculantes')),
      findsNothing,
    );
  });

  test('desempenho honesto e favorito com tribunal', () {
    final sumulas = File('lib/sumulas_audio.dart').readAsStringSync();
    // Nunca afirmar o catalogo inteiro com audio no piloto.
    expect(sumulas, isNot(contains('2.030 súmulas com audioaula')));
    expect(sumulas, contains('_contarSumulasComAudio'));
    expect(sumulas, isNot(contains('FolhaEstruturaEstudos')));
    expect(
      sumulas,
      contains("ServicoEstruturaProgressoEstudos.ler('sumulas')"),
    );
    expect(
      sumulas,
      contains("ServicoEstruturaProgressoEstudos.emAlta('sumulas')"),
    );
    // Chave com tribunal: mesmo numero em STF e STJ nao colide.
    expect(sumulas, contains(r"'$tribunal-$tipo-"));
    expect(sumulas, contains('idFavoritoAntigo'));
  });
}
