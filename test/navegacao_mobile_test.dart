import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:estudos_juridicos_flutter/busca_buraco_negro.dart';
import 'package:estudos_juridicos_flutter/busca_universal.dart';
import 'package:estudos_juridicos_flutter/catalogo_ferramentas.dart';
import 'package:estudos_juridicos_flutter/conta_planos.dart';
import 'package:estudos_juridicos_flutter/design_vacatio.dart';
import 'package:estudos_juridicos_flutter/vade_mecum_capa.dart';
import 'package:estudos_juridicos_flutter/main.dart' hide TelaMenuLateral;
import 'package:estudos_juridicos_flutter/tela_lei_aberta.dart';
import 'package:estudos_juridicos_flutter/tela_menu_lateral.dart';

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

/// Fundo selecionado do rodape e unico e deslizante, ordem de
/// Mason em 2026-12-21: a caixa de cada item fica transparente
/// e a cor mora no fundo maior atras da fileira. Para a aba
/// selecionada devolve a decoracao do fundo deslizante, para as
/// outras a caixa transparente do item.
BoxDecoration _selecaoRodape(WidgetTester tester, String chave) {
  final caixa = tester.getRect(find.byKey(Key(chave)));
  final fundo =
      tester.getRect(find.byKey(const Key('rodape-selecao-deslizante')));
  final selecionada = (fundo.center.dx - caixa.center.dx).abs() <
      caixa.width / 2;
  final alvo = selecionada ? 'rodape-selecao-deslizante' : chave;
  return tester.widget<AnimatedContainer>(find.byKey(Key(alvo))).decoration!
      as BoxDecoration;
}

void _celular(WidgetTester tester) {
  // Galaxy: 1080px fisicos com DPR 2.625 = 411px logicos, celular.
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.625;
  addTearDown(tester.view.reset);
}

/// Avanca frame a frame: pump unico de 600ms pula a animacao da
/// folha e ela fica fora da tela; pumpAndSettle nunca assenta por
/// causa do brilho ambiente em repeat do Inicio.
Future<void> _avancar(WidgetTester tester) async {
  for (var i = 0; i < 16; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}


/// Rota deferred carrega a biblioteca no relogio real
/// (loadLibrary na zona raiz): pump falso sozinho nao conclui
/// a carga e a tela fica no indicador, build 173.7. Espera
/// tempo real intercalado com quadro, com teto de 10 segundos.
Future<void> _esperarDeferred(WidgetTester tester, Finder alvo) async {
  for (var i = 0; i < 100 && alvo.evaluate().isEmpty; i++) {
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)));
    await tester.pump(const Duration(milliseconds: 50));
  }
}

Future<void> _abrirApp(WidgetTester tester) async {
  _celular(tester);
  await tester.pumpWidget(const VacatioApp());
  await tester.pump(const Duration(milliseconds: 2400));
  await tester.pump(const Duration(milliseconds: 600));
}

class _GatewayMenuPremiumFake extends ContaGateway {
  @override
  Future<PerfilVacatio?> perfil() async => const PerfilVacatio(
        id: 'admin-teste',
        email: 'wn7corporation@gmail.com',
        nome: 'Wesley',
        isPremiumPerfil: true,
        planoPerfil: 'anual',
      );

  @override
  Future<AssinaturaVacatio> assinatura(PerfilVacatio? perfil) async =>
      const AssinaturaVacatio(
        premium: true,
        plano: 'anual',
        origem: OrigemAssinatura.admin,
        status: 'active',
      );

  @override
  Future<void> salvarNome(String nome) async {}

  @override
  Future<void> salvarAtuacao(List<String> perfilTipos) async {}

  @override
  Future<void> sair() async {}

  @override
  Future<void> excluirConta() async {}

  @override
  Future<void> cancelarAssinatura(AssinaturaVacatio assinatura) async {}
}

void main() {
  setUpAll(() {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    for (final canal in [
      'com.llfbandit.app_links/events',
      'com.llfbandit.app_links/messages',
    ]) {
      messenger.setMockMethodCallHandler(
          MethodChannel(canal), (call) async => null);
    }
  });

  testWidgets(
      'rodape mobile Inicio Vade Mecum Aulas centro Biblioteca Tutoriais',
      (tester) async {
    await _abrirApp(tester);
    final chaves = [
      'rodape-início',
      'rodape-vade mecum',
      'rodape-aulas',
      'rodape-biblioteca',
      'rodape-tutoriais',
    ];
    final centros = [
      for (final c in chaves) tester.getCenter(find.byKey(Key(c))).dx
    ];
    for (var i = 1; i < centros.length; i++) {
      expect(centros[i], greaterThan(centros[i - 1]),
          reason: 'ordem do rodape: ${chaves[i]} depois de ${chaves[i - 1]}');
    }
    expect(find.byKey(const Key('rodape-pílulas')), findsNothing);
    // Padrao abre no Inicio e so ele fica marcado, Vade Mecum sem destaque.
    BoxDecoration selecao(String chave) => _selecaoRodape(tester, chave);
    // Volta a cor cheia da aba selecionada, como antes da
    // onda, ordem de Mason em 2026-12-19: sem fundo claro,
    // sem animacao de agua e so a explosao leve de brilho.
    expect(selecao('rodape-selecao-início').color, corPrincipal);
    expect(find.byKey(const Key('rodape-onda-liquida-início')),
        findsNothing,
        reason: 'rodape sem animacao de onda');
    expect(selecao('rodape-selecao-vade mecum').color, Colors.transparent);
    expect(find.byKey(const Key('rodape-professor')), findsNothing);
    expect(find.text('Tutoriais'), findsOneWidget);
    expect(find.text('Chat'), findsNothing);
    expect(find.byKey(const Key('rodape-chat')), findsNothing);

    // Aulas no centro, normal como os outros itens. Praticar
    // saiu do rodape e continua no Pratique e fixe do Inicio.
    expect(find.byKey(const Key('rodape-praticar')), findsNothing);
    final aulas = tester.getRect(find.byKey(const Key('rodape-aulas')));
    final largura =
        tester.view.physicalSize.width / tester.view.devicePixelRatio;
    expect((aulas.center.dx - largura / 2).abs(), lessThan(24));
    final iconeInicio = tester.getRect(find.descendant(
        of: find.byKey(const Key('rodape-início')),
        matching: find.byIcon(Icons.home_outlined)));
    final iconeAulas = tester.getRect(find.descendant(
        of: find.byKey(const Key('rodape-aulas')),
        matching: find.byKey(const Key('rodape-icone-aulas'))));
    expect((iconeAulas.top - iconeInicio.top).abs(), lessThan(2),
        reason: 'Aulas alinhado com os vizinhos do dock');
    expect(selecao('rodape-selecao-aulas').color, Colors.transparent);
    // Cinco itens iguais em largura e altura, selecionado ou nao,
    // correcao de Mason: o expansivo desalinhava as funcoes.
    // Aulas e escola;
    // Biblioteca e livro aberto.
    await _avancar(tester);
    final selecoes = [
      for (final c in chaves)
        tester.getRect(find.byKey(Key('rodape-selecao-${c.substring(7)}')))
    ];
    for (final selecao in selecoes) {
      // Pilula de 46 centrada no item de 58, deitada, nunca
      // ocupando a altura inteira do dock nem virando circulo.
      expect(selecao.height, closeTo(54, .01));
    }
    // Sem overflow embaixo: a coluna soma 38, o respiro interno
    // soma 4 e a borda soma 2, total 44 dentro da pilula de 46.
    // Com respiro interno de 4 a conta fechava em 48 e o print
    // de Mason mostrou BOTTOM OVERFLOWED BY 2.0 PIXELS.
    expect(tester.takeException(), isNull,
        reason: 'rodape sem overflow de 2 pixels embaixo');
    // Rotulo inteiro dentro da pilula, sem encostar na base.
    final rotuloInicioPilula = tester.getRect(find.descendant(
        of: find.byKey(const Key('rodape-início')),
        matching: find.text('Início')));
    expect(rotuloInicioPilula.bottom,
        lessThan(selecoes.first.bottom - 2),
        reason: 'rotulo dentro da pilula, com folga embaixo');
    for (final selecao in selecoes) {
      expect(selecao.width, closeTo(selecoes.first.width, .01),
          reason: 'cinco funcoes alinhadas, mesma largura');
      expect(selecao.top, closeTo(selecoes.first.top, .01),
          reason: 'cinco funcoes alinhadas, mesmo topo');
      // Nenhuma pilula vira oval cortada na borda do dock,
      // nem a do Inicio selecionado no print de Mason depois
      // da animacao de explosao do rodape.
      expect(selecao.width, greaterThan(selecao.height * 1.3),
          reason: 'pilula deitada, nunca oval cortada');
      expect(selecao.left, greaterThan(12),
          reason: 'pilula dentro do dock, sem corte na esquerda');
      expect(selecao.right, lessThan(largura - 12),
          reason: 'pilula dentro do dock, sem corte na direita');
    }
    for (var i = 1; i < selecoes.length; i++) {
      expect(selecoes[i].center.dx - selecoes[i - 1].center.dx,
          closeTo(selecoes[1].center.dx - selecoes[0].center.dx, .01),
          reason: 'centros das cinco pilulas igualmente espacados');
    }
    expect(find.byIcon(Icons.school_outlined), findsWidgets);
    expect(find.byIcon(Icons.track_changes_outlined), findsNothing);
    expect(find.byKey(const Key('rodape-icone-biblioteca')), findsOneWidget);
    expect(find.byIcon(Icons.menu_book_outlined), findsWidgets);
    await tester.tap(find.byKey(const Key('rodape-vade mecum')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump();
    final vade = tester
        .getRect(find.byKey(const Key('rodape-selecao-vade mecum')));
    final inicio =
        tester.getRect(find.byKey(const Key('rodape-selecao-início')));
    expect(vade.width, closeTo(inicio.width, .01),
        reason: 'selecionar nao expande nem desalinha o rodape'); 
    expect(vade.top, closeTo(inicio.top, .01));
    expect(vade.height, 54);
    // Fundo unico maior que o item, largura mais 6 e 54 de
    // altura, assentado no centro do Vade depois de deslizar.
    final fundoDeslizante = tester
        .getRect(find.byKey(const Key('rodape-selecao-deslizante')));
    expect(fundoDeslizante.width, closeTo(vade.width + 6, .01),
        reason: 'fundo selecionado mais largo que o item');
    expect(fundoDeslizante.height, closeTo(54, .01));
    expect(fundoDeslizante.center.dx, closeTo(vade.center.dx, .01),
        reason: 'fundo deslizante assenta no item selecionado');
    // Icone e rotulo do Vade na mesma linha dos vizinhos.
    final iconeVade = tester.getRect(find.descendant(
        of: find.byKey(const Key('rodape-vade mecum')),
        matching: find.byIcon(Icons.balance_outlined)));
    final rotuloVade = tester.getRect(find.descendant(
        of: find.byKey(const Key('rodape-vade mecum')),
        matching: find.text('Vade Mecum')));
    final rotuloInicio = tester.getRect(find.descendant(
        of: find.byKey(const Key('rodape-início')),
        matching: find.text('Início')));
    // Recaptura o Inicio depois da troca de aba: o retangulo
    // guardado antes da animacao do dock ficava 8 pixels
    // abaixo do assentado e a comparacao media o passado.
    final iconeInicioAgora = tester.getRect(find.descendant(
        of: find.byKey(const Key('rodape-início')),
        matching: find.byIcon(Icons.home_outlined)));
    expect(iconeVade.top, closeTo(iconeInicioAgora.top, .01));
    // Rotulos centrados na mesma caixa de 12: Vade Mecum encolhe
    // pelo FittedBox para caber inteiro na pilula, entao o topo
    // dele nasce abaixo do topo do Inicio, mas o centro dos dois
    // fica na mesma linha dos vizinhos.
    expect(rotuloVade.center.dy, closeTo(rotuloInicio.center.dy, .01),
        reason: 'rotulos do rodape centrados na mesma linha');
    expect(vade.width, greaterThan(vade.height * 1.3),
        reason: 'pilula do Vade deitada, nunca circulo');
    // Fundo cobrindo o titulo inteiro: com canto de estadio
    // o V e o M de Vade Mecum vazavam para fora do verde na
    // altura do rotulo, print de Mason em 2026-12-19. Canto
    // arredondado de 18, mais elegante, com respiro lateral
    // de 7 para o rotulo seguir com margem dentro do fundo.
    expect(selecao('rodape-selecao-vade mecum').borderRadius,
        BorderRadius.circular(20),
        reason: 'fundo do rodape com canto de 18, nunca estadio');
    expect(selecao('rodape-selecao-vade mecum').color,
        corVadeMecum,
        reason: 'fundo na cor cheia verde do Vade Mecum');
    // Fundo verde agora e o deslizante, 6 mais largo que o
    // item e 3 para cada lado: respiro medido nele.
    expect(rotuloVade.left, greaterThanOrEqualTo(fundoDeslizante.left + 6.5),
        reason: 'V de Vade Mecum dentro do fundo verde');
    expect(rotuloVade.right, lessThanOrEqualTo(fundoDeslizante.right - 6.5),
        reason: 'M de Vade Mecum dentro do fundo verde');
    expect(rotuloVade.bottom, lessThan(vade.bottom - 2),
        reason: 'titulo inteiro dentro do fundo, com folga embaixo');
    // Centros dos cinco icones igualmente espacados e na mesma
    // altura, correcao do print de Mason: a coluna com a largura
    // do rotulo encostava na esquerda do item e Aulas e Inicio
    // deslocavam para a esquerda, quebrando o espacamento.
    final caixasIcone = [
      for (final c in chaves)
        tester.getRect(
            find.byKey(Key('rodape-icone-caixa-${c.substring(7)}')))
    ];
    for (var i = 1; i < caixasIcone.length; i++) {
      expect(caixasIcone[i].center.dy,
          closeTo(caixasIcone.first.center.dy, .01),
          reason: 'icones do rodape na mesma altura');
      expect(caixasIcone[i].center.dx - caixasIcone[i - 1].center.dx,
          closeTo(caixasIcone[1].center.dx - caixasIcone[0].center.dx, .01),
          reason: 'icones do rodape igualmente espacados');
    }
    // Selecao do Vade Mecum na cor cheia verde do CF/88,
    // combinando com a capa, sem onda atras do conteudo.
    expect(selecao('rodape-selecao-vade mecum').color,
        corVadeMecum);
    expect(selecao('rodape-selecao-início').color, Colors.transparent);
    expect(find.text('Vade Mecum'), findsWidgets);
  });

  testWidgets('Aulas no centro abre Aulas Interativas e marca a aba',
      (tester) async {
    await _abrirApp(tester);
    await tester.tap(find.byKey(const Key('rodape-aulas')));
    await _avancar(tester);
    await _esperarDeferred(
        tester, find.byKey(const Key('aulas-painel-padrao-inicio')));
    // Titulo da capa em duas linhas, Aulas branca e
    // Interativas em italico amarelo: nao e um Text so.
    expect(find.byKey(const Key('aulas-painel-padrao-inicio')),
        findsOneWidget);
    expect(find.text('Interativas'), findsOneWidget);
    expect(find.byKey(const Key('folha-praticar')), findsNothing);
    BoxDecoration selecao(String chave) => _selecaoRodape(tester, chave);
    // Aulas em amarelo cheio, com icone e texto escuros,
    // nunca branco sobre amarelo.
    expect(selecao('rodape-selecao-aulas').color,
        corAulas);
    final iconeAulas = tester.widget<Icon>(find.descendant(
        of: find.byKey(const Key('rodape-aulas')),
        matching: find.byKey(const Key('rodape-icone-aulas'))));
    expect(iconeAulas.color, const Color(0xFF1C1603));
    final textoAulas = tester.widget<Text>(find.descendant(
        of: find.byKey(const Key('rodape-aulas')),
        matching: find.text('Aulas')));
    expect(textoAulas.style?.color, const Color(0xFF1C1603));
    expect(selecao('rodape-selecao-início').color, Colors.transparent);
    // Aba central nao tem botao voltar na capa: volta pelo
    // rodape, tocando em Inicio.
    await tester.tap(find.byKey(const Key('rodape-início')));
    await _avancar(tester);
    expect(selecao('rodape-selecao-início').color,
        corPrincipal);
    expect(selecao('rodape-selecao-aulas').color, Colors.transparent);
  });

  testWidgets(
      'voltar para o inicio das Aulas mostra o menu de rodape',
      (tester) async {
    await _abrirApp(tester);
    // Simula a aula ou a materia empurrada por cima da casca:
    // enquanto a rota esta aberta, o rodape fica coberto.
    final navegador =
        tester.state<NavigatorState>(find.byType(Navigator).first);
    navegador.push(MaterialPageRoute(
      builder: (_) => const Scaffold(body: Text('Aula aberta')),
    ));
    await _avancar(tester);
    expect(find.text('Aula aberta'), findsOneWidget);
    expect(find.byKey(const Key('rodape-aulas')), findsNothing);
    // Entrar nas Aulas pela aba central fecha a rota empurrada e
    // entrega o inicio das Aulas Interativas com o rodape inteiro.
    VacatioNav.trocarAba?.call(2);
    await _avancar(tester);
    await _esperarDeferred(
        tester, find.byKey(const Key('aulas-painel-padrao-inicio')));
    expect(find.text('Aula aberta'), findsNothing);
    expect(find.byKey(const Key('aulas-painel-padrao-inicio')),
        findsOneWidget);
    for (final chave in [
      'rodape-início',
      'rodape-vade mecum',
      'rodape-aulas',
      'rodape-biblioteca',
      'rodape-tutoriais',
    ]) {
      expect(find.byKey(Key(chave)), findsOneWidget, reason: chave);
    }
    BoxDecoration selecao(String chave) => _selecaoRodape(tester, chave);
    expect(selecao('rodape-selecao-aulas').color,
        corAulas);
  });

  testWidgets('Biblioteca vermelha e Tutoriais azul no rodape e na capa',
      (tester) async {
    await _abrirApp(tester);
    BoxDecoration selecao(String chave) => _selecaoRodape(tester, chave);
    await tester.tap(find.byKey(const Key('rodape-biblioteca')));
    // Primeiro quadro liga o zoom, que nasce em 1 sem encolher
    // de repente e sobe ate 1,08, correcao da piscada de
    // 2026-12-21: sem ele o pump unico media o nascimento.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 140));
    double escalaRodapeBiblioteca() => tester
        .widget<Transform>(
            find.byKey(const Key('rodape-biblioteca-zoom-escala')))
        .transform
        .storage[0];
    expect(find.byKey(const Key('rodape-biblioteca-zoom')), findsOneWidget);
    expect(escalaRodapeBiblioteca(), greaterThan(1));
    await _avancar(tester);
    expect(escalaRodapeBiblioteca(), 1);
    expect(selecao('rodape-selecao-biblioteca').color,
        corPrincipal);
    await tester.tap(find.byKey(const Key('rodape-tutoriais')));
    await _avancar(tester);
    // Tutoriais e rota deferred: loadLibrary anda no relogio
    // real, pump falso sozinho nao carrega a biblioteca.
    // Intercala tempo real e quadro ate o painel nascer, com
    // teto, igual ao padrao das Aulas continuar.
    for (var i = 0;
        i < 240 &&
            find.byKey(const Key('tutoriais-painel-azul')).evaluate().isEmpty;
        i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)));
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(selecao('rodape-selecao-tutoriais').color,
        corTutoriais);
    expect(selecao('rodape-selecao-biblioteca').color, Colors.transparent);
    // Painel de Tutoriais com imagem hero azul no padrao das
    // capas do rodape e sem botao voltar dentro, ordem de Mason
    // em 2026-12-19. Nao e mais o PainelFuncaoVacatio generico.
    expect(find.byKey(const Key('tutoriais-painel-azul')), findsOneWidget);
    expect(find.byType(PainelFuncaoVacatio), findsNothing);
    expect(
        find.descendant(
            of: find.byKey(const Key('tutoriais-painel-azul')),
            matching: find.byKey(const Key('painel-funcao-voltar'))),
        findsNothing,
        reason: 'sem voltar dentro do painel de Tutoriais');
    final capaTutoriais = tester.widget<Image>(
        find.byKey(const Key('tutoriais-capa-hero')));
    expect(_assetDaImagem(capaTutoriais),
        'assets/images/tutoriais-hero.webp');
    expect(capaTutoriais.errorBuilder, isNotNull);
    final ondaTutoriais = tester.widget<OndaPainelVacatio>(find.descendant(
        of: find.byKey(const Key('tutoriais-painel-azul')),
        matching: find.byKey(const Key('painel-funcao-onda'))));
    expect(ondaTutoriais.cor, corTutoriais,
        reason: 'onda da base da Biblioteca, azul em Tutoriais');
    expect(find.byKey(const Key('tutoriais-busca')), findsOneWidget);
  });

  testWidgets('alternar rodape explode brilho leve na cor da funcao',
      (tester) async {
    await _abrirApp(tester);
    ExplosaoBrilhoRodape efeito(String chave) =>
        tester.widget<ExplosaoBrilhoRodape>(find.byKey(Key(chave)));
    double progresso(String chave) => (tester
            .widget<CustomPaint>(find.descendant(
                of: find.byKey(Key(chave)),
                matching: find.byType(CustomPaint)))
            .painter! as PintorExplosaoBrilhoRodape)
        .progresso;
    // Abertura do app nao explode: geracao zero e progresso final.
    expect(efeito('rodape-brilho-início').geracao, 0);
    expect(progresso('rodape-brilho-início'), 1);
    final centroInicio = tester
        .getCenter(find.byKey(const Key('rodape-selecao-início')))
        .dx;
    final centroVade = tester
        .getCenter(find.byKey(const Key('rodape-selecao-vade mecum')))
        .dx;
    await tester.tap(find.byKey(const Key('rodape-vade mecum')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    // Fundo desliza de um lado para o outro: no meio do caminho
    // o centro dele esta entre Inicio e Vade, nunca pula direto.
    final centroDeslizando = tester
        .getCenter(find.byKey(const Key('rodape-selecao-deslizante')))
        .dx;
    expect(centroDeslizando, greaterThan(centroInicio),
        reason: 'fundo selecionado desliza para o lado');
    expect(centroDeslizando, lessThan(centroVade),
        reason: 'fundo selecionado ainda a caminho do Vade');
    await tester.pump(const Duration(milliseconds: 60));
    // Vade explode no verde do CF/88, no meio da animacao.
    expect(efeito('rodape-brilho-vade mecum').cor, corVadeMecum);
    expect(efeito('rodape-brilho-vade mecum').ativo, isTrue);
    expect(efeito('rodape-brilho-vade mecum').geracao, 1);
    expect(progresso('rodape-brilho-vade mecum'), greaterThan(0));
    expect(progresso('rodape-brilho-vade mecum'), lessThan(1));
    await _avancar(tester);
    expect(progresso('rodape-brilho-vade mecum'), 1,
        reason: 'brilho some sozinho, nao fica aceso');
    expect(
        tester.getRect(find.byKey(const Key('rodape-selecao-vade mecum'))).height,
        closeTo(54, .01),
        reason: 'explosao nao muda a altura da pilula do rodape'); 
    // Alternar de novo explode na cor da nova funcao, amarelo.
    await tester.tap(find.byKey(const Key('rodape-aulas')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 140));
    expect(efeito('rodape-brilho-aulas').cor, corAulas);
    expect(efeito('rodape-brilho-aulas').geracao, 2);
    expect(progresso('rodape-brilho-aulas'), lessThan(1));
    expect(efeito('rodape-brilho-vade mecum').ativo, isFalse);
    expect(progresso('rodape-brilho-vade mecum'), 1);
    await _avancar(tester);
    // Pressionar a aba ja aberta volta ao topo e tambem faz
    // a explosao leve de brilho, ordem de Mason em 2026-12-19.
    await tester.tap(find.byKey(const Key('rodape-aulas')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 140));
    expect(efeito('rodape-brilho-aulas').geracao, 3);
    expect(progresso('rodape-brilho-aulas'), greaterThan(0));
    expect(progresso('rodape-brilho-aulas'), lessThan(1),
        reason: 'pressionar a aba aberta explode brilho leve');
    expect(efeito('rodape-brilho-aulas').raio, 20,
        reason: 'explosao acompanha o canto arredondado');
  });

  testWidgets('rodape sem onda, cor cheia e so explosao de brilho',
      (tester) async {
    await _abrirApp(tester);
    BoxDecoration selecao(String chave) => _selecaoRodape(tester, chave);
    // Correcao de Mason em 2026-12-19: nao precisa da
    // animacao de onda no rodape. Volta a cor que selecionava
    // antes, cheia na pilula, e fica so a explosao leve.
    for (final chave in [
      'rodape-onda-liquida-dock',
      'rodape-onda-liquida-início',
      'rodape-onda-liquida-vade mecum',
      'rodape-onda-liquida-aulas',
      'rodape-onda-liquida-biblioteca',
      'rodape-onda-liquida-tutoriais',
    ]) {
      expect(find.byKey(Key(chave)), findsNothing, reason: chave);
    }
    expect(selecao('rodape-selecao-início').color, corPrincipal);
    await tester.tap(find.byKey(const Key('rodape-vade mecum')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 140));
    expect(selecao('rodape-selecao-vade mecum').color, corVadeMecum,
        reason: 'Vade na cor cheia verde, sem fundo claro de onda');
    expect(selecao('rodape-selecao-vade mecum').borderRadius,
        BorderRadius.circular(20),
        reason: 'canto arredondado elegante continua');
    final efeito = tester.widget<ExplosaoBrilhoRodape>(
        find.byKey(const Key('rodape-brilho-vade mecum')));
    expect(efeito.cor, corVadeMecum);
    expect(efeito.ativo, isTrue);
    expect(efeito.geracao, 1,
        reason: 'so a explosao de brilho anima o fundo');
    // Altura final depois da animacao de 340ms da pilula:
    // no meio dela o retangulo ainda esta assentando. Fundo
    // deslizante maior de Mason em 2026-12-21: 54, nao 46.
    await _avancar(tester);
    expect(
        tester.getRect(find.byKey(const Key('rodape-selecao-vade mecum'))).height,
        closeTo(54, .01));
    expect(tester.takeException(), isNull);
  });

  testWidgets('explosao do rodape respeita reducao de movimento', 
      (tester) async {
    Widget app(int geracao) => MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: Scaffold(
              body: Center(
                child: SizedBox(
                  width: 96,
                  height: 58,
                  child: ExplosaoBrilhoRodape(
                    cor: corTutoriais,
                    ativo: true,
                    geracao: geracao,
                  ),
                ),
              ),
            ),
          ),
        );
    await tester.pumpWidget(app(0));
    await tester.pumpWidget(app(1));
    await tester.pump(const Duration(milliseconds: 140));
    final pintor = tester
            .widget<CustomPaint>(find.descendant(
                of: find.byType(ExplosaoBrilhoRodape),
                matching: find.byType(CustomPaint)))
            .painter!
        as PintorExplosaoBrilhoRodape;
    expect(pintor.cor, corTutoriais);
    expect(pintor.progresso, 1,
        reason: 'reducao de movimento nasce no estado final, sem explodir');
  });

  testWidgets('Inicio funcoes Explorar sem banner e sem Areas, Vade com capa',
      (tester) async {
    await _abrirApp(tester);
    expect(find.text('EXPLORAR CATÁLOGO'), findsNothing);
    expect(find.text('Recomendação do dia'), findsNothing);
    expect(find.byKey(const Key('inicio-explorar')), findsNothing);
    expect(find.text('ÁREAS DO DIREITO'), findsNothing);
    // Hierarquia de uso diario de 2026-12-21: Continue,
    // Pratique e fixe, Aprenda em audio, Ferramentas pelo
    // main, Para agora, Mergulhe e Fique por dentro.
    await tester.scrollUntilVisible(find.text('PRATIQUE E FIXE'), 300,
        scrollable: find.byType(Scrollable).first);
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('PRATIQUE E FIXE'), findsOneWidget);
    expect(find.byKey(const Key('inicio-pratique-carrossel')),
        findsOneWidget);
    await tester.scrollUntilVisible(find.text('APRENDA EM ÁUDIO'), 300,
        scrollable: find.byType(Scrollable).first);
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('APRENDA EM ÁUDIO'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('FERRAMENTAS'), 300,
        scrollable: find.byType(Scrollable).first);
    await tester.pump(const Duration(milliseconds: 400));
    // Ferramentas abre em ordem aleatoria a cada abertura,
    // ordem de Mason em 2026-12-21: so tres cards nascem na
    // tela, entao Dicionario e Radar se conferem no catalogo
    // unico que o carrossel consome, nao no texto visivel.
    // Horus e Offline fora de Ferramentas, regra 534.
    expect(find.byType(FerramentasVacatio), findsOneWidget);
    final rotulosFerramentas =
        catalogoFerramentas.map((f) => f.labelCurto).toList();
    expect(rotulosFerramentas, contains('Dicionário'));
    expect(rotulosFerramentas, contains('Radar Jurídico'));
    expect(rotulosFerramentas, isNot(contains('Horus')));
    expect(rotulosFerramentas, isNot(contains('Offline')));
    expect(rotulosFerramentas, isNot(contains('Professor')));
    expect(rotulosFerramentas, isNot(contains('Biblioteca')));
    expect(
        find.descendant(
            of: find.byType(FerramentasVacatio),
            matching: find.text('Professor')),
        findsNothing);
    expect(
        find.descendant(
            of: find.byType(FerramentasVacatio),
            matching: find.text('Biblioteca')),
        findsNothing);
    await tester.scrollUntilVisible(find.text('AUDIOBOOKS'), 300,
        scrollable: find.byType(Scrollable).first);
    await tester.pump(const Duration(milliseconds: 400));
    // Para agora saiu do Inicio, ordem de Wesley em 2026-12-23.
    expect(find.text('PARA AGORA'), findsNothing);
    expect(find.byKey(const Key('explorar-professor')), findsNothing);
    expect(find.byKey(const Key('explorar-chat-juridico')), findsNothing);
    expect(find.byKey(const Key('explorar-horus')), findsNothing);
    expect(find.text('ÁREAS DO DIREITO'), findsNothing);
    await tester.tap(find.byKey(const Key('rodape-vade mecum')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump();
    await tester.scrollUntilVisible(find.text('EXPLORAR CATÁLOGO'), 300,
        scrollable: find
            .descendant(
                of: find.byType(TelaVadeMecum),
                matching: find.byType(Scrollable))
            .first);
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('EXPLORAR CATÁLOGO'), findsOneWidget);
    // Ferramentas ja esta no Inicio, nao repete no Vade Mecum.
    expect(
        find.descendant(
            of: find.byType(TelaVadeMecum),
            matching: find.byType(FerramentasVacatio)),
        findsNothing);
    expect(
        find.descendant(
            of: find.byType(TelaVadeMecum), matching: find.text('FERRAMENTAS')),
        findsNothing);
    final scrollVade = find
        .descendant(
            of: find.byType(TelaVadeMecum),
            matching: find.byWidgetPredicate((w) =>
                w is Scrollable && w.axisDirection == AxisDirection.down))
        .first;
    tester.state<ScrollableState>(scrollVade).position.jumpTo(0);
    await tester.pump();
    await _avancar(tester);
    expect(find.byKey(const Key('capa-vade-comentado-hero')),
        findsOneWidget);
    final capaVade = tester.widget<Image>(
        find.byKey(const Key('capa-vade-comentado-hero')));
    expect(_assetDaImagem(capaVade),
        'assets/images/vade-comentado-hero.webp');
    // Trava da troca de 2026-12-19: o asset embutido precisa ser a
    // nova imagem da Constituicao aberta enviada por Mason, nao a
    // capa anterior de mesmo caminho. O tamanho exato do WebP
    // otimizado separa as duas versoes sem depender do preview.
    final capaVadeBytes =
        await rootBundle.load('assets/images/vade-comentado-hero.webp');
    expect(capaVadeBytes.lengthInBytes, 119290);
    expect(capaVade.errorBuilder, isNotNull);
    expect(capaVade.alignment, const Alignment(.18, 0));
    // Ordem de Mason em 2026-12-19: capa do Vade Comentado com a
    // nova imagem enviada por ele da familia levantando a
    // Constituicao aberta diante do Congresso Nacional, mantendo o
    // degrade meio
    // preto dentro da imagem, da esquerda para a direita, para o
    // titulo sobressair e sumindo antes dos rostos. Sem veu verde
    // ou vermelho cobrindo a capa inteira.
    expect(find.byKey(const Key('veu-verde-vade-mecum')), findsNothing);
    expect(find.byKey(const Key('veu-vermelho-vade-mecum')), findsNothing);
    expect(find.byKey(const Key('veu-preto-vade-mecum')), findsNothing);
    final degradeVade = tester.widget<DecoratedBox>(
        find.byKey(const Key('degrade-preto-vade-comentado')));
    final gradienteVade =
        (degradeVade.decoration as BoxDecoration).gradient as LinearGradient;
    expect(gradienteVade.begin, Alignment.centerLeft);
    expect(gradienteVade.end, Alignment.centerRight);
    expect(gradienteVade.colors, const [
      Color(0x99000000),
      Color(0x66000000),
      Color(0x26000000),
      Color(0x00000000),
    ]);
    expect(gradienteVade.stops, const [0, .42, .72, 1]);
    // Titulo um pouco mais para baixo no celular: nasce a 64 do
    // topo do painel, nao mais a 32, sem encostar na base.
    final topoPainelVade =
        tester.getTopLeft(find.byType(PainelHeroVacatio)).dy;
    final topoTituloVade = tester
        .getTopLeft(find.byKey(const Key('vade-titulo-primeira-linha')))
        .dy;
    expect(topoTituloVade - topoPainelVade, greaterThanOrEqualTo(60));
    final botoesPainel = tester
        .widgetList<BotaoPainel>(find.descendant(
            of: find.byType(PainelHeroVacatio),
            matching: find.byType(BotaoPainel)))
        .toList();
    // No painel do Vade fica so o sino, ordem de Mason em
    // 2026-12-19: menu so na capa do Inicio, Favoritos virou
    // funcao da fileira abaixo da busca e o icone Desktop saiu
    // do painel do Vade. Um botao so, o de Notificacoes.
    expect(botoesPainel.length, 1,
        reason: 'painel do Vade so com o sino de notificacoes');
    expect(botoesPainel.single.rotulo, 'Notificações');
    expect(botoesPainel.single.icone, Icons.notifications_none);
    // Painel e rodape no mesmo verde do icone CF/88 do Dia a Dia.
    expect(corVadeMecum, const Color(0xFF10B981));
    for (final botao in botoesPainel) {
      expect(botao.corFundo, const Color(0xFF10B981));
      expect(botao.corBorda, const Color(0xFF10B981));
      expect(botao.corBadge, const Color(0xFF10B981));
    }
    expect(
        find.descendant(
            of: find.byType(PainelHeroVacatio),
            matching: find.byType(BrilhoAmbiente)),
        findsOneWidget);
    expect(
        find.descendant(
            of: find.byType(TelaVadeMecum), matching: find.byType(Image)),
        findsWidgets);
    expect(find.text('Vade Mecum'), findsWidgets);
    expect(find.text('Estudos Jurídicos'), findsNothing);
    expect(find.text('USO PROFISSIONAL'), findsNothing);
    expect(tester.getSize(find.byType(PainelHeroVacatio)).height, 250);
    await tester.scrollUntilVisible(find.text('ÁREAS DO DIREITO'), 300,
        scrollable: find
            .descendant(
                of: find.byType(TelaVadeMecum),
                matching: find.byType(Scrollable))
            .first);
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('ÁREAS DO DIREITO'), findsOneWidget);
  });

  testWidgets('menu mobile igual ao SideMenu real, sem grupo Funcoes',
      (tester) async {
    _celular(tester);
    await tester.pumpWidget(const MaterialApp(home: TelaMenuLateral()));
    await tester.pump();
    expect(find.text('Menu'), findsOneWidget);
    expect(find.text('Perfil'), findsOneWidget);
    expect(find.text('Planos'), findsOneWidget);
    expect(find.text('PRO'), findsOneWidget);
    expect(find.text('Avaliar o app'), findsOneWidget);
    expect(find.text('Ferramentas'), findsNothing);
    expect(find.text('Estudar'), findsNothing);
    await tester.scrollUntilVisible(find.text('Suporte'), 200,
        scrollable: find.byType(Scrollable).first);
    expect(find.text('CONTA'), findsOneWidget);
    expect(find.text('Suporte'), findsOneWidget);
    // Sem login nao e admin: Funcoes Admin nao aparece, igual ao real.
    expect(find.text('Funções Admin'), findsNothing);
    await tester.scrollUntilVisible(find.text('Sair'), 200,
        scrollable: find.byType(Scrollable).first);
    expect(find.text('Sobre o App'), findsOneWidget);
    expect(find.text('Atualizações'), findsOneWidget);
    expect(find.text('Sair'), findsOneWidget);
    expect(emailAdminVacatio('wn7corporation@gmail.com'), isTrue);
    expect(emailAdminVacatio('outro@gmail.com'), isFalse);
    expect(rotasAlunoVacatio, contains('/ferramentas'));
    expect(rotasAlunoVacatio, contains('/anotacoes'));
  });

  testWidgets('menu admin Premium nao mostra FREE nem Atualizar',
      (tester) async {
    _celular(tester);
    await tester.pumpWidget(
        MaterialApp(home: TelaMenuLateral(gateway: _GatewayMenuPremiumFake())));
    await tester.pump();
    await tester.pump();
    expect(find.text('Wesley'), findsOneWidget);
    expect(find.text('wn7corporation@gmail.com'), findsOneWidget);
    // Regra 510: topo do Menu so perfil, sem selo nem botao de
    // assinatura. A tag ANUAL aparece uma vez, em Minha assinatura.
    expect(find.byKey(const Key('menu-selo-plano')), findsNothing);
    expect(find.byKey(const Key('menu-botao-plano')), findsNothing);
    expect(find.text('ANUAL'), findsOneWidget);
    expect(find.text('FREE'), findsNothing);
    expect(find.text('Atualizar'), findsNothing);
    expect(find.text('Assinatura'), findsNothing);
    expect(find.text('Minha assinatura'), findsOneWidget);
    expect(find.text('Planos'), findsNothing);
    await tester.scrollUntilVisible(find.text('Funções Admin'), 200,
        scrollable: find.byType(Scrollable).first);
    expect(find.text('Funções Admin'), findsOneWidget);
  });
}
