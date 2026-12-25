import 'package:estudos_juridicos_flutter/constituicoes_antigas.dart';
import 'package:estudos_juridicos_flutter/main.dart' hide TelaArtigoAberto;
import 'package:estudos_juridicos_flutter/pilulas.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:estudos_juridicos_flutter/tela_artigo_aberto.dart';

void main() {
  test('reconhece somente as sete constituicoes antigas', () {
    for (final id in idsConstituicoesAntigas) {
      expect(ehConstituicaoAntiga(id: id), isTrue, reason: id);
    }
    expect(ehConstituicaoAntiga(tabela: 'constituicao-1824'), isTrue);
    expect(ehConstituicaoAntiga(sigla: 'EC 01/69'), isTrue);
    expect(ehConstituicaoAntiga(id: 'cf88', sigla: 'CF/88'), isFalse);
    expect(ehConstituicaoAntiga(id: 'cp', sigla: 'CP'), isFalse);
    // Regra 465: catalogo de audio sem Constituicoes, so a CF
    // tem audio e ela fica em Codigos.
    expect(leisDaCategoriaPilulas('constituicoes'), isEmpty);
    expect(
      leisDaCategoriaPilulas('codigos').map((lei) => lei.id),
      contains('cf88'),
    );
  });

  testWidgets('constituicao antiga mostra somente o artigo', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    const artigo = Artigo(
      'Art. 1º',
      'Imperio do Brazil',
      'O Imperio do Brazil he a associacao politica de todos os cidadaos brazileiros.',
    );
    const lei = Lei(
      nome: 'Constituicao Imperial de 1824',
      descricao: 'Constituicao Politica do Imperio do Brasil de 1824',
      artigos: [artigo],
      id: 'cf1824',
      sigla: 'CF/1824',
      tipo: 'constituicao',
      tabela: 'constituicao-1824',
      urlPlanalto: 'https://www.planalto.gov.br/',
    );
    await tester.pumpWidget(
      const MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(
            size: Size(360, 800),
            textScaler: TextScaler.linear(1.3),
            disableAnimations: true,
          ),
          child: TelaArtigoAberto(lei: lei, artigo: artigo, artigos: [artigo]),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.textContaining('associacao politica'), findsOneWidget);
    for (final rotulo in [
      'Artigo',
      'Ideia',
      'Entenda',
      'Exemplo',
      'Pegadinhas',
      'Funções',
      'Praticar',
      'Ouvir',
    ]) {
      expect(find.text(rotulo), findsNothing, reason: rotulo);
    }
    expect(find.text('Anotações'), findsOneWidget);
    expect(find.text('Grifar'), findsOneWidget);
    expect(find.text('Ver no Planalto'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
