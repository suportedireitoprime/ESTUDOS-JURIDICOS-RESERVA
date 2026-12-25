import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:estudos_juridicos_flutter/jurisprudencia.dart';

void main() {
  test('colecoes de sumulas cobrem todos os tribunais superiores', () {
    // Ordem de importancia de Mason: Vinculantes primeiro.
    expect(rotulosColecoesSumulasEstudos,
        ['Vinculantes', 'STF', 'STJ', 'TST', 'TSE', 'STM']);
    expect(quantidadeColecoesJurisprudencia, 12);
  });

  test('PSV pendente nasce sem numero final e com situacao clara', () {
    final psv = SumulaEstudos.fromMap({
      'tribunal': 'STF',
      'tipo': 'proposta_vinculante',
      'numero': null,
      'numero_proposta': 150,
      'titulo': 'Impacto fiscal',
      'enunciado': 'Enunciado aprovado aguardando publicação.',
      'situacao': 'pendente_publicacao',
      'artigos_relacionados': ['ADCT, art. 113'],
    });
    expect(psv.numero, isNull);
    expect(psv.numeroProposta, 150);
    expect(psv.rotulo, contains('PSV 150'));
    expect(rotuloSituacaoSumula(psv.situacao), 'Pendente de publicação');
    expect(psv.artigosRelacionados, ['ADCT, art. 113']);
  });

  test('situacoes cancelada alterada e superada tem rotulo proprio', () {
    expect(rotuloSituacaoSumula('cancelada'), 'Cancelada');
    expect(rotuloSituacaoSumula('alterada'), 'Alterada e vigente');
    expect(rotuloSituacaoSumula('parcialmente_cancelada'), 'Parte cancelada');
    expect(rotuloSituacaoSumula('superada'), 'Superada');
  });

  testWidgets('sumulas so categorias na ordem, sem alternancia',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: TelaJurisprudencia())));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Súmulas'), findsOneWidget);
    expect(find.text('JURISPRUDÊNCIA'), findsNothing);
    // Sem alternancia, sem Todas e sem busca na primeira tela.
    expect(find.byKey(const Key('sumulas-alternancia-tribunais')),
        findsNothing);
    expect(find.text('Todos'), findsNothing);
    expect(find.text('Todas as súmulas'), findsNothing);
    expect(find.text('Buscar número, tema, ramo ou artigo'), findsNothing);
    // Categorias escritas na ordem de importancia.
    final posicoes = <double>[];
    for (final categoria in ['Vinculantes', 'STF', 'STJ', 'TST', 'TSE', 'STM']) {
      expect(find.text(categoria), findsOneWidget, reason: categoria);
      posicoes.add(tester.getTopLeft(find.text(categoria)).dy);
    }
    expect(posicoes, orderedEquals([...posicoes]..sort()));
    // Tocar numa categoria abre direto como lei, painel com foto.
    await tester.tap(find.text('STF'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('SÚMULAS DO STF'), findsOneWidget);
    // Campo de busca e placeholder da barra flutuante de voltar
    // e pesquisar repetem o mesmo texto na arvore.
    expect(find.text('Buscar número, tema, ramo ou artigo'),
        findsNWidgets(2));
    expect(find.byKey(const Key('sumulas-alternancia-tribunais')),
        findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
