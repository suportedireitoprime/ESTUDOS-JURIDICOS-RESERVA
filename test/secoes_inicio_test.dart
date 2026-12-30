import 'dart:io';

import 'package:estudos_juridicos_flutter/design_vacatio.dart'
    show TituloSecaoVacatio;
import 'package:estudos_juridicos_flutter/secoes_inicio.dart';
import 'package:estudos_juridicos_flutter/ferramentas_carrossel.dart'
    show FerramentasCarrosselVacatio, tamanhoCardFerramentasEstudos;
import 'package:estudos_juridicos_flutter/inicio.dart'
    show SecaoAprendaDoSeuJeitoVacatio;
import 'package:estudos_juridicos_flutter/inicio_personagens.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Inicio sem Mergulhe e Fique por dentro, sem Continue',
      (tester) async {
    tester.view.physicalSize = const Size(412, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: child!,
        ),
        home: Scaffold(
          body: ListView(children: [
            SecoesInicioVacatio(
              abrirBiblioteca: (_) {},
              abrirAulas: (_) {},
            ),
          ]),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('Explorar'), findsNothing);
    // Hierarquia de uso diario, ordem de Mason em 2026-12-21:
    // Pratique e fixe, Aprenda em audio,
    // Para agora. Mergulhe e Fique por dentro fora, ja em Ferramentas.
    // Ferramentas entra entre Aprenda e Audiobooks pelo main,
    // ordem de Mason em 2026-12-23.
    final topoPratique = tester.getTopLeft(find.text('PRATIQUE E FIXE')).dy;
    final topoAprenda =
        tester.getTopLeft(find.text('APRENDA EM ÁUDIO')).dy;
    final topoAudiobooks =
        tester.getTopLeft(find.text('AUDIOBOOKS')).dy;
    // Titulos iguais ao de Ferramentas, ordem de Mason em
    // 2026-12-19: os cinco, com Audiobooks na frente desde
    // 2026-12-20, usam o TituloSecaoVacatio unico, BebasNeue
    // 22 em caixa alta com o risquinho vermelho do lado
    // esquerdo. Nenhum titulo de secao volta a Text solto.
    // Regra 680: Resumos em destaque e a quinta secao.
    expect(find.byType(TituloSecaoVacatio), findsNWidgets(5));
    for (final titulo in [
      'PRATIQUE E FIXE',
      'APRENDA EM ÁUDIO',
      'LIÇÕES DO DIA',
      'RESUMOS EM DESTAQUE',
      'AUDIOBOOKS',
    ]) {
      final texto = tester.widget<Text>(find.text(titulo));
      expect(texto.style?.fontFamily, 'BebasNeue', reason: titulo);
      expect(texto.style?.fontSize, 22, reason: titulo);
      expect(texto.style?.letterSpacing, 1.65, reason: titulo);
    }
    expect(find.text('CONTINUE ESTUDANDO'), findsNothing);
    expect(topoPratique, lessThan(topoAprenda));
    // Carrossel de Audiobooks depois de Ferramentas, ordem de
    // Mason em 2026-12-23: no bloco restante, antes do Para
    // agora. Uma secao e um carrossel so, sem duplicar o card
    // do Aprenda.
    final topoResumos = tester.getTopLeft(find.text('LIÇÕES DO DIA')).dy;
    expect(topoAprenda, lessThan(topoResumos));
    expect(topoResumos, lessThan(topoAudiobooks));
    expect(find.byKey(const Key('inicio-audiobooks-secao')),
        findsOneWidget);
    expect(
        find.byKey(const Key('inicio-audiobooks-carrossel-audiobooks')),
        findsOneWidget);
    // Card Audiobooks do Aprenda nasce no cache do carrossel
    // centralizado, fora da viewport: skipOffstage falso, igual
    // ao teste da secao de Audiobooks.
    expect(find.byKey(const Key('inicio-audiobooks'), skipOffstage: false),
        findsOneWidget);
    expect(find.text('MERGULHE NO DIREITO'), findsNothing);
    expect(find.text('FIQUE POR DENTRO'), findsNothing);
    expect(find.byKey(const Key('inicio-continue-recentes')), findsNothing);
    expect(find.byKey(const Key('inicio-pratique-carrossel')),
        findsOneWidget);
    // Formato e tamanho de Ferramentas, ordem de Mason em
    // 2026-12-21: Pratique usa a medida unica de Ferramentas,
    // 128 por 106 em 412, e Aprenda mantem o card grande.
    final cardPratique =
        tester.getRect(find.byKey(const Key('inicio-questoes')));
    final cardAprenda =
        tester.getRect(find.byKey(const Key('inicio-audioaulas')));
    final tamanhoFerramentas = tamanhoCardFerramentasEstudos(412);
    expect(cardPratique.width, tamanhoFerramentas.width);
    expect(cardPratique.height, tamanhoFerramentas.height);
    expect(cardPratique.width, 128);
    expect(cardPratique.height, 106);
    expect(cardAprenda.height,
        SecaoAprendaDoSeuJeitoVacatio.tamanhoCard(412).height);
    // Aprenda no tamanho antigo dos Resumos, ordem de
    // Wesley em 2026-12-23, regra 499: 160 por 184 no
    // celular e expansivo 172 por 192 em tela larga.
    expect(cardAprenda.width, 160);
    expect(SecaoAprendaDoSeuJeitoVacatio.tamanhoCard(412),
        const Size(160, 184));
    expect(SecaoAprendaDoSeuJeitoVacatio.tamanhoCard(1024),
        const Size(172, 192));
    expect(cardAprenda.width, greaterThan(cardPratique.width));
    expect(cardAprenda.height, 184);
    expect(
        tester
            .getSize(find.byKey(
                const Key('inicio-audioaulas-personagem')))
            .height,
        76);
    expect(
        tester
            .getSize(find.byKey(const Key('inicio-pratique-carrossel')))
            .height,
        tamanhoFerramentas.height + 40);
    // Infinito sem margem esquerda, ordem de Mason em
    // 2026-12-23: viewport dos tres carrosseis desta tela
    // sangra alem das duas bordas do harness sem padding,
    // igual sangra ate a borda fisica no Inicio real com
    // padding de 16. Nada de faixa preta na esquerda.
    for (final chave in [
      'inicio-pratique-carrossel',
      'inicio-aprenda-tres',
      'inicio-audiobooks-carrossel-audiobooks',
    ]) {
      final viewport = tester.getRect(find.byKey(Key(chave)));
      expect(viewport.left, lessThanOrEqualTo(0), reason: chave);
      expect(viewport.right, greaterThanOrEqualTo(412), reason: chave);
    }
    // Zoom central igual Ferramentas: card do meio maior. A base
    // do Pratique e 4 cards vezes 270, entao os visiveis na
    // abertura sao 1079, 1080 e 1081.
    final escalas = [
      for (var i = 1079; i < 1082; i++)
        tester
            .widget<Transform>(find.byKey(Key('carrossel-zoom-central-$i')))
            .transform
            .storage[0],
    ];
    expect(escalas, [1.0, 1.0, 1.0]); // reduzir movimento: sem zoom
    // Para agora saiu do Inicio, ordem de Wesley em 2026-12-23:
    // Professor na fileira de cima, Chat ja estava nela.
    expect(find.text('PARA AGORA'), findsNothing);
    expect(find.byKey(const Key('inicio-professor')), findsNothing);
    expect(find.byKey(const Key('inicio-chat-juridico')), findsNothing);
    expect(find.byKey(const Key('inicio-horus')), findsNothing);
    // Mergulhe e Fique por dentro fora do Inicio em 2026-12-21,
    // Filmes, Videoaulas, Dicionario, Blog e Noticias ja em
    // Ferramentas, sem duplicar.
    for (final chave in [
      'inicio-filmes-juridicos',
      'inicio-videoaulas',
      'inicio-dicionario',
      'inicio-blog',
      'inicio-feed',
    ]) {
      expect(find.byKey(Key(chave)), findsNothing, reason: chave);
    }
    // Mapas Mentais, Biblioteca e Aulas Interativas sairam do
    // Mergulhe, ordem de Mason em 2026-12-18: ja estao no Aprenda
    // do seu jeito, que no Inicio vem depois do Para agora.
    expect(find.byKey(const Key('inicio-mapas-mentais')), findsNothing);
    expect(find.byKey(const Key('inicio-biblioteca')), findsNothing);
    expect(find.byKey(const Key('inicio-aulas-interativas')), findsNothing);
  });

  testWidgets('Audiobooks depois de Ferramentas, fora do topo',
      (tester) async {
    // Ordem de Mason em 2026-12-23: Ferramentas o main monta
    // entre topo e restante, entao Audiobooks nao pode estar
    // no topo e abre o restante, antes do Para agora.
    tester.view.physicalSize = const Size(412, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    Widget parte(String nome) => MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: true),
            child: child!,
          ),
          home: Scaffold(
            body: ListView(children: [
              SecoesInicioVacatio(
                abrirBiblioteca: (_) {},
                abrirAulas: (_) {},
                parteInicio: nome,
              ),
            ]),
          ),
        );
    await tester.pumpWidget(parte('topo'));
    await tester.pump();
    expect(find.text('PRATIQUE E FIXE'), findsOneWidget);
    expect(find.text('APRENDA EM ÁUDIO'), findsOneWidget);
    expect(find.text('AUDIOBOOKS'), findsNothing);
    await tester.pumpWidget(parte('restante'));
    await tester.pump();
    expect(find.text('AUDIOBOOKS'), findsOneWidget);
    expect(find.text('PARA AGORA'), findsNothing);
  });

  testWidgets('foco passa de Pratique para Aprenda ao descer',
      (tester) async {
    tester.view.physicalSize = const Size(412, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final rolagem = ScrollController();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListView(
            controller: rolagem,
            children: [
              // Painel, busca e Ferramentas acima das secoes.
              // Audiobooks entra antes do Pratique desde
              // 2026-12-20, entao o respiro e menor para o
              // Pratique nascer no foco da tela.
              const SizedBox(height: 320),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: SecoesInicioVacatio(
                  abrirBiblioteca: (_) {},
                  abrirAulas: (_) {},
                ),
              ),
              const SizedBox(height: 600),
            ],
          ),
        ),
      ),
    );
    await tester.pump();
    double deslocamento(String chave) => tester
        .widget<ListView>(find.byKey(Key(chave)))
        .controller!
        .offset;
    // No comeco Pratique e o foco e avanca; Aprenda fica parado.
    await tester.pump(const Duration(milliseconds: 4100));
    await tester.pump(const Duration(milliseconds: 700));
    final pratiqueInicial = deslocamento('inicio-pratique-carrossel');
    expect(pratiqueInicial, greaterThan(0));
    expect(find.byKey(const Key('inicio-aprenda-tres')), findsOneWidget);
    // Aprenda em audio nao rola: os 3 cards aparecem juntos.
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    rolagem.dispose();
  });

  testWidgets('Aprenda sem Ver todos no celular e no tablet', (tester) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    for (final largura in [412.0, 834.0]) {
      tester.view.physicalSize = Size(largura, 900);
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: true),
            child: child!,
          ),
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: SecaoAprendaDoSeuJeitoVacatio(
                onAudioaulas: (_) {},
                onResumos: (_) {},
                onBiblioteca: (_) {},
                onAulasInterativas: (_) {},
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('APRENDA EM ÁUDIO'), findsOneWidget,
          reason: 'titulo em $largura');
      expect(find.text('Ver todos'), findsNothing,
          reason: 'sem Ver todos em $largura');
      expect(find.byKey(const Key('inicio-aprenda-ver-todos')), findsNothing,
          reason: 'sem botao Ver todos em $largura');
    }
  });

  testWidgets('Aprenda desktop tres cards de audio lado a lado sem Ver todos',
      (tester) async {
    var pilulas = false;
    var aulas = false;
    tester.view.physicalSize = const Size(1366, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: child!,
        ),
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: SecaoAprendaDoSeuJeitoVacatio(
              margem: 32,
              onAudioaulas: (_) {},
              onPilulas: (_) => pilulas = true,
              onResumos: (_) {},
              onBiblioteca: (_) {},
              onAulasInterativas: (_) => aulas = true,
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.byKey(const Key('inicio-aprenda-tres')), findsOneWidget);
    expect(find.byKey(const Key('inicio-aprenda-carrossel')), findsNothing);
    final chaves = [
      'inicio-pilulas',
      'inicio-audioaulas',
      'inicio-audiobooks',
    ];
    final topo = tester.getTopLeft(find.byKey(Key(chaves.first))).dy;
    for (final chave in chaves) {
      final caixa = tester.getRect(find.byKey(Key(chave)));
      expect(caixa.top, topo, reason: '$chave na mesma linha');
      expect(caixa.width, lessThanOrEqualTo(330),
          reason: '$chave menor no desktop');
      expect(caixa.right, lessThanOrEqualTo(1366 - 32),
          reason: '$chave dentro da tela');
    }
    expect(find.byKey(const Key('inicio-resumos')), findsNothing);
    expect(find.byKey(const Key('inicio-mapas-mentais')), findsNothing);
    expect(find.byKey(const Key('inicio-aprenda-tres')),
        findsOneWidget);
    // Pilulas no Aprenda, depois de Audioaulas, com cena propria
    // de capsula, ordem de Mason em 2026-12-19.
    expect(find.byKey(const Key('inicio-pilulas-personagem')),
        findsOneWidget);
    expect(find.byType(PersonagemPilulas2D), findsOneWidget);
    expect(find.text('Pílulas'), findsOneWidget);
    await tester.tap(find.byKey(const Key('inicio-pilulas')));
    await tester.pump();
    expect(pilulas, isTrue);
    expect(find.byType(Image), findsNothing);
    expect(find.text('Ver todos'), findsNothing);
    expect(find.byKey(const Key('inicio-aprenda-ver-todos')), findsNothing);
  });

  test('Cards do Inicio com gesto tipico e sem poluir', () {
    // Padrao de Mason em 2026-12-19: cada card do Inicio tem um
    // gesto tipico com comeco, meio e fim no relogio unico, sem
    // muitos elementos soltos poluindo a cena.
    final secoes = File('lib/secoes_inicio.dart').readAsStringSync();
    final personagens =
        File('lib/inicio_personagens.dart').readAsStringSync();
    expect(secoes, contains('Lapis grande apontando'));
    expect(secoes, contains('Flashcards embaralha e vira'));
    expect(secoes, contains('verso: vira > .5'));
    expect(secoes, contains('Trilha pontilhada ligando os degraus'));
    expect(secoes, contains("popSelo"));
    expect(secoes, isNot(contains('Caneta dourada pousada')));
    expect(personagens, contains('grifo varrendo a linha'));
    expect(personagens, contains('Uma folha flutuando com grifo'));
    // Ferramentas: todos os icones se mexendo, ordem de Mason
    // em 2026-12-19. Cada uma das 9 tem gesto tipico e todos
    // os cards visiveis recebem o relogio vivo, nao so o do
    // meio, e o icone pequeno balanca junto.
    final ferramentas =
        File('lib/ferramentas_carrossel.dart').readAsStringSync();
    expect(ferramentas, contains('Jornal do dia se escrevendo'));
    expect(ferramentas, contains('Claquete batendo'));
    // Horus e Offline sairam de Ferramentas, regra 534.
    expect(ferramentas, isNot(contains('seta baixando para a bandeja')));
    expect(ferramentas, isNot(contains('Coruja viva')));
    expect(ferramentas, contains('Artigo se escrevendo'));
    expect(ferramentas, contains('pagina virando no'));
    expect(ferramentas, contains('pin de local pulando'));
    expect(ferramentas, contains('graos pulando'));
    expect(ferramentas, contains('Desktop so o computador, sem celular'));
    expect(ferramentas, isNot(contains('Pontos viajando do celular')));
    // Regra 584: cena e icone parados na pose pronta.
    expect(ferramentas, contains('const faseIcone = .55;'));
    expect(ferramentas, contains('faseIcone'));
    expect(ferramentas, contains('Icone pequeno do card'));
    expect(ferramentas, isNot(contains('So o card do meio anima')));
    expect(ferramentas, isNot(contains('centro &&')));
  });

  test('Cards Pratique e Aprenda vibrantes sem descricao cortada', () {
    // Print de Mason em 2026-12-20: descricao de Questoes e
    // Flashcards parecia cortada sobre a cena clara e as
    // tonalidades estavam apagadas. Descricao larga em 2
    // linhas, cena menor e paleta viva nos 10 cards.
    final secoes = File('lib/secoes_inicio.dart').readAsStringSync();
    final inicio = File('lib/inicio.dart').readAsStringSync();
    // Cor do meio de cada card do Pratique na paleta atual.
    for (final cor in [
      '0xFFE11D48',
      '0xFF0EA5E9',
      '0xFF7C3AED',
      '0xFF00C853',
    ]) {
      expect(secoes, contains(cor), reason: cor);
    }
    // Cor do meio dos 6 cards do Aprenda em audio.
    for (final cor in [
      '0xFF8A2BE2',
      '0xFFFF7A00',
      '0xFF00BFA6',
      '0xFFE61942',
      '0xFF2563EB',
      '0xFF65A30D',
    ]) {
      expect(inicio, contains(cor), reason: cor);
    }
    // Cards expandidos no print das 23:20: altura 172,
    // largura maxima 276, carrossel em 80 por cento e
    // descricao em 58 por cento terminando antes da cena.
    // 62 e 68 por cento entravam na parte clara do desenho
    // e a segunda linha sumia, parecendo cortada.
    expect(inicio, contains('static const alturaCardCelular = 184.0'));
    expect(inicio, contains('static const alturaCardTelaLarga = 192.0'));
    expect(inicio, contains('fontSize: 9'));
    // Regra 644: card so com titulo, sem descricao dentro.
    expect(secoes, contains('Text(titulo,'));
    // Titulo Aprenda inteiro sem cortar, regra 499:
    // Barlow estreita em FittedBox scaleDown.
    expect(inicio, contains('fit: BoxFit.scaleDown'));
    expect(inicio, contains("fontFamily: 'Barlow'"));
    expect(inicio, contains('larguraCardCelular = 160.0'));
    expect(inicio, contains('static const larguraMaximaCard = 172.0'));
    // Pratique no tamanho de Ferramentas desde 2026-12-21:
    // medida unica compartilhada, nunca 80 por cento de novo.
    expect(secoes, contains('tamanhoCardFerramentasEstudos'));
    expect(secoes, contains('respiroCardFerramentasEstudos'));
    expect(secoes, isNot(contains('box.maxWidth * .80')));
    expect(inicio, contains('inicio-aprenda-tres'));
    // Aprenda em audio com zoom central igual Pratique e Ferramentas.
    expect(inicio, contains('destaqueCentral: true'));
    // Carrosseis infinitos voltando ao primeiro, regra 365.
    final rolagem = File('lib/rolagem_fluida.dart').readAsStringSync();
    expect(rolagem, contains('widget.construtores[i % total](sufixo)'));
    expect(rolagem, isNot(contains('itemCount: widget.construtores.length')));
    // Sangria esquerda nos 4 carrosseis, regra 382: Pratique
    // e Aprenda pelo motor unico com margemEsquerda, Audiobooks
    // deslocando o viewport, Ferramentas sem padding lateral
    // do pai no celular e titulo recuando dentro da secao.
    expect(rolagem, contains('margemEsquerda'));
    expect(secoes, contains('margemEsquerda: margem'));
    expect(inicio, contains('margemEsquerda: margem'));
    final audiobooks =
        File('lib/audiobooks_secao_inicio.dart').readAsStringSync();
    expect(audiobooks, contains('box.maxWidth + widget.margem * 2'));
    // Abertura com card centralizado e zoom nos 4 carrosseis,
    // ordem de Mason em 2026-12-23: Pratique e Aprenda pelo
    // motor unico, Ferramentas com padEnds verdadeiro e
    // Audiobooks com zoom central proprio.
    expect(rolagem, contains('_deslocamentoCentro'));
    final ferramentas =
        File('lib/ferramentas_carrossel.dart').readAsStringSync();
    expect(ferramentas, contains('padEnds: true'));
    expect(ferramentas, isNot(contains('pagina + 1')));
    expect(audiobooks, contains('audiobooks-zoom-central-'));
    expect(audiobooks, contains('_offsetCentrado'));
    final main = File('lib/main.dart').readAsStringSync();
    expect(main, contains('child: const FerramentasVacatio()')); // regra 677, carrossel de volta ao Inicio
    expect(ferramentas, contains('left: desktop ? 3.8 : 16'));
    expect(secoes, contains('boxCard.maxWidth * .44'));
    // Aprenda: descricao na largura toda embaixo do titulo.
    expect(inicio, contains('maxLines: 4'));
    expect(secoes, isNot(contains('box.maxWidth * 0.62')));
    expect(inicio, isNot(contains('box.maxWidth * 0.62')));
    expect(secoes, isNot(contains('-veu-descricao')));
    expect(inicio, isNot(contains('-veu-descricao')));
    expect(secoes, isNot(contains('box.maxWidth * 0.68')));
    expect(inicio, isNot(contains('box.maxWidth * 0.68')));
    expect(secoes, isNot(contains('box.maxWidth * .46')));
    expect(inicio, isNot(contains('box.maxWidth * .46')));
    // Print 2026-12-21 00:15: reflexo ao lado do Professor e
    // cards afastados. Sem brilho colorido vazando, sem
    // reflexo no chao, cena encostada na base e na direita,
    // grade com respiro de 8 para um card encostar no outro.
    expect(secoes, isNot(contains('reflexo no chao')));
    expect(secoes, contains('respiroCardFerramentasEstudos'));
    expect(secoes, contains('math.min(104.0, boxCard.maxWidth * .44)'));
    expect(inicio, contains('larguraMaximaCard'));
    // Print de Mason em 2026-12-21: descricao cortando no
    // Pratique e no Para agora e titulo cortando no
    // audiobook. Causa: Flexible dividindo o resto da
    // altura com Spacer, ultima linha nascia cortada.
    // Descricao e titulo em Expanded alinhado no topo,
    // quarta linha liberada na grade estreita e cores
    // vivas tambem no Para agora, Mergulhe, Fique por
    // dentro e audiobooks, com veu mais leve.
    final audiobooks2 =
        File('lib/audiobooks_secao_inicio.dart').readAsStringSync();
    expect(secoes, contains('deitado ? 76.0'));
    expect(secoes, isNot(contains('Flexible(')));
    expect(audiobooks2, contains('alignment: Alignment.topLeft'));
    expect(audiobooks2, isNot(contains('0xFF2A0710')));
    for (final cor in [
      '0xFFE11D48',
      '0xFF38BDF8',
      '0xFF9D6BFF',
      '0xFF00E676',
    ]) {
      expect(secoes, contains(cor), reason: cor);
    }
    expect(audiobooks2, contains('0xFF00E5C3'));
    expect(secoes, contains('alpha: .34'));
    expect(inicio, contains('sombrasContornoTituloCardEstudos'));
  });

  testWidgets('Pratique so titulo, sem descricao dentro do card',
      (tester) async {
    tester.view.physicalSize = const Size(412, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: child!,
        ),
        home: Scaffold(
          body: ListView(children: [
            SecoesInicioVacatio(
              abrirBiblioteca: (_) {},
              abrirAulas: (_) {},
            ),
          ]),
        ),
      ),
    );
    await tester.pump();
    // Ordem de Wesley em 2026-12-23: dentro dos cards do
    // Pratique fica so o titulo, sem descricao pequena.
    for (final descricao in [
      'CORRIJA E APRENDA',
      'VIRE E MEMORIZE',
      'PROVA COM TEMPO',
      'AVANCE TODO DIA',
    ]) {
      expect(find.text(descricao), findsNothing, reason: descricao);
    }
    for (final titulo in ['Questões', 'Flashcards', 'Simulados', 'Lições']) {
      expect(find.text(titulo), findsWidgets, reason: titulo);
    }
    final card = tester.getRect(find.byKey(const Key('inicio-questoes')));
    expect(card.width, 128);
    expect(card.height, 106);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'titulos do Pratique sem descricao em tela estreita e fonte ampliada',
      (tester) async {
    // Print de Mason em 2026-12-20 as 14:27: segunda linha de
    // Questoes e Flashcards sumia na parte clara da cena.
    tester.view.physicalSize = const Size(360, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            disableAnimations: true,
            textScaler: const TextScaler.linear(1.3),
          ),
          child: child!,
        ),
        home: Scaffold(
          body: ListView(children: [
            SecoesInicioVacatio(
              abrirBiblioteca: (_) {},
              abrirAulas: (_) {},
            ),
          ]),
        ),
      ),
    );
    await tester.pump();
    void conferir(String chave) {
      // So titulo dentro do card do Pratique, ordem de Wesley
      // em 2026-12-23: nenhuma descricao renderizada.
      expect(find.byKey(Key('$chave-descricao')), findsNothing,
          reason: chave);
      final card = tester.getRect(find.byKey(Key(chave)));
      final cena = tester.getRect(find.byKey(Key('$chave-cena')));
      // Card no tamanho normal de Ferramentas: 128 por 106
      // tambem em 360 de largura, cena vazada no topo.
      expect(card.width, 128, reason: '$chave largura Ferramentas');
      expect(card.height, 106, reason: '$chave altura Ferramentas');
      expect(cena.top, closeTo(card.top - 16, .01), reason: chave);
    }

    // Mede cada card inteiro na tela, um por vez: o
    // carrossel automatico ja pode ter avancado e o rect de
    // card cortado pela borda vem menor que o card real.
    // Passo de Ferramentas: 128 do card mais 14 de respiro.
    // A base sem sufixo de copia e 4 cards vezes 270 e a
    // abertura centraliza nela: deslocamento do centro e
    // 64 menos metade da largura total, 360 mais 32 de
    // margem, ou seja menos 132. Pular para o comeco da
    // lista caia nas copias com sufixo e a chave base sumia
    // (build 170.6).
    final controlePratique = tester
        .widget<ListView>(find.byKey(const Key('inicio-pratique-carrossel')))
        .controller!;
    const passo = 142.0;
    const basePratique = 1080;
    final ordem = [
      'inicio-questoes',
      'inicio-flashcards',
      'inicio-simulados',
      'inicio-licoes',
    ];
    for (var i = 0; i < ordem.length; i++) {
      controlePratique.jumpTo(passo * (basePratique + i) - 132);
      await tester.pump();
      conferir(ordem[i]);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('Pratique mede igual Ferramentas na mesma tela',
      (tester) async {
    // Prova pedida por Mason em 2026-12-21, cards ainda grandes
    // no preview velho: os dois carrosseis juntos em 412, card
    // de Ferramentas e card do Pratique com a mesma base.
    tester.view.physicalSize = const Size(412, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: child!,
        ),
        home: Scaffold(
          body: ListView(children: [
            FerramentasCarrosselVacatio(onAbrir: (_) {}, sementeAleatoria: 251),
            SecoesInicioVacatio(
              abrirBiblioteca: (_) {},
              abrirAulas: (_) {},
            ),
          ]),
        ),
      ),
    );
    await tester.pump();
    final ferramenta = tester.getRect(find
        .byWidgetPredicate((w) =>
            w.key is Key &&
            '${w.key}'.contains('ferramenta-card-') &&
            !'${w.key}'.contains('copia'))
        .first);
    final pratique =
        tester.getRect(find.byKey(const Key('inicio-questoes')));
    // O primeiro card de Ferramentas na arvore e o central,
    // escala 1.05 sobre a base 128 por 106, ordem de Mason em
    // 2026-12-23 de abrir centralizado com zoom. O Pratique
    // nao tem escala. Desfazendo a escala, os dois medem a
    // mesma coisa.
    expect(ferramenta.width / 1.05, closeTo(pratique.width, .01));
    expect(ferramenta.height / 1.05, closeTo(pratique.height, .01));
    expect(pratique.width, 128);
    expect(pratique.height, 106);
    expect(tester.takeException(), isNull);
  });

  test('Cards do Inicio padrao Ferramentas sem contorno claro', () {
    // Ordem de Mason em 2026-12-21: animacoes do Pratique e
    // fixe iguais as de Ferramentas, branco e cor propria do
    // card, bordas sem contorno claro igual Ferramentas sem
    // contorno com sombra, carrossel do Pratique, Para agora
    // e todos os cards do Inicio no mesmo desenho.
    final secoes = File('lib/secoes_inicio.dart').readAsStringSync();
    final inicio = File('lib/inicio.dart').readAsStringSync();
    final ferramentas =
        File('lib/ferramentas_carrossel.dart').readAsStringSync();
    final animacao =
        File('lib/card_animacao_elegante.dart').readAsStringSync();
    for (final fonte in [secoes, inicio, ferramentas, animacao]) {
      expect(fonte, isNot(contains('bordaCard')));
    }
    // Cena do Pratique so branco e cor propria: escuro da
    // mesma regua de Ferramentas, sem creme, dourado ou tinta.
    expect(secoes, contains('shadeVacatio(cor, -.35)'));
    expect(secoes, contains('Color get _claro => Colors.white'));
    expect(secoes, isNot(contains('_dourado')));
    expect(secoes, isNot(contains('_creme')));
    expect(secoes, isNot(contains('_tinta')));
    // Pratique e Aprenda: gradiente da cor propria, sombra,
    // marca dagua, icone pequeno, descricao em caixa alta e
    // chevron, sem veu atras do texto. Sem halo, brilho ou
    // faisca nos cards, ordem de Mason em 2026-12-23.
    for (final fonte in [secoes, inicio]) {
      expect(fonte, contains('shadeVacatio(cor, .22)'));
      // Fundo branco das regras 640 a 657: o escuro do
      // gradiente nasce da cor ja clareada para o branco.
      expect(fonte, contains('shadeVacatio(corFundoBrancoEstudos(cor), -.22)'));
      expect(fonte, contains('AnimacaoCardEleganteEstudos.sombraCard'));
      expect(fonte, isNot(contains('0x29FFFFFF')));
      expect(fonte, contains('alpha: .15'));
      expect(fonte, contains('Icons.chevron_right'));
      expect(fonte, isNot(contains('-veu-descricao')));
    }
    expect(ferramentas, isNot(contains('0x29FFFFFF')));
    expect(animacao, isNot(contains('brilho-elegante')));
    // Sem faisca nas cenas do Pratique e sem seta de virar
    // no Flashcards, ordem de Mason em 2026-12-23.
    expect(secoes, isNot(contains('_brilho(')));
    expect(secoes, isNot(contains('Seta de virar')));
    // Ferramentas usa a mesma sombra unica, sem contorno claro.
    expect(ferramentas, contains('.sombraCard'));
    // Cena do Pratique vazada fora do recorte, igual ao
    // elemento de Ferramentas em top -16.
    expect(secoes, contains('Stack(clipBehavior: Clip.none'));
    expect(secoes, contains('top: deitado ? -16 : 0'));
    expect(ferramentas, contains('top: -16 + sobe'));
  });

  testWidgets('Pratique 2D novo, cena grande e so titulo',
      (tester) async {
    // Refacao de Mason em 2026-12-21 pelo print: ilustracoes
    // 2D padronizadas e chamativas, cena de 76 no card de
    // Ferramentas, sem selo, tag ou descricao dentro, so titulo.
    tester.view.physicalSize = const Size(412, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: child!,
        ),
        home: Scaffold(
          body: ListView(children: [
            SecoesInicioVacatio(
              abrirBiblioteca: (_) {},
              abrirAulas: (_) {},
            ),
          ]),
        ),
      ),
    );
    await tester.pump();
    for (final tag in [
      'RESPONDA',
      'MEMÓRIA',
      'CRONÔMETRO',
      'PASSO A PASSO',
      'ÁUDIO CURTO',
      'OUVIR',
      'OUVIR LIVRO',
    ]) {
      expect(find.text(tag), findsNothing, reason: tag);
    }
    expect(find.text('CORRIJA E APRENDA'), findsNothing);
    final cena = tester.getSize(find.byKey(const Key('inicio-questoes-cena')));
    expect(cena.width, 76);
    expect(cena.height, 76);
    final card = tester.getRect(find.byKey(const Key('inicio-questoes')));
    expect(card.width, 128);
    expect(card.height, 106);
    // Cena vazada igual Ferramentas: sai 16 acima do topo
    // do card sem cortar, ordem de Mason em 2026-12-21.
    final cenaRect =
        tester.getRect(find.byKey(const Key('inicio-questoes-cena')));
    expect(cenaRect.top, closeTo(card.top - 16, .01));
    expect(cenaRect.top, lessThan(card.top));
    expect(tester.takeException(), isNull);
  });
}
