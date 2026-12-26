import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:estudos_juridicos_flutter/feed.dart';
import 'package:estudos_juridicos_flutter/feed_desktop.dart';
import 'package:estudos_juridicos_flutter/resumos.dart';

NoticiaFeed _noticia(String id, String titulo, DateTime data) => NoticiaFeed(
      id: 'migalhas:$id',
      titulo: titulo,
      resumo: 'Resumo de $titulo',
      categoria: 'STF',
      link: 'https://example.com/$id',
      dataPublicacao: data,
    );

Future<void> _bombear(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 350));
  await tester.pump();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('feed desktop, regras puras', () {
    test('agrupa dias reais com contagem e ordem decrescente', () {
      final dias = agruparDiasFeedDesktop([
        DateTime(2026, 12, 16, 9),
        DateTime(2026, 12, 17, 8),
        DateTime(2026, 12, 17, 20),
      ]);
      expect(dias.map((d) => d.ymd), ['2026-12-17', '2026-12-16']);
      expect(dias.first.total, 2);
    });

    test('dia efetivo: escolha, hoje sempre, todas', () {
      final dias = agruparDiasFeedDesktop(
          [DateTime(2026, 12, 15), DateTime(2026, 12, 17)]);
      final agora = DateTime(2026, 12, 17, 10);
      expect(diaEfetivoFeedDesktop(dias, '', agora), '');
      expect(diaEfetivoFeedDesktop(dias, '2026-12-15', agora), '2026-12-15');
      expect(diaEfetivoFeedDesktop(dias, null, agora), '2026-12-17');
      // Dia vigente sempre selecionado, ordem de Mason em
      // 2026-12-21, mesmo sem noticia ainda hoje.
      expect(
          diaEfetivoFeedDesktop(
              dias, null, DateTime(2026, 12, 18, 10)),
          '2026-12-18');
      expect(diaEfetivoFeedDesktop(const [], null, agora), '2026-12-17');
    });

    test('grade 3 colunas no lg e 4 no xl', () {
      expect(colunasGradeFeedDesktop(1024), 3);
      expect(colunasGradeFeedDesktop(1279), 3);
      expect(colunasGradeFeedDesktop(1280), 4);
    });

    test('post resumido le slides e total da linha real', () {
      final post = PostResumidoFeed.deLinha({
        'id': 'kant',
        'titulo': 'Kant',
        'capa_url': 'https://example.com/capa.webp',
        'slides': ['https://example.com/1.webp', ''],
        'total_slides': 16,
      });
      expect(post.slides, ['https://example.com/1.webp']);
      expect(post.totalEfetivo, 1);
    });
  });

  group('capa da noticia, regras puras', () {
    test('coluna real imagem_url em https passa direto', () {
      final n = NoticiaFeed.deLinha({
        'id': '1',
        'titulo': 'STF decide',
        'imagem_url': 'https://www.migalhas.com.br/capa.jpg',
        'link': 'https://www.migalhas.com.br/noticia/1',
        'fonte': 'migalhas',
        'data_publicacao': '2026-12-18T10:00:00',
      });
      expect(n.capa, 'https://www.migalhas.com.br/capa.jpg');
    });

    test('relativa, sem protocolo e http viram https exibivel', () {
      expect(
          normalizarCapaNoticiaFeed('/wp-content/uploads/capa.webp',
              link: 'https://blog.grancursosonline.com.br/post/',
              fonte: 'gran_concursos'),
          'https://blog.grancursosonline.com.br/wp-content/uploads/capa.webp');
      expect(normalizarCapaNoticiaFeed('//cdn.example.com/capa.jpg'),
          'https://cdn.example.com/capa.jpg');
      expect(normalizarCapaNoticiaFeed('http://www.migalhas.com.br/c.jpg'),
          'https://www.migalhas.com.br/c.jpg');
      expect(normalizarCapaNoticiaFeed('www.migalhas.com.br/c.jpg'),
          'https://www.migalhas.com.br/c.jpg');
      expect(
          normalizarCapaNoticiaFeed('uploads/capa.jpg', fonte: 'gran_oab'),
          'https://oab.grancursosonline.com.br/uploads/capa.jpg');
    });

    test('entidade html, srcset, enclosure e media sao aceitos', () {
      expect(
          normalizarCapaNoticiaFeed(
              'https://cdn.example.com/c.jpg?a=1&amp;b=2'),
          'https://cdn.example.com/c.jpg?a=1&b=2');
      expect(
          normalizarCapaNoticiaFeed(
              'https://cdn.example.com/c-300.jpg 300w, https://cdn.example.com/c-600.jpg 600w'),
          'https://cdn.example.com/c-300.jpg');
      expect(
          capaNoticiaFeedDeLinha({
            'enclosure': {'url': 'https://cdn.example.com/e.jpg'}
          }),
          'https://cdn.example.com/e.jpg');
      expect(
          capaNoticiaFeedDeLinha({
            'imagem_url': '',
            'capa_url': 'https://cdn.example.com/capa.jpg'
          }),
          'https://cdn.example.com/capa.jpg');
      expect(
          capaNoticiaFeedDeLinha({
            'media': [
              {'src': '/midia/capa.jpg'}
            ],
            'fonte': 'migalhas'
          }),
          'https://www.migalhas.com.br/midia/capa.jpg');
    });

    test('sem coluna, primeira imagem real do conteudo vira capa', () {
      expect(
          capaNoticiaFeedDeLinha({
            'fonte': 'gran_concursos',
            'link': 'https://blog.grancursosonline.com.br/post/',
            'conteudo_md':
                '![whatsapp](https://cdn.example.com/whatsapp-25.png) texto ![capa](https://cdn.example.com/capa-real.webp)',
          }),
          'https://cdn.example.com/capa-real.webp');
    });

    test('select da lista pede conteudo_md no mobile e no desktop', () {
      // Regressao do print do Galaxy: sem conteudo_md no select, a
      // linha chega sem a primeira imagem e a miniatura esquerda
      // mostra so o icone de jornal, mesmo com capa no conteudo.
      for (final select in [
        selectNoticiasFeed,
        selectNoticiasFeedSemFonte,
        selectNoticiasFeedDesktop,
        selectNoticiasFeedDesktopSemFonte,
      ]) {
        expect(select, contains('conteudo_md'));
        expect(select, contains('imagem_url'));
      }
      expect(selectNoticiasFeed, contains('fonte'));
      expect(selectNoticiasFeedDesktop, contains('fonte'));
      expect(selectNoticiasFeedSemFonte, isNot(contains('fonte')));
      expect(selectNoticiasFeedDesktopSemFonte, isNot(contains('fonte')));
      expect(limiteNoticiasFeed, 60);
      expect(limiteNoticiasFeedPorFonte, 20);
      expect(fontesNoticiasFeed,
          ['migalhas', 'gran_concursos', 'gran_oab']);
    });

    test('linha da lista com imagem_url vazia usa a capa do conteudo', () {
      final n = NoticiaFeed.deLinha({
        'id': '9',
        'titulo': 'Noticia com capa so no conteudo',
        'imagem_url': null,
        'resumo': 'Resumo sem imagem',
        'conteudo_md':
            '![capa](https://cdn.example.com/capa-esquerda.webp)\n\nTexto da noticia',
        'link': 'https://example.com/9',
        'fonte': 'gran_concursos',
        'data_publicacao': '2026-12-18T10:00:00',
      });
      expect(n.capa, 'https://cdn.example.com/capa-esquerda.webp');
    });

    test('vazia ou invalida nao inventa capa', () {
      expect(normalizarCapaNoticiaFeed(null), isNull);
      expect(normalizarCapaNoticiaFeed(''), isNull);
      expect(normalizarCapaNoticiaFeed('null'), isNull);
      expect(capaNoticiaFeedDeLinha({'titulo': 'Sem capa'}), isNull);
    });
  });

  test('alternancia separa Juridicas, Concursos e OAB sem perder Todas',
      () {
    final agora = DateTime(2026, 12, 19, 20);
    NoticiaFeed item(String fonte, String titulo) => NoticiaFeed(
          id: '$fonte:1',
          titulo: titulo,
          fonte: fonte,
          dataPublicacao: DateTime(2026, 12, 19, 12),
        );
    final lista = [
      item('gran_concursos', 'Concurso'),
      item('migalhas', 'Juridica'),
      item('gran_oab', 'OAB'),
    ];
    expect(
        filtrarNoticiasFeed(lista, '2026-12-19', agora: agora).length, 3);
    expect(
        filtrarNoticiasFeed(lista, '2026-12-19',
                agora: agora, area: AreaNoticiaFeed.juridicas)
            .single
            .titulo,
        'Juridica');
    expect(
        filtrarNoticiasFeed(lista, '2026-12-19',
                agora: agora, area: AreaNoticiaFeed.concursos)
            .single
            .titulo,
        'Concurso');
    expect(
        filtrarNoticiasFeed(lista, '2026-12-19',
                agora: agora, area: AreaNoticiaFeed.oab)
            .single
            .titulo,
        'OAB');
  });

  test('regra 522 Todas alterna 2 juridicas 1 concurso 1 OAB', () {
    final agora = DateTime(2026, 12, 23, 21);
    NoticiaFeed item(String fonte, String titulo, int hora) => NoticiaFeed(
          id: '$fonte:$titulo',
          titulo: titulo,
          fonte: fonte,
          dataPublicacao: DateTime(2026, 12, 23, hora),
        );
    final lista = [
      item('migalhas', 'J1', 19),
      item('migalhas', 'J2', 18),
      item('migalhas', 'J3', 17),
      item('migalhas', 'J4', 16),
      item('migalhas', 'J5', 15),
      item('gran_concursos', 'C1', 20),
      item('gran_concursos', 'C2', 14),
      item('gran_oab', 'O1', 13),
      item('gran_oab', 'O2', 12),
    ];
    List<String> titulos(List<NoticiaFeed> l) =>
        l.map((n) => n.titulo).toList();
    // Ciclo cheio, depois Juridicas esgotando no fim sem buraco.
    expect(titulos(filtrarNoticiasFeed(lista, '2026-12-23', agora: agora)),
        ['J1', 'J2', 'C1', 'O1', 'J3', 'J4', 'C2', 'O2', 'J5']);
    // Sem OAB naquele dia: pula a OAB e continua o ciclo.
    final semOab = lista.where((n) => n.fonte != 'gran_oab').toList();
    expect(
        titulos(filtrarNoticiasFeed(semOab, '2026-12-23', agora: agora)),
        ['J1', 'J2', 'C1', 'J3', 'J4', 'C2', 'J5']);
    // Tipo esgotado no meio: so Concursos e OAB restando alternam.
    final esgotado = [
      item('migalhas', 'J1', 19),
      item('gran_concursos', 'C1', 20),
      item('gran_concursos', 'C2', 14),
      item('gran_oab', 'O1', 13),
      item('gran_oab', 'O2', 12),
    ];
    expect(
        titulos(filtrarNoticiasFeed(esgotado, '2026-12-23', agora: agora)),
        ['J1', 'C1', 'O1', 'C2', 'O2']);
    // Aba pura continua so do proprio tipo, mais recente primeiro.
    expect(
        titulos(filtrarNoticiasFeed(lista, '2026-12-23',
            agora: agora, area: AreaNoticiaFeed.oab)),
        ['O1', 'O2']);
    // Sem alternar, a mais recente pura continua primeiro.
    expect(
        filtrarNoticiasFeed(lista, '2026-12-23',
                agora: agora, alternarTodas: false)
            .first
            .titulo,
        'C1');
  });

  testWidgets('feed mobile alternancia abaixo da data filtra as areas',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final agora = DateTime.now();
    NoticiaFeed item(String fonte, String titulo) => NoticiaFeed(
          id: '$fonte:1',
          titulo: titulo,
          fonte: fonte,
          dataPublicacao: agora,
        );
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: TelaFeed(
          carregar: () async => [
            item('gran_concursos', 'Noticia de concurso'),
            item('migalhas', 'Noticia juridica do Migalhas'),
            item('gran_oab', 'Noticia da OAB'),
          ],
        ),
      ),
    ));
    await _bombear(tester);
    expect(find.byKey(const Key('feed-alternancia-areas')), findsOneWidget);
    expect(find.text('Todas'), findsOneWidget);
    expect(find.text('Jurídicas'), findsOneWidget);
    // Pilula da area e selo da fonte no card, os dois dizem Concursos.
    expect(find.text('Concursos'), findsNWidgets(2));
    expect(find.text('OAB'), findsNWidgets(2));
    expect(find.text('Noticia de concurso'), findsOneWidget);
    expect(find.text('Noticia juridica do Migalhas'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('feed-area-juridicas')));
    await _bombear(tester);
    expect(find.text('Noticia juridica do Migalhas'), findsOneWidget);
    expect(find.text('Noticia de concurso'), findsNothing);
    expect(find.text('Noticia da OAB'), findsNothing);

    await tester.ensureVisible(find.byKey(const ValueKey('feed-area-oab')));
    await _bombear(tester);
    await tester.tap(find.byKey(const ValueKey('feed-area-oab')));
    await _bombear(tester);
    expect(find.text('Noticia da OAB'), findsOneWidget);
    expect(find.text('Noticia juridica do Migalhas'), findsNothing);
  });

  testWidgets('feed mobile mostra a capa normalizada na lista',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final agora = DateTime.now();
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: TelaFeed(
          carregar: () async => [
            NoticiaFeed(
              id: 'gran_concursos:1',
              titulo: 'Concurso com capa relativa',
              imagemUrl: '/wp-content/uploads/capa.webp',
              link: 'https://blog.grancursosonline.com.br/post/',
              fonte: 'gran_concursos',
              dataPublicacao: agora,
            ),
            NoticiaFeed(
              id: 'migalhas:2',
              titulo: 'Noticia sem capa real',
              dataPublicacao: agora,
            ),
          ],
        ),
      ),
    ));
    await _bombear(tester);
    final imagem = tester.widget<Image>(find.byType(Image));
    // cacheWidth da miniatura esquerda embrulha a rede em ResizeImage.
    final provedor = imagem.image;
    expect(provedor, isA<ResizeImage>());
    final rede = (provedor as ResizeImage).imageProvider as NetworkImage;
    expect(rede.url,
        'https://blog.grancursosonline.com.br/wp-content/uploads/capa.webp');
    expect(provedor.width, 336);
    expect(find.byIcon(Icons.newspaper_outlined), findsWidgets);
  });

  group('resumos, regras puras', () {
    test('agrupa areas e temas com totais e ordem do real', () {
      final areas = agruparAreasResumo([
        {'area': 'Direito Penal'},
        {'area': 'Direito Civil'},
        {'area': 'Direito Penal'},
        {'area': ''},
      ]);
      expect(areas.map((a) => (a.area, a.total)),
          [('Direito Civil', 1), ('Direito Penal', 2)]);

      final temas = agruparTemasResumo([
        {'tema': 'Contratos', 'ordem_tema': 2},
        {'tema': 'Obrigacoes', 'ordem_tema': 1},
        {'tema': 'Contratos', 'ordem_tema': 2},
        {'tema': 'Familia', 'ordem_tema': null},
      ]);
      expect(temas.map((t) => t.tema),
          ['Obrigacoes', 'Contratos', 'Familia']);
      expect(temas[1].total, 2);
    });

    test('ordena subtemas por ordem_subtema e nome', () {
      ResumoJuridico r(String id, String subtema, int? ordem) =>
          ResumoJuridico(
              id: id,
              area: 'Civil',
              tema: 'Contratos',
              subtema: subtema,
              ordemSubtema: ordem);
      final lista = ordenarSubtemasResumo(
          [r('3', 'Zeta', null), r('2', 'Beta', 2), r('1', 'Alfa', 1)]);
      expect(lista.map((e) => e.id), ['1', '2', '3']);
    });

    test('busca sem acento', () {
      expect(normalizarTextoResumo('Direito Tributário'),
          'direito tributario');
    });

    test('Cornell e Feynman leem o conteudo jsonb real', () {
      final metodos = MetodologiasResumo.deLinhas([
        {
          'metodo': 'cornell',
          'conteudo': {
            'palavras_chave': ['posse', 'propriedade'],
            'perguntas': [
              {'pergunta': 'O que e posse?', 'resposta': 'Exercicio de fato.'},
              'Pergunta solta?',
            ],
            'anotacoes': [
              {'topico': 'Conceito', 'conteudo': 'Texto da anotacao.'}
            ],
            'resumo_geral': 'Sintese final.',
          },
        },
        {
          'metodo': 'feynman',
          'conteudo': {
            'conceito': 'Posse',
            'explicacao_simples': 'Segurar a coisa como dono.',
            'lacunas': [
              {'ponto': 'Detencao', 'explicacao': 'Nao e posse.'}
            ],
            'analogias': [
              {'analogia': 'Chave emprestada', 'relacao': 'Uso sem dono.'}
            ],
            'revisao_final': 'Revise amanha.',
          },
        },
      ]);
      expect(metodos.cornell!.palavrasChave, ['posse', 'propriedade']);
      expect(metodos.cornell!.perguntas.length, 2);
      expect(metodos.cornell!.resumoGeral, 'Sintese final.');
      expect(metodos.feynman!.lacunas.single.titulo, 'Detencao');
      expect(metodos.feynman!.revisaoFinal, 'Revise amanha.');
    });

    test('metodologia vazia nao vira conteudo inventado', () {
      final metodos = MetodologiasResumo.deLinhas([
        {'metodo': 'cornell', 'conteudo': <String, dynamic>{}},
      ]);
      expect(metodos.cornell, isNull);
      expect(metodos.feynman, isNull);
    });
  });

  testWidgets('feed desktop azul: painel, dias, grade, posts e folha',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(1366, 1700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final hoje = DateTime.now();
    final diasPedidos = <String>[];

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: TelaFeedDesktop(
          carregarDias: () async => agruparDiasFeedDesktop([hoje, hoje]),
          carregarNoticias: (dia) async {
            diasPedidos.add(dia);
            return [
              _noticia('1', 'STF decide tema de repercussao geral', hoje),
              _noticia('2', 'STJ fixa tese sobre contratos', hoje),
            ];
          },
          carregarConteudo: (n) async => 'Texto completo da noticia.',
          carregarPosts: () async => const [
            PostResumidoFeed(id: 'kant', titulo: 'Kant', totalSlides: 16),
          ],
        ),
      ),
    ));
    await _bombear(tester);

    expect(find.text('Feed Jurídico'), findsOneWidget);
    expect(find.text('EM TEMPO REAL'), findsOneWidget);
    expect(find.text('NOTÍCIAS JURÍDICAS'), findsOneWidget);
    expect(find.text('HOJE'), findsOneWidget);
    expect(find.text('2 notícias'), findsOneWidget);
    expect(find.text('STF decide tema de repercussao geral'), findsOneWidget);
    expect(find.text('NÃO LIDO'), findsNWidgets(2));
    expect(find.text('POSTS RESUMIDOS'), findsOneWidget);
    expect(find.text('Kant'), findsOneWidget);
    expect(diasPedidos.single, ymdFeed(hoje));

    await tester.tap(find.text('STF decide tema de repercussao geral'));
    await _bombear(tester);
    expect(find.textContaining('Texto completo da noticia.',
        findRichText: true), findsOneWidget);
    expect(find.text('Ler matéria original'), findsOneWidget);
    // LIDO na folha e no card atras, ja marcado como lido.
    expect(find.text('LIDO'), findsNWidgets(2));

    await tester.tap(find.byIcon(Icons.close));
    await _bombear(tester);
    expect(find.textContaining('Texto completo da noticia.',
        findRichText: true), findsNothing);

    await tester.tap(find.text('TODAS'));
    await _bombear(tester);
    expect(diasPedidos.last, '');
  });

  testWidgets('feed desktop sem posts na tabela nao mostra a secao',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(1366, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: TelaFeedDesktop(
          carregarDias: () async => const [],
          carregarNoticias: (dia) async => const [],
          carregarPosts: () async => const [],
        ),
      ),
    ));
    await _bombear(tester);
    expect(find.text('POSTS RESUMIDOS'), findsNothing);
    // Dia vigente sempre selecionado ao abrir (2026-12-21): sem
    // noticia nenhuma, o vazio e o do dia de hoje, nao o geral.
    expect(find.text('Nenhuma notícia neste dia.'), findsOneWidget);
  });

  testWidgets('resumos: area, tema, subtema e leitor Cornell e Feynman',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(1366, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    const resumo = ResumoJuridico(
      id: 'r1',
      area: 'Direito Civil',
      tema: 'Direitos Reais',
      subtema: 'Posse e propriedade',
      ordemSubtema: 1,
      markdown: '## Posse\n\nA **posse** e o exercicio de fato.',
      exemplos: 'Exemplo de posse direta.',
      termos: 'Detencao: nao e posse.',
    );

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: TelaResumosJuridicos(
          carregarAreas: () async => const [
            AreaResumo(area: 'Direito Civil', total: 3),
            AreaResumo(area: 'Direito Penal', total: 1),
          ],
          carregarTemas: (area) async => const [
            TemaResumo(tema: 'Direitos Reais', ordemTema: 1, total: 1),
          ],
          carregarSubtemas: (area, tema) async => const [resumo],
          carregarMetodologias: (id) async => MetodologiasResumo.deLinhas([
            {
              'metodo': 'cornell',
              'conteudo': {
                'palavras_chave': ['posse'],
                'perguntas': [
                  {'pergunta': 'O que e posse?', 'resposta': 'Fato.'}
                ],
                'anotacoes': [
                  {'topico': 'Conceito', 'conteudo': 'Anotacao real.'}
                ],
                'resumo_geral': 'Sintese.',
              },
            },
            {
              'metodo': 'feynman',
              'conteudo': {
                'conceito': 'Posse',
                'explicacao_simples': 'Segurar como dono.',
                'lacunas': <dynamic>[],
                'analogias': <dynamic>[],
              },
            },
          ]),
        ),
      ),
    ));
    await _bombear(tester);

    expect(find.text('Método'), findsOneWidget);
    // Painel do metodo padrao: Metodo Conceitual, regras 521 e 525.
    // Resumos em um so lugar, regras 644 e 645: o rotulo aparece
    // no painel e tambem no seletor de metodos.
    expect(find.text('Conceitual'), findsNWidgets(2));
    expect(find.text('Direito Civil'), findsWidgets);
    expect(find.text('3 tópicos'), findsOneWidget);

    // Busca filtra a area.
    await tester.enterText(find.byType(TextField).first, 'penal');
    await _bombear(tester);
    expect(find.text('Direito Civil'), findsNothing);
    expect(find.text('Direito Penal'), findsWidgets);
    await tester.enterText(find.byType(TextField).first, '');
    await _bombear(tester);

    await tester.tap(find.text('Direito Civil').first);
    await _bombear(tester);
    expect(find.text('Direitos Reais'), findsOneWidget);
    // Regras 644 e 645: subtitulo numerado do tema.
    expect(find.text('01 · 1 subtema'), findsOneWidget);

    await tester.tap(find.text('Direitos Reais'));
    await _bombear(tester);
    expect(find.text('Posse e propriedade'), findsOneWidget);

    await tester.tap(find.text('Posse e propriedade'));
    await _bombear(tester);
    // O metodo padrao virou Conceituais no seletor e as abas
    // internas do leitor sao Resumo, Exemplos e Termos.
    expect(find.text('Resumo'), findsOneWidget);
    expect(find.text('Exemplos'), findsOneWidget);
    expect(find.text('Termos'), findsOneWidget);
    expect(find.textContaining('exercicio de fato', findRichText: true),
        findsOneWidget);

    await tester.tap(find.text('Cornell'));
    await _bombear(tester);
    expect(find.text('PALAVRAS-CHAVE'), findsOneWidget);
    expect(find.text('O que e posse?'), findsOneWidget);
    expect(find.text('Anotacao real.'), findsOneWidget);

    await tester.tap(find.text('Feynman'));
    await _bombear(tester);
    expect(find.text('Explicação simples'), findsOneWidget);
    expect(find.text('Segurar como dono.'), findsOneWidget);
  });

  testWidgets('resumos: erro de rede sem cache e honesto', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(1024, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: TelaResumosJuridicos(
          carregarAreas: () async => throw StateError('sem rede'),
        ),
      ),
    ));
    await _bombear(tester);
    expect(find.text('Não foi possível carregar os resumos agora.'),
        findsOneWidget);
    expect(find.text('Tentar de novo'), findsOneWidget);
  });

  group('noticia markdown e botoes flutuantes, regra 281', () {
    test('normalizar mata quebra tripla e ponta vazia', () {
      final t = TextoNoticiaMarkdown.normalizar(
          '\n\nPrimeiro paragrafo.\n\n\n\n\nSegundo **importante**.\n\n');
      expect(t, 'Primeiro paragrafo.\n\nSegundo **importante**.');
      expect(t.contains('\n\n\n'), isFalse);
    });

    testWidgets('negrito da fonte e essencial renderizam sem asterisco',
        (tester) async {
      await tester.pumpWidget(const MaterialApp(
        home: Scaffold(
          body: TextoNoticiaMarkdown(
            texto:
                'O **edital novo** saiu.\n\n\n\nSao 120 vagas com salario de R\$ 8.500,00 e inscricoes ate 30/01/2027.',
          ),
        ),
      ));
      await tester.pump();
      expect(find.textContaining('**'), findsNothing);
      expect(find.textContaining('edital novo'), findsOneWidget);
      expect(find.textContaining('120 vagas'), findsOneWidget);
      expect(find.textContaining('30/01/2027'), findsOneWidget);
      // Sem negrito no texto principal, ordem de 2026-12-21: todo
      // trecho do corpo, inclusive **da fonte** e essencial, em w400.
      for (final rich in tester.widgetList<RichText>(find.byType(RichText))) {
        rich.text.visitChildren((span) {
          if (span is TextSpan && (span.text ?? '').trim().isNotEmpty) {
            expect(span.style?.fontWeight, FontWeight.w400,
                reason: 'trecho em negrito: ${span.text}');
          }
          return true;
        });
      }
    });

    test('link partido pela raspagem e reparado no normalizar', () {
      final t = TextoNoticiaMarkdown.normalizar(
          'O [Concurso PF](https://\nwww.grancursosonline.com.br/concurso/pf-policia-federal) pode ter novo edital.\n\n'
          'Veja **[edital](https://exemplo.com/edital "titulo")** e [site][1].\n\n'
          '[1]: https://exemplo.com/site');
      expect(
          t,
          contains(
              '[Concurso PF](https://www.grancursosonline.com.br/concurso/pf-policia-federal)'));
      expect(t, contains('[edital](https://exemplo.com/edital)'));
      expect(t, contains('[site](https://exemplo.com/site)'));
      expect(t, isNot(contains('https://\n')));
    });

    testWidgets('link da noticia renderiza clicavel sem markdown cru e sem negrito',
        (tester) async {
      await tester.pumpWidget(const MaterialApp(
        home: Scaffold(
          body: TextoNoticiaMarkdown(
            texto:
                'O [Concurso PF](https://\nwww.grancursosonline.com.br/concurso/pf-policia-federal) pode ter um novo edital em **2027**, com 756 novos agentes.',
          ),
        ),
      ));
      await tester.pump();
      expect(find.text('Concurso PF'), findsOneWidget);
      expect(find.textContaining('[Concurso PF]'), findsNothing);
      expect(find.textContaining('grancursosonline'), findsNothing);
      expect(find.textContaining('**'), findsNothing);
      final link = tester.widget<Text>(find.text('Concurso PF'));
      expect(link.style?.fontWeight, FontWeight.w400);
      expect(
          find.ancestor(
              of: find.text('Concurso PF'),
              matching: find.byType(GestureDetector)),
          findsOneWidget);
      for (final rich in tester.widgetList<RichText>(find.byType(RichText))) {
        rich.text.visitChildren((span) {
          if (span is TextSpan && (span.text ?? '').trim().isNotEmpty) {
            expect(span.style?.fontWeight, FontWeight.w400,
                reason: 'trecho em negrito: ${span.text}');
          }
          return true;
        });
      }
    });

    test('link sem rotulo do print vira Abrir link clicavel', () {
      final t = TextoNoticiaMarkdown.normalizar(
          'Confira a sentenca.\n\n[ ](https://s.migalhas.com.br/S/D04910)');
      expect(t, contains('[Abrir link](https://s.migalhas.com.br/S/D04910)'));
      expect(t, isNot(contains('[ ](')));
    });

    testWidgets('feed mobile abre com o dia vigente selecionado',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final agora = DateTime.now();
      final ontem = agora.subtract(const Duration(days: 1));
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: TelaFeed(
            carregar: () async => [
              _noticia('ontem', 'Noticia de ontem', ontem),
            ],
          ),
        ),
      ));
      await _bombear(tester);
      expect(find.text('HOJE'), findsOneWidget);
      expect(find.text(dataCompletaFeed(agora)), findsOneWidget);
      expect(find.text('Noticia de ontem'), findsNothing);
      expect(find.text('Nenhuma notícia nesta data'), findsOneWidget);
      await tester.tap(find.byKey(ValueKey('feed-dia-${ymdFeed(ontem)}')));
      await _bombear(tester);
      expect(find.text('Noticia de ontem'), findsOneWidget);
    });

    testWidgets('botao flutuante vermelho com icone branco e alvo 48',
        (tester) async {
      var tocou = 0;
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: BotaoFlutuanteNoticia(
            icone: Icons.arrow_upward,
            rotulo: 'Voltar ao topo da notícia',
            onTap: () => tocou++,
          ),
        ),
      ));
      final material = tester.widget<Material>(
          find.ancestor(of: find.byIcon(Icons.arrow_upward), matching: find.byType(Material)).first);
      expect(material.color, const Color(0xFFE61942));
      final icone = tester.widget<Icon>(find.byIcon(Icons.arrow_upward));
      expect(icone.color, Colors.white);
      expect(tester.getSize(find.byType(BotaoFlutuanteNoticia)),
          const Size(48, 48));
      await tester.tap(find.byType(BotaoFlutuanteNoticia));
      expect(tocou, 1);
    });
  });
}
