import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:estudos_juridicos_flutter/inicio.dart'
    show SecaoAprendaDoSeuJeitoVacatio;
import 'package:estudos_juridicos_flutter/inicio_personagens.dart'
    show PersonagemQuestoesComentadas2D;
import 'package:estudos_juridicos_flutter/questao_piloto_penal_audio.dart';
import 'package:estudos_juridicos_flutter/questoes_comentadas_audio.dart';

void main() {
  test('categorias de questoes comentadas por importancia', () {
    expect(categoriasQuestoesComentadasEstudos.map((c) => c.titulo).toList(), [
      'Todas as matérias',
      'Direito Constitucional',
      'Direito Penal',
      'Processo Penal',
      'Direito Civil',
      'Processo Civil',
      'Direito Administrativo',
      'Direito do Trabalho',
      'Direito Tributário',
      'Direito Empresarial',
    ]);
  });

  testWidgets('tela de questoes comentadas lista as materias', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: TelaQuestoesComentadasAudioEstudos()),
    );
    await tester.pump();
    // Painel padrao com titulo em duas linhas separadas.
    expect(find.text('Questões'), findsOneWidget);
    expect(find.text('Comentadas'), findsOneWidget);
    expect(
      find.byKey(const Key('questoes-comentadas-categoria-todas')),
      findsOneWidget,
    );
    expect(find.text('Todas as matérias'), findsOneWidget);
    expect(find.text('Direito Constitucional'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Questoes Comentadas fora do Aprenda em audio, regra 441', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1366, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: child!,
        ),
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
    expect(find.byKey(const Key('inicio-questoes-comentadas')), findsNothing);
    expect(find.byType(PersonagemQuestoesComentadas2D), findsNothing);
    expect(find.byKey(const Key('inicio-lei-seca')), findsWidgets);
    // Rota e funcao preservadas, so o card saiu do carrossel.
    final main = File('lib/main.dart').readAsStringSync();
    expect(main, contains("'/questoes-comentadas-audio'"));
  });

  test('animacao das questoes comentadas sem brilho nem faisca', () {
    final personagens = File('lib/inicio_personagens.dart').readAsStringSync();
    expect(personagens, contains('class PersonagemQuestoesComentadas2D'));
    expect(personagens, contains('Certo se desenhando na correta'));
    final inicio = File('lib/inicio.dart').readAsStringSync();
    expect(inicio, isNot(contains(r"titulo: 'Questões\nComentadas'")));
    expect(inicio, isNot(contains("'inicio-questoes-comentadas'")));
    // Card do Aprenda em audio, regra 702: Audioaulas
    // abrindo o menu com Materias e Lei Seca.
    expect(inicio, contains("titulo: 'Audioaulas'"));
    expect(inicio, contains("texto: 'Matérias e Lei Seca para ouvir'"));
    expect(inicio, isNot(contains(r"titulo: 'Audioaulas\npor Matérias'")));
    expect(inicio, isNot(contains("'/questoes-comentadas-audio'")));
    final tela = File('lib/questoes_comentadas_audio.dart').readAsStringSync();
    expect(tela, contains("from('questoes')"));
    expect(tela, contains('gabarito_comentado'));
  });

  test('piloto penal descarta erradas e certa por ultimo', () {
    expect(audioUrlQuestaoPilotoPenal, contains('oab13-q61-penal'));
    expect(questaoVisualPilotoPenal.gabarito, 'D');
    expect(questaoVisualPilotoPenal.area, 'Direito Penal');
    expect(questaoVisualPilotoPenal.tema, contains('Legítima defesa'));
    expect(transcricaoQuestaoPilotoPenal.length, 35);
    final focos = transcricaoQuestaoPilotoPenal.map((f) => f.foco).toList();
    expect(
      focos.indexOf('alt-a-descarta'),
      lessThan(focos.indexOf('alt-b-descarta')),
    );
    expect(
      focos.indexOf('alt-b-descarta'),
      lessThan(focos.indexOf('alt-c-descarta')),
    );
    expect(focos.indexOf('alt-c-descarta'), lessThan(focos.indexOf('alt-d')));
    expect(
      transcricaoQuestaoPilotoPenal.last.fim,
      duracaoQuestaoPilotoPenalSegundos,
    );
  });

  test('grifo pronto cada palavra chave com cor propria', () {
    final grifos = questaoVisualPilotoPenal.segmentos
        .where((s) => s.temGrifo)
        .toList();
    expect(grifos.length, 3);
    expect(grifos.map((g) => g.grifoCorArgb).toSet().length, 3);
    expect(grifos.map((g) => g.chaveId), [
      'chave-proteger',
      'chave-visivel',
      'chave-normal',
    ]);
    final player = File('lib/player_transcricao.dart').readAsStringSync();
    expect(player, contains('grifo-chip-'));
    // Negrito global: chip do grifo em peso normal, cor propria.
    expect(player, isNot(contains('FontWeight.w800')));
    expect(player, contains('card-flutuante-alt-'));
    expect(player, contains('Descartada, e o porquê'));
    expect(player, contains('A certa, e o porquê'));
    expect(player, contains('Base legal: '));
    for (final alt in questaoVisualPilotoPenal.alternativas) {
      expect(alt.baseLegal, contains('Código Penal'));
    }
    expect(
      transcricaoQuestaoPilotoPenal
          .where((f) => f.texto.startsWith('Base legal:'))
          .length,
      4,
    );
  });
}
