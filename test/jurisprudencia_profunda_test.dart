import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:estudos_juridicos_flutter/jurisprudencia_profunda.dart';

Widget _app(Widget tela) => MaterialApp(home: tela);

void _tela390(WidgetTester tester) {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void main() {
  test('helpers iguais ao real', () {
    expect(nomeLeiBonitoJuris('CP_CODIGO_PENAL'), 'CP, Codigo Penal');
    expect(nomeLeiBonitoJuris('Código Penal'), 'Código Penal');
    expect(numeroArtigoJuris('Art. 121'), '121');
    expect(buscaExternaJuris('stj', 'Código Penal', '121'),
        contains('scon.stj.jus.br'));
    expect(buscaExternaJuris('stf', 'Código Penal', '121'),
        contains('jurisprudencia.stf.jus.br'));
    final secoes = secoesAcordaoJuris(const AcordaoPronto(
        ementa:
            '**Ementa** texto um\n**Tema** texto dois\n**Tese** texto tres'));
    expect(secoes['ementa'], 'texto um');
    expect(secoes['tema'], 'texto dois');
    expect(secoes['tese'], 'texto tres');
    final grupos = agruparProntasPorRamo(const [
      PesquisaProntaTema(
          id: '1',
          tribunal: 'STJ',
          ramo: 'Penal',
          titulo: 'A',
          slug: 'a',
          queryUrl: ''),
      PesquisaProntaTema(
          id: '2',
          tribunal: 'STJ',
          ramo: 'Civil',
          titulo: 'B',
          slug: 'b',
          queryUrl: ''),
    ]);
    expect(grupos.map((g) => g.$1), ['Civil', 'Penal']);
    final pdf = pdfJurisprudenciaVacatio(
        titulo: 'Teste', secoes: const [('Tese', 'conteudo da tese')]);
    expect(latin1.decode(pdf.take(8).toList()), startsWith('%PDF-1.4'));
  });

  testWidgets('artigo abre categorias e tese do artigo', (tester) async {
    _tela390(tester);
    await tester.pumpWidget(_app(TelaJurisprudenciaArtigo(
      slugLei: 'CP_CODIGO_PENAL',
      numeroArtigo: 'Art. 121',
      nomeLei: 'Código Penal',
      carregar: ({required force}) async => const JurisArtigoResultado(
        nomeLei: 'Código Penal',
        totalItens: 2,
        categorias: [
          JurisCategoriaArtigo(
            codigo: 'sumulas',
            label: 'Súmulas',
            tribunal: 'STJ',
            itens: [
              JurisItemArtigo(
                id: '10',
                titulo: 'Súmula 1',
                numeroProcesso: 'REsp 1',
                tese: 'Tese do artigo cento e vinte e um.',
                ementa: 'Ementa do julgado.',
                situacao: 'Vigente',
              ),
            ],
          ),
          JurisCategoriaArtigo(
            codigo: 'repercussao',
            label: 'Repercussão Geral',
            tribunal: 'STF',
            itens: [JurisItemArtigo(id: '11', titulo: 'Tema 2')],
          ),
        ],
      ),
    )));
    await tester.pumpAndSettle();
    expect(find.text('Jurisprudência'), findsOneWidget);
    expect(find.text('Código Penal, Art. 121'), findsOneWidget);
    expect(find.text('Todos · 2'), findsOneWidget);
    expect(find.text('STJ · 1'), findsOneWidget);
    expect(find.text('Súmulas'), findsOneWidget);
    await tester.tap(find.text('Súmulas'));
    await tester.pumpAndSettle();
    expect(find.text('Ver tese'), findsOneWidget);
    expect(find.text('Ver ementa'), findsOneWidget);
    await tester.tap(find.text('Ver tese'));
    await tester.pumpAndSettle();
    expect(find.text('Súmula 1, Tese'), findsOneWidget);
    expect(find.text('Tese do artigo cento e vinte e um.'), findsOneWidget);
    expect(find.text('Explicar'), findsOneWidget);
  });

  testWidgets('artigo nao indexado mostra portais STF e STJ', (tester) async {
    _tela390(tester);
    await tester.pumpWidget(_app(TelaJurisprudenciaArtigo(
      slugLei: 'cf',
      numeroArtigo: '5',
      nomeLei: 'Constituição Federal',
      carregar: ({required force}) async => const JurisArtigoResultado(
        nomeLei: 'Constituição Federal',
        categorias: [],
        totalItens: 0,
        naoIndexada: true,
      ),
    )));
    await tester.pumpAndSettle();
    expect(
        find.textContaining('não é indexada pelo Corpus927'), findsOneWidget);
    expect(find.text('STF'), findsOneWidget);
    expect(find.text('STJ'), findsOneWidget);
  });

  testWidgets('prontas lista abre tema e acordao', (tester) async {
    _tela390(tester);
    const tema = PesquisaProntaTema(
      id: 't1',
      tribunal: 'STJ',
      ramo: 'Direito Penal',
      assunto: 'Homicídio',
      titulo: 'Qualificadoras do homicídio',
      slug: 'qualificadoras',
      queryUrl: 'https://example.com',
    );
    await tester.pumpWidget(_app(TelaPesquisasProntasLista(
      tribunal: 'STJ',
      carregar: () async => const [tema],
      carregarAcordaos: (tema, {required force}) async => const [
        AcordaoPronto(
          id: 'a1',
          ordem: 1,
          titulo: 'HC 123.456/SP',
          orgao: 'Sexta Turma',
          relator: 'Min. Teste',
          dataJulgamento: '01/01/2026',
          ementa: '**Ementa** texto **destacado** do acordao',
          ementaRefinada: '**Ementa** texto **destacado** do acordao',
          urlInteiroTeor: 'https://example.com/teor',
        ),
      ],
    )));
    await tester.pumpAndSettle();
    expect(find.text('PESQUISAS PRONTAS, STJ'), findsOneWidget);
    expect(find.text('Direito Penal'), findsOneWidget);
    await tester.tap(find.text('Direito Penal'));
    await tester.pumpAndSettle();
    expect(find.text('Qualificadoras do homicídio'), findsOneWidget);
    await tester.tap(find.text('Qualificadoras do homicídio'));
    await tester.pumpAndSettle();
    expect(find.text('HC 123.456/SP'), findsOneWidget);
    expect(find.text('1 ACÓRDÃO'), findsOneWidget);
    await tester.tap(find.text('HC 123.456/SP'));
    await tester.pumpAndSettle();
    expect(find.text('INTEIRO TEOR'), findsOneWidget);
    expect(find.text('BAIXAR PDF'), findsOneWidget);
    expect(find.text('COPIAR'), findsOneWidget);
    await tester.tap(find.text('COPIAR'));
    await tester.pumpAndSettle();
    expect(find.text('Copiar acórdão'), findsOneWidget);
    expect(find.text('SÓ A EMENTA'), findsOneWidget);
  });

  testWidgets('teses stj abre edicao com teses e julgados', (tester) async {
    _tela390(tester);
    await tester.pumpWidget(_app(TelaTesesTribunal(
      tribunal: 'STJ',
      carregarEdicoes: () async => const [
        TeseEdicao(
            id: 'e1',
            tribunal: 'STJ',
            edicao: 250,
            titulo: 'Direito Penal, parte geral',
            ramo: 'Direito Penal',
            totalTeses: 2),
      ],
      carregarItens: (edicao) async => const [
        TeseItem(
            id: 'i1',
            edicao: 250,
            numero: 1,
            tese: 'Primeira tese consolidada da edicao.',
            julgados: 'REsp 1, REsp 2'),
        TeseItem(
            id: 'i2',
            edicao: 250,
            numero: 2,
            tese: 'Segunda tese consolidada da edicao.'),
      ],
    )));
    await tester.pumpAndSettle();
    expect(find.text('JURISPRUDÊNCIA EM TESES'), findsOneWidget);
    expect(find.text('TESES DO STJ'), findsOneWidget);
    expect(find.text('n. 250'), findsOneWidget);
    await tester.tap(find.text('Direito Penal, parte geral'));
    await tester.pumpAndSettle();
    expect(find.text('Primeira tese consolidada da edicao.'), findsOneWidget);
    expect(find.text('Segunda tese consolidada da edicao.'), findsOneWidget);
    await tester.tap(find.text('VER JULGADOS'));
    await tester.pumpAndSettle();
    expect(find.text('REsp 1, REsp 2'), findsOneWidget);
  });

  testWidgets('teses stf painel proprio', (tester) async {
    _tela390(tester);
    await tester.pumpWidget(_app(TelaTesesTribunal(
      tribunal: 'STF',
      carregarEdicoes: () async => const [],
    )));
    await tester.pumpAndSettle();
    expect(find.text('TESES DO STF'), findsOneWidget);
    expect(find.text('Nenhuma edição publicada ainda.'), findsOneWidget);
  });
}
