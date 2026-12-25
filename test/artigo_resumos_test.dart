import 'dart:io';

import 'package:estudos_juridicos_flutter/artigo_resumos.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('resumo usa conteudo proprio nos arts 1 a 20 do CP', () {
    final art4 = montarResumoArtigo(
      leiNome: 'Código Penal',
      siglaLei: 'CP',
      numeroArtigo: 'Art. 4º',
      tituloArtigo: 'Tempo do Crime',
      capitulo: '',
      textoArtigo:
          'Considera-se praticado o crime no momento da ação ou omissão, ainda que outro seja o momento do resultado.',
    );

    expect(art4.fonteConteudo, 'Conteúdo próprio deste artigo');
    expect(art4.ideiaCentral, contains('momento da ação'));
    expect(art4.blocos, isNotEmpty);
    expect(art4.passos, hasLength(3));
    expect(art4.perguntas.length, greaterThanOrEqualTo(3));
    expect(art4.termos, isNotEmpty);
  });

  test('resumo fora do piloto desmonta o texto sem inventar regra', () {
    final resumo = montarResumoArtigo(
      leiNome: 'Código Civil',
      siglaLei: 'CC',
      numeroArtigo: 'Art. 186',
      tituloArtigo: 'Dos Atos Ilícitos',
      capitulo: '',
      textoArtigo:
          'Aquele que, por ação ou omissão voluntária, negligência ou imprudência, violar direito e causar dano a outrem, ainda que exclusivamente moral, comete ato ilícito.',
    );

    expect(resumo.fonteConteudo, 'Montado do texto deste artigo');
    expect(resumo.ideiaCentral, contains('comete ato ilícito'));
    expect(resumo.blocos.single.titulo, 'Caput');
    expect(resumo.perguntas.first.pergunta, 'O que diz Caput?');
  });

  testWidgets('tela oferece conceitual feynman e cornell escuro',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(
        home: TelaResumosArtigo(
          leiNome: 'Código Penal',
          siglaLei: 'CP',
          numeroArtigo: 'Art. 4º',
          tituloArtigo: 'Tempo do Crime',
          capitulo: '',
          textoArtigo:
              'Considera-se praticado o crime no momento da ação ou omissão, ainda que outro seja o momento do resultado.',
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 700));

    expect(find.byKey(const Key('resumo-artigo-tipo-conceitual')),
        findsOneWidget);
    expect(find.byKey(const Key('resumo-artigo-tipo-feynman')),
        findsOneWidget);
    expect(find.byKey(const Key('resumo-artigo-tipo-cornell')),
        findsOneWidget);
    expect(find.byKey(const Key('resumo-artigo-conceitual')), findsOneWidget);
    expect(find.text('RESUMO CONCEITUAL'), findsOneWidget);

    await tester.ensureVisible(
        find.byKey(const Key('resumo-artigo-tipo-feynman')));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.byKey(const Key('resumo-artigo-tipo-feynman')));
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.byKey(const Key('resumo-artigo-feynman')), findsOneWidget);
    expect(find.text('MÉTODO FEYNMAN'), findsOneWidget);
    expect(find.textContaining('como se fosse para uma criança'),
        findsOneWidget);

    await tester.ensureVisible(
        find.byKey(const Key('resumo-artigo-tipo-cornell')));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.byKey(const Key('resumo-artigo-tipo-cornell')));
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.byKey(const Key('resumo-artigo-cornell')), findsOneWidget);
    expect(find.byKey(const Key('resumo-artigo-cornell-folha-escura')),
        findsOneWidget);
    expect(find.text('MÉTODO CORNELL'), findsOneWidget);
    expect(find.text('PERGUNTAS E PISTAS'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('RESUMO DO RODAPÉ'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('RESUMO DO RODAPÉ'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('resumo entra em funcoes depois do mapa mental', () {
    final main = File('lib/tela_artigo_aberto.dart').readAsStringSync();
    final inicio = main.indexOf('void _abrirFuncoes()');
    final fim = main.indexOf('void _abrirPraticar()', inicio);
    final funcoes = main.substring(inicio, fim);

    final mapa = funcoes.indexOf("'Mapa Mental'");
    final resumo = funcoes.indexOf("'Resumo'");
    final perguntar = funcoes.indexOf("'Perguntar'");
    expect(mapa, greaterThanOrEqualTo(0));
    expect(resumo, greaterThan(mapa));
    expect(perguntar, greaterThan(resumo));
    expect(funcoes, contains('TelaResumosArtigo'));
    expect(funcoes, contains('Conceitual, Feynman e Cornell'));
  });
}
