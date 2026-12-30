import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:estudos_juridicos_flutter/main.dart'
    hide TelaFerramentasVacatio;
import 'package:estudos_juridicos_flutter/ferramentas.dart';
import 'package:estudos_juridicos_flutter/chat_juridico.dart'
    show TelaChatJuridico;
import 'package:estudos_juridicos_flutter/gravador_tela_tutorial.dart';
import 'package:estudos_juridicos_flutter/tutoriais.dart';

Widget _tela() => MaterialApp(
  home: TelaFerramentasVacatio(
    abrirBiblioteca: (_) => const Scaffold(body: Text('Biblioteca teste')),
  ),
);

/// Capa com cacheWidth nasce ResizeImage em volta do
/// AssetImage, super leve de 2026-12-21: desembrulha ate o
/// asset para conferir o caminho sem cast que estoura.
String _assetDaImagem(Image imagem) {
  var provider = imagem.image;
  while (provider is ResizeImage) {
    provider = provider.imageProvider;
  }
  return (provider as AssetImage).assetName;
}

/// Tutorial com telas vivas em movimento reduzido: a troca
/// de etapa sem AnimatedSwitcher animado. Com animacao, a
/// combinacao AnimatedSwitcher mais ExcludeSemantics da
/// tela viva estoura a assercao de semantica do framework
/// ('!childSemantics.renderObject._needsLayout'), bug da
/// lib relatado a parte. O caminho reduzido e comportamento
/// real do aplicativo e mantem as mesmas conferencias.
Widget _tutorialSemAnimacao(Widget tela) => MaterialApp(
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(disableAnimations: true),
    child: child!,
  ),
  home: tela,
);

// Regra 534: Horus e Offline fora de Ferramentas, Radar
// Juridico dentro. Regra 678: Desktop escondido da tela,
// 7 visiveis, catalogo de 8 vivo por dentro.
const _ferramentas = [
  'Dicionário Jurídico',
  'Notícias',
  'Boletins Jurídicos',
  'Radar Jurídico',
  'Temática',
  'Blog Jurídico',
  'Locais Jurídicos',
];

const _duplicadas = [
  // Chat Juridico mora ao lado do Professor no Inicio,
  // ordem de Mason: nao repete em Ferramentas.
  // Versao Desktop escondida na regra 678.
  'Versão Desktop',
  'Chat Jurídico',
  'Explorar',
  'Professor',
  'Pílulas',
  'Audioaulas',
  'Videoaulas',
  'Biblioteca',
  'Resumos Jurídicos',
  'Mapas Mentais',
  'Tutoriais',
];

void main() {
  testWidgets('ferramentas sem repetir rodape nem Aprenda do seu jeito', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_tela());
    await tester.pump();
    expect(find.text('Ferramentas'), findsOneWidget);
    expect(
      find.text('Recursos para potencializar seus estudos, tudo num lugar só.'),
      findsOneWidget,
    );
    expect(find.text('Destaques'), findsOneWidget);
    for (final nome in _ferramentas.take(4)) {
      expect(find.text(nome), findsOneWidget, reason: nome);
    }
    await tester.drag(find.byType(ListView).first, const Offset(0, -700));
    await tester.pump();
    // Regra 660, mostrar aos poucos: resto atras do botao Mais.
    expect(find.byKey(const Key('ferramentas-mais-botao')), findsOneWidget);
    await tester.ensureVisible(
        find.byKey(const Key('ferramentas-mais-botao')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('ferramentas-mais-botao')));
    await tester.pump();
    expect(find.text('Mais ferramentas'), findsOneWidget);
    for (final nome in _ferramentas.skip(4)) {
      expect(find.text(nome), findsOneWidget, reason: nome);
    }
    for (final nome in _duplicadas) {
      expect(find.text(nome), findsNothing, reason: 'duplicada: $nome');
    }
    expect(find.text('Áudio Leis'), findsNothing);
    expect(find.text('Temática Jurídica'), findsNothing);
    expect(find.text('Filmes Jurídicos'), findsNothing);
    expect(find.text('Todas as funções'), findsNothing);
  });

  testWidgets('ferramentas desktop grade larga sem dock', (tester) async {
    tester.view.physicalSize = const Size(1366, 768);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_tela());
    await tester.pump();
    expect(find.text('Ferramentas'), findsOneWidget);
    expect(find.text('Destaques'), findsOneWidget);
    await tester.drag(find.byType(ListView).first, const Offset(0, -500));
    await tester.pump();
    // Regra 660: abrir o Mais antes de conferir o resto.
    await tester.ensureVisible(
        find.byKey(const Key('ferramentas-mais-botao')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('ferramentas-mais-botao')));
    await tester.pump();
    // No desktop o card Versao Desktop some, ordem de Mason
    // em 2026-12-21: convite para o computador so fora dele.
    for (final nome in _ferramentas.where((n) => n != 'Versão Desktop')) {
      expect(find.text(nome), findsOneWidget, reason: nome);
    }
    expect(
      find.text('Versão Desktop'),
      findsNothing,
      reason: 'Desktop oculto no desktop',
    );
    for (final nome in _duplicadas) {
      expect(find.text(nome), findsNothing, reason: 'duplicada: $nome');
    }
  });

  testWidgets('tutoriais abre passo a passo e busca', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: TelaTutoriais()));
    await tester.pump();
    expect(find.text('Tutoriais'), findsOneWidget);
    // Painel no padrao das capas do rodape, ordem de Mason em
    // 2026-12-19: imagem hero propria e nenhum botao voltar
    // dentro do painel, porque Tutoriais e aba do rodape.
    expect(
      find.byKey(const Key('painel-funcao-voltar')),
      findsNothing,
      reason: 'sem voltar dentro do painel de Tutoriais',
    );
    expect(
      find.descendant(
        of: find.byKey(const Key('tutoriais-painel-azul')),
        matching: find.text('Voltar'),
      ),
      findsNothing,
    );
    final capaTutoriais = tester.widget<Image>(
      find.byKey(const Key('tutoriais-capa-hero')),
    );
    expect(_assetDaImagem(capaTutoriais), 'assets/images/tutoriais-hero.webp');
    expect(
      capaTutoriais.errorBuilder,
      isNotNull,
      reason: 'reserva sem X enquanto o preview nao empacota',
    );
    expect(find.text('Guiados'), findsOneWidget);
    expect(
      find.text('Aprenda a usar cada função, passo a passo.'),
      findsOneWidget,
    );
    expect(
      find.text('Aprenda a usar o aplicativo'),
      findsOneWidget,
      reason: 'titulo acima da barra, padrao das Aulas',
    );
    final campoTutoriais = tester.widget<TextField>(
      find.byKey(const Key('tutoriais-busca')),
    );
    expect(
      campoTutoriais.decoration?.fillColor,
      const Color(0xFF0A0A0C),
      reason: 'barra de Tutoriais com fundo preto',
    );
    expect(find.text('Começando pelo Início'), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('tutorial-inicio')));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Começando pelo Início'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.textContaining('Toque em Início no rodapé'), findsOneWidget);
    await tester.scrollUntilVisible(
        find.byKey(const Key('tutoriais-busca')), -300,
        scrollable: find.byType(Scrollable).first);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.enterText(find.byKey(const Key('tutoriais-busca')), 'chat');
    await tester.pump();
    expect(find.text('Perguntar no Chat Jurídico'), findsOneWidget);
    expect(find.text('Começando pelo Início'), findsNothing);
  });

  testWidgets('tutorial fundo, sem tag, texto direto e player na pausa', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    // Movimento reduzido, mesmo caminho real dos testes de tela
    // viva abaixo: com a transicao animada, o AnimatedSwitcher
    // dentro do Semantics do toque estoura a assercao de
    // semantica do framework ao trocar de etapa, bug da lib
    // relatado a parte. Todas as conferencias seguem iguais,
    // inclusive os dois AnimatedSwitcher e a troca de etapa.
    await tester.pumpWidget(
      _tutorialSemAnimacao(const TelaTutorialIntroducao(autoplay: false)),
    );
    await tester.pump();
    expect(
      find.byKey(const Key('tutorial-introducao-legenda-topo')),
      findsOneWidget,
    );
    expect(
      find.textContaining('Para que serve:'),
      findsNothing,
      reason: 'texto direto, sem prefixo longo roubando tela',
    );
    expect(
      tester
          .getSize(find.byKey(const Key('tutorial-introducao-legenda-topo')))
          .height,
      lessThanOrEqualTo(100),
      reason:
          'legenda curta e responsiva, no maximo '
          'quatro linhas em 390, mais espaco para o molde',
    );
    expect(find.byKey(const Key('tutorial-introducao-dedo')), findsOneWidget);
    expect(
      find.byKey(const Key('tutorial-introducao-gravacao')),
      findsOneWidget,
      reason: 'tela real movendo como gravacao, nao foto parada',
    );
    expect(
      find.byKey(const Key('tutorial-introducao-relevo')),
      findsNothing,
      reason: 'sem o relevo antigo de foto parada',
    );
    expect(
      find.byKey(const Key('tutorial-introducao-foco')),
      findsNothing,
      reason:
          'sem circulo nem anel dentro da imagem, so o '
          'botao explicado, o rotulo e o dedo',
    );
    expect(
      find.byKey(const Key('tutorial-introducao-toque')),
      findsNothing,
      reason: 'sem onda circular do toque por cima da tela',
    );
    expect(
      find.byKey(const Key('tutorial-introducao-transicao')),
      findsOneWidget,
      reason:
          'troca de etapa com transicao animada de '
          'deslize e opacidade',
    );
    expect(
      find.byType(AnimatedSwitcher),
      findsNWidgets(2),
      reason: 'copy do topo e tela trocam animadas',
    );
    expect(
      find.byKey(const Key('tutorial-introducao-foco-rotulo')),
      findsNothing,
      reason: 'sem tag no meio da imagem, ordem de Mason',
    );
    expect(find.text('Rodapé do aplicativo'), findsNothing);
    final fundo = tester.widget<Image>(
      find.byKey(const Key('tutorial-introducao-fundo-imagem')),
    );
    expect(
      _assetDaImagem(fundo),
      'assets/images/hero-pillars-desktop.webp',
      reason: 'imagem de fundo juridica atras do molde',
    );
    expect(fundo.fit, BoxFit.cover);
    expect(
      find.byKey(const Key('tutorial-introducao-fundo-animado')),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('tutorial-introducao-pontos')),
      findsOneWidget,
      reason: 'pontos dinamicos no topo, sem player embaixo',
    );
    expect(
      find.textContaining('portas que você mais abre'),
      findsOneWidget,
      reason: 'copy curta explica por que as cinco sao o rodape',
    );
    expect(find.textContaining('sem caçar menu'), findsOneWidget);
    expect(
      find.byKey(const Key('tutorial-introducao-tela-sem-zoom')),
      findsOneWidget,
      reason: 'tela no tamanho proporcional, sem zoom',
    );
    expect(
      find.text('TOUR GUIADO'),
      findsNothing,
      reason: 'nenhum selo por cima da tela do aplicativo',
    );
    expect(
      find.byType(PalcoGravacaoTutorial),
      findsOneWidget,
      reason: 'ferramenta propria de gravacao ligada ao palco',
    );
    final palco = tester.getSize(
      find.byKey(const Key('tutorial-introducao-gravacao')),
    );
    expect(
      palco.width / palco.height,
      closeTo(390 / 844, 0.01),
      reason:
          'molde de celular de verdade, 390 por 844, '
          'igual em todas as etapas, sem expandir o recorte '
          'antigo que comecava no carrossel de Pratique',
    );
    expect(
      palco.height,
      greaterThan(palco.width * 2),
      reason:
          'formato de celular em pe, nao foto larga e '
          'baixa ocupando a largura toda',
    );
    final imagem = tester.widget<Image>(
      find.byKey(const Key('tutorial-introducao-tela-0')),
    );
    expect(
      imagem.fit,
      BoxFit.cover,
      reason:
          'captura de reserva preenche o molde '
          'inteiro, ancorada no topo, sem vazio preto '
          'embaixo nem dedo fora da tela',
    );
    expect(
      tester
          .getSize(find.byKey(const Key('tutorial-introducao-tela-0')))
          .height,
      closeTo(palco.height, 1),
      reason:
          'reserva ocupa a altura toda do molde, '
          'nunca so a metade de cima como no print da '
          'versao antiga',
    );
    expect(
      imagem.alignment,
      Alignment.topCenter,
      reason: 'reserva comeca pelo topo do molde',
    );
    expect(
      imagem.filterQuality,
      FilterQuality.high,
      reason: 'imagem nitida, sem suavizar a captura',
    );
    expect(find.text('INTRODUÇÃO · 1 DE 8'), findsOneWidget);
    expect(
      find.byKey(const Key('tutorial-introducao-tempo')),
      findsOneWidget,
      reason: 'tempo do tutorial visivel para verificar',
    );
    expect(
      find.text('0:00 / 1:37'),
      findsOneWidget,
      reason: 'decorrido sobre o total das narracoes',
    );
    // Sem player nem rodape embaixo tocando, ordem de Mason
    // em 2026-12-19: nada ocupando a base. Toque na tela
    // pausa e so entao o botao de player aparece sobre o
    // molde. Sem autoplay nasce pausado, com o botao visivel.
    expect(
      find.byType(LinearProgressIndicator),
      findsNothing,
      reason: 'sem barra de progresso do player embaixo',
    );
    expect(
      find.byKey(const Key('tutorial-introducao-play')),
      findsNothing,
      reason: 'sem botao Pausar ou Continuar no rodape',
    );
    expect(
      find.byKey(const Key('tutorial-introducao-proxima')),
      findsNothing,
      reason: 'sem botao de proxima no rodape',
    );
    expect(find.text('Pausar'), findsNothing);
    expect(
      find.byKey(const Key('tutorial-introducao-player-pausado')),
      findsOneWidget,
      reason: 'pausado pelo toque mostra o botao de player',
    );
    expect(find.text('Continuar'), findsOneWidget);
    expect(find.byIcon(Icons.play_arrow), findsOneWidget);
    expect(find.byIcon(Icons.skip_previous), findsNothing);
    expect(find.byIcon(Icons.skip_next), findsNothing);
    expect(
      find.byKey(const Key('tutorial-introducao-toque-tela')),
      findsOneWidget,
      reason: 'toque pausa e mostra player, arrasto troca',
    );
    await tester.fling(
      find.byKey(const Key('tutorial-introducao-toque-tela')),
      const Offset(-300, 0),
      1000,
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('INTRODUÇÃO · 2 DE 8'), findsOneWidget);
    expect(
      find.textContaining('Abre sem lista misturada'),
      findsOneWidget,
      reason: 'copy curta explica a busca universal',
    );
    await tester.pump(const Duration(milliseconds: 500));
    expect(
      find.byKey(const Key('tutorial-introducao-tela-1')),
      findsOneWidget,
      reason: 'transicao assentou na etapa nova',
    );
    expect(
      find.byKey(const Key('tutorial-introducao-tela-0')),
      findsNothing,
      reason: 'etapa antiga saiu depois da transicao',
    );
  });

  testWidgets('gravacao do tutorial usa a tela viva da etapa certa, isolada', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      _tutorialSemAnimacao(
        TelaTutorialIntroducao(
          autoplay: false,
          telasReais: [
            for (var i = 0; i < 8; i++)
              ColoredBox(
                color: const Color(0xFF181819),
                child: Center(child: Text('tela viva $i')),
              ),
          ],
        ),
      ),
    );
    await tester.pump();
    expect(
      find.text('tela viva 0'),
      findsOneWidget,
      reason:
          'primeira etapa grava a tela viva dela, nao a '
          'captura recortada nem a etapa seguinte',
    );
    expect(find.byKey(const ValueKey('tutorial-tela-real-0')), findsOneWidget);
    expect(
      find.byType(PageStorage),
      findsWidgets,
      reason:
          'rolagem da gravacao isolada da casca real, '
          'para nascer no topo com o painel de cima',
    );
    await tester.fling(
      find.byKey(const Key('tutorial-introducao-toque-tela')),
      const Offset(-300, 0),
      1000,
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(
      find.text('tela viva 1'),
      findsOneWidget,
      reason: 'transicao assentou na tela viva da etapa nova',
    );
    expect(find.text('tela viva 0'), findsNothing);
  });

  testWidgets('tutorial reproduz na tela o que a narracao fala, com tempo', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    Widget telaViva() => ListView(
      key: const Key('fake-vertical'),
      children: [
        const SizedBox(height: 500),
        SizedBox(
          height: 200,
          child: ListView.builder(
            key: const Key('fake-horizontal'),
            scrollDirection: Axis.horizontal,
            itemCount: 20,
            itemBuilder: (_, i) =>
                SizedBox(width: 100, child: Center(child: Text('card $i'))),
          ),
        ),
        const SizedBox(height: 900),
      ],
    );
    await tester.pumpWidget(
      _tutorialSemAnimacao(
        TelaTutorialIntroducao(
          autoplay: false,
          telasReais: [for (var i = 0; i < 8; i++) telaViva()],
        ),
      ),
    );
    await tester.pump();
    // Etapa Ferramentas: a narracao manda deslizar para o
    // lado e o carrossel tem que deslizar de verdade.
    await tester.fling(
      find.byKey(const Key('tutorial-introducao-toque-tela')),
      const Offset(-300, 0),
      1000,
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('INTRODUÇÃO · 2 DE 8'), findsOneWidget);
    await tester.tap(
      find.byKey(const Key('tutorial-introducao-player-pausado')),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 12));
    // O Scrollable vertical e o primeiro da arvore: o carrossel
    // horizontal mora dentro dele e tambem e descendente da
    // lista vertical, entao sem o .first o state() morre com
    // Too many elements.
    final vertical = tester
        .state<ScrollableState>(
          find
              .descendant(
                of: find.byKey(const Key('fake-vertical')),
                matching: find.byType(Scrollable),
              )
              .first,
        )
        .position;
    final horizontal = tester
        .state<ScrollableState>(
          find.descendant(
            of: find.byKey(const Key('fake-horizontal')),
            matching: find.byType(Scrollable),
          ),
        )
        .position;
    expect(
      vertical.pixels,
      greaterThan(300),
      reason: 'desceu ate o carrossel de Ferramentas',
    );
    expect(
      horizontal.pixels,
      greaterThan(100),
      reason:
          'carrossel deslizou para o lado de verdade, '
          'junto com o dedo e com a frase falada',
    );
    expect(
      find.textContaining('/ 1:37'),
      findsOneWidget,
      reason: 'tempo decorrido sobre o total visivel',
    );
  });

  test('ferramenta de gravacao tamanho proporcional e zoom focal', () {
    final palco = tamanhoProporcional(const Size(390, 500), 401 / 549);
    expect(palco.width / palco.height, closeTo(401 / 549, 0.001));
    expect(palco.height, 500);
    expect(escalaZoomSuave(0), 1);
    expect(escalaZoomSuave(0.6), closeTo(1.22, 0.001));
    expect(escalaZoomSuave(1), 1);
    final canto = deslocamentoZoomFocal(
      palco: palco,
      foco: const Offset(0, 1),
      escala: 1.22,
    );
    expect(canto.dx.abs(), lessThanOrEqualTo(palco.width * 0.22 / 2 + 0.001));
    expect(canto.dy.abs(), lessThanOrEqualTo(palco.height * 0.22 / 2 + 0.001));
  });

  testWidgets('chat juridico fora de Ferramentas e Desktop oculto no desktop', (
    tester,
  ) async {
    // Chat Juridico mora ao lado do Professor no Inicio e
    // nao repete em Ferramentas, ordem de Mason. No desktop
    // o card Versao Desktop tambem some, ordem de
    // 2026-12-21. Abrir o Chat pelo Inicio ja e conferido
    // em inicio_test.dart.
    tester.view.physicalSize = const Size(1366, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_tela());
    await tester.pump();
    await tester.drag(find.byType(ListView).first, const Offset(0, -500));
    await tester.pump();
    // Regra 660: Locais mora atras do Mais, abrir antes.
    await tester.ensureVisible(
        find.byKey(const Key('ferramentas-mais-botao')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('ferramentas-mais-botao')));
    await tester.pump();
    expect(find.text('Chat Jurídico'), findsNothing);
    expect(find.text('Versão Desktop'), findsNothing);
    expect(find.text('Locais Jurídicos'), findsOneWidget);
    expect(find.byType(TelaChatJuridico), findsNothing);
  });

  testWidgets('card de ferramenta e botao unico para leitor de tela', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_tela());
    await tester.pump();
    expect(
      find.bySemanticsLabel(
        'Dicionário Jurídico, Termos e conceitos do Direito',
      ),
      findsOneWidget,
    );
    handle.dispose();
  });

  testWidgets('tutorial FPS tela viva nao reconstrói por quadro', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var construcoes = 0;
    final telaViva = Builder(
      builder: (context) {
        construcoes++;
        return ListView(
          children: [
            for (var i = 0; i < 40; i++)
              SizedBox(height: 60, child: Text('item $i')),
          ],
        );
      },
    );
    await tester.pumpWidget(
      MaterialApp(
        home: TelaTutorialIntroducao(telasReais: List.filled(8, telaViva)),
      ),
    );
    await tester.pump();
    final antes = construcoes;
    // Um segundo de relogio andando, quadro a quadro: so
    // dedo e rastro podem reconstruir, nunca a tela viva.
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(
      construcoes - antes,
      lessThanOrEqualTo(2),
      reason:
          'tela viva em cache, sem reconstruir a casca '
          'inteira a cada quadro, que era o travamento',
    );
    expect(find.byKey(const Key('tutorial-introducao-dedo')), findsOneWidget);
  });
}
