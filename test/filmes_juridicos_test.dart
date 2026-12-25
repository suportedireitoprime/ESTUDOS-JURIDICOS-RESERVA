import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:estudos_juridicos_flutter/filmes_juridicos.dart';

void main() {
  testWidgets('Filmes abre com painel padrao, capas reais e sem contadores',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const MaterialApp(home: TelaFilmesJuridicos()));
    await tester.pump();

    expect(find.byKey(const Key('filmes-painel-padrao-inicio')),
        findsOneWidget);
    expect(find.byKey(const Key('filmes-busca-padrao-inicio')),
        findsOneWidget);
    expect(find.byKey(const Key('filmes-painel-imagem-real')), findsOneWidget);
    expect(find.text('Filmes'), findsWidgets);
    expect(find.text('Jurídicos'), findsOneWidget);
    expect(find.text('Descobrir'), findsOneWidget);
    expect(find.text('Quero ver'), findsOneWidget);
    expect(find.text('Assistindo'), findsOneWidget);
    expect(find.text('Já vi'), findsOneWidget);
    expect(find.text('Favoritos'), findsOneWidget);
    expect(find.textContaining('0 quero ver'), findsNothing);
    expect(find.textContaining('0 assistindo'), findsNothing);
    expect(find.textContaining('0 já vi'), findsNothing);
    expect(find.textContaining('0 favoritos'), findsNothing);
    expect(find.textContaining('Fonte:'), findsNothing);
    expect(find.textContaining('reserva curada'), findsNothing);
    expect(find.byKey(const Key('filmes-poster-reserva-12-homens')),
        findsWidgets);
    expect(find.text('12 Homens e uma Sentença'), findsWidgets);
  });

  testWidgets('obra inicial abre detalhe com assistindo e ja vi',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const MaterialApp(
        home: TelaFilmesJuridicos(obraIdInicial: 'reserva-questao-honra')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Questão de Honra'), findsWidgets);
    expect(find.text('Assistindo'), findsWidgets);
    expect(find.text('Já vi'), findsWidgets);
  });

  test('reserva tem poster real e banco sem capa recebe a capa da reserva',
      () {
    expect(reservaFilmesJuridicos, hasLength(18));
    expect(
        reservaFilmesJuridicos.every((obra) =>
            obra.poster.startsWith('https://image.tmdb.org/t/p/w500/') &&
            obra.backdrop.startsWith('https://image.tmdb.org/t/p/w780/')),
        isTrue);

    final mesclado = mesclarCatalogoFilmesJuridicos(const [
      ObraFilme(id: 'banco-1', tipo: 'movie', titulo: 'Questão de Honra'),
      ObraFilme(
          id: 'banco-2',
          tipo: 'movie',
          titulo: 'Obra do banco',
          poster: '/poster-real.jpg',
          backdrop: '/fundo-real.jpg'),
    ]);
    final questao =
        mesclado.singleWhere((obra) => obra.titulo == 'Questão de Honra');
    expect(questao.id, 'banco-1');
    expect(questao.poster, contains('image.tmdb.org/t/p/w500/'));
    expect(normalizarImagemFilme('/poster-real.jpg'),
        'https://image.tmdb.org/t/p/w342/poster-real.jpg');
    expect(
        urlPosterFilmeInstantanea(
            'https://image.tmdb.org/t/p/w500/poster-real.jpg'),
        'https://image.tmdb.org/t/p/w342/poster-real.jpg');
    expect(
        urlPosterFilmeInstantanea(
            'https://image.tmdb.org/t/p/original/poster-real.jpg'),
        'https://image.tmdb.org/t/p/w342/poster-real.jpg');
    expect(urlPosterFilmeInstantanea('https://exemplo.com/capa.jpg'),
        'https://exemplo.com/capa.jpg');
    expect(larguraCachePosterFilmeJuridico, 342);
    expect(quantidadePrecacheCapasFilmeJuridico, 24);
    expect(lotePrecacheCapasFilmeJuridico, 6);
    expect(
        normalizarImagemFilme(
            'https://image.tmdb.org/t/p/w780//image.tmdb.org/t/p/w780/fundo.jpg',
            backdrop: true),
        'https://image.tmdb.org/t/p/w780/fundo.jpg');
  });

  test('todas as capas da Tematica estao embutidas na build', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    expect(capasFilmeEmbutidas, hasLength(reservaFilmesJuridicos.length));
    for (final obra in reservaFilmesJuridicos) {
      final asset = assetCapaFilmeEmbutida(obra.poster);
      expect(asset, isNotNull, reason: obra.titulo);
      expect(assetCapaFilmeEmbutida(obra.backdrop), asset,
          reason: obra.titulo);
      final dados = await rootBundle.load(asset!);
      expect(dados.lengthInBytes, greaterThan(10000), reason: obra.titulo);
      final provider = providerCapaFilmeJuridico(obra.poster);
      expect(provider, isA<ResizeImage>());
      expect((provider as ResizeImage).imageProvider, isA<AssetImage>(),
          reason: obra.titulo);
    }
    // Obra nova do banco, sem capa na build, continua pela rede.
    final nova = providerCapaFilmeJuridico(
        'https://image.tmdb.org/t/p/w500/obra-nova.jpg');
    expect((nova as ResizeImage).imageProvider, isA<NetworkImage>());
  });

  test('marca guarda status progresso episodio e nota', () {
    const marca = MarcaFilme(
        status: StatusFilme.assistindo,
        progresso: 0.5,
        temporada: 2,
        episodio: 7,
        minhaNota: 5);
    final volta = MarcaFilme.fromJson(marca.toJson());
    expect(volta.status, StatusFilme.assistindo);
    expect(volta.progresso, 0.5);
    expect(volta.temporada, 2);
    expect(volta.episodio, 7);
    expect(volta.minhaNota, 5);
    expect(mesclarCatalogoFilmesJuridicos(const []).length,
        reservaFilmesJuridicos.length);
  });

  test('onde assistir guarda servico tipo logo link e cache completo', () {
    final obra = ObraFilme.fromJson({
      'id': 'obra-streaming',
      'tipo': 'movie',
      'titulo': 'Questão de Honra',
      'elenco': [
        {'nome': 'Tom Cruise', 'personagem': 'Kaffee'}
      ],
      'onde_assistir_url': 'https://br.justwatch.com/br/filme/exemplo',
      'providers_atualizado_em': '2026-12-18T12:00:00Z',
      'providers': {
        'rent': [
          {'nome': 'Apple TV', 'logo_path': '/apple.jpg'}
        ],
        'flatrate': [
          {
            'provider_name': 'Netflix',
            'logo_path': '/netflix.jpg',
            'url': 'https://www.netflix.com/title/123'
          },
          {'nome': 'Globoplay'}
        ],
        'free': [
          {'nome': 'Mercado Play'}
        ],
      },
    });

    expect(obra.providers.map((e) => e.nome),
        ['Globoplay', 'Netflix', 'Mercado Play', 'Apple TV']);
    expect(obra.providers.first.rotuloTipo, 'Incluído na assinatura');
    expect(obra.providers[2].rotuloTipo, 'Grátis');
    expect(obra.providers.last.rotuloTipo, 'Alugar');
    expect(obra.providers[1].logo, contains('image.tmdb.org/t/p/w185/'));
    expect(obra.providers[1].linkPara(obra.titulo),
        'https://www.netflix.com/title/123');
    expect(obra.providers.first.linkPara(obra.titulo),
        contains('globoplay.globo.com/busca'));
    expect(linkProcurarOndeAssistirFilme(obra.titulo),
        contains('br.justwatch.com/br/busca'));

    final volta = ObraFilme.fromJson(obra.toJson());
    expect(volta.elenco, ['Tom Cruise · Kaffee']);
    expect(volta.providers, hasLength(4));
    expect(volta.ondeAssistirUrl, obra.ondeAssistirUrl);
    expect(volta.providersAtualizadoEm, obra.providersAtualizadoEm);
  });

  testWidgets('detalhe sempre mostra onde assistir clicavel', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const MaterialApp(
        home: TelaFilmesJuridicos(obraIdInicial: 'reserva-questao-honra')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    for (var i = 0; i < 4 && find.text('Onde assistir').evaluate().isEmpty; i++) {
      await tester.drag(find.byType(ListView).last, const Offset(0, -700));
      await tester.pump();
    }
    expect(find.text('Onde assistir'), findsOneWidget);
    expect(find.text('Procurar onde assistir'), findsOneWidget);
    expect(
        find.byKey(const Key('filmes-onde-assistir-Procurar onde assistir')),
        findsOneWidget);
  });

  test('streaming e atores do Watchmode em campos json aparecem', () {
    final obra = ObraFilme.fromJson({
      'id': 'erin',
      'tipo': 'movie',
      'titulo': 'Erin Brockovich',
      'onde_assistir_json': [
        {
          'nome': 'Netflix',
          'tipo': 'assinatura',
          'logo_url': 'https://exemplo/logo.png',
          'url': 'https://www.netflix.com/title/1',
          'android_url': 'https://play.google.com/store/apps/details?id=com.netflix.mediaclient',
        }
      ],
      'elenco_json': [
        {
          'nome': 'Julia Roberts',
          'papel': 'Erin Brockovich',
          'foto_url': 'https://exemplo/julia.jpg',
        },
        {'nome': 'Diretor Exemplo', 'tipo': 'crew', 'papel': 'Director'},
      ],
      'watchmode_atualizado_em': '2026-12-19T12:00:00Z',
    });
    expect(obra.providers.single.nome, 'Netflix');
    expect(obra.providers.single.temLinkDireto, isTrue);
    expect(obra.elencoDetalhado.single.nome, 'Julia Roberts');
    expect(obra.elencoDetalhado.single.personagem, 'Erin Brockovich');
    expect(obra.elencoDetalhado.single.foto, contains('julia.jpg'));
    expect(obra.providersAtualizadoEm, contains('2026-12-19'));
    final volta = ObraFilme.fromJson(obra.toJson());
    expect(volta.providers.single.nome, 'Netflix');
    expect(volta.elencoDetalhado.single.nome, 'Julia Roberts');
  });

  test('descobrir separa carrosseis por categoria', () {
    final secoes = secoesCarrosselFilmesJuridicos(reservaFilmesJuridicos);
    final titulos = secoes.map((s) => s.$1).toList();
    expect(titulos.take(3), ['Em alta', 'Maiores notas', 'Criminal']);
    expect(titulos, contains('Advocacia'));
    expect(titulos, contains('Séries jurídicas'));
    expect(titulos, isNot(contains('Catálogo jurídico')));
    final maiores = secoes[1].$2;
    expect(maiores.first.nota,
        greaterThanOrEqualTo(maiores.last.nota));
  });

  testWidgets('capas do carrossel todas no mesmo tamanho', (tester) async {
    tester.view.physicalSize = const Size(390, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const MaterialApp(home: TelaFilmesJuridicos()));
    await tester.pump();
    expect(find.text('Em alta'), findsOneWidget);
    expect(find.text('Maiores notas'), findsOneWidget);
    expect(find.text('Criminal'), findsOneWidget);
    expect(find.text('Catálogo jurídico'), findsNothing);
    final capas = find.byWidgetPredicate((w) =>
        w.key is ValueKey<String> &&
        (w.key as ValueKey<String>).value.startsWith('filmes-capa-'));
    expect(capas, findsWidgets);
    for (var i = 0; i < 6; i++) {
      expect(tester.getSize(capas.at(i)),
          const Size(larguraCapaFilmeJuridico, alturaCapaFilmeJuridico));
    }
  });

  test('tematica completa beneficios temas trailer e detalhes api', () {
    expect(beneficiosTematicaJuridica, hasLength(18));
    expect(beneficiosTematicaJuridica.values.every((v) => v.$1.length > 150 && v.$2.length == 4 && v.$3.length == 4), isTrue);
    final obra = ObraFilme.fromJson({
      'id': 'x', 'tipo': 'tv', 'titulo': 'Suits', 'trailer_youtube_id': 'abc123XYZ',
      'beneficios_estudante': ['Negociar melhor'], 'temas_estudo': ['Contratos'],
      'diretor': 'Aaron Korsh', 'classificacao_indicativa': '14', 'temporadas': 9, 'episodios': 134,
      'detalhes_api_json': {'nota_critica': 74, 'redes': ['USA Network'], 'semelhantes': ['The Good Wife'], 'premios': ['Indicação']},
    });
    expect(obra.trailer, 'abc123XYZ');
    expect(obra.beneficios.single, contains('Negociar'));
    expect(obra.temasEstudo.single, 'Contratos');
    expect(obra.temporadas, 9);
    expect(obra.semelhantes.single, 'The Good Wife');
    final mesclada = mesclarCatalogoFilmesJuridicos(const [ObraFilme(id: 'b', tipo: 'movie', titulo: 'O Advogado do Diabo')]).first;
    expect(mesclada.porque.length, greaterThan(150));
    expect(mesclada.beneficios, hasLength(4));
  });

  test('sinopse em portugues e porque completo nas 18 obras', () {
    expect(sinopsesTematicaJuridica, hasLength(18));
    expect(porqueAssistirCompletoTematica, hasLength(18));
    expect(sinopsesTematicaJuridica.values.every((v) => v.length > 150), isTrue);
    expect(sinopsesTematicaJuridica.values.any((v) => v.contains('upcoming')), isFalse);
    expect(porqueAssistirCompletoTematica.values.every((v) => v.length > 400), isTrue);
    final erin = mesclarCatalogoFilmesJuridicos(const [
      ObraFilme(id: 'b', tipo: 'movie', titulo: 'Erin Brockovich', sinopse: 'A struggling mother of three'),
    ]).first;
    expect(erin.sinopse, contains('mãe de três filhos'));
    expect(erin.porque.length, greaterThan(400));
    expect(textoCompartilharFilme(erin), contains('Erin Brockovich'));
    expect(textoCompartilharFilme(erin), contains('\n\n'));
    expect(linkCompartilharFilme(erin), 'https://direitoprime.com.br/ir/filme/b');
  });

  testWidgets('porque assistir ver tudo abre folha e compartilhar existe', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const MaterialApp(
        home: TelaFilmesJuridicos(obraIdInicial: 'reserva-erin')));
    // A obra inicial abre o detalhe depois da leitura local e da
    // transicao de rota: espera o compartilhar nascer, com teto,
    // em vez de conferir num quadro fixo de 100 ms.
    for (var i = 0;
        i < 30 &&
            find.byKey(const Key('filmes-compartilhar')).evaluate().isEmpty;
        i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byKey(const Key('filmes-compartilhar')), findsOneWidget);
    for (var i = 0; i < 5 && find.byKey(const Key('filmes-porque-ver-tudo')).evaluate().isEmpty; i++) {
      await tester.drag(find.byType(ListView).last, const Offset(0, -600));
      await tester.pump();
    }
    expect(find.byKey(const Key('filmes-porque-ver-tudo')), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('filmes-porque-ver-tudo')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('filmes-porque-ver-tudo')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byKey(const Key('filmes-porque-folha')), findsOneWidget);
    expect(find.text('Por que um estudante de Direito deveria ver'), findsOneWidget);
  });

  testWidgets('regra 590 continue assistindo so na tela Assistindo',
      (tester) async {
    tester.view.physicalSize = const Size(390, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({
      'filmes_juridicos_marcas_v1':
          '{"reserva-questao-honra":{"s":"assistindo","p":0.5,"t":1,"e":1,"n":0}}',
    });
    await tester.pumpWidget(const MaterialApp(home: TelaFilmesJuridicos()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.textContaining('Continue assistindo'), findsNothing);
    expect(find.textContaining('Continuar assistindo'), findsNothing);
    for (final aba in ['descobrir', 'quero', 'assistindo', 'visto', 'favoritos']) {
      expect(find.byKey(Key('filmes-acao-$aba')), findsOneWidget);
    }
    await tester.ensureVisible(find.byKey(const Key('filmes-acao-assistindo')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('filmes-acao-assistindo')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byKey(const Key('filmes-atalho-tela-assistindo')),
        findsOneWidget);
    expect(find.byKey(const Key('filmes-atalho-busca-assistindo')),
        findsOneWidget);
    expect(find.textContaining('Continue assistindo'), findsOneWidget);
    expect(find.text('Questão de Honra'), findsWidgets);
    expect(find.text('1 obra'), findsOneWidget);
  });
}
