import 'dart:io';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:estudos_juridicos_flutter/blog.dart';
import 'package:estudos_juridicos_flutter/blog_casos.dart';
import 'package:estudos_juridicos_flutter/blog_senado_cronologia.dart';
import 'package:estudos_juridicos_flutter/design_vacatio.dart'
    show BuscaVacatio, DesignVacatioTokens;

/// Home do Blog com carrosseis por tipo: o card procurado pode
/// nascer abaixo da dobra e nem ser montado pelo sliver.
/// Rola a tela principal ate o texto aparecer e ficar tocavel,
/// com teto, em vez de arrastar um valor fixo e torcer.
Future<void> _rolarAteTexto(WidgetTester tester, String texto) async {
  for (var i = 0; i < 30; i++) {
    final achado = find.textContaining(texto);
    if (achado.evaluate().isNotEmpty) {
      await tester.ensureVisible(achado.first);
      await tester.pump(const Duration(milliseconds: 350));
      // Card de carrossel horizontal: ensureVisible pode rolar
      // so o carrossel e o texto continuar fora da dobra
      // vertical. So para quando o centro esta na tela.
      final centro = tester.getCenter(achado.first);
      final altura = tester.getSize(find.byType(CustomScrollView)).height;
      if (centro.dy > 0 && centro.dy < altura) return;
    }
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -520));
    await tester.pump(const Duration(milliseconds: 350));
  }
}

/// Leitor e home do Blog tem brilho e ondas em repeticao:
/// pumpAndSettle nunca assenta e estoura o tempo. Avanca em
/// quadros limitados, o bastante para folha e menu abrirem.
Future<void> _avancarBlog(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 120));
  }
}

void main() {
  testWidgets('blog juridico roxo busca do real', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: TelaBlog())),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Blog Jurídico'), findsOneWidget);
    expect(find.byKey(const Key('blog-busca-padrao-inicio')), findsOneWidget);
    // 100% igual ao Inicio: componente real, titulo leve e barra
    // na altura oficial, sem copia manual no Blog.
    expect(find.byType(BuscaVacatio), findsOneWidget);
    expect(find.text('Tudo do Direito, em segundos'), findsOneWidget);
    expect(
      tester.getSize(find.byKey(const Key('blog-busca-campo'))).height,
      DesignVacatioTokens.alturaBusca,
    );
    expect(find.byType(CircularProgressIndicator), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('card Platao sem overflow em 360 com fonte ampliada', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'blog_home_cache_v4': jsonEncode([
        {
          'id': 'blog-filosofos-01-platao',
          'titulo':
              'Platão: o filósofo que perguntou o que é justiça de verdade',
          'resumo': 'Aluno de Sócrates, fundador da Academia e autor da alegoria da caverna.',
          'imagem_url': '',
          'categoria': 'Filósofos do Direito',
          'tempo_leitura_min': '8',
          'audio_url': 'audio.mp3',
        },
      ]),
    });
    tester.view.physicalSize = const Size(360, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MediaQuery(
            data: const MediaQueryData(
              size: Size(360, 900),
              textScaler: TextScaler.linear(1.3),
            ),
            child: const TelaBlog(),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await _rolarAteTexto(tester, 'Platão: o filósofo');
    expect(tester.takeException(), isNull);
    expect(find.textContaining('Platão: o filósofo'), findsWidgets);
    expect(alturaCartaoBlog(largura: 228, escalaFonte: 1), greaterThan(288));
    expect(
      alturaCartaoBlog(largura: 228, escalaFonte: 1.3),
      greaterThan(alturaCartaoBlog(largura: 228, escalaFonte: 1)),
    );
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('leitor blog menu avaliar comentar com abaixar folha', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'blog_home_cache_v4': jsonEncode([
        {
          'id': 'blog-filosofos-01-platao',
          'titulo':
              'Platão: o filósofo que perguntou o que é justiça de verdade',
          'resumo': 'Aluno de Sócrates.',
          'imagem_url': '',
          'categoria': 'Filósofos do Direito',
          'tempo_leitura_min': '8',
          'audio_url': '',
        },
      ]),
    });
    tester.view.physicalSize = const Size(360, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MediaQuery(
            data: const MediaQueryData(
              size: Size(360, 900),
              textScaler: TextScaler.linear(1.3),
            ),
            child: const TelaBlog(),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await _rolarAteTexto(tester, 'Platão: o filósofo');
    await tester.tap(find.textContaining('Platão: o filósofo').first);
    await _avancarBlog(tester);
    expect(find.byKey(const Key('menu-flutuante-blog')), findsOneWidget);
    expect(find.byTooltip('Baixar artigo'), findsNothing);
    expect(find.byTooltip('Fechar'), findsNothing);
    expect(find.byTooltip('Ouvir narração'), findsOneWidget);
    expect(find.byTooltip('Favoritar'), findsOneWidget);
    expect(find.byTooltip('Compartilhar'), findsOneWidget);
    expect(find.byTooltip('Avaliar'), findsOneWidget);
    expect(find.byTooltip('Comentar'), findsOneWidget);
    expect(find.byTooltip('Abaixar artigo'), findsOneWidget);
    expect(find.byKey(const Key('abaixar-folha-blog')), findsOneWidget);
    // Mesmo tamanho do menu do artigo: altura da pilula sem
    // cabecalho de progresso, responsivo ate 440.
    expect(
      tester.getSize(find.byKey(const Key('menu-flutuante-blog'))).height,
      lessThanOrEqualTo(90),
    );
    expect(
      tester.getSize(find.byKey(const Key('menu-flutuante-blog'))).width,
      lessThanOrEqualTo(440),
    );
    expect(find.text('Ouvir'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.favorite_border));
    await tester.pump(const Duration(milliseconds: 300));
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getKeys().any((k) => k.endsWith('blog_favoritos_v1')), isTrue);
    await tester.tap(find.byTooltip('Avaliar'));
    await _avancarBlog(tester);
    expect(find.text('Avaliar artigo'), findsOneWidget);
    await tester.tap(find.byKey(const Key('avaliar-blog-5')));
    await _avancarBlog(tester);
    expect(find.text('Sua nota: 5 de 5.'), findsOneWidget);
    await tester.tapAt(const Offset(20, 80));
    await _avancarBlog(tester);
    await tester.tap(find.byTooltip('Comentar'));
    await _avancarBlog(tester);
    await tester.enterText(
      find.byKey(const Key('campo-comentario-blog')),
      'Gostei da caverna.',
    );
    await tester.tap(find.byKey(const Key('enviar-comentario-blog')));
    await _avancarBlog(tester);
    expect(find.text('Gostei da caverna.'), findsOneWidget);
    final prefs2 = await SharedPreferences.getInstance();
    expect(
      prefs2.getKeys().any((k) => k.endsWith('blog_avaliacoes_v1')),
      isTrue,
    );
    expect(
      prefs2.getKeys().any((k) => k.endsWith('blog_comentarios_v1')),
      isTrue,
    );
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  test('narracao Platao sempre no R2, nunca asset pesado na build', () {
    expect(
      fonteAudioBlog(id: 'blog-filosofos-01-platao', audio: ''),
      audioNarracaoPlataoBlog,
    );
    expect(
      fonteAudioBlog(
        id: 'blog-filosofos-01-platao',
        audio: 'https://exemplo.invalido/audio.mp3',
      ),
      audioNarracaoPlataoBlog,
    );
    expect(
      fonteAudioBlog(id: 'outro', audio: ' https://cdn/audio.mp3 '),
      'https://cdn/audio.mp3',
    );
    expect(
      audioNarracaoPlataoBlog,
      'https://pub-2253df1d9e164219b3c862e4877c6f3f.r2.dev/audio/blog/platao-narracao.mp3',
    );
  });

  test('Senado reconhecido como Platao capa narracao e transicao', () {
    expect(
      fonteAudioBlog(id: 'blog-senado-01-senado-federal', audio: ''),
      audioNarracaoSenadoBlog,
    );
    expect(
      fonteAudioBlog(
        id: 'blog-senado-01-senado-federal',
        audio: 'https://exemplo.invalido/audio.mp3',
      ),
      'https://pub-2253df1d9e164219b3c862e4877c6f3f.r2.dev/audio/blog/senado-narracao.mp3',
    );
    expect(
      fonteImagemBlog(id: 'blog-senado-01-senado-federal', imagem: ''),
      'https://pub-2253df1d9e164219b3c862e4877c6f3f.r2.dev/images/blog/senado-capa.webp',
    );
    expect(
      fonteImagemBlog(id: 'blog-filosofos-01-platao', imagem: ''),
      capaPlataoBlog,
    );
    expect(
      fonteImagemBlog(id: 'outro', imagem: ' https://cdn/capa.webp '),
      'https://cdn/capa.webp',
    );
    expect(imagensInternasSenadoBlog, hasLength(3));
    expect(audioTransicaoPaginaBlog, 'assets/audio/blog/transicao-pagina.mp3');
  });

  test('midia blog no R2 e so transicao curta no pubspec', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    for (final url in [
      capaPlataoBlog,
      capaSenadoBlog,
      ...imagensInternasSenadoBlog,
      audioNarracaoPlataoBlog,
      audioNarracaoSenadoBlog,
    ]) {
      expect(url, startsWith('https://pub-'), reason: url);
      expect(url, contains('.r2.dev/'), reason: url);
    }
    final dados = await rootBundle.load(audioTransicaoPaginaBlog);
    expect(dados.lengthInBytes, greaterThan(0));
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec, isNot(contains('- assets/audio/blog/\n')));
    expect(pubspec, isNot(contains('- assets/images/blog/\n')));
  });

  test('narracao blog segmentos linha por linha sem marcacao', () {
    final segmentos = segmentosNarracaoBlog(
      '# Quem foi Platão\n\n'
      'Platão foi aluno de **Sócrates**. Fundou a Academia em Atenas.\n\n'
      '- Justiça é harmonia da alma.\n'
      '> Conhece-te a ti mesmo.\n\n'
      '| Termo | Ideia |\n|---|---|\n| Polis | Cidade |',
    );
    expect(segmentos.first, 'Quem foi Platão');
    expect(segmentos, contains('Platão foi aluno de Sócrates.'));
    expect(segmentos, contains('Fundou a Academia em Atenas.'));
    expect(segmentos, contains('Justiça é harmonia da alma.'));
    expect(segmentos, contains('Conhece-te a ti mesmo.'));
    expect(segmentos.join(' '), isNot(contains('**')));
    expect(segmentos.join(' '), isNot(contains('Polis')));
    expect(
      indiceSegmentoNarracaoBlog(
        segmentos,
        posicao: const Duration(seconds: 9),
        duracao: const Duration(seconds: 10),
      ),
      greaterThan(0),
    );
  });

  testWidgets('markdown blog titulo e negrito vermelhos destaque narrado', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: MarkdownArtigoBlog(
            '# Quem foi Platão\n\nPlatão foi **aluno de Sócrates**. '
            'Fundou a Academia.',
            linhaNarrada: 1,
          ),
        ),
      ),
    );
    final textos = tester.widgetList<Text>(find.byType(Text)).toList();
    final spans = <TextSpan>[];
    void coletar(InlineSpan span) {
      if (span is TextSpan) {
        spans.add(span);
        span.children?.forEach(coletar);
      }
    }

    for (final texto in textos) {
      if (texto.textSpan != null) coletar(texto.textSpan!);
    }
    final titulo = spans.firstWhere(
      (s) => (s.text ?? '').contains('Quem foi Platão'),
    );
    // Titulo e negrito em vermelho claro e resto sempre
    // legivel, sem esmaecer, ordens de Mason em 2026-12-20/21.
    expect(titulo.style?.color, const Color(0xFFFF8FA3));
    // Regra 603: titulo em w600, destaque pela cor vermelha.
    expect(titulo.style?.fontWeight, FontWeight.w600);
    final negrito = spans.firstWhere(
      (s) => (s.text ?? '').contains('aluno de Sócrates'),
    );
    expect(negrito.style?.color, const Color(0xFFFF8FA3));
    expect(negrito.style?.backgroundColor, isNotNull);
    expect(
      spans.any((s) => s.style?.color == const Color(0xFFE61942)),
      isFalse,
    );
  });

  testWidgets('blocos visuais blog fluxo quadros fora da narracao', (
    tester,
  ) async {
    const md =
        '## Quem foi Platão\n\n'
        ':::quadros Platão em 30 segundos\n'
        '**Aluno de Sócrates**\n'
        '**Fundador da Academia**\n'
        ':::\n\n'
        'Platão nasceu em Atenas.\n\n'
        ':::fluxo A ferida que virou filosofia\n'
        'Sócrates é condenado\n'
        'Nasce a pergunta pela justiça\n'
        ':::\n\n'
        '| Na caverna | No Direito |\n|---|---|\n| Sombras | Achismo |\n\n'
        // Repeticao igual ao Platao real: varios blocos do mesmo
        // tipo e outra tabela nao podem repetir chave na Column,
        // que foi o Duplicate keys de 2026-12-20.
        ':::fluxo Saindo da caverna\n'
        'Ver as sombras\n'
        'Olhar a luz\n'
        ':::\n\n'
        ':::quadros As tres partes da alma\n'
        '**Razao**\n'
        '**Coragem**\n'
        ':::\n\n'
        ':::destaque A pergunta que fica\n'
        'O que e justica de verdade?\n'
        ':::\n\n'
        '| Ideia | Hoje |\n|---|---|\n| Leis | Constituicao |\n';
    final segmentos = segmentosNarracaoBlog(md);
    expect(segmentos, contains('Quem foi Platão'));
    expect(segmentos, contains('Platão nasceu em Atenas.'));
    expect(segmentos.join(' '), isNot(contains('30 segundos')));
    expect(segmentos.join(' '), isNot(contains('ferida que virou')));
    expect(segmentos.join(' '), isNot(contains('Achismo')));
    tester.view.physicalSize = const Size(360, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: MediaQuery(
            data: MediaQueryData(
              size: Size(360, 1200),
              textScaler: TextScaler.linear(1.3),
            ),
            child: SingleChildScrollView(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: MarkdownArtigoBlog(md),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    // Chave unica por ocorrencia, na ordem do artigo.
    for (final chave in const [
      'bloco-visual-blog-quadros-0',
      'bloco-visual-blog-fluxo-1',
      'bloco-visual-blog-fluxo-2',
      'bloco-visual-blog-quadros-3',
      'bloco-visual-blog-destaque-4',
      'tabela-blog-0',
      'tabela-blog-1',
    ]) {
      expect(
        find.byKey(Key(chave), skipOffstage: false),
        findsOneWidget,
        reason: chave,
      );
    }
    expect(
      find.byIcon(Icons.arrow_downward_rounded, skipOffstage: false),
      findsNWidgets(2),
    );
    expect(find.textContaining('Platão em 30 segundos'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('leitor blog por telas texto completo imagem tabela e visual', () {
    final paragrafo = List.filled(
      6,
      'A justica pede ouvir os dois lados antes de decidir qualquer causa.',
    ).join(' ');
    final md =
        '# Quem foi Platão\n\n$paragrafo\n\n'
        '![A caverna de Platão](https://exemplo.com/caverna.jpg)\n\n'
        'Foto: A caverna de Platão\n\n'
        '## A Academia\n\n$paragrafo\n\n'
        ':::fluxo Saindo da caverna\nVer as sombras\nOlhar a luz\n:::\n\n'
        '| Ideia | Hoje |\n|---|---|\n| Leis | Constituição |\n\n'
        '## O fim\n\n$paragrafo\n';
    final paginas = paginasLeitorBlog(md);
    expect(paginas.length, greaterThan(2));
    final junto = paginas.join('\n\n');
    // Texto completo: nada cortado nem perdido na divisao.
    for (final trecho in [
      '# Quem foi Platão',
      '![A caverna de Platão](https://exemplo.com/caverna.jpg)',
      'Foto: A caverna de Platão',
      '## A Academia',
      ':::fluxo Saindo da caverna',
      '| Leis | Constituição |',
      '## O fim',
    ]) {
      expect(junto, contains(trecho), reason: trecho);
    }
    expect('A justica pede'.allMatches(junto).length, 18);
    // Segmento narrado cai na tela certa, imagem nao rouba grifo.
    final segmentos = segmentosNarracaoBlog(md);
    expect(segmentos.first, 'Quem foi Platão');
    expect(paginaDoSegmentoBlog(paginas, 0), 0);
    expect(
      paginaDoSegmentoBlog(paginas, segmentos.length - 1),
      paginas.length - 1,
    );
    expect(audioTransicaoPaginaBlog, 'assets/audio/blog/transicao-pagina.mp3');
  });

  testWidgets('markdown blog grifo na tela seguinte com segmento inicial', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: MarkdownArtigoBlog(
            'Primeira frase completa da tela do artigo. Segunda frase grifada da narracao.',
            linhaNarrada: 5,
            segmentoInicial: 4,
          ),
        ),
      ),
    );
    final spans = <TextSpan>[];
    void coletar(InlineSpan span) {
      if (span is TextSpan) {
        spans.add(span);
        span.children?.forEach(coletar);
      }
    }

    for (final texto in tester.widgetList<Text>(find.byType(Text))) {
      if (texto.textSpan != null) coletar(texto.textSpan!);
    }
    final grifada = spans.firstWhere(
      (s) => (s.text ?? '').contains('Segunda frase grifada da narracao'),
    );
    expect(grifada.style?.backgroundColor, isNotNull);
    final primeira = spans.firstWhere(
      (s) => (s.text ?? '').contains('Primeira frase completa da tela'),
    );
    expect(primeira.style?.backgroundColor, isNull);
  });

  testWidgets('leitor blog descer voltar indicador e menu completo', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'blog_home_cache_v4': jsonEncode([
        {
          'id': 'blog-filosofos-01-platao',
          'titulo':
              'Platão: o filósofo que perguntou o que é justiça de verdade',
          'resumo': 'Aluno de Sócrates e fundador da Academia.',
          'imagem_url': '',
          'categoria': 'Filósofos do Direito',
          'tempo_leitura_min': '8',
          'audio_url': '',
        },
      ]),
    });
    tester.view.physicalSize = const Size(360, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: TelaBlog())),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await _rolarAteTexto(tester, 'Platão: o filósofo');
    await tester.tap(find.textContaining('Platão: o filósofo').first);
    await _avancarBlog(tester);
    expect(find.byKey(const Key('leitor-blog-por-telas')), findsOneWidget);
    expect(find.text('Tela 1 de 2'), findsOneWidget);
    expect(find.byTooltip('Descer tela'), findsOneWidget);
    expect(find.byTooltip('Voltar tela'), findsOneWidget);
    for (final rotulo in [
      'Favoritar',
      'Avaliar',
      'Ouvir narração',
      'Compartilhar',
      'Comentar',
    ]) {
      expect(find.byTooltip(rotulo), findsOneWidget, reason: rotulo);
    }
    await tester.tap(find.byKey(const Key('descer-tela-blog')));
    await _avancarBlog(tester);
    expect(find.text('Tela 2 de 2'), findsOneWidget);
    expect(find.textContaining('Aluno de Sócrates'), findsWidgets);
    await tester.tap(find.byKey(const Key('voltar-tela-blog')));
    await _avancarBlog(tester);
    expect(find.text('Tela 1 de 2'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  test('blog por tipos e caso Suzane com narracao integral', () {
    expect(tiposBlog.map((t) => t.titulo), contains('Casos Jurídicos'));
    expect(tiposBlog.map((t) => t.titulo), contains('Tutoriais Jurídicos'));
    expect(tipoBlogDaCategoria('Casos Jurídicos').id, 'casos-juridicos');
    expect(
      fonteAudioBlog(id: idCasoSuzaneBlog, audio: ''),
      audioNarracaoSuzaneBlog,
    );
    expect(fonteImagemBlog(id: idCasoSuzaneBlog, imagem: ''), capaSuzaneBlog);
    final segmentos = segmentosNarracaoBlog(conteudoCasoSuzaneBlog);
    expect(segmentos.first, 'Antes da madrugada');
    expect(segmentos.join(' '), contains('Manfred Albert von Richthofen'));
    expect(segmentos.join(' '), contains('Fontes das imagens reais'));
    expect(fontesImagensCasoSuzaneBlog.length, 10);
    // Documentario imersivo, ordem de Mason em 2026-12-21:
    // carrossel de cenas reais, tabelas, linha do tempo e
    // capitulos de misterio e revelacao, sem entrar na narracao.
    expect(conteudoCasoSuzaneBlog, contains(':::cenas'));
    expect(conteudoCasoSuzaneBlog, contains('Personagens principais'));
    expect(conteudoCasoSuzaneBlog, contains('Capítulo do mistério'));
    expect(conteudoCasoSuzaneBlog, contains('Capítulo da revelação'));
    expect(conteudoCasoSuzaneBlog, contains('| Condenado | Pena total |'));
    expect(segmentos.join(' '), isNot(contains('Capítulo do mistério')));
    expect(paginasLeitorBlog(conteudoCasoSuzaneBlog).length, greaterThan(4));
    // Contagem real conferida em 2026-12-21, capa mais texto:
    // 36 telas. Nenhuma tela so com foto e legenda, que era a
    // tela 3 vazia do preview.
    final paginasCaso = paginasLeitorBlog(conteudoCasoSuzaneBlog);
    expect(paginasCaso.length + 1, 36);
    for (final pagina in paginasCaso) {
      final linhas = pagina
          .split('\n')
          .map((l) => l.trim())
          .where((l) => l.isNotEmpty)
          .toList();
      final soFotoLegenda =
          linhas.length <= 2 &&
          linhas.first.startsWith('![') &&
          linhas.last.startsWith('Foto:');
      expect(soFotoLegenda, isFalse, reason: pagina);
    }
    expect(conteudoCasoSuzaneBlog, contains('Quadro de provas da investigação'));
    expect(conteudoCasoSuzaneBlog, contains('O júri em números'));
    expect(conteudoCasoSuzaneBlog, contains('A pena andando, etapa por etapa'));
    expect(conteudoCasoSuzaneBlog, contains('Capítulos deste documentário'));
    expect(conteudoCasoSuzaneBlog, contains('casal-richthofen-real.jpg'));
    expect(conteudoCasoSuzaneBlog, contains('Curiosidades jurídicas do caso'));
    expect(segmentos.join(' '), isNot(contains('Quadro de provas')));
    // Os 50 antigos apagados nunca voltam pelo cache.
    expect(categoriasBlogAntigasApagadas.length, 5);
    expect(
      ehCategoriaBlogAntigaApagada('Seus direitos e como a Justiça funciona'),
      isTrue,
    );
    expect(ehCategoriaBlogAntigaApagada('Filósofos do Direito'), isFalse);
    expect(ehCategoriaBlogAntigaApagada('Senado Federal'), isFalse);
    expect(ehCategoriaBlogAntigaApagada('Casos Jurídicos'), isFalse);
  });

  testWidgets('imagem do markdown blog tem altura e nao colapsa', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(24, 88, 24, 150),
            child: MarkdownArtigoBlog(
              '![Família Richthofen](assets/images/blog/familia-richthofen-real.jpg)\n\n'
              'Foto: Suzane, Andreas, Marísia e Manfred. Fonte: Wikimedia Commons.',
              temaCaso: true,
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    final proporcao = find.byType(AspectRatio);
    expect(proporcao, findsOneWidget);
    expect(tester.getSize(proporcao).height, greaterThan(150));
    expect(find.textContaining('Foto: Suzane'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('carrossel casos juridicos abre capa chamativa Suzane', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: TelaBlog())),
    );
    // Suzane presente desde o primeiro quadro, sem esperar
    // cache nem banco responderem.
    expect(
      find.byKey(const Key('carrossel-blog-casos-juridicos')),
      findsOneWidget,
    );
    await tester.pump(const Duration(milliseconds: 500));
    expect(
      find.byKey(const Key('carrossel-blog-casos-juridicos')),
      findsOneWidget,
    );
    expect(find.text('Casos Jurídicos'), findsWidgets);
    expect(find.text('CASO REAL'), findsOneWidget);
    await _rolarAteTexto(tester, 'Caso Richthofen');
    await tester.tap(find.textContaining('Caso Richthofen').first);
    await _avancarBlog(tester);
    expect(find.text('CASO JURÍDICO · HISTÓRIA REAL'), findsOneWidget);
    expect(find.textContaining('Caso Richthofen'), findsWidgets);
    expect(find.byTooltip('Ouvir narração'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  test('cinco cronologias do Senado com imagem fonte e narracao', () {
    expect(artigosSenadoCronologiaBlog, hasLength(5));
    expect(
      artigosSenadoCronologiaBlog.map((a) => a.id).toSet(),
      hasLength(5),
    );
    for (final artigo in artigosSenadoCronologiaBlog) {
      expect(artigo.audio, contains('/audio/blog/senado-cronologia-'));
      expect(artigo.conteudo, contains(':::fluxo Cronologia em ordem'));
      expect(artigo.conteudo, contains('Foto:'));
      expect(artigo.conteudo, contains('Fonte: acervo visual'));
      expect(
        RegExp(r'!\[[^\]]+\]\(assets/images/blog/senado-')
            .allMatches(artigo.conteudo)
            .length,
        greaterThanOrEqualTo(5),
      );
      final segmentos = segmentosNarracaoBlog(artigo.conteudo);
      expect(segmentos.join(' '), isNot(contains('Cronologia em ordem')));
      expect(paginasLeitorBlog(artigo.conteudo).length, greaterThan(2));
    }
  });
}
