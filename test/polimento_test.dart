import 'dart:io';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:estudos_juridicos_flutter/blog.dart';
import 'package:estudos_juridicos_flutter/capa_lei.dart';
import 'package:estudos_juridicos_flutter/conteudo_remoto.dart'
    show ImagemConteudoRemoto;
import 'package:estudos_juridicos_flutter/r2_compartilhado.dart'
    show r2BaseCompartilhado;
import 'package:estudos_juridicos_flutter/chat_juridico.dart';
import 'package:estudos_juridicos_flutter/design_vacatio.dart';
import 'package:estudos_juridicos_flutter/desktop_vacatio.dart';

void _tela(WidgetTester tester, Size tamanho) {
  tester.view.physicalSize = tamanho;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('capa da lei no R2 igual ao mapa do real', () {
    expect(chaveCapaLeiVacatio('cp'), 'cp');
    expect(chaveCapaLeiVacatio('codigo-penal'), 'cp');
    expect(chaveCapaLeiVacatio('CF88'), 'cf88');
    expect(chaveCapaLeiVacatio('ced'), 'ced2015');
    // Lei sem capa propria cai na default do real, no R2.
    expect(chaveCapaLeiVacatio('lep'), 'default');
    expect(chaveCapaLeiVacatio('lei-migracao'), 'emig');
    expect(chaveCapaLeiVacatio(null), 'default');
    expect(urlCapaLeiVacatio('cpp'),
        '$r2BaseCompartilhado/capas-leis/lei-cover-cpp.webp');
    expect(assetCapaLeiDefault,
        'assets/capas-leis-mini/lei-cover-default.webp');
  });

  testWidgets('capa da lei mini embutida abre sem rede', (tester) async {
    await tester.pumpWidget(const MaterialApp(
        home: Scaffold(body: CapaLeiVacatio(leiId: 'cp'))));
    await tester.pump();
    final imagem = tester.widget<Image>(find.byType(Image));
    final provedor = imagem.image;
    expect(provedor, isA<AssetImage>());
    expect((provedor as AssetImage).assetName,
        'assets/capas-leis-mini/lei-cover-cp.webp');
    await tester.pump(const Duration(milliseconds: 1300));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  test('onda dos icones igual ao vacatio-rise-icon do CSS', () {
    final inicio = ondaIconeVacatio(0);
    expect(inicio.opacidade, 0);
    expect(inicio.sobe, -14);
    expect(inicio.escala, .86);
    expect(inicio.giroGraus, -6);
    final meio = ondaIconeVacatio(.5);
    expect(meio.opacidade, greaterThan(.72));
    expect(meio.sobe, greaterThan(40));
    final fim = ondaIconeVacatio(1);
    expect(fim.opacidade, 0);
    expect(fim.sobe, 90);
    expect(fim.escala, closeTo(.96, .001));
    expect(fim.giroGraus, 6);
  });

  testWidgets('brilho do painel com icones subindo e extras no desktop',
      (tester) async {
    _tela(tester, const Size(390, 844));
    await tester.pumpWidget(const MaterialApp(
        home: Scaffold(
            body: SizedBox(
                width: 390, height: 250, child: BrilhoAmbiente()))));
    await tester.pump(const Duration(seconds: 5));
    expect(find.byType(Icon), findsNWidgets(8));
    await tester.pumpWidget(const SizedBox.shrink());

    _tela(tester, const Size(1280, 800));
    await tester.pumpWidget(const MaterialApp(
        home: Scaffold(
            body: SizedBox(
                width: 1280, height: 250, child: BrilhoAmbiente()))));
    await tester.pump(const Duration(seconds: 5));
    expect(find.byType(Icon), findsNWidgets(14));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('painel grudado no topo com inset por dentro', (tester) async {
    _tela(tester, const Size(390, 844));
    await tester.pumpWidget(MaterialApp(
      home: MediaQuery(
        data: const MediaQueryData(
            size: Size(390, 844), padding: EdgeInsets.only(top: 47)),
        child: const Scaffold(body: PainelHeroVacatio(mostrarLogo: true)),
      ),
    ));
    await tester.pump();
    expect(tester.getTopLeft(find.byType(PainelHeroVacatio)).dy, 0);
    expect(tester.getSize(find.byType(PainelHeroVacatio)).height,
        greaterThanOrEqualTo(297));
    expect(find.byType(BrilhoDiscretoVacatio), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 3300));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('menu desktop com brilho discreto no item ativo',
      (tester) async {
    _tela(tester, const Size(1280, 800));
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: MenuLateralDesktopVacatio(
            itemAtivo: 'blog', onSelecionar: (_) {}),
      ),
    ));
    await tester.pump();
    expect(find.byType(BrilhoDiscretoVacatio), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  test('titulo do blog legivel e sem sublinhado', () {
    expect(tituloBlogLegivel('HABEAS CORPUS: ORIGEM E EVOLUÇÃO'),
        'Habeas corpus: Origem e evolução');
    expect(tituloBlogLegivel('Usucapião em 2026'), 'Usucapião em 2026');
    expect(estiloTituloBlogSemSublinhado, TextDecoration.none);
  });

  testWidgets('blog painel grudado, brilho e titulo sem sublinhado',
      (tester) async {
    _tela(tester, const Size(390, 844));
    await tester
        .pumpWidget(const MaterialApp(home: Scaffold(body: TelaBlog())));
    await tester.pump(const Duration(milliseconds: 100));
    final titulo = tester.widget<Text>(find.text('Blog Jurídico'));
    expect(titulo.style?.decoration, TextDecoration.none);
    expect(titulo.style?.fontSize, 26);
    expect(find.byType(BrilhoAmbiente), findsNWidgets(2));
    await tester.pump(const Duration(milliseconds: 3300));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('markdown do artigo do blog igual ao real', (tester) async {
    _tela(tester, const Size(390, 844));
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: MarkdownArtigoBlog(
            '# TÍTULO EM CAIXA ALTA\n\n'
            'Texto com **NEGRITO FORTE** e [link](https://example.com) '
            'sem sublinhado.\n\n'
            '> Citação da lei\n\n'
            '| Coluna | Valor |\n|---|---|\n| Prazo | 30 dias |\n\n'
            'Foto: legenda da imagem',
          ),
        ),
      ),
    ));
    await tester.pump();
    expect(find.textContaining('TÍTULO EM CAIXA ALTA', findRichText: true),
        findsOneWidget);
    expect(find.textContaining('NEGRITO FORTE', findRichText: true),
        findsOneWidget);
    expect(find.text('link'), findsOneWidget);
    expect(find.textContaining('Citação da lei', findRichText: true),
        findsOneWidget);
    expect(find.textContaining('30 dias', findRichText: true),
        findsOneWidget);
    expect(find.textContaining('Foto:', findRichText: true), findsOneWidget);
    final link = tester.widget<Text>(find.text('link'));
    expect(link.style?.decoration, TextDecoration.none);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('chat juridico igual ao real, vortice e cabecalho neutro',
      (tester) async {
    _tela(tester, const Size(390, 844));
    await tester.pumpWidget(MaterialApp(
      home: TelaChatJuridico(
        verificarAcesso: () async =>
            const AcessoChatJuridico(logado: true, premium: true),
        enviarMensagem: (historico, analise) async =>
            const RespostaChatJuridico('Resposta.'),
      ),
    ));
    await tester.pump();
    expect(find.text('Como posso ajudar hoje?'), findsOneWidget);
    expect(find.text('STF'), findsOneWidget);
    expect(find.text('JURISPRUDÊNCIA'), findsOneWidget);
    expect(find.text('CONSTITUIÇÃO'), findsOneWidget);
    expect(find.text('Chat Jurídico'), findsNothing);
    expect(find.text('Análise em tempo real'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('markdown do chat com codigo, riscado e tabela emendada',
      (tester) async {
    _tela(tester, const Size(390, 844));
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: MarkdownSimplesVacatio(
            'Texto ~~riscado~~ e _itálico_.\n\n'
            '```\nart. 5º\n```\n\n'
            '| A | B |\n|---|---|\n| 1 | 2 || 3 | 4 |',
          ),
        ),
      ),
    ));
    await tester.pump();
    expect(find.textContaining('riscado', findRichText: true),
        findsOneWidget);
    expect(find.textContaining('art. 5º'), findsOneWidget);
    expect(find.byType(Table), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
      'chat corpo sem negrito forcado e titulo continua destaque regra 478',
      (tester) async {
    _tela(tester, const Size(390, 844));
    await tester.pumpWidget(MaterialApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(boldText: true),
        child: child!,
      ),
      home: const Scaffold(
        body: SingleChildScrollView(
          child: MarkdownSimplesVacatio(
            '## Natureza Juridica\n\n'
            'Corpo da resposta em peso normal com **destaque**.',
          ),
        ),
      ),
    ));
    await tester.pump();
    final corpo = find.textContaining('Corpo da resposta', findRichText: true);
    expect(corpo, findsOneWidget);
    expect(MediaQuery.of(tester.element(corpo)).boldText, isFalse);
    expect(
      find.ancestor(
        of: corpo,
        matching: find.byType(PesoNormalSemNegritoForcadoEstudos),
      ),
      findsOneWidget,
    );
    final titulo = tester.widget<SelectableText>(find.ancestor(
      of: find.textContaining('Natureza Juridica', findRichText: true),
      matching: find.byType(SelectableText),
    ));
    // Negrito global fora, regra 603: titulo do markdown em
    // peso normal, destaque pelo tamanho e pelo icone.
    expect(titulo.style?.fontWeight, FontWeight.w400);
    for (final arquivo in const [
      'lib/chat_juridico.dart',
      'lib/professor.dart',
      'lib/horus.dart',
      'lib/estudo.dart',
    ]) {
      final fonte = File(arquivo).readAsStringSync();
      expect(
        'PesoNormalSemNegritoForcadoEstudos'.allMatches(fonte).length,
        greaterThanOrEqualTo(2),
        reason: arquivo,
      );
    }
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
