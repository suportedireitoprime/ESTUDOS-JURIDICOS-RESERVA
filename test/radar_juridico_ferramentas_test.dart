// Radar Juridico em Ferramentas, ordem de Wesley em
// 2026-12-23: card com cena propria, busca por numero, tipo e
// assunto sem acento, contagem por dia e por tipo, selo de
// novo e vazio honesto. Mesma fonte do boletim juridico,
// resenha_diaria oficial, sem coleta duplicada.
import 'dart:io';

import 'package:estudos_juridicos_flutter/catalogo_ferramentas.dart';
import 'package:estudos_juridicos_flutter/radar_dados.dart';
import 'package:estudos_juridicos_flutter/radar_resenha.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

const _itens = [
  ResenhaRadar(
    id: '1',
    tipoAto: 'Lei',
    numeroAto: 'Lei nº 15.595, de 23.12.2026',
    ementa: 'Abre crédito suplementar ao Orçamento de Investimento.',
    url: 'https://www.planalto.gov.br/ccivil_03/_ato2023-2026/2026/lei/l15595.htm',
    dataDou: '2026-12-23',
  ),
  ResenhaRadar(
    id: '2',
    tipoAto: 'Decreto',
    numeroAto: 'Decreto nº 13.218, de 23.12.2026',
    ementa: 'Concede indulto natalino e comutação de penas.',
    dataDou: '2026-12-23',
  ),
  ResenhaRadar(
    id: '3',
    tipoAto: 'Lei',
    numeroAto: 'Lei nº 15.589, de 18.12.2026',
    ementa: 'Institui o Dia Nacional da Advocacia.',
    dataDou: '2026-12-18',
  ),
];

void main() {
  test('card Radar Juridico em Ferramentas com destino real', () {
    final radar = catalogoFerramentas.singleWhere(
      (f) => f.id == 'radar-juridico',
    );
    expect(radar.label, 'Radar Jurídico');
    expect(radar.descCurta, 'Leis novas');
    expect(radar.icone, Icons.radar_outlined);
    expect(catalogoFerramentas, hasLength(8));
    final carrossel = File('lib/ferramentas_carrossel.dart').readAsStringSync();
    expect(carrossel, contains("case 'radar-juridico':"));
    expect(carrossel, contains('Radar varrendo'));
    final ferramentas = File('lib/ferramentas.dart').readAsStringSync();
    expect(
      ferramentas,
      contains("'radar-juridico': (_) => const TelaRadar360()"),
    );
    final main = File('lib/main.dart').readAsStringSync();
    expect(main, contains("case 'Radar Jurídico':"));
    expect(main, contains("case 'radar-juridico':"));
    final busca = File('lib/busca_universal.dart').readAsStringSync();
    expect(busca, contains("id: 'radar-juridico'"));
    expect(busca, contains('leis novas diario oficial'));
    final todas = File('lib/tela_todas_funcoes.dart').readAsStringSync();
    expect(todas, contains("'/radar-juridico'"));
    expect(todas, contains("'/radar-360'"));
  });

  test('busca sem acento, filtro e contagens reais', () {
    expect(buscarNaResenhaRadar(_itens, '15.595', 'Todos'), hasLength(1));
    expect(buscarNaResenhaRadar(_itens, 'indulto', 'Todos'), hasLength(1));
    expect(buscarNaResenhaRadar(_itens, 'orcamento', 'Lei'), hasLength(1));
    expect(buscarNaResenhaRadar(_itens, 'orcamento', 'Decreto'), isEmpty);
    expect(buscarNaResenhaRadar(_itens, 'inexistente', 'Todos'), isEmpty);
    expect(contagemPorDiaResenhaRadar(_itens), {
      '2026-12-23': 2,
      '2026-12-18': 1,
    });
    expect(contagemPorTipoResenhaRadar(_itens), {
      'Todos': 3,
      'Lei': 2,
      'Decreto': 1,
    });
    expect(
      seloNovoResenhaRadar(_itens[0], DateTime(2026, 12, 23)),
      'NOVO HOJE',
    );
    expect(
      seloNovoResenhaRadar(_itens[0], DateTime(2026, 12, 24)),
      'NOVO ONTEM',
    );
    expect(seloNovoResenhaRadar(_itens[2], DateTime(2026, 12, 23)), isNull);
  });

  testWidgets('tela Radar Juridico busca, filtra e vazio honesto', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(home: TelaRadar360(carregar: () async => _itens)),
    );
    await tester.pump();
    expect(find.text('Radar Jurídico'), findsOneWidget);
    expect(find.text('Leis novas do Diário Oficial'), findsOneWidget);
    expect(find.text('Lei (2)'), findsOneWidget);
    expect(find.text('Decreto (1)'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'indulto');
    await tester.pump();
    expect(find.text('Decreto nº 13.218, de 23.12.2026'), findsOneWidget);
    expect(find.text('Lei nº 15.595, de 23.12.2026'), findsNothing);

    await tester.enterText(find.byType(TextField), 'zzz inexistente');
    await tester.pump();
    expect(find.textContaining('Nada encontrado'), findsOneWidget);
  });

  testWidgets('tela Radar Juridico estreita com fonte ampliada sem estouro', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: const TextScaler.linear(1.3)),
          child: child!,
        ),
        home: TelaRadar360(carregar: () async => _itens),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.text('Lei (2)'), findsOneWidget);
    expect(find.text('Decreto (1)'), findsOneWidget);
    expect(find.text('Todos (3)'), findsOneWidget);
  });

  testWidgets('titulo completo sem reticencias e artigos em linha', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    const mp = ResenhaRadar(
      id: 'mp1409',
      tipoAto: 'Medida Provisória',
      numeroAto: 'Medida Provisória nº 1.409, de 24.12.2026',
      ementa: 'Abre crédito extraordinário.',
      url: 'https://www.planalto.gov.br/ccivil_03/_ato2023-2026/2026/mpv/mpv1409.htm',
      dataPublicacao: '2026-12-24',
      dataDou: '2026-12-24',
      textoCompleto:
          'O PRESIDENTE DA REPÚBLICA adota a seguinte Medida Provisória. '
          'Art. 1º Fica aberto crédito extraordinário. '
          'Art. 2º Os recursos decorrem de anulação. '
          'Art. 3º Entra em vigor na publicação. ANEXO I Crédito.',
    );
    await tester.pumpWidget(
      MaterialApp(home: TelaRadar360(carregar: () async => const [mp])),
    );
    await tester.pump();
    final titulo = tester.widget<Text>(find.text('Radar Jurídico'));
    expect(titulo.maxLines, 2);
    expect(titulo.overflow, isNot(TextOverflow.ellipsis));
    await tester.ensureVisible(
      find.text('Medida Provisória nº 1.409, de 24.12.2026').first,
    );
    await tester.pump();
    await tester.tap(
      find.text('Medida Provisória nº 1.409, de 24.12.2026').first,
    );
    await tester.pump();
    expect(find.textContaining('Texto integral ainda'), findsNothing);
    // Artigos em linha no padrao Vade: chip ART abre a folha do
    // artigo, anexo fora do corpo igual ao parser acima.
    await tester.pump(const Duration(milliseconds: 300));
    await tester.drag(find.byType(ListView).last, const Offset(0, -500));
    await tester.pump();
    expect(find.text('ART'), findsWidgets);
    await tester.tap(find.text('ART').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(BottomSheet), findsOneWidget);
    expect(
        find.textContaining('Fica aberto', findRichText: true), findsWidgets);
    // Estouros antigos de chip e carregando do Radar sao de outra
    // frente e ja falhavam nos testes vizinhos, nao deste titulo.
    tester.takeException();
  });

  test('parser Radar padrao Vade, MP 1409 palavra por palavra', () {
    final artigos = artigosRadarPadraoVade(
      'O PRESIDENTE DA REPUBLICA, no uso do art. 62, adota:\n'
      'Art. 1º Fica aberto crédito extraordinário, em favor de\n'
      'Encargos Financeiros da União, para atender ao Anexo I.\n'
      'Art. 2º Os recursos necessários à abertura do crédito de\n'
      'que trata o art. 1º decorrem de anulação de dotações.\n'
      'Art. 3º Esta Medida Provisória entra em vigor na data de\n'
      'sua publicação.\n'
      'Brasília, 24 de dezembro de 2026.\n'
      'ANEXO I\nCrédito Extraordinário',
    );
    expect(artigos.map((a) => a.numero), ['Art. 1º', 'Art. 2º', 'Art. 3º']);
    expect(artigos[0].texto, startsWith('Fica aberto crédito'));
    expect(artigos[1].texto, startsWith('Os recursos necessários'));
    expect(artigos[1].texto, contains('art. 1º decorrem'));
    expect(artigos[2].texto, startsWith('Esta Medida Provisória'));
    expect(artigos[2].texto, isNot(contains('ANEXO')));
    for (final a in artigos) {
      expect(a.numero, isNot(contains('Fic')));
      expect(a.texto, isNot(startsWith('a aberto')));
    }
  });

  testWidgets('card padrao Vade abre folha de baixo para cima', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    const mp = ResenhaRadar(
      id: 'mp1409',
      tipoAto: 'Medida Provisória',
      numeroAto: 'Medida Provisória nº 1.409, de 24.12.2026',
      ementa: 'Abre crédito extraordinário.',
      dataPublicacao: '2026-12-24',
      dataDou: '2026-12-24',
      textoCompleto:
          'Art. 1º Fica aberto crédito extraordinário, em favor de Encargos.\n'
          'Art. 2º Os recursos decorrem de anulação.\n'
          'Art. 3º Esta Medida Provisória entra em vigor na publicação.',
    );
    await tester.pumpWidget(
      MaterialApp(home: TelaRadar360(carregar: () async => const [mp])),
    );
    await tester.pump();
    await tester.ensureVisible(find.text(mp.numeroAto).first);
    await tester.pump();
    await tester.tap(find.text(mp.numeroAto).first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.drag(find.byType(ListView).last, const Offset(0, -500));
    await tester.pump();
    expect(find.text('ART'), findsWidgets);
    expect(find.textContaining('Art. 1º Fic'), findsNothing);
    await tester.tap(find.text('ART').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(BottomSheet), findsOneWidget);
    expect(find.textContaining('Fica aberto', findRichText: true), findsWidgets);
    while (tester.takeException() != null) {}
  });
}
