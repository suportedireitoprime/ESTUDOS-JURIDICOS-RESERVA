import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:estudos_juridicos_flutter/estatisticas_pessoa.dart';
import 'package:estudos_juridicos_flutter/estudos.dart';

void main() {
  // Fonte real do aplicativo, igual ao teste do radar: sem ela
  // o teste mede foto, nome, chips e barras na fonte quadrada
  // de teste, bem mais larga que a Barlow da tela, e as linhas
  // estouram so na metrica em 360 de largura. Carrega no
  // setUpAll, fora do relogio falso do testWidgets: carregar
  // dentro do teste faz a mensagem de fontes do sistema
  // chegar depois do dispose e deixar callback de quadro
  // pendente, que o binding reprova como animacao viva.
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    for (final peso in [400, 600, 700, 800]) {
      final fonte = FontLoader('Barlow')
        ..addFont(rootBundle.load('assets/fonts/barlow-$peso.ttf'));
      await fonte.load();
    }
  });

  test('perfil sem foto usa iniciais e nivel nasce do total real', () {
    expect(iniciaisEstatistica('WN7 DIREITO'), 'WD');
    expect(iniciaisEstatistica('', 'mason.teste@exemplo.com'), 'MT');
    expect(nivelEstatistica(0), 'Jornada comecando');
    expect(nivelEstatistica(38), 'Primeiros passos');
    expect(nivelEstatistica(1200), 'Estudo avancado');
  });

  test('areas agrupam sessoes reais por materia', () {
    final agora = DateTime(2026, 12, 20, 10);
    final areas = areasEstatistica([
      SessaoEstudoVacatio(
          tabelaNome: 'Direito Penal',
          artigoNumero: '1',
          mode: 'questoes',
          total: 15,
          correct: 12,
          createdAt: agora),
      SessaoEstudoVacatio(
          tabelaNome: 'CP_CODIGO_PENAL',
          artigoNumero: '2',
          mode: 'flashcards',
          total: 5,
          correct: 4,
          createdAt: agora),
      SessaoEstudoVacatio(
          tabelaNome: 'Direito Constitucional',
          artigoNumero: '5',
          mode: 'questoes',
          total: 10,
          correct: 7,
          createdAt: agora),
    ]);
    expect(areas.first.area, 'Direito Penal');
    expect(areas.first.total, 20);
    expect(areas.first.acertos, 16);
  });

  testWidgets('tela dedicada mostra questoes, radar e livro escutando',
      (tester) async {
    tester.view.physicalSize = const Size(360, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final agora = DateTime(2026, 12, 20, 10);
    SessaoEstudoVacatio sessao(String area, int total, int acertos) =>
        SessaoEstudoVacatio(
            tabelaNome: area,
            artigoNumero: '1',
            mode: 'questoes',
            total: total,
            correct: acertos,
            createdAt: agora);
    await tester.pumpWidget(MaterialApp(
      theme: ThemeData(fontFamily: 'Barlow'),
      home: TelaEstatisticasPessoa(
        agora: agora,
        perfilInjetado: const PerfilEstatistica(
          nome: 'WN7 DIREITO',
          email: 'wn7@exemplo.com',
        ),
        sessoesInjetadas: [
          sessao('Direito Penal', 20, 16),
          sessao('Direito Constitucional', 10, 7),
          sessao('Direito Civil', 8, 5),
        ],
        funcoesInjetadas: const [(nome: 'Questões', usos: 38)],
        audiobooksInjetados: const [
          AudiobookEstatistica(
              titulo: 'Dos Delitos e das Penas',
              autor: 'Cesare Beccaria',
              capitulo: 21,
              capitulos: 42),
        ],
        livrosInjetados: const [
          LivroEstatistica(titulo: 'Manual de Direito Penal', percentual: 40),
        ],
      ),
    ));
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.text('Sua estatística'), findsOneWidget);
    expect(find.byKey(const Key('estatisticas-cabecalho-perfil')),
        findsOneWidget);
    expect(find.byKey(const Key('estatisticas-foto-perfil')), findsOneWidget);
    expect(find.text('WN7 DIREITO'), findsOneWidget);
    expect(find.text('wn7@exemplo.com'), findsOneWidget);
    expect(find.text('WD'), findsOneWidget);
    expect(find.text('Ritmo desta semana'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Leitura do seu ritmo'), 300,
        scrollable: find.byType(Scrollable).first);
    expect(find.text('Sua área mais forte no volume'), findsOneWidget);
    expect(find.textContaining('Direito Penal, com 20 atividades'),
        findsOneWidget);
    // Regra 638: abre em lista igual as materias das Aulas, tocar
    // na linha abre o detalhe; graficos a direita na alternancia
    // mostra a grade compacta de antes.
    await tester.scrollUntilVisible(find.text('Estatísticas'), -300,
        scrollable: find.byType(Scrollable).first);
    expect(find.text('Estatísticas'), findsOneWidget);
    expect(find.text('Gráficos'), findsOneWidget);
    await tester.scrollUntilVisible(
        find.byKey(const Key('estatisticas-card-questoes')), 300,
        scrollable: find.byType(Scrollable).first);
    await tester.tap(find.byKey(const Key('estatisticas-card-questoes')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.byKey(const Key('estatisticas-folha-detalhe-questoes')),
        findsOneWidget);
    await tester.tap(find.byKey(const Key('estatisticas-folha-fechar')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
    await tester.scrollUntilVisible(
        find.byKey(const Key('desempenho-alternancia-graficos')), -300,
        scrollable: find.byType(Scrollable).first);
    await tester.tap(find.byKey(const Key('desempenho-alternancia-graficos')));
    await tester.pump(const Duration(milliseconds: 700));
    await tester.scrollUntilVisible(
        find.byKey(const Key('estatisticas-cards-3-por-linha')), -300,
        scrollable: find.byType(Scrollable).first);
    // Contador do card anima 650ms ate o valor real.
    await tester.pump(const Duration(milliseconds: 700));
    // Cards compactos, 3 por linha tambem em 360: os 3 primeiros
    // na mesma altura e o quarto na linha de baixo.
    final yQuestoes =
        tester.getTopLeft(find.byKey(const Key('estatisticas-card-questoes'))).dy;
    final yAcertos =
        tester.getTopLeft(find.byKey(const Key('estatisticas-card-acertos'))).dy;
    final yFlashcards = tester
        .getTopLeft(find.byKey(const Key('estatisticas-card-flashcards')))
        .dy;
    final yLicoes =
        tester.getTopLeft(find.byKey(const Key('estatisticas-card-licoes'))).dy;
    expect(yAcertos, yQuestoes);
    expect(yFlashcards, yQuestoes);
    expect(yLicoes, greaterThan(yQuestoes));
    expect(find.text('Questões'), findsOneWidget);
    expect(find.text('38'), findsWidgets);
    // Tocar no card abre a folha de detalhe animada com a
    // explicacao e os numeros reais da metrica.
    await tester.tap(find.byKey(const Key('estatisticas-card-questoes')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.byKey(const Key('estatisticas-folha-detalhe-questoes')),
        findsOneWidget);
    expect(find.text('Questões praticadas'), findsOneWidget);
    expect(find.textContaining('Tudo que você já respondeu'), findsOneWidget);
    expect(find.text('28'), findsWidgets);
    await tester.tap(find.byKey(const Key('estatisticas-folha-fechar')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.byKey(const Key('estatisticas-folha-detalhe-questoes')),
        findsNothing);
    // O radar mora abaixo da leitura do ritmo: rola ate ele, a
    // lista nao monta o que esta longe da tela.
    await tester.scrollUntilVisible(
        find.byKey(const Key('estatisticas-radar-areas')), 300,
        scrollable: find.byType(Scrollable).first);
    expect(find.byKey(const Key('estatisticas-radar-areas')), findsOneWidget);
    await tester.scrollUntilVisible(
        find.text('Dos Delitos e das Penas'), 300,
        scrollable: find.byType(Scrollable).first);
    expect(find.text('50%'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Histórico recente'), 300,
        scrollable: find.byType(Scrollable).first);
    expect(find.text('Histórico recente'), findsOneWidget);
    expect(tester.takeException(), isNull);
    // Desmonta e roda um quadro final dentro do teste, para
    // nenhum callback de relayout ficar pendente no teardown.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });
}
