import 'dart:convert';
import 'dart:io';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:estudos_juridicos_flutter/artigo_texto_vacatio.dart';

void main() {
  test('art 1 CPP quebra incisos e paragrafo unico, nota Vide some', () {
    final linhas = linhasArtigoVacatio(
        'Art. 1º. O processo penal reger-se-á, ressalvados:\n'
        'I - os tratados (Constituição, arts. 86, 89, § 2º, e 100);\n'
        'II - os processos por crimes de imprensa. (Vide ADPF nº 130)\n'
        'Parágrafo único. Aplica-se aos nºs. IV e V.');
    expect(linhas.map((l) => l.tipo), [
      TipoLinhaArtigoVacatio.caput,
      TipoLinhaArtigoVacatio.inciso,
      TipoLinhaArtigoVacatio.inciso,
      TipoLinhaArtigoVacatio.paragrafo,
    ]);
    expect(linhas[1].texto, contains('§ 2º, e 100'));
    expect(linhas[2].texto, isNot(contains('Vide')));
    expect(linhas[3].texto, contains('nºs. IV e V'));
  });

  test('paragrafo, alineas e nota incluida', () {
    final linhas = linhasArtigoVacatio(
        'Art. 5º. Caput: a) primeira; b) segunda. (Incluído pela Lei nº 1)\n'
        '§ 1º. Regra do parágrafo.');
    expect(linhas[1].tipo, TipoLinhaArtigoVacatio.alinea);
    expect(linhas[2].tipo, TipoLinhaArtigoVacatio.alinea);
    expect(linhas[2].texto, isNot(contains('Incluído')));
    expect(linhas[3].tipo, TipoLinhaArtigoVacatio.paragrafo);
  });

  test('grifo de trecho aplica cor e volta do json', () {
    const linha = 'O processo penal reger-se-á por este Código.';
    final spans = spansLinhaComGrifosVacatio(
        linha, const Color(0xFFEB4768), const [
      GrifoTrechoVacatio(
          linha: 0, inicio: 2, fim: 10, cor: 'verde', texto: 'processo')
    ]);
    expect(spans.map((s) => s.text).join(), linha);
    expect(
        spans.any((s) =>
            s.text == 'processo' &&
            s.style?.backgroundColor == GrifoTrechoVacatio.cores['verde']),
        isTrue);
    final volta = GrifoTrechoVacatio.deJson(const GrifoTrechoVacatio(
            linha: 1,
            inicio: 3,
            fim: 9,
            cor: 'rosa',
            texto: 'trecho',
            anotacao: 'Cai na prova',
            tags: ['Importante', 'Revisar'])
        .paraJson());
    expect(volta.linha, 1);
    expect(volta.cor, 'rosa');
    expect(volta.texto, 'trecho');
    expect(volta.anotacao, 'Cai na prova');
    expect(volta.tags, ['Importante', 'Revisar']);
    expect(
        GrifoTrechoVacatio.cores.entries
            .where((e) => !e.key.startsWith('busca'))
            .every((e) => e.value.a < .32),
        isTrue);
    expect(
        spans
            .firstWhere((s) => s.text == 'processo')
            .style
            ?.color,
        Colors.white);
  });

  test('corpo em peso normal, so marcador em negrito', () {
    const cor = Color(0xFFEB4768);
    for (final linha in [
      'Texto do caput sem marcador.',
      'I - texto do inciso.',
      '§ 1º Texto do paragrafo.',
      'Parágrafo único. Texto do paragrafo unico.',
      'a) texto da alinea.',
    ]) {
      final spans = spansLinhaArtigoVacatio(linha, cor);
      expect(spans.last.style?.fontWeight, FontWeight.w400,
          reason: linha);
      if (spans.length > 1) {
        expect(spans.first.style?.fontWeight, FontWeight.w700,
            reason: linha);
      }
    }
    final comGrifo = spansLinhaComGrifosVacatio(
        'I - texto grifado do inciso.', cor, const [
      GrifoTrechoVacatio(
          linha: 0, inicio: 4, fim: 9, cor: 'amarelo', texto: 'texto')
    ]);
    expect(comGrifo.first.style?.fontWeight, FontWeight.w700);
    expect(
        comGrifo
            .where((s) => (s.text ?? '').contains('texto'))
            .every((s) => s.style?.fontWeight == FontWeight.w400),
        isTrue);
  });

  test('artigo vetado continua inteiro', () {
    const texto = 'Art. 9º. (Vetado)';
    expect(artigoVetadoVacatio(texto), isTrue);
    expect(linhasArtigoVacatio(texto).single.texto, contains('Vetado'));
  });

  testWidgets('gaveta do grifo salva anotacao, tag e cor', (tester) async {
    ResultadoGavetaGrifoVacatio? resultado;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => FilledButton(
            onPressed: () async {
              resultado = await abrirGavetaAnotacaoGrifoVacatio(
                  context,
                  const GrifoTrechoVacatio(
                      linha: 0,
                      inicio: 0,
                      fim: 6,
                      cor: 'amarelo',
                      texto: 'sinal significa'));
            },
            child: const Text('Abrir'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('gaveta-anotacao-grifo')), findsOneWidget);
    await tester.enterText(
        find.byKey(const Key('campo-anotacao-grifo')), 'Decorar este trecho');
    await tester.ensureVisible(find.byKey(const Key('gaveta-grifo-cor-verde')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('gaveta-grifo-cor-verde')));
    await tester.ensureVisible(find.byKey(const Key('campo-tag-grifo')));
    await tester.pump();
    await tester.enterText(
        find.byKey(const Key('campo-tag-grifo')), 'Prova');
    await tester.ensureVisible(find.byKey(const Key('adicionar-tag-grifo')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('adicionar-tag-grifo')));
    await tester.ensureVisible(find.byKey(const Key('salvar-grifo-gaveta')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('salvar-grifo-gaveta')));
    await tester.pumpAndSettle();
    expect(resultado?.acao, AcaoGavetaGrifoVacatio.salvar);
    expect(resultado?.grifo.cor, 'verde');
    expect(resultado?.grifo.anotacao, 'Decorar este trecho');
    expect(resultado?.grifo.tags, ['Prova']);
  });

  test('grifo por voz acha trecho falado com cor e sem acento', () {
    const texto = 'Art. 121. Matar alguem:\n'
        'Pena - reclusao, de seis a vinte anos.';
    final r = localizarGrifoPorVozVacatio(
        texto, 'grifa de verde matar alguém');
    expect(r.cor, 'verde');
    expect(r.trechos.single.texto, 'Matar alguem');
    expect(r.trechos.single.origem, 'voz');
  });

  test('grifo por voz intervalo do inicio ate trecho', () {
    const texto = 'Art. 1º. O processo civil sera ordenado e disciplinado.';
    final r = localizarGrifoPorVozVacatio(
        texto, 'grifa de azul do inicio ate ordenado');
    expect(r.cor, 'azul');
    expect(r.trechos.single.inicio, 0);
    expect(r.trechos.single.texto, endsWith('ordenado'));
  });

  test('grifo por voz tolera erro e nao inventa trecho', () {
    const texto = 'Art. 5º. Todos sao iguais perante a lei.';
    final r = localizarGrifoPorVozVacatio(
        texto, 'todos sao iguais perante a lei maior');
    expect(r.trechos.single.texto, 'Todos sao iguais perante a lei');
    final vazio = localizarGrifoPorVozVacatio(texto, 'banana roxa voadora');
    expect(vazio.trechos, isEmpty);
  });

  test('linha narrada acompanha fracao e timings reais', () {
    const texto = 'Art. 5º. Todos sao iguais perante a lei, sem distincao.\n'
        'I - homens e mulheres sao iguais em direitos;\n'
        'II - ninguem sera obrigado a fazer algo senao em virtude de lei;';
    expect(linhaNarradaArtigoVacatio(texto, fracao: 0), 0);
    expect(linhaNarradaArtigoVacatio(texto, fracao: .99), 2);
    final timings = [
      for (var i = 0; i < 30; i++) (inicio: i * 1.0, fim: i * 1.0 + 1)
    ];
    expect(
        linhaNarradaArtigoVacatio(texto,
            fracao: 0, posicaoSegundos: 29.5, timings: timings),
        2);
  });

  testWidgets('linha narrada grifada no texto do artigo', (tester) async {
    final chave = GlobalKey();
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: TextoArtigoVacatio(
          texto: 'Art. 5º. Todos sao iguais.\nI - homens e mulheres;',
          rotulo: 'Art. 5º',
          fonte: 17,
          linhaNarrada: 1,
          chaveLinhaNarrada: chave,
        ),
      ),
    ));
    expect(chave.currentContext, isNotNull);
    expect(find.textContaining('homens e mulheres'), findsOneWidget);
  });

  testWidgets('canetinha grifa ao passar o dedo sem menu de selecao',
      (tester) async {
    final pintados =
        <List<({int linha, int inicio, int fim, String trecho})>>[];
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: TextoArtigoVacatio(
          texto: 'Art. 5º. Todos sao iguais perante a lei, sem distincao de '
              'qualquer natureza, garantindo-se aos brasileiros e aos '
              'estrangeiros residentes no Pais a inviolabilidade do direito '
              'a vida, a liberdade, a igualdade, a seguranca e a propriedade.',
          rotulo: 'Art. 5º',
          fonte: 17,
          modoGrifo: true,
          corGrifo: 'amarelo',
          aoPassarCaneta: pintados.add,
        ),
      ),
    ));
    // No modo grifo nao existe texto selecionavel, logo nao existe
    // menu copiar, compartilhar, selecionar ou dicionario.
    expect(find.byType(SelectableText), findsNothing);
    expect(find.byKey(const Key('caneta-grifo-artigo')), findsOneWidget);
    final retangulo = tester.getRect(find.byKey(const Key('texto-artigo')));
    final gesto = await tester.startGesture(
        retangulo.topLeft + const Offset(80, 12));
    await gesto.moveBy(const Offset(180, 40));
    await tester.pump();
    await gesto.up();
    await tester.pump();
    expect(pintados, hasLength(1));
    expect(pintados.single, isNotEmpty);
    expect(pintados.single.map((t) => t.trecho).join(' '),
        contains('iguais'));
  });

  testWidgets('fora do grifo nao existe selecao nativa no artigo',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: TextoArtigoVacatio(
          texto: 'Art. 1o. Nao ha crime sem lei anterior que o defina.',
          rotulo: 'Art. 1o',
          fonte: 17,
        ),
      ),
    ));
    // Sem texto selecionavel, toque nao seleciona a palavra nem
    // chama paleta de grifar.
    expect(find.byType(SelectableText), findsNothing);
    expect(find.byKey(const Key('texto-artigo')), findsOneWidget);
    expect(tester.widget<Text>(find.byKey(const Key('texto-artigo'))),
        isA<Text>());
  });

  testWidgets('dois toques nao abrem cartao, toque simples vai ao grifo',
      (tester) async {
    final toques = <String>[];
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: TextoArtigoVacatio(
          texto: 'Art. 2º. Ninguém pode ser punido.\n'
              'Parágrafo único. A lei posterior favorável retroage.',
          rotulo: 'Art. 2º',
          fonte: 17,
          aoTocarPalavra: (linha, inicio, fim, trecho) =>
              toques.add('$linha:$trecho'),
        ),
      ),
    ));
    final alvo = find.textContaining('lei posterior favorável');
    await tester.tap(alvo);
    await tester.pump(const Duration(milliseconds: 60));
    // Sem espera por segundo toque: o grifo recebe na hora.
    expect(toques, hasLength(1));
    await tester.tap(alvo);
    await tester.pump(const Duration(milliseconds: 500));
    expect(toques, hasLength(2));
    expect(find.byKey(const Key('modo-foco-artigo')), findsNothing);
    expect(find.text('Mapa do trecho'), findsNothing);
    expect(find.byType(SelectableText), findsNothing);
  });

  test('sem gesto de dois toques explicativo no aplicativo', () {
    final lib = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'));
    for (final arquivo in lib) {
      final fonte = arquivo.readAsStringSync();
      expect(fonte, isNot(contains('aoDuploToqueLinha')),
          reason: arquivo.path);
      expect(fonte, isNot(contains('onDoubleTap')), reason: arquivo.path);
      expect(fonte, isNot(contains('modo_foco_artigo')),
          reason: arquivo.path);
    }
    // O arquivo do mapa do trecho continua no projeto, mas fora
    // do aplicativo: nenhum arquivo de lib importa ele, como o
    // laco acima confere, e a folha nao abre o modo foco.
    final main = File('lib/main.dart').readAsStringSync();
    expect(main, isNot(contains('abrirModoFocoArtigo')));
    expect(main, isNot(contains('modo_foco_artigo')));
  });

  test('ordinal repetido do CC art 2 some, marcador uma vez so', () {
    final linhas = linhasArtigoVacatio(
        'Art. 2º. º A personalidade civil da pessoa começa do '
        'nascimento com vida; mas a lei põe a salvo, desde a '
        'concepção, os direitos do nascituro.\n'
        '§ 1º. º Paragrafo com ordinal repetido tambem limpa.\n'
        'º º\n'
        'Parágrafo único. Fecha sem simbolo solto.');
    expect(linhas.first.texto, startsWith('A personalidade civil'));
    expect(linhas.first.texto, isNot(contains('º')));
    expect(linhas[1].texto, startsWith('§ 1º. Paragrafo'));
    expect(linhas.any((l) => l.texto.trim() == 'º º'), isFalse);
    expect(linhas.last.texto, startsWith('Parágrafo único. Fecha'));
  });

  test('assets cc emet lace sem ordinal duplicado nem solto', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    for (final slug in ['cc', 'emet', 'lace']) {
      final bruto = await File('assets/leis/$slug.json').readAsString();
      final dados = jsonDecode(bruto) as Map<String, dynamic>;
      for (final artigo in dados['artigos'] as List) {
        final texto = (artigo as List)[2] as String;
        expect(texto, isNot(contains('º. º')), reason: '$slug $artigo');
        expect(texto, isNot(contains('\nº º')), reason: slug);
        expect(texto, isNot(contains('\nº (')), reason: slug);
      }
    }
    final cc = jsonDecode(await File('assets/leis/cc.json').readAsString())
        as Map<String, dynamic>;
    final art2 = (cc['artigos'] as List)
        .firstWhere((a) => (a as List)[0] == '2') as List;
    expect(art2[2], startsWith('Art. 2º. A personalidade civil'));
  });

  test('busca no artigo acha sem acento e destaca sem tocar grifo', () {
    const texto = 'Art. 5º. Todos são iguais perante a lei.\n'
        '§ 1º. A lei protege a igualdade e a LEI maior.';
    final ocorrencias = ocorrenciasBuscaArtigoVacatio(texto, 'lei');
    expect(ocorrencias, hasLength(3));
    expect(ocorrencias.map((o) => o.linha), [0, 1, 1]);
    final frase = ocorrenciasBuscaArtigoVacatio(texto, 'perante a lei');
    expect(frase, hasLength(1));
    expect(ocorrenciasBuscaArtigoVacatio(texto, 'igualdade'), hasLength(1));
    expect(ocorrenciasBuscaArtigoVacatio(texto, '  '), isEmpty);
    final spans = spansLinhaComGrifosVacatio(
        'A lei protege', const Color(0xFFEB4768), const [
      GrifoTrechoVacatio(
          linha: 0, inicio: 2, fim: 5, cor: 'amarelo', origem: 'manual'),
      GrifoTrechoVacatio(
          linha: 0, inicio: 2, fim: 5, cor: 'busca-atual', origem: 'busca-atual'),
    ]);
    expect(
        spans.firstWhere((s) => s.text == 'lei').style?.backgroundColor,
        GrifoTrechoVacatio.cores['busca-atual']);
    final tela = File('lib/tela_artigo_aberto.dart').readAsStringSync();
    expect(tela, contains("Key('botao-busca-artigo')"));
    expect(tela, contains("Key('barra-busca-artigo')"));
    expect(tela, contains("Key('contagem-busca-artigo')"));
    expect(tela, contains("Key('busca-artigo-anterior')"));
    expect(tela, contains("Key('busca-artigo-proxima')"));
    expect(tela, contains("Key('busca-artigo-fechar')"));
    expect(tela.indexOf("Key('botao-busca-artigo')"),
        lessThan(tela.indexOf("Key('botao-fonte-artigo')")));
  });
}
