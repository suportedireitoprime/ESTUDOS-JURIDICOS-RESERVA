import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:estudos_juridicos_flutter/grafo_explicacao.dart';
import 'package:estudos_juridicos_flutter/main.dart' show rotasAlunoVacatio;

const _artigos = <ArtigoGrafoVacatio>[
  ArtigoGrafoVacatio(
    numero: 'Art. 1º',
    caput: 'Regra geral conforme o art. 2º desta lei.',
    texto: 'Regra geral conforme o art. 2º desta lei.',
  ),
  ArtigoGrafoVacatio(
    numero: 'Art. 2º',
    caput: 'Exceção prevista no artigo 3.',
    texto: 'Exceção prevista no artigo 3.',
  ),
  ArtigoGrafoVacatio(
    numero: 'Art. 3º',
    caput: 'Disposição final.',
    texto: 'Disposição final.',
  ),
  ArtigoGrafoVacatio(
    numero: 'Art. 4º',
    caput: 'Sem referência.',
    texto: 'Sem referência.',
  ),
];

const _leis = <LeiExplicacaoVacatio>[
  LeiExplicacaoVacatio(
    id: 'cp',
    nome: 'Código Penal',
    sigla: 'CP',
    tipo: 'codigo',
    tabela: 'CP_CODIGO_PENAL',
  ),
  LeiExplicacaoVacatio(
    id: 'cf88',
    nome: 'Constituição Federal de 1988',
    sigla: 'CF/88',
    tipo: 'constituicao',
    tabela: 'cf',
  ),
  LeiExplicacaoVacatio(
    id: 'oab',
    nome: 'Estatuto da OAB',
    sigla: 'EOAB',
    tipo: 'oab',
    tabela: 'EOAB',
  ),
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('grafo monta nos conectados e detalhe citado por e cita', () {
    final grafo = montarGrafoArtigosVacatio(_artigos);
    expect(grafo.nos.map((n) => n.id), ['1', '2', '3']);
    expect(grafo.arestas.length, 2);
    final detalhe = grafo.detalhe('2')!;
    expect(detalhe.citadoPor.single.rotulo, 'Art. 1º');
    expect(detalhe.citadoPor.single.trecho, contains('art. 2º'));
    expect(detalhe.cita.single.rotulo, 'Art. 3º');
  });

  test('grafo focado mostra so conexoes diretas do artigo', () {
    final grafo = montarGrafoArtigosVacatio(_artigos, artigoFoco: 'Art. 1º');
    expect(grafo.nos.map((n) => n.id).toSet(), {'1', '2'});
    expect(grafo.nos.singleWhere((n) => n.focado).id, '1');
    expect(grafo.arestas.length, 1);
    expect(grafo.detalhe('2')!.citadoPor.single.numero, '1');
    expect(grafo.detalhe('2')!.cita, isEmpty);
  });

  test('grafo CP art 4 mostra so quem cita ele e quem ele cita', () {
    final grafo = montarGrafoArtigosVacatio(
      const [
        ArtigoGrafoVacatio(
          numero: 'Art. 4º',
          caput: 'Tempo do crime',
          texto: 'Considera-se praticado o crime no momento da ação.',
        ),
      ],
      artigoFoco: 'Art. 4º',
      grafoCp1a20: true,
    );
    expect(grafo.nos.map((n) => n.id).toSet(), {
      '2',
      '3',
      '4',
      '6',
      '13',
      '14',
    });
    expect(grafo.nos, hasLength(6));
    expect(grafo.arestas, hasLength(5));
    expect(
      grafo.arestas.every((e) => e.origem == '4' || e.destino == '4'),
      isTrue,
    );
    final foco = grafo.nos.singleWhere((n) => n.focado);
    expect(foco.id, '4');
    for (final id in ['2', '3']) {
      expect(
        grafo.nos.singleWhere((n) => n.id == id).posicao.dx,
        lessThan(foco.posicao.dx),
      );
    }
    for (final id in ['6', '13', '14']) {
      expect(
        grafo.nos.singleWhere((n) => n.id == id).posicao.dx,
        greaterThan(foco.posicao.dx),
      );
    }
    final detalhe = grafo.detalhe('4')!;
    expect(detalhe.citadoPor.map((c) => c.numero), ['2', '3']);
    expect(detalhe.cita.map((c) => c.numero), ['6', '13', '14']);
    expect(
      [...detalhe.citadoPor, ...detalhe.cita].every(
        (c) => c.trecho.isNotEmpty,
      ),
      isTrue,
    );
    expect(grafo.detalhe('1'), isNull);
    expect(grafo.detalhe('7'), isNull);
  });

  testWidgets('grafo CP art 4 mostra so as conexoes dele', (tester) async {
    SharedPreferences.setMockInitialValues({'grafo-banner-dismissed': '1'});
    await tester.pumpWidget(
      const MaterialApp(
        home: TelaGrafoArtigos(
          leiId: 'CP',
          leiNome: 'Código Penal',
          artigoNumero: 'Art. 4º',
          artigosIniciais: [
            ArtigoGrafoVacatio(numero: 'Art. 4º', texto: 'Tempo do crime'),
          ],
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('Código Penal · Art. 4º'), findsOneWidget);
    expect(find.text('5 conexões'), findsOneWidget);
    expect(find.textContaining('20 arts'), findsNothing);
    expect(find.textContaining('36 conexões'), findsNothing);
    expect(find.text('Art. 4º'), findsOneWidget);
    expect(find.text('Art. 2º'), findsOneWidget);
    expect(find.text('Art. 3º'), findsOneWidget);
    expect(find.text('Art. 6º'), findsOneWidget);
    expect(find.text('Art. 13'), findsOneWidget);
    expect(find.text('Art. 14'), findsOneWidget);
    expect(find.text('Art. 1º'), findsNothing);
    expect(find.text('Art. 7º'), findsNothing);
    expect(find.text('Art. 20'), findsNothing);
  });

  test('explicacao ordena grupos do real e deixa OAB fora', () {
    final ordenadas = ordenarLeisExplicacaoVacatio(_leis);
    expect(ordenadas.map((l) => l.id), ['cf88', 'cp']);
  });

  test('rotas do aluno registram grafo e explicacao', () {
    expect(rotasAlunoVacatio, contains('/grafo-artigos'));
    expect(rotasAlunoVacatio, contains('/explicacao-lei'));
  });

  testWidgets('grafo igual real, banner, contagem e folha de conexoes', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(
        home: TelaGrafoArtigos(
          leiNome: 'Código Penal',
          artigoNumero: 'Art. 2º',
          artigosIniciais: _artigos,
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('Grafo de Conexões'), findsOneWidget);
    expect(find.text('Código Penal · Art. 2º'), findsOneWidget);
    expect(find.text('2 conexões'), findsOneWidget);
    expect(find.textContaining('mostra só o Art. 2º'), findsOneWidget);
    expect(find.textContaining('quem cita ele'), findsOneWidget);
    expect(find.textContaining('quem ele cita'), findsOneWidget);
    expect(find.text('Toque em um artigo ligado ao Art. 2º'), findsOneWidget);

    await tester.tap(find.text('Art. 2º'));
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('É citado por (1)'), findsOneWidget);
    expect(find.text('Cita (1)'), findsOneWidget);
    expect(find.text('Trecho da menção:'), findsOneWidget);
    expect(find.text('💡 O que isso significa?'), findsOneWidget);

    await tester.tap(find.text('Cita (1)'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Art. 3º'), findsWidgets);
    expect(find.textContaining('menciona o'), findsOneWidget);
  });

  testWidgets('grafo sem conexao mostra vazio do real', (tester) async {
    SharedPreferences.setMockInitialValues({'grafo-banner-dismissed': '1'});
    await tester.pumpWidget(const MaterialApp(home: TelaGrafoArtigos()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('Artigos conectados'), findsOneWidget);
    expect(find.text('Nenhuma conexão encontrada'), findsOneWidget);
  });

  testWidgets('explicacao selecao por grupo igual real, sem OAB', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final worker = ExplicacaoLeiWorkerVacatio(pausa: Duration.zero);
    await tester.pumpWidget(
      MaterialApp(
        home: TelaExplicacaoLei(
          leis: _leis,
          worker: worker,
          emailUsuario: 'wn7corporation@gmail.com',
        ),
      ),
    );
    await tester.pump();
    expect(find.text('Gerar Explicações (IA)'), findsOneWidget);
    expect(find.text('IA gera explicações artigo por artigo'), findsOneWidget);
    expect(find.text('Selecione as leis'), findsOneWidget);
    expect(find.text('Constituição'), findsOneWidget);
    expect(find.text('Códigos'), findsOneWidget);
    expect(find.text('Estatuto da OAB'), findsNothing);
    expect(find.text('Iniciar (0 selecionadas)'), findsOneWidget);

    await tester.tap(find.text('Código Penal'));
    await tester.pump();
    expect(find.text('Iniciar (1 selecionada)'), findsOneWidget);

    await tester.tap(find.text('Selecionar todas'));
    await tester.pump();
    expect(find.text('Iniciar (2 selecionadas)'), findsOneWidget);
    expect(find.text('Desmarcar todas'), findsOneWidget);
  });

  testWidgets('explicacao nao admin nao libera gerar', (tester) async {
    final worker = ExplicacaoLeiWorkerVacatio(pausa: Duration.zero);
    await tester.pumpWidget(
      MaterialApp(
        home: TelaExplicacaoLei(
          leis: _leis,
          worker: worker,
          emailUsuario: 'aluno@exemplo.com',
        ),
      ),
    );
    await tester.pump();
    await tester.tap(find.text('Código Penal'));
    await tester.pump();
    final botao = tester.widget<FilledButton>(find.byType(FilledButton));
    expect(botao.onPressed, isNull);
    expect(find.textContaining('conta administrativa'), findsOneWidget);
  });

  test('worker pula cache completo e gera modos faltantes', () async {
    final gravados = <String>[];
    final worker = ExplicacaoLeiWorkerVacatio(
      pausa: Duration.zero,
      carregarArtigos: (_) async => _artigos.take(2).toList(),
      cache: (_) async => {
        'Art. 1º': {'explicacao', 'exemplo', 'termos', 'sugerir_perguntas'},
        'Art. 2º': {'explicacao'},
      },
      gerar: (modo, texto, numero, lei) async => 'resposta $modo',
      gravar: (lei, numero, modo, texto) async => gravados.add('$numero:$modo'),
    );
    await worker.iniciar(_leis, {'cp'});
    final estado = worker.estado.value;
    expect(estado.rodando, isFalse);
    expect(estado.existentes, 1);
    expect(estado.gerados, 3);
    expect(estado.erros, 0);
    expect(gravados, [
      'Art. 2º:exemplo',
      'Art. 2º:termos',
      'Art. 2º:sugerir_perguntas',
    ]);
    expect(estado.logs.last.texto, '🎉 Processamento concluído!');
  });

  test('worker conta erro de geracao e segue', () async {
    final worker = ExplicacaoLeiWorkerVacatio(
      pausa: Duration.zero,
      carregarArtigos: (_) async => [_artigos.first],
      cache: (_) async => {},
      gerar: (modo, texto, numero, lei) async =>
          throw StateError('Resposta vazia'),
      gravar: (lei, numero, modo, texto) async {},
    );
    await worker.iniciar(_leis, {'cp'});
    expect(worker.estado.value.erros, 4);
    expect(worker.estado.value.gerados, 0);
  });
}
