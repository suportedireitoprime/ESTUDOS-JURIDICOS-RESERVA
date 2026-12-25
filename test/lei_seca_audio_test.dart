import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:estudos_juridicos_flutter/inicio.dart'
    show SecaoAprendaDoSeuJeitoVacatio;
import 'package:estudos_juridicos_flutter/inicio_personagens.dart'
    show PersonagemLeiSeca2D;
import 'package:estudos_juridicos_flutter/lei_seca_audio.dart';
import 'package:shared_preferences/shared_preferences.dart';


// Regra 598: biblioteca quebrada em parts da mesma
// biblioteca. A trava le o arquivo principal mais as
// parts dele, senao procura no arquivo errado.
String _fonteBiblioteca(String caminho) {
  final principal = File(caminho).readAsStringSync();
  final pasta = caminho.substring(0, caminho.lastIndexOf('/') + 1);
  final partes = RegExp(r"^part '([^']+)';", multiLine: true)
      .allMatches(principal)
      .map((m) => File('$pasta${m.group(1)}').readAsStringSync());
  return [principal, ...partes].join('\n');
}

void main() {
  pilotoLeiSecaCpArt1();
  test('leis da lei seca em audio, mais cobradas primeiro', () {
    expect(leisLeiSecaAudioEstudos.map((l) => l.sigla).toList(), [
      'CF/88',
      'CP',
      'CPC',
      'CPP',
      'CC',
      'CLT',
      'CDC',
      'CTN',
      'EOAB',
      'ECA',
    ]);
  });

  testWidgets('tela de lei seca em audio lista as leis', (tester) async {
    SharedPreferences.setMockInitialValues({});
    // Painel alto empurra o Dia a Dia para fora dos 600 padrao
    // e a lista preguicosa nao monta: tela alta de celular.
    tester.view.physicalSize = const Size(412, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: TelaLeiSecaAudioEstudos()));
    await tester.pump();
    // Titulo do painel em duas linhas: Lei Seca / em áudio.
    expect(find.text('Lei Seca'), findsOneWidget);
    expect(find.text('em áudio'), findsOneWidget);
    // Principais codigos igual ao Dia a Dia do Vade Mecum e
    // depois as categorias do Explorar Catalogo, ordem de
    // Wesley em 2026-12-23.
    expect(find.text('DIA A DIA'), findsOneWidget);
    expect(find.text('CF/88'), findsWidgets);
    expect(find.text('EXPLORAR CATÁLOGO'), findsOneWidget);
    expect(find.text('Constituições'), findsNothing);
    expect(find.text('Súmulas'), findsNothing);
    // Atalho abre folha de baixo para cima com o conteudo.
    // Folha espera favoritos e conta: relogio real intercalado
    // com quadro, sem pumpAndSettle preso em animacao viva.
    await tester.tap(find.text('Desempenho'));
    for (var i = 0;
        i < 100 &&
            find
                .byKey(
                  const Key('tela-atalho-aprenda-audio-lei-seca-desempenho'),
                )
                .evaluate()
                .isEmpty;
        i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pump(const Duration(milliseconds: 500));
    expect(
      find.byKey(const Key('tela-atalho-aprenda-audio-lei-seca-desempenho')),
      findsOneWidget,
    );
    expect(find.textContaining('artigos com audioaula pronta'), findsOneWidget);
    await tester.tap(
      find.byKey(const Key('voltar-tela-atalho-lei-seca-desempenho')),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(tester.takeException(), isNull);
  });

  testWidgets('card Lei Seca no Aprenda em audio abre a rota', (tester) async {
    tester.view.physicalSize = const Size(1366, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var abriu = false;
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: child!,
        ),
        routes: {
          '/lei-seca-audio': (_) {
            abriu = true;
            return const Scaffold(body: Text('Tela Lei Seca'));
          },
        },
        home: Scaffold(
          body: SecaoAprendaDoSeuJeitoVacatio(
            onAudioaulas: (_) {},
            onResumos: (_) {},
            onBiblioteca: (_) {},
            onAulasInterativas: (_) {},
          ),
        ),
      ),
    );
    await tester.pump();
    // Carrossel infinito: a copia base pode nao ser a visivel.
    // Vale qualquer copia, tocando a que esta dentro da tela.
    Finder cardsLeiSeca() => find.byWidgetPredicate((w) {
      final chave = w.key;
      return chave is ValueKey<String> &&
          (chave.value == 'inicio-lei-seca' ||
              chave.value.startsWith('inicio-lei-seca-copia-'));
    });
    Finder? copiaVisivel() {
      for (final elemento in cardsLeiSeca().evaluate()) {
        final chave = (elemento.widget.key! as ValueKey<String>).value;
        final retangulo = tester.getRect(find.byKey(Key(chave)));
        if (retangulo.center.dx > 0 &&
            retangulo.center.dx < 1366 &&
            retangulo.center.dy > 0 &&
            retangulo.center.dy < 900) {
          return find.byKey(Key(chave));
        }
      }
      return null;
    }

    for (var i = 0; i < 12 && copiaVisivel() == null; i++) {
      await tester.drag(find.byType(Scrollable).first, const Offset(-220, 0));
      await tester.pump(const Duration(milliseconds: 300));
    }
    expect(cardsLeiSeca(), findsWidgets);
    expect(find.byType(PersonagemLeiSeca2D), findsWidgets);
    expect(copiaVisivel(), isNotNull);
    await tester.tap(copiaVisivel()!);
    await tester.pumpAndSettle();
    expect(abriu, isTrue);
    expect(find.text('Tela Lei Seca'), findsOneWidget);
  });

  test('animacao da lei seca sem brilho nem faisca e asset da landing', () {
    final personagens = File('lib/inicio_personagens.dart').readAsStringSync();
    expect(personagens, contains('class PersonagemLeiSeca2D'));
    expect(personagens, contains('Livro da lei aberto'));
    final inicio = File('lib/inicio.dart').readAsStringSync();
    expect(inicio, contains("titulo: 'Lei Seca'"));
    expect(inicio, contains("'/lei-seca-audio'"));
    expect(
      File('assets/images/landing/landing-biblioteca.webp').existsSync(),
      isTrue,
    );
  });

  test('lista da lei seca so artigos na ordem, sem titulo no meio', () {
    final artigos = artigosLeiSecaAudioDeLinhas([
      {'numero': '1', 'epigrafe': 'Decreto', 'texto': 'Art. 1 Decreto.'},
      {'numero': 'TITULO I', 'epigrafe': '', 'texto': 'TITULO I\nDa lei'},
      {'numero': '2', 'epigrafe': '', 'texto': 'Art. 2 Segundo.'},
      {'numero': '1', 'epigrafe': 'Primeiro', 'texto': 'Art. 1 Primeiro.'},
      {'numero': 'CAPITULO II', 'epigrafe': '', 'texto': 'CAPITULO II'},
      {'numero': '2', 'epigrafe': '', 'texto': 'Art. 2-A Com letra.'},
      {'numero': '4', 'epigrafe': '', 'texto': 'Art. 4 Quarto.'},
      {'numero': '3', 'epigrafe': '', 'texto': 'Art. 3 Terceiro.'},
    ]);
    expect(artigos.map((a) => a.rotulo).toList(), [
      'Art. 1',
      'Art. 2',
      'Art. 2-A',
      'Art. 3',
      'Art. 4',
    ]);
    expect(artigos.first.texto, 'Art. 1 Primeiro.');
  });
}

void pilotoLeiSecaCpArt1() {
  test('piloto lei seca cp artigo 1, player completo sem metodo na fala', () {
    final piloto = File('lib/lei_seca_piloto_cp1.dart').readAsStringSync();
    final tela = File('lib/lei_seca_audio.dart').readAsStringSync();
    final player = File('lib/player_transcricao.dart').readAsStringSync();
    expect(piloto, contains('audioaulas/lei-seca/cp-artigo-1-droll-barge.mp3'));
    expect(piloto, contains('estudoLeiSecaCpArt1'));
    expect(piloto.toLowerCase(), isNot(contains('feynman')));
    expect(piloto.toLowerCase(), isNot(contains('ágora')));
    expect(tela, contains('audiosLeiSecaCp1a5'));
    expect(tela, contains("fonteTitulo: 'Artigo'"));
    expect(tela, contains('fonteEhArtigo: true'));
    expect(player, contains('linhasArtigoVacatio'));
    // Regra 604: folha branca proibida na tela, o
    // Cornell do player usa a superficie escura padrao.
    expect(player, isNot(contains('folhaBranca')));
    expect(player, contains('corSuperficieLista'));
    // CP 1 a 5 com sete abas e Formula no Vade Mecum no
    // lugar de Pegadinhas, ordem de Mason em 2026-12-23.
    final cp1a5 = File('lib/lei_seca_cp1a5.dart').readAsStringSync();
    for (var n = 2; n <= 5; n++) {
      expect(cp1a5, contains('cp-artigo-$n-droll-barge.mp3'));
    }
    expect(cp1a5.toLowerCase(), isNot(contains('ágora')));
    expect(player, contains("'Exemplo prático'"));
    expect(player, contains('player-aba-exemplo-pratico'));
    final artigoAberto =
        File('lib/tela_artigo_aberto.dart').readAsStringSync();
    expect(artigoAberto, contains('_formulaNoLugarPegadinhas'));
    expect(
      File('lib/tela_todas_funcoes.dart').readAsStringSync(),
      contains('formula-vade-mecum-cp1a5'),
    );
    final formula = File('lib/formula_cp1a5.dart').readAsStringSync();
    expect(formula, contains('formulasVadeMecumCp1a5'));
    // Ideia central da Lei Seca reaproveitada do Vade Mecum,
    // correcao de Mason em 2026-12-23: titulo, frase e
    // complemento iguais a artigo_estudo_conteudo CP 1 a 5,
    // sem o texto antigo do player.
    for (final trecho in [
      'Sem lei anterior, não há crime nem pena',
      'Ninguém pode ser punido por conduta que nenhuma lei anterior',
      'princípio da legalidade, na face da anterioridade',
      'Lei nova que favorece volta no tempo',
      'lei mais favorável se aplica aos fatos anteriores',
      'Lei temporária ou excepcional continua valendo',
      'É a ultratividade',
      'O crime se considera praticado no momento da ação ou omissão',
      'É a teoria da atividade',
      'Crime no território brasileiro se julga pela lei brasileira',
      'É a territorialidade como regra',
    ]) {
      expect('$piloto$cp1a5', contains(trecho), reason: trecho);
    }
    // Frase antiga fora da Ideia Central. A transcricao e o
    // roteiro narrado do art. 2 mantem a fala do audio gravado,
    // entao a trava vale so nos campos ideiaTitulo e
    // ideiaComplemento, nunca no arquivo inteiro.
    final ideiaCentral = '$piloto$cp1a5'
        .split('\n')
        .where(
          (linha) =>
              linha.contains('ideiaTitulo:') ||
              linha.contains('ideiaComplemento:'),
        )
        .join('\n');
    for (final antigo in [
      'Primeiro a lei avisa, depois ela pode punir',
      'Lei nova que ajuda a pessoa volta no tempo',
      'Tem lei que já nasce para acabar',
      'O crime é contado no dia em que a pessoa agiu',
      'Vale a lei do lugar do crime',
    ]) {
      expect(ideiaCentral, isNot(contains(antigo)), reason: antigo);
    }
    expect(player, contains('ideiaTitulo'));
    expect(player, contains('ideiaComplemento'));
    expect(player, contains("'IDEIA CENTRAL'"));
  });

  test('lei seca principais categorias e folha atalhos aprenda audio', () {
    expect(slugsPrincipaisLeiSecaAudio, [
      'cf88',
      'cpc',
      'cc',
      'clt',
      'cp',
      'cpp',
      'ctn',
      'cdc',
    ]);
    expect(categoriasLeiSecaAudioEstudos.length, 10);
    final lei = leiLeiSecaAudioDeLinha({
      'slug': 'lei-lep',
      'nome': 'Lei de Execução Penal',
      'categoria': 'lei',
      'ementa': 'Institui a Lei de Execução Penal.',
      'total_artigos': 204,
    })!;
    expect(lei.categoria, 'Leis Penais');
    expect(lei.totalArtigos, 204);
    expect(lei.artigosComAudio, 0);
    final design = File('lib/design_vacatio.dart').readAsStringSync();
    expect(design, contains('DraggableScrollableSheet'));
    expect(design, contains('abrirFolhaAtalhoAprendaAudioEstudos'));
    for (final arquivo in [
      'lib/lei_seca_audio.dart',
      'lib/sumulas_audio.dart',
      'lib/questoes_comentadas_audio.dart',
      'lib/direito_desenhado_admin.dart',
      'lib/audiobooks_telas.dart',
    ]) {
      final fonte = File(arquivo).readAsStringSync();
      // Atalho abre tela dedicada propria de cada funcao,
      // com os itens da folha de atalho do Aprenda em audio.
      expect(fonte, contains('_abrirAtalho'), reason: arquivo);
      expect(
        fonte.contains('ItemFolhaAtalhoAprendaAudio') ||
            fonte.contains('_ItemAtalhoAudiobooks'),
        isTrue,
        reason: arquivo,
      );
      expect(fonte, contains("'desempenho'"), reason: arquivo);
      expect(fonte, contains("'favoritos'"), reason: arquivo);
      expect(fonte, contains("'recentes'"), reason: arquivo);
      expect(fonte, contains("'alta'"), reason: arquivo);
    }
    final leiSeca = File('lib/lei_seca_audio.dart').readAsStringSync();
    expect(leiSeca, contains('GradeDiaADia'));
    expect(leiSeca, contains('ExplorarCatalogoVacatio'));
    expect(leiSeca, contains('buscarCatalogoLeisRemoto'));
  });

  test('pilotos lei seca codigos artigos 1 a 3 e cp 429 vem do banco', () {
    // Ordem Wesley 2026-12-23: audioaula dos primeiros 3
    // artigos de cada codigo e, pela regra 475, todos os
    // 429 artigos do CP, audio no R2 e estudo nas colunas
    // audio_* do banco.
    expect(artigosComAudioLeiSecaCodigos.length, 23);
    expect(artigosComAudioLeiSecaCodigos['cp'], 429);
    final cp = leiLeiSecaAudioDeLinha({
      'slug': 'cp',
      'nome': 'Código Penal',
      'tipo': 'codigo',
      'total_artigos': 429,
    })!;
    expect(cp.totalArtigos, 429);
    expect(cp.artigosComAudio, 429);
    for (final slug in [
      'cf',
      'cc',
      'cpc',
      'cpp',
      'clt',
      'cdc',
      'ctn',
      'ctb',
      'ce',
      'ca',
      'cba',
      'cbt',
      'ccom',
      'cdm',
      'cpm',
      'cppm',
      'cflorestal',
      'ccaca',
      'cpesca',
      'cpi',
      'cdus',
    ]) {
      expect(artigosComAudioLeiSecaCodigos[slug], 3, reason: slug);
      final lei = leiLeiSecaAudioDeLinha({
        'slug': slug,
        'nome': 'Código $slug',
        'tipo': 'codigo',
        'total_artigos': 10,
      })!;
      expect(lei.artigosComAudio, 3, reason: slug);
    }
    final artigos = artigosLeiSecaAudioDeLinhas([
      {
        'numero': '1',
        'epigrafe': '',
        'texto': 'Art. 1 Primeiro.',
        'audio_url': 'https://exemplo/cc-artigo-1-droll-barge.mp3',
        'audio_roteiro': 'Abertura. Gancho.',
        'audio_ideia_titulo': 'Titulo',
        'audio_ideia_central': 'Ideia do artigo.',
        'audio_ideia_complemento': 'Complemento.',
        'audio_transcricao': {
          'frases': [
            {
              'paragrafo': 0,
              'inicio': 0,
              'fim': 2,
              'formato': 'titulo',
              'texto': 'Abertura.',
            },
          ],
          'tabela': {
            'titulo': 'Comparando',
            'cabecalho': ['', 'A', 'B'],
            'linhas': [
              ['X', '1', '2'],
            ],
            'paragrafo': 8,
          },
        },
        'audio_resumo_cornell': {
          'perguntas': ['P1'],
          'anotacoes': ['R1'],
          'sintese': 'Sintese.',
        },
        'audio_formula': {
          'frase': 'A + B = C',
          'explicacao': 'Explica.',
          'passos': ['Passo 1'],
        },
        'audio_termos': [
          {'termo': 'Termo', 'explicacao': 'Explicacao.'},
        ],
        'audio_exemplo': {'titulo': 'Caso', 'texto': 'Exemplo.'},
      },
      {'numero': '2', 'epigrafe': '', 'texto': 'Art. 2 Segundo.'},
    ]);
    expect(artigos.first.temAudio, isTrue);
    expect(artigos.first.transcricao.single.texto, 'Abertura.');
    expect(artigos.first.tabelas[8]?.titulo, 'Comparando');
    expect(artigos.first.estudo?.ideiaCentral, 'Ideia do artigo.');
    expect(artigos.first.estudo?.exemploTexto, 'Exemplo.');
    expect(artigos.last.temAudio, isFalse);
    final tela = File('lib/lei_seca_audio.dart').readAsStringSync();
    expect(tela, contains('item.temAudio'));
    expect(tela, contains('lei-seca-audio-ouvir-'));
    final remoto = File('lib/conteudo_remoto.dart').readAsStringSync();
    expect(remoto, contains("'audio_url'"));
    expect(remoto, contains("'audio_transcricao'"));
  });

  test('lei seca igual pilulas e na conta, regra 462', () {
    final leiSeca = File('lib/lei_seca_audio.dart').readAsStringSync();
    final design = File('lib/design_vacatio.dart').readAsStringSync();
    final conta = File('lib/lei_seca_conta.dart').readAsStringSync();
    expect(leiSeca, contains('PainelAprendaAudioEstudos'));
    expect(leiSeca, contains("chave: 'lei-seca-audio'"));
    expect(leiSeca, contains('GradeDiaADia'));
    expect(leiSeca, contains('ExplorarCatalogoVacatio'));
    expect(leiSeca, contains('_abrirAtalhoLeiSeca'));
    expect(leiSeca, contains('_abrirTelaAtalhoAprendaAudio'));
    expect(leiSeca, contains('carregarLeiSecaConta'));
    expect(leiSeca, contains('registrarPlayLeiSecaConta'));
    expect(leiSeca, contains('gravarFavoritoLeiSecaConta'));
    expect(leiSeca, isNot(contains('Os principais códigos, os mais cobrados')));
    expect(conta, contains('lei_seca_audio_progresso'));
    expect(conta, contains('lei_seca_audio_em_alta'));
    expect(conta, contains('lei_seca_audio_registrar_play'));
    expect(design, contains('BrilhoAmbiente(prata: true, compacto: true)'));
    final painel = design.substring(
      design.indexOf('class PainelAprendaAudioEstudos'),
      design.indexOf('class BuscaVacatio'),
    );
    expect(painel, isNot(contains('alturaMaximaIcones: 42')));
  });

  test('lei seca igual pilulas e na conta, regra 462', () {
    final leiSeca = File('lib/lei_seca_audio.dart').readAsStringSync();
    final design = File('lib/design_vacatio.dart').readAsStringSync();
    final conta = File('lib/lei_seca_conta.dart').readAsStringSync();
    expect(leiSeca, contains('PainelAprendaAudioEstudos'));
    expect(leiSeca, contains("chave: 'lei-seca-audio'"));
    expect(leiSeca, contains('GradeDiaADia'));
    expect(leiSeca, contains('ExplorarCatalogoVacatio'));
    expect(leiSeca, contains('_abrirAtalhoLeiSeca'));
    expect(leiSeca, contains('_abrirTelaAtalhoAprendaAudio'));
    expect(leiSeca, contains('carregarLeiSecaConta'));
    expect(leiSeca, contains('registrarPlayLeiSecaConta'));
    expect(leiSeca, contains('gravarFavoritoLeiSecaConta'));
    expect(leiSeca, isNot(contains('Os principais códigos, os mais cobrados')));
    expect(conta, contains('lei_seca_audio_progresso'));
    expect(conta, contains('lei_seca_audio_em_alta'));
    expect(conta, contains('lei_seca_audio_registrar_play'));
    expect(design, contains('BrilhoAmbiente(prata: true, compacto: true)'));
    final painel = design.substring(
        design.indexOf('class PainelAprendaAudioEstudos'),
        design.indexOf('class BuscaVacatio'));
    expect(painel, isNot(contains('alturaMaximaIcones: 42')));
  });

  test('regra 465 catalogo audio folha progresso e buscas proprias', () {
    expect(categoriasLeiSecaAudioEstudos, isNot(contains('Constituições')));
    expect(categoriasLeiSecaAudioEstudos, isNot(contains('Súmulas')));
    expect(
      itensCatalogoLeiSecaAudioEstudos.map((e) => e.nome),
      isNot(contains('Constituições')),
    );
    final cf = leiLeiSecaAudioDeLinha({
      'slug': 'cf',
      'nome': 'Constituição Federal',
      'categoria': 'codigo',
      'total_artigos': 434,
    })!;
    expect(cf.slug, 'cf');
    expect(cf.sigla, 'CF/88');
    expect(cf.categoria, 'Códigos');
    expect(
      leiLeiSecaAudioDeLinha({
        'slug': 'constituicao-1824',
        'nome': 'Constituição de 1824',
        'categoria': 'constituicao',
      }),
      isNull,
    );
    expect(
      categoriaLeiSecaAudioDeLinha({
        'slug': 'estatuto-oab',
        'nome': 'Estatuto da OAB',
        'categoria': 'oab',
      }),
      'OAB',
    );
    expect(
      categoriaLeiSecaAudioDeLinha({
        'slug': 'estatuto-eca',
        'nome': 'Estatuto da Criança e do Adolescente',
        'categoria': 'estatuto',
      }),
      'Estatutos',
    );
    final leiSeca = File('lib/lei_seca_audio.dart').readAsStringSync();
    for (final trecho in [
      'DraggableScrollableSheet',
      'folha-artigos-lei-seca-',
      'progresso-folha-lei-seca-',
      "'Todos'",
      "'Concluídos'",
      "'Favoritos'",
      'Buscar artigo em',
      'tocarArtigoLeiSeca',
      'buscarArtigosLeiSecaAudio',
    ]) {
      expect(leiSeca, contains(trecho), reason: trecho);
    }
    final conta = File('lib/lei_seca_conta.dart').readAsStringSync();
    expect(conta, contains('lei_seca_audio_registrar_progresso'));
    expect(conta, contains('carregarProgressoLeiSecaConta'));
    final pilulas = _fonteBiblioteca('lib/pilulas.dart');
    expect(pilulas, isNot(contains("ItemCatalogoVacatio(\n      'Constituições'")));
    expect(pilulas, contains("'cf88',\n  'cp'"));
    expect(pilulas, contains('Pílulas prontas, toque para ouvir'));
    final materias = File('lib/audioaulas.dart').readAsStringSync();
    expect(materias, contains('_aoBuscarMaterias'));
    expect(materias, isNot(contains("key: const Key('aba-audio-pesquisar'),\n                      readOnly: true")));
    final sumulas = File('lib/sumulas_audio.dart').readAsStringSync();
    expect(sumulas, contains("titulo: 'Súmulas com áudio'"));
    expect(sumulas, contains("subtitulo: 'Toque para ouvir'"));
    expect(sumulas, contains('_tocarDireto'));
    final audiobooks = File('lib/audiobooks_telas.dart').readAsStringSync();
    expect(audiobooks, contains('Capítulos, toque para ouvir'));
    expect(audiobooks, contains('_capitulosBusca'));
    final questoes =
        File('lib/questoes_comentadas_audio.dart').readAsStringSync();
    expect(questoes, contains('Questões encontradas'));
  });

  test('regra 466 lei seca sem direito desenhado na folha do artigo', () {
    final leiSeca = File('lib/lei_seca_audio.dart').readAsStringSync();
    expect(leiSeca, isNot(contains('Direito Desenhado, assistir na lousa')));
    expect(leiSeca, isNot(contains('TelaDireitoDesenhadoArtigo')));
    expect(leiSeca, isNot(contains('direito_desenhado_artigo')));
    final admin = File('lib/admin_funcoes.dart').readAsStringSync();
    expect(admin, contains("'/admin-direito-desenhado'"));
    expect(File('lib/direito_desenhado_admin.dart').existsSync(), isTrue);
  });

  test('regra 475 lei seca cp todos artigos sem citar abertura', () {
    final leiSeca = File('lib/lei_seca_audio.dart').readAsStringSync();
    expect(leiSeca, contains("'cp': 429"));
    expect(leiSeca, contains('artigosComAudio: 429'));
    final regras = File('AGENTS.md').readAsStringSync();
    expect(regras, contains('475. Lei Seca CP todos os artigos'));
    expect(regras, contains('429 de 429'));
  });
}
