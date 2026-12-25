import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:estudos_juridicos_flutter/artigo_piloto_cp_art1.dart';
import 'package:estudos_juridicos_flutter/main.dart' hide TelaArtigoAberto;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:estudos_juridicos_flutter/tela_artigo_aberto.dart';

void main() {
  test('piloto das abas vale so para o art 1 do Codigo Penal', () {
    expect(ehPilotoArtigoCpArt1('CP', '1'), isTrue);
    expect(ehPilotoArtigoCpArt1('cp', 'Art. 1º'), isTrue);
    expect(ehPilotoArtigoCpArt1('CP', '2'), isFalse);
    expect(ehPilotoArtigoCpArt1('CC', '1'), isFalse);
  });

  test('brasao do artigo e unico e fixo fora da rolagem', () {
    final main = File('lib/tela_artigo_aberto.dart').readAsStringSync();
    expect("key: const Key('brasao-fixo-artigo')".allMatches(main), hasLength(1));
    expect(main, contains('Brasão único e fixo atrás da folha'));
    expect(main, isNot(contains('opacity: .10')));
  });

  test('ideia no vermelho da entenda com brilho do painel do inicio', () {
    final piloto =
        File('lib/artigo_piloto_cp_art1.dart').readAsStringSync();
    // Fundo igual ao cabecalho da Explicacao: vermelho translucido
    // sobre grafite, nunca o vermelho forte cheio de antes.
    expect(piloto, isNot(contains('0xFFB12F40')));
    expect(piloto, isNot(contains('0xFF8F1230')));
    expect(
      'corPrincipal.withValues(alpha: .24)'.allMatches(piloto),
      hasLength(2),
    );
    expect(
      'corPrincipal.withValues(alpha: .42)'.allMatches(piloto).length,
      greaterThanOrEqualTo(2),
    );
    // Efeito reaproveitado do painel do Inicio, nao animacao nova.
    expect(piloto, contains("import 'design_vacatio.dart' show BrilhoAmbiente;"));
    expect(piloto, contains('ideia-brilho-painel-inicio'));
  });

  test('cada aba do artigo guarda so a funcao dela, sem repetir vizinha', () {
    final piloto =
        File('lib/artigo_piloto_cp_art1.dart').readAsStringSync();
    // Pegadinha mora na aba Pegadinhas, nunca como card dentro do
    // Explicacao unificada nem como alerta dentro dela.
    expect(piloto, isNot(contains("titulo: 'Pegadinhas'")));
    expect(piloto, isNot(contains('Cuidado com a analogia')));
    expect(piloto, contains("'Pegadinhas' => _PegadinhasPiloto"));
    expect(piloto, contains('pegadinhas-piloto-cp-art1'));
    expect(piloto, contains('Anterioridade não é impunidade'));
    expect(piloto, contains('Analogia prejudicial não cria crime'));
    // Termos define e Diferencas compara, cada uma no lugar dela.
    expect(piloto, contains("'Termos' => _TermosPiloto"));
    expect(piloto, contains('termos-piloto-cp-art1'));
    expect(piloto, contains("'Diferenças' => _DiferencasPiloto"));
    expect(piloto, contains('diferencas-piloto-cp-art1'));
    expect(piloto, contains('Parecidos, mas não iguais'));
    // Diferencas e Jurisprudencia moram em Funcoes, nao na
    // alternancia do artigo, ordem de Mason em 2026-12-19.
    final main = File('lib/main.dart').readAsStringSync();
    expect(main, isNot(contains('diferencas-funcoes-artigo')));
    expect(main, isNot(contains('== \'Jurisprudência\'')));
  });

  for (final aba in const [
    'Ideia',
    'Entenda',
    'Exemplo',
    'Diferenças',
    'Pegadinhas'
  ]) {
    testWidgets('piloto CP art 1 aba $aba cabe estreito com fonte ampliada',
        (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(360, 800),
              textScaler: TextScaler.linear(1.6),
            ),
            child: Scaffold(
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: ConteudoPilotoArtigoCpArt1(aba: aba, fonte: 18),
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 400));
      expect(tester.takeException(), isNull);
      expect(find.byType(ConteudoPilotoArtigoCpArt1), findsOneWidget);
      await tester.drag(find.byType(SingleChildScrollView), const Offset(0, -500));
      await tester.pump(const Duration(milliseconds: 400));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('folha do CP art 1 abre as quatro abas do piloto',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(412, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    const artigo = Artigo(
      '1',
      'Anterioridade da lei',
      'Art. 1º Não há crime sem lei anterior que o defina. '
          'Não há pena sem prévia cominação legal.',
    );
    const lei = Lei(
      nome: 'Código Penal',
      descricao: 'Decreto-Lei nº 2.848, de 7 de dezembro de 1940',
      artigos: [artigo],
      sigla: 'CP',
      tabela: 'CP_CODIGO_PENAL',
      urlPlanalto: 'https://www.planalto.gov.br/',
    );
    await tester.pumpWidget(
      const MaterialApp(
        home: TelaArtigoAberto(lei: lei, artigo: artigo, artigos: [artigo]),
      ),
    );
    await tester.pump();
    // Fileira de abas e ListView horizontal preguicosa: aba fora
    // da cache sai da arvore e ensureVisible morre com Bad state
    // No element (build 165.3, aba Artigo depois de Entenda).
    // Rolar a fileira ate a aba reaparecer, na direcao dela.
    Finder fileiraAbas() => find
        .byWidgetPredicate(
          (widget) =>
              widget is Scrollable &&
              widget.axisDirection == AxisDirection.right,
        )
        .first;
    expect(find.byKey(const Key('brasao-fixo-artigo')), findsOneWidget);
    expect(find.text('ANTERIORIDADE DA LEI'), findsOneWidget);

    await tester.tap(find.text('Ideia'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byKey(const Key('ideia-card-unico-vermelho')), findsOneWidget);
    expect(
      find.text('Ninguém pode ser punido por um crime que ainda não existia.'),
      findsOneWidget,
    );
    expect(find.text('Protege a pessoa'), findsNothing);
    expect(find.text('Para guardar'), findsNothing);
    // Mesmo brilho do painel do Inicio atras do texto da Ideia.
    expect(
      find.byKey(const Key('ideia-brilho-painel-inicio')),
      findsOneWidget,
    );
    expect(find.byKey(const Key('brasao-fixo-artigo')), findsOneWidget);

    await tester.tap(find.text('Entenda'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.textContaining('O artigo tem duas travas'), findsOneWidget);
    // Unificada: a desmontagem que era do Raio-X esta na mesma
    // folha, sem aba Raio-X separada na alternancia.
    expect(find.text('Raio-X'), findsNothing);
    expect(find.text('Quem define crime e pena?'), findsOneWidget);
    expect(find.text('Ligações diretas'), findsOneWidget);
    // Pegadinha nao mora dentro da Explicacao, ela tem aba propria.
    expect(find.text('Anterioridade não é impunidade'), findsNothing);
    expect(find.byKey(const Key('pegadinhas-piloto-cp-art1')), findsNothing);

    await tester.scrollUntilVisible(find.text('Exemplo'), 200,
        scrollable: fileiraAbas());
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Exemplo'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.textContaining('A mesma conduta, em datas diferentes'),
        findsOneWidget);
    // Sem Teste rapido no Exemplo, ordem de Mason: a aba mostra
    // so a cena e os ramos do caso, sem card de pergunta no fim.
    expect(find.text('Teste rápido'), findsNothing);
    expect(find.text('Mostrar resposta'), findsNothing);
    expect(
      find.textContaining('Uma lei de hoje cria um crime novo'),
      findsNothing,
    );

    await tester.scrollUntilVisible(find.text('Entenda'), -200,
        scrollable: fileiraAbas());
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Entenda'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byKey(const Key('termos-piloto-cp-art1')), findsOneWidget);
    expect(find.text('As palavras, sem juridiquês'), findsOneWidget);
    expect(find.text('Cominação legal'), findsOneWidget);

    // Diferencas e Jurisprudencia sairam da alternancia e
    // moram em Funcoes: na folha elas nao aparecem como aba.
    expect(find.text('Diferenças'), findsNothing);
    expect(find.text('Jurisprudência'), findsNothing);
    await tester.scrollUntilVisible(find.text('Artigo'), -200,
        scrollable: fileiraAbas());
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Artigo'));
    // Rodape volta com AnimatedSize de 260 ms: um pump so com
    // duracao constroi a barra ja no fim do relogio e a animacao
    // comeca ali, com Funcoes visivel mas ainda fora da area
    // tocavel da barra encolhida (build 165.4). Primeiro pump
    // constroi e dispara a animacao, o segundo espera ela.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byKey(const Key('menu-rodape-artigo')), findsOneWidget);
    await tester.tap(find.text('Funções'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    expect(find.byKey(const Key('funcoes-artigo-tela-toda')), findsOneWidget);
    final scrollFuncoes = find
        .descendant(
            of: find.byKey(const Key('funcoes-artigo-tela-toda')),
            matching: find.byType(Scrollable))
        .first;
    expect(find.text('Anotação'), findsNothing);
    await tester.scrollUntilVisible(find.text('Jurisprudência'), 200,
        scrollable: scrollFuncoes);
    expect(find.text('Diferenças'), findsNothing);
    expect(find.text('Jurisprudência'), findsOneWidget);
    // Fechar pelo tooltip: o artigo tambem tem X flutuante com
    // Icons.close, entao o icone sozinho casa dois botoes.
    await tester.tap(find.byTooltip('Fechar funções'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    expect(find.byKey(const Key('funcoes-artigo-tela-toda')), findsNothing);

    // A folha rolou para baixo nas abas anteriores e a fileira
    // de abas saiu da arvore: voltar rolando ate a ancora Artigo
    // reaparecer. Pegadinhas nao serve de ancora vertical: ela
    // mora no fim da fileira horizontal e, fora da cache dela,
    // nem existe para o finder, entao rolar a folha 50 vezes
    // nunca a constroi (build 165, Bad state No element).
    await tester.scrollUntilVisible(
      find.text('Artigo'),
      -300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump(const Duration(milliseconds: 400));
    // CP 1 a 5: Formula ocupa o lugar de Pegadinhas na
    // fileira, ordem de Mason em 2026-12-23, sem sexta aba.
    expect(find.text('Pegadinhas'), findsNothing);
    await tester.scrollUntilVisible(find.text('Fórmula'), 200,
        scrollable: fileiraAbas());
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Fórmula'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byKey(const Key('formula-vade-mecum-cp1a5')),
        findsOneWidget);
    // Formula visual em caixas: termos e simbolos separados,
    // nunca a frase corrida num texto so.
    for (final termo in [
      'Lei anterior',
      'conduta definida',
      'crime',
      'pena prevista',
      'pena',
      '+',
      '=',
    ]) {
      expect(find.text(termo), findsWidgets, reason: termo);
    }
    expect(tester.takeException(), isNull);
  });
}
