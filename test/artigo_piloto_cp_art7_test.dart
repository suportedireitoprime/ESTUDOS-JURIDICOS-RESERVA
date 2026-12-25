import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:estudos_juridicos_flutter/artigo_piloto_cp_art1.dart';
import 'package:estudos_juridicos_flutter/artigo_texto_vacatio.dart';
import 'package:estudos_juridicos_flutter/main.dart' hide TelaArtigoAberto;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:estudos_juridicos_flutter/tela_artigo_aberto.dart';

const _textoArt7 = 'Art. 7º. - Ficam sujeitos à lei brasileira, embora '
    'cometidos no estrangeiro:\n'
    'I - os crimes:\n'
    'a) contra a vida ou a liberdade do Presidente da República;\n'
    'b) contra o patrimônio ou a fé pública da União, do Distrito Federal, '
    'de Estado, de Território, de Município, de empresa pública, sociedade '
    'de economia mista, autarquia ou fundação instituída pelo Poder Público;\n'
    'c) contra a administração pública, por quem está a seu serviço;\n'
    'd) de genocídio, quando o agente for brasileiro ou domiciliado no Brasil;\n'
    'II - os crimes:\n'
    'a) que, por tratado ou convenção, o Brasil se obrigou a reprimir;\n'
    'b) praticados por brasileiro;\n'
    'c) praticados em aeronaves ou embarcações brasileiras, mercantes ou de '
    'propriedade privada, quando em território estrangeiro e aí não sejam '
    'julgados.\n'
    '§ 1º Nos casos do inciso I, o agente é punido segundo a lei brasileira, '
    'ainda que absolvido ou condenado no estrangeiro.\n'
    '§ 2º Nos casos do inciso II, a aplicação da lei brasileira depende do '
    'concurso das seguintes condições:\n'
    'a) entrar o agente no território nacional;\n'
    'b) ser o fato punível também no país em que foi praticado;\n'
    'c) estar o crime incluído entre aqueles pelos quais a lei brasileira '
    'autoriza a extradição;\n'
    'd) não ter sido o agente absolvido no estrangeiro ou não ter aí '
    'cumprido a pena;\n'
    'e) não ter sido o agente perdoado no estrangeiro ou, por outro motivo, '
    'não estar extinta a punibilidade, segundo a lei mais favorável.\n'
    '§ 3º A lei brasileira aplica-se também ao crime cometido por estrangeiro '
    'contra brasileiro fora do Brasil, se, reunidas as condições previstas '
    'no parágrafo anterior:\n'
    'a) não foi pedida ou foi negada a extradição;\n'
    'b) houve requisição do Ministro da Justiça.';

void main() {
  test('piloto das abas vale so para o art 7 do Codigo Penal', () {
    expect(ehPilotoArtigoCpArt7('CP', '7'), isTrue);
    expect(ehPilotoArtigoCpArt7('cp', 'Art. 7º'), isTrue);
    expect(ehPilotoArtigoCpArt7('CP', '1'), isFalse);
    expect(ehPilotoArtigoCpArt7('CP', '8'), isFalse);
    expect(ehPilotoArtigoCpArt7('CC', '7'), isFalse);
  });

  test('alternancia menor lista caput, incisos, alineas e paragrafos', () {
    final partes = partesArtigoVacatio(_textoArt7);
    expect(
      partes.map((p) => p.rotulo).toList(),
      [
        'Caput',
        'Inciso I',
        'Inciso I, Alínea a',
        'Inciso I, Alínea b',
        'Inciso I, Alínea c',
        'Inciso I, Alínea d',
        'Inciso II',
        'Inciso II, Alínea a',
        'Inciso II, Alínea b',
        'Inciso II, Alínea c',
        'Parágrafo 1º',
        'Parágrafo 2º',
        'Parágrafo 2º, Alínea a',
        'Parágrafo 2º, Alínea b',
        'Parágrafo 2º, Alínea c',
        'Parágrafo 2º, Alínea d',
        'Parágrafo 2º, Alínea e',
        'Parágrafo 3º',
        'Parágrafo 3º, Alínea a',
        'Parágrafo 3º, Alínea b',
      ],
    );
    // Nome inteiro sempre, nunca abreviado como I, a ou paragrafo, a.
    expect(partes.any((p) => p.rotulo.contains('·')), isFalse);
    // Artigo de caput so nao ganha alternancia vazia.
    expect(
      partesArtigoVacatio('Art. 1º Não há crime sem lei anterior.'),
      isEmpty,
    );
    final texto = File('lib/artigo_texto_vacatio.dart').readAsStringSync();
    expect(texto, contains("key: const Key('alternancia-partes-artigo')"));
    expect(texto, contains('Scrollable.ensureVisible'));
  });

  for (final aba in const [
    'Ideia',
    'Entenda',
    'Exemplo',
    'Diferenças',
    'Pegadinhas'
  ]) {
    testWidgets('piloto CP art 7 aba $aba cabe estreito com fonte ampliada',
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
                child: ConteudoPilotoArtigoCpArt7(aba: aba, fonte: 18),
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 400));
      expect(tester.takeException(), isNull);
      expect(find.byType(ConteudoPilotoArtigoCpArt7), findsOneWidget);
      await tester.drag(
          find.byType(SingleChildScrollView), const Offset(0, -500));
      await tester.pump(const Duration(milliseconds: 400));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('folha do CP art 7 tem alternancia e abas do piloto',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(412, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    const artigo = Artigo('7', 'Extraterritorialidade', _textoArt7);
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
    // Fileira de abas e alternancia de partes sao ListView
    // horizontais preguicosas: item fora da cache sai da arvore
    // e ensureVisible morre com Bad state No element (build
    // 165.3, Inciso II depois de seis rotulos inteiros). Rolar
    // a fileira ate o item reaparecer, na direcao dele.
    Finder fileiraAbas() => find
        .byWidgetPredicate(
          (widget) =>
              widget is Scrollable &&
              widget.axisDirection == AxisDirection.right,
        )
        .first;
    expect(find.text('EXTRATERRITORIALIDADE'), findsOneWidget);
    // Alternancia menor igual a do Vacatio, acima do texto.
    expect(
      find.byKey(const Key('alternancia-partes-artigo')),
      findsOneWidget,
    );
    expect(find.text('Caput'), findsOneWidget);
    expect(find.text('Inciso I'), findsOneWidget);
    // Tocar no Inciso II rola ate ele sem sair da aba Artigo.
    // A alternancia menor tem a propria rolagem horizontal,
    // dentro da chave dela, antes da fileira de abas na arvore
    // do conteudo: rolar nela, nao na fileira.
    await tester.scrollUntilVisible(
      find.text('Inciso II'),
      200,
      scrollable: find
          .descendant(
            of: find.byKey(const Key('alternancia-partes-artigo')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Inciso II'));
    await tester.pump(const Duration(milliseconds: 600));
    expect(tester.takeException(), isNull);
    expect(find.textContaining('praticados por brasileiro'), findsWidgets);

    // Depois de rolar ate o Inciso II a alternancia sai da arvore
    // da lista: volta rolando para cima ate ela reaparecer, em vez
    // de ensureVisible num widget que ainda nao existe.
    await tester.scrollUntilVisible(
      find.text('Ideia'),
      -300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Ideia'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(
      find.byKey(const Key('ideia-card-unico-vermelho-art7')),
      findsOneWidget,
    );
    expect(
      find.text(
          'Crime cometido fora do Brasil ainda pode ser punido pela lei brasileira.'),
      findsOneWidget,
    );

    await tester.scrollUntilVisible(find.text('Entenda'), 200,
        scrollable: fileiraAbas());
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Entenda'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.textContaining('Parte por parte, na ordem do artigo'),
        findsOneWidget);
    // Unificada: sem aba Raio-X, trecho e funcao ja estao na folha.
    expect(find.text('Raio-X'), findsNothing);
    expect(find.textContaining('Ficam sujeitos à lei brasileira'),
        findsWidgets);
    expect(find.text('Ligações diretas'), findsOneWidget);
    // Pegadinha nao mora dentro da Explicacao, ela tem aba propria.
    expect(find.text('Nem todo crime lá fora entra'), findsNothing);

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
    await tester.scrollUntilVisible(find.text('Pegadinhas'), 200,
        scrollable: fileiraAbas());
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Pegadinhas'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(
      find.byKey(const Key('pegadinhas-piloto-cp-art7')),
      findsOneWidget,
    );
    expect(find.text('Nem todo crime lá fora entra'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('ideia e entenda unificada por parte sem alternancia',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    Future<void> abrir(String aba) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: ConteudoPilotoArtigoCpArt7(aba: aba, fonte: 18),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 400));
    }

    // Ideia: so a central, em card unico. Sem Caput, sem Outras
    // ideias e sem alternancia embaixo.
    await abrir('Ideia');
    expect(find.text('IDEIA CENTRAL'), findsOneWidget);
    expect(find.text('OUTRAS IDEIAS'), findsNothing);
    expect(
      find.byKey(const Key('alternancia-partes-art7-ideia')),
      findsNothing,
    );
    expect(find.text('Caput'), findsNothing);
    expect(find.text('Inciso I'), findsNothing);

    // Explicacao unificada: folha completa de mapa mental, as 20
    // partes visiveis de uma vez com trecho e funcao, sem
    // alternancia escondendo parte e sem aba Raio-X.
    await abrir('Entenda');
    expect(find.byKey(const Key('folha-mapa-artigo-cp-art7-entenda')),
        findsOneWidget);
    expect(find.text('Caput'), findsOneWidget);
    expect(find.text('Parágrafo 2º, Alínea b'), findsOneWidget);
    expect(find.text('Condição 2: punível aqui e lá fora.'), findsOneWidget);
    expect(find.textContaining('Ficam sujeitos à lei brasileira'),
        findsOneWidget);
    expect(find.textContaining('grupo incondicionado'), findsOneWidget);
    expect(find.text('Parágrafo 3º, Alínea b'), findsOneWidget);
    expect(find.text('Ligações diretas'), findsOneWidget);
    expect(find.text('Próxima parte'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
