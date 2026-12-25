import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:estudos_juridicos_flutter/artigo_texto_vacatio.dart';
import 'package:estudos_juridicos_flutter/modo_foco_artigo.dart';

void main() {
  test('piloto CP arts 1 a 5 tem 8 trechos completos', () {
    expect(focoPilotoCodigoPenal, hasLength(8));
    expect(
        focoPilotoCodigoPenal.map((f) => f.artigoNumero).toSet(),
        {'1', '2', '3', '4', '5'});
    expect(focoPilotoPorLinha('2', 1)?.marcador, 'Parágrafo único');
    expect(focoPilotoPorLinha('5', 2)?.marcador, '§ 2º');
    for (final foco in focoPilotoCodigoPenal) {
      expect(foco.leiTabela, 'CP_CODIGO_PENAL');
      expect(foco.trecho, isNotEmpty);
      expect(foco.explicacao, isNotEmpty);
      expect(foco.exemplo, isNotEmpty);
      expect(foco.pegadinha, isNotEmpty);
      expect(foco.ligacoes, isNotEmpty);
    }
    for (final foco in focoPilotoCodigoPenal) {
      expect(foco.ramosEfetivos.length, greaterThanOrEqualTo(3));
      expect(foco.comparativoEfetivo.length, greaterThanOrEqualTo(2));
    }
    expect(ehPilotoFocoCodigoPenal('CP', '5'), isTrue);
    expect(ehPilotoFocoCodigoPenal('CP', '6'), isFalse);
    expect(ehPilotoFocoCodigoPenal('CC', '1'), isFalse);
  });

  test('trecho sem conteudo gravado desmonta condicao e excecao', () {
    final foco = focoGenericoDoTrecho(
      leiTabela: 'CC_CODIGO_CIVIL',
      artigoNumero: '10',
      linha: 2,
      tipo: 'inciso',
      marcador: 'III',
      trecho:
          'Se a pessoa cumprir a condição prevista, aplica-se a regra deste inciso. Salvo disposição contrária, o prazo é de 30 dias.',
    );
    expect(foco.titulo, 'Desmontando só este trecho');
    expect(foco.ramosEfetivos.map((r) => r.rotulo),
        containsAll(['Condição', 'Exceção ou ressalva']));
    expect(foco.comparativoEfetivo, hasLength(3));
    expect(foco.explicacao, contains('só o que está escrito'));
  });

  testWidgets('caixa flutuante mostra mapa ramos tabela exemplo e pegadinha',
      (tester) async {
    tester.view.physicalSize = const Size(900, 1700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => FilledButton(
            onPressed: () => abrirModoFocoArtigo(
              context,
              nomeLei: 'Código Penal',
              foco: focoPilotoPorLinha('1', 0)!,
            ),
            child: const Text('Abrir foco'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('Abrir foco'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('modo-foco-artigo')), findsOneWidget);
    expect(find.byKey(const Key('trecho-modo-foco')), findsOneWidget);
    expect(find.text('Mapa do trecho'), findsOneWidget);
    expect(find.byKey(const Key('no-central-mapa-trecho')), findsOneWidget);
    expect(find.byKey(const Key('ramo-mapa-trecho-0')), findsOneWidget);
    expect(find.text('Sem lei anterior'), findsOneWidget);
    expect(find.text('Comparando para não confundir'), findsOneWidget);
    expect(
        find.byKey(const Key('tabela-comparativa-mapa-trecho')),
        findsOneWidget);
    expect(find.text('Critério'), findsOneWidget);
    await tester.tap(find.byKey(const Key('ramo-mapa-trecho-0')));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.byKey(const Key('no-central-mapa-trecho')));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Exemplo'), findsOneWidget);
    expect(find.text('Pegadinha'), findsOneWidget);
    expect(find.text('Ligações'), findsOneWidget);
  });

  testWidgets('mapa generico estreito com fonte ampliada nao estoura',
      (tester) async {
    tester.view.physicalSize = const Size(360, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final foco = focoGenericoDoTrecho(
      leiTabela: 'CC_CODIGO_CIVIL',
      artigoNumero: '10',
      linha: 1,
      tipo: 'paragrafo',
      marcador: '§ 1º',
      trecho:
          '§ 1º Se a pessoa cumprir a condição prevista neste parágrafo, aplica-se a regra. Salvo disposição contrária, o prazo é de 30 dias.',
    );
    await tester.pumpWidget(MaterialApp(
      builder: (context, filho) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: const TextScaler.linear(1.3)),
        child: filho!,
      ),
      home: Scaffold(
        body: Builder(
          builder: (context) => FilledButton(
            onPressed: () => abrirModoFocoArtigo(
              context,
              nomeLei: 'Código Civil',
              foco: foco,
            ),
            child: const Text('Abrir mapa'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('Abrir mapa'));
    await tester.pumpAndSettle();
    expect(find.text('Mapa do trecho'), findsOneWidget);
    expect(find.text('Condição'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  test('erros do print do preview nao voltam', () {
    final biblioteca = File('lib/biblioteca.dart').readAsStringSync();
    final audiobook = File('lib/audiobook_imersivo.dart').readAsStringSync();
    final main = File('lib/tela_artigo_aberto.dart').readAsStringSync();
    expect(biblioteca,
        contains('const <String, int>{}'));
    expect(biblioteca, isNot(contains('totalReservaBiblioteca, const {}')));
    expect(audiobook, isNot(contains("tooltip: 'Ler o PDF")));
    // Modo foco sem toque duplo, ordem de 2026-12-21: a folha do
    // artigo nao chama mais o mapa do trecho nem guarda foco de
    // reserva, o toque simples vai direto ao grifo.
    expect(main, isNot(contains('focoReserva')));
    expect(main, isNot(contains('focoPilotoPorLinha')));
    expect(main, isNot(contains('focoGenericoDoTrecho(')));
    expect(main, isNot(contains('abrirModoFocoArtigo')));
    expect(main, isNot(contains('onDoubleTap')));
    expect(main,
        isNot(contains(
            'Dois toques num parágrafo ou inciso para abrir o mapa só dele')));
    expect(main, isNot(contains("Key('dica-modo-foco')")));
    final modoFoco = File('lib/modo_foco_artigo.dart').readAsStringSync();
    expect(modoFoco, contains('showGeneralDialog'));
    expect(modoFoco, isNot(contains('showModalBottomSheet')));
    expect(modoFoco, isNot(contains('FontWeight.w800')));
    expect(modoFoco, isNot(contains('FontWeight.w900')));
    // Print de Mason: dois cliques ainda mostravam a paleta Grifar
    // porque o texto fora do modo grifo era selecionavel e o segundo
    // toque selecionava a palavra. Texto do artigo e sempre comum e
    // a paleta da selecao nao existe mais.
    final artigoTexto =
        File('lib/artigo_texto_vacatio.dart').readAsStringSync();
    expect(artigoTexto, isNot(contains('SelectableText')));
    expect(artigoTexto, isNot(contains('aoSelecionar')));
    expect(main, isNot(contains('_aoSelecionarTrecho')));
    expect(main, isNot(contains("tooltip: 'Cancelar grifo'")));
    expect(main, contains('else if (_selecaoGrifo != null &&'));
    expect(main, contains('_aplicarGrifo(e.key);'));
  });
}
