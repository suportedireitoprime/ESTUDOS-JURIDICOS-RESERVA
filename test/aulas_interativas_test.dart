import 'dart:io';
import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:estudos_juridicos_flutter/aulas_interativas.dart';
import 'package:estudos_juridicos_flutter/design_vacatio.dart';
import 'package:estudos_juridicos_flutter/motion_studio_estudos.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('catálogo embutido tem 370 matérias e 3003 aulas', () async {
    final bruto =
        await rootBundle.loadString('assets/aulas-interativas/catalogo.ndjson');
    final linhas = bruto
        .split('\n')
        .where((linha) => linha.trim().isNotEmpty)
        .map((linha) => jsonDecode(linha) as Map<String, dynamic>)
        .toList();
    expect(linhas.where((linha) => linha['_t'] == 'm').length, 370);
    expect(linhas.where((linha) => linha['_t'] == 'a').length, 3003);
    final catalogo = await carregarCatalogoAulas();
    expect(catalogo.materias.length, 370);
    expect(catalogo.aulas.length, 3003);
    expect(
      catalogo.aulas.map((a) => a.disciplinaId).toSet().length,
      22,
    );
    expect(
      catalogo.aulas.every((a) => a.htmlUrl.contains('aplicativo-midias') ||
          a.htmlUrl.contains('pub-2253df1d9e164219b3c862e4877c6f3f')),
      isTrue,
    );
  });

  test('capas das 22 areas embutidas na build, incluindo Tributario',
      () async {
    expect(disciplinasAulas.length, 22);
    final tamanhos = <int>{};
    for (final disciplina in disciplinasAulas) {
      final dados = await rootBundle.load(disciplina.capaAsset);
      expect(dados.lengthInBytes, greaterThan(3000),
          reason: 'capa embutida de ${disciplina.nome}');
      tamanhos.add(dados.lengthInBytes);
    }
    // Nenhuma area reaproveita a capa de outra.
    expect(tamanhos.length, 22);
    expect(disciplinaAula('tributario').capaAsset,
        'assets/aulas-interativas/capas-areas/tributario.webp');
  });

  test('parse do HTML extrai SLIDES e IMG com strings e escapes', () {
    const html = '''
<html><script>
var IMG = {"capa": "assets/img/capa.webp", "mapa": "assets/img/mapa.webp"};
var SLIDES = [
 {"tipo": "Capa", "img": "capa", "titulo": "Aula ] teste", "corpo": "<p>Oi <b>mundo</b></p>", "narr": "Oi mundo"},
 {"tipo": "Questão", "questao": "Qual?", "opcoes": ["A", "B"], "correta": 1}
];
var total = 2;
</script></html>
''';
    final conteudo = parseAulaHtml(html);
    expect(conteudo.etapas.length, 2);
    expect(conteudo.etapas.first.titulo, 'Aula ] teste');
    expect(conteudo.imagens['mapa'], 'assets/img/mapa.webp');
    expect(paragrafosDoCorpo(conteudo.etapas.first.corpo), ['Oi **mundo**']);
  });
  test('parse aceita JavaScript com comentário CAPA e variantes', () {
    const html = '''
<html><script>
const IMG = { capa: 'assets/img/capa.webp', };
window.SLIDES = [
  /* 1: CAPA */
  { tipo: 'Capa', img: 'capa', titulo: 'Aula comentada', corpo: '<p>Oi</p>', narr: undefined, },
  // 2: QUESTÃO
  { tipo: "Questão", questao: 'Qual?', opcoes: ['A', 'B',], correta: 1, },
];
</script></html>
''';
    final conteudo = parseAulaHtml(html);
    expect(conteudo.etapas.length, 2);
    expect(conteudo.etapas.first.titulo, 'Aula comentada');
    expect(conteudo.etapas.first.corpo, '<p>Oi</p>');
    expect(conteudo.imagens['capa'], 'assets/img/capa.webp');
  });

  test('IMG quebrado não derruba a aula', () {
    const html = '''
<script>
var IMG = { capa: };
var SLIDES = [{"tipo": "Capa", "titulo": "Aula viva"}];
</script>
''';
    final conteudo = parseAulaHtml(html);
    expect(conteudo.etapas.single.titulo, 'Aula viva');
    expect(conteudo.imagens, isEmpty);
  });


  test('corpo vira Markdown com título, tópicos e tabela, mesmo texto', () {
    const corpo = '<p>O que é o <b>Direito Penal</b>?</p>'
        '<h3>Para que serve</h3>'
        '<ul><li>Proteger a <b>vida</b></li><li>Proteger a liberdade</li></ul>'
        '<ol><li>Primeiro passo</li><li>Segundo passo</li></ol>'
        '<table><tr><th>Ramo</th><th>Protege</th></tr>'
        '<tr><td>Penal</td><td>Vida e liberdade</td></tr></table>'
        '<blockquote>Sem lei anterior não há crime.</blockquote>';
    final blocos = blocosMarkdownDoCorpo(corpo);
    expect(blocos.map((b) => b.tipo), [
      TipoBlocoAula.paragrafo,
      TipoBlocoAula.titulo,
      TipoBlocoAula.topico,
      TipoBlocoAula.topico,
      TipoBlocoAula.numerado,
      TipoBlocoAula.numerado,
      TipoBlocoAula.tabela,
      TipoBlocoAula.citacao,
    ]);
    expect(blocos[4].numero, 1);
    expect(blocos[5].numero, 2);
    expect(blocos[6].linhas, [
      ['Ramo', 'Protege'],
      ['Penal', 'Vida e liberdade'],
    ]);
    final md = markdownDoCorpo(corpo);
    expect(md, contains('### Para que serve'));
    expect(md, contains('- Proteger a **vida**'));
    expect(md, contains('| Ramo | Protege |'));
    expect(md, contains('> Sem lei anterior não há crime.'));
  });

  test('corpo já em Markdown também vira bloco estruturado', () {
    final blocos = blocosMarkdownDoCorpo(
        '## Título\n\n- um\n- dois\n\n| A | B |\n| --- | --- |\n| 1 | 2 |');
    expect(blocos.map((b) => b.tipo), [
      TipoBlocoAula.titulo,
      TipoBlocoAula.topico,
      TipoBlocoAula.topico,
      TipoBlocoAula.tabela,
    ]);
    expect(blocos.last.linhas.last, ['1', '2']);
  });

  testWidgets(
      'painel tipografia Início sem tag nem voltar, busca preta, '
      'áreas Resumos e funções dinâmicas', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({
      'aulas_interativas_ultima_v1': 'penal-01-01',
      'aulas_interativas_recentes_v1': ['penal-01-01'],
      'aulas_interativas_favoritos_v1': ['penal-01-01'],
      'aulas_interativas_progresso_v1': '{"penal-01-01":2}',
    });
    await tester.pumpWidget(
      const MaterialApp(home: TelaAulasInterativas()),
    );
    await tester.pump(const Duration(seconds: 1));

    expect(find.byKey(const Key('aulas-painel-padrao-inicio')), findsOneWidget);
    expect(find.text('Aulas'), findsOneWidget);
    expect(find.text('Interativas'), findsOneWidget);
    expect(
      find.text(
          'Narrativa, casos, fixação ativa e questões práticas, etapa por etapa.'),
      findsOneWidget,
    );
    expect(find.text('AULAS INTERATIVAS'), findsNothing);
    expect(find.byIcon(Icons.arrow_back), findsNothing);
    final tituloAulas = tester.widget<Text>(find.text('Aulas'));
    final tituloInterativas = tester.widget<Text>(find.text('Interativas'));
    expect(tituloAulas.style?.fontFamily, 'PlayfairDisplay');
    expect(tituloInterativas.style?.fontFamily, 'PlayfairDisplay');
    expect(tituloInterativas.style?.fontStyle, FontStyle.italic);
    expect(tituloInterativas.style?.color, const Color(0xFFFACC15));
    final capa = tester.widget<Image>(
        find.byKey(const Key('aulas-capa-pilulas-amarela')));
    // Super leve: a capa nasce com cacheWidth, entao o provider e
    // ResizeImage por cima do AssetImage, nunca o asset solto.
    expect(capa.image, isA<ResizeImage>());
    expect(
        ((capa.image as ResizeImage).imageProvider as AssetImage).assetName,
        'assets/images/aulas-interativas-hero.webp');
    expect(capa.errorBuilder, isNotNull,
        reason: 'asset novo fora do pacote do preview nao pode '
            'desenhar o X vermelho sobre a capa');
    final efeito = find.byKey(
        const Key('aulas-capa-efeito-amarelo-embaixo'));
    expect(efeito, findsOneWidget);
    final painelRect =
        tester.getRect(find.byKey(const Key('aulas-painel-padrao-inicio')));
    final efeitoRect = tester.getRect(efeito);
    expect(efeitoRect.top, greaterThan(painelRect.top + painelRect.height * .4));
    expect(efeitoRect.bottom, painelRect.bottom);
    final efeitoBox = tester.widget<DecoratedBox>(efeito);
    final gradiente =
        (efeitoBox.decoration as BoxDecoration).gradient as LinearGradient;
    expect(gradiente.colors, contains(const Color(0x2EFACC15)));
    expect(gradiente.colors, contains(const Color(0x66D97706)));
    expect(gradiente.colors, isNot(contains(const Color(0x73B91C1C))),
        reason: 'painel das Aulas nao e vermelho, e amarelo');
    final brilho = tester.widget<BrilhoAmbiente>(
        find.byKey(const Key('aulas-painel-brilho-amarelo')));
    expect(brilho.corDestaque, const Color(0xFFFACC15),
        reason: 'mesma animacao da Biblioteca, em amarelo');
    final ondaAulas = tester.widget<OndaPainelVacatio>(
        find.byKey(const Key('aulas-painel-onda-amarela')));
    expect(ondaAulas.cor, const Color(0xFFFACC15),
        reason: 'onda da base da Biblioteca, amarela nas Aulas');
    expect(
        tester
            .getRect(find.byKey(const Key('aulas-painel-onda-amarela')))
            .bottom,
        painelRect.bottom);

    final busca = tester.widget<TextField>(
        find.byKey(const Key('aulas-busca-preta-padrao')));
    expect(busca.decoration?.fillColor, const Color(0xFF0A0A0C),
        reason: 'fundo preto, padrao unico das cinco abas');
    expect(busca.style?.color, Colors.white);
    expect(find.text('Aprenda etapa por etapa'), findsOneWidget);
    expect(find.text('Buscar aula por tema'), findsOneWidget);

    for (final rotulo in ['Desempenho', 'Favoritos', 'Recentes', 'Em Alta']) {
      expect(find.text(rotulo), findsOneWidget);
      expect(tester.widget<Text>(find.text(rotulo)).style?.fontWeight,
          FontWeight.w400,
          reason: 'titulo de funcao das Aulas sem negrito');
    }
    // Catalogo em lotes e ultima aula chegam pelo relogio real:
    // esperar em runAsync intercalado com pump, com teto, em vez
    // de confiar no pump fixo de 1 segundo sob carga da suite.
    for (var i = 0;
        i < 50 &&
            find.byKey(const Key('aulas-continuar')).evaluate().isEmpty;
        i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)));
      await tester.pump();
    }
    expect(find.byKey(const Key('aulas-continuar')), findsOneWidget);
    expect(find.text('CONTINUAR AULA'), findsOneWidget);
    expect(find.text('Crimes Contra a Família'), findsWidgets);
    expect(find.textContaining('etapa 3 de 32'), findsOneWidget);
    expect(find.text('Áreas de Aulas'), findsOneWidget);
    expect(find.textContaining('3.003 aulas em 370 matérias e 22 áreas'),
        findsOneWidget);
    expect(find.byKey(const Key('aulas-chip-todas')), findsNothing,
        reason: 'sem menu de alternancia Todas, Penal, Constitucional');
    expect(find.text('Todas'), findsNothing);
    expect(find.byKey(const Key('aulas-area-penal')), findsOneWidget);
    final cardPenal = tester.widget<Material>(find
        .ancestor(
            of: find.byKey(const Key('aulas-area-penal')),
            matching: find.byType(Material))
        .first);
    expect(cardPenal.color, const Color(0xFF2E3036),
        reason: 'fundo do card no cinza das listas 2E3036, nao preto');
    expect(find.text('Direito Penal'), findsWidgets);
    expect(find.textContaining('454 aulas em 43 matérias'), findsOneWidget);
    // Piloto motion regra 655: a chave mora no Semantics e a
    // barra e a BarraProgressoMotionEstudos, grossa igual.
    final progressoPenal = tester.widget<Semantics>(
        find.byKey(const Key('aulas-area-progresso-penal')));
    expect(progressoPenal.properties.value, '0%');
    expect(
        find.descendant(
            of: find.byKey(const Key('aulas-area-progresso-penal')),
            matching: find.byType(BarraProgressoMotionEstudos)),
        findsOneWidget);
    expect(
        tester
            .getSize(find.byKey(const Key('aulas-area-progresso-penal')))
            .height,
        greaterThanOrEqualTo(8),
        reason: 'barra de progresso da area mais grossa');
    expect(
        find.descendant(
            of: find.byKey(const Key('aulas-area-penal')),
            matching: find.text('0%')),
        findsOneWidget,
        reason: 'quantidade do progresso em porcentagem');
    expect(find.text('Progresso ao concluir uma aula'), findsNothing);
    expect(
        find.descendant(
            of: find.byKey(const Key('aulas-area-penal')),
            matching: find.text('Continuar')),
        findsOneWidget,
        reason: 'acao curta no lugar da seta, aula ja iniciada');
    expect(
        find.descendant(
            of: find.byKey(const Key('aulas-area-penal')),
            matching: find.byIcon(Icons.chevron_right)),
        findsNothing);
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.byKey(const Key('aulas-area-penal')));
    await tester.tap(find.byKey(const Key('aulas-area-penal')));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const Key('aulas-voltar-areas')), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('aulas-voltar-areas')));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.byKey(const Key('aulas-voltar-areas')));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Áreas de Aulas'), findsOneWidget);

    // Voltar das areas mantem a rolagem embaixo, onde o card da
    // area estava: o sliver dos atalhos, acima da cache da
    // CustomScrollView, sai da arvore e ensureVisible morre com
    // Bad state No element (build 165.3). Rolar de volta ate o
    // atalho reaparecer, igual a pessoa subindo a tela.
    await tester.scrollUntilVisible(
      find.byKey(const Key('aulas-atalho-favoritos')),
      -300,
      scrollable: find
          .descendant(
            of: find.byType(CustomScrollView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.tap(find.byKey(const Key('aulas-atalho-favoritos')));
    // Pagina empurrada nasce assincrona: um pump para ela
    // entrar e outro para a transicao terminar.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    // Atalho abre pagina dedicada empurrada, titulo proprio e
    // voltar no topo; nao troca mais a vista nem tem aba Areas.
    expect(find.text('FAVORITOS'), findsOneWidget);
    expect(find.text('Crimes Contra a Família'), findsWidgets);

    await tester.tap(find.byTooltip('Voltar'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('FAVORITOS'), findsNothing);
    expect(find.byKey(const Key('aulas-atalho-favoritos')), findsOneWidget);

    await tester.scrollUntilVisible(
      find.byKey(const Key('aulas-atalho-recentes')),
      -300,
      scrollable: find
          .descendant(
            of: find.byType(CustomScrollView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.tap(find.byKey(const Key('aulas-atalho-recentes')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('RECENTES'), findsOneWidget);
    expect(find.text('Crimes Contra a Família'), findsWidgets);

    await tester.tap(find.byTooltip('Voltar'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('RECENTES'), findsNothing);
    await tester.scrollUntilVisible(
      find.byKey(const Key('aulas-atalho-desempenho')),
      -300,
      scrollable: find
          .descendant(
            of: find.byType(CustomScrollView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.tap(find.byKey(const Key('aulas-atalho-desempenho')));
    // Pagina dedicada empurrada, nao folha modal: primeiro pump
    // constroi e dispara a transicao, o segundo espera ela.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('DESEMPENHO'), findsOneWidget);
    expect(find.text('INICIADAS'), findsOneWidget);
    expect(find.text('CONCLUÍDAS'), findsOneWidget);
    await tester.tap(find.byTooltip('Voltar'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    // Voltou de verdade: sem isso a pagina continua por cima e o
    // toque no atalho Em Alta bate nela.
    expect(find.text('DESEMPENHO'), findsNothing);

    await tester.scrollUntilVisible(
      find.byKey(const Key('aulas-atalho-em alta')),
      -300,
      scrollable: find
          .descendant(
            of: find.byType(CustomScrollView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.tap(find.byKey(const Key('aulas-atalho-em alta')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('EM ALTA'), findsOneWidget);
    await tester.tap(find.text('Direito Penal').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('EM ALTA'), findsNothing);
    expect(find.textContaining('454 aulas em 43 matérias'), findsWidgets);
  });

  testWidgets(
      'player na altura do rodape do Inicio, play central com anel',
      (tester) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    for (final largura in [320.0, 390.0]) {
      for (final escala in [1.0, 1.6]) {
        tester.view.physicalSize = Size(largura, 844);
        tester.view.devicePixelRatio = 1;
        await tester.pumpWidget(
          MaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: TextScaler.linear(escala),
              ),
              child: child!,
            ),
            home: Scaffold(
              body: const SizedBox.expand(),
              bottomNavigationBar: BarraPlayerAulaInterativa(
                cor: const Color(0xFFFF2D55),
                tocando: false,
                velocidade: 1,
                posicao: const Duration(seconds: 30),
                duracao: const Duration(seconds: 60),
                etapaAtual: 1,
                totalEtapas: 33,
                ultima: false,
                onAnterior: null,
                onTocarPausar: () {},
                onAlternarVelocidade: () {},
                onProxima: () {},
                onSeek: (_) {},
              ),
            ),
          ),
        );
        await tester.pump();
        expect(tester.takeException(), isNull,
            reason: 'largura $largura com fonte $escala');
        // Minimalista: sem texto Ouvir etapa e sem barra separada.
        expect(find.text('Ouvir etapa'), findsNothing);
        expect(find.byIcon(Icons.play_arrow), findsOneWidget);
        expect(find.text('Próxima'), findsOneWidget);
        expect(find.text('1 de 33'), findsOneWidget);
        expect(find.byKey(const Key('aulas-player-tempo')), findsNothing);
        expect(find.byKey(const Key('aulas-player-progresso')),
            findsNothing);
        expect(find.byKey(const Key('aulas-player-progresso-etapas')),
            findsNothing);
        final anel = tester.widget<CircularProgressIndicator>(
          find.byKey(const Key('aulas-player-progresso-anel')),
        );
        expect(anel.value, 0.5);
        final barra =
            tester.getRect(find.byKey(const Key('aulas-player-barra')));
        final ouvir =
            tester.getRect(find.byKey(const Key('aulas-player-ouvir')));
        final proxima =
            tester.getRect(find.byKey(const Key('aulas-player-proxima')));
        expect(barra.left, 12);
        expect(barra.right, largura - 12);
        expect(barra.bottom, 844 - 14);
        // Mesma altura do rodape do Inicio.
        expect(barra.height, 78);
        // Play centralizado no meio exato da barra.
        expect(ouvir.center.dx, closeTo(barra.center.dx, 0.5));
        expect(ouvir.width, 48);
        expect(ouvir.height, 48);
        expect(proxima.left, greaterThan(ouvir.right));
        expect(proxima.right, lessThanOrEqualTo(largura - 22));
        final container = tester.widget<Container>(
          find.byKey(const Key('aulas-player-barra')),
        );
        final decoracao = container.decoration! as BoxDecoration;
        expect(decoracao.color, const Color(0xFF2A2C31));
        expect(decoracao.borderRadius, BorderRadius.circular(999));
        expect(decoracao.boxShadow, isNotEmpty);
      }
    }
  });
}
