import 'registro_erros.dart';
import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import 'fase2_conta_local.dart';
import 'google_servicos_base.dart';
import 'inicializacao.dart';
import 'notificacao_progresso_leitura.dart' deferred as notificacao_progresso;
import 'tema_estudos.dart';
import 'biblioteca_modelo.dart';
import 'meu_espaco_modelos.dart';
import 'modelos_lei.dart';
export 'modelos_lei.dart';
import 'splash.dart';

export 'tema_estudos.dart';
import 'transicoes_pagina.dart';
import 'rolagem_fluida.dart';
import 'formula_artefato.dart';
import 'formula_cp1a5.dart';
import 'offline_downloads.dart'
    show ServicoDownloadsOfflineVacatio;
import 'constituicoes_antigas.dart';

export 'constituicoes_antigas.dart' show ehConstituicaoAntiga;
import 'artigo_lista_animacao_vacatio.dart';
import 'presenca_admin.dart' show RastreadorPresencaEstudos;
import 'artigo_micro_animacao.dart';
import 'catalogo_rotas.dart';
import 'rotas_canonicas.dart';
import 'conteudo_remoto.dart';
import 'deep_links.dart';
import 'conta_comum.dart' show normalizarEmailVacatio;
import 'secoes_inicio.dart';
import 'horus_modelos.dart' show AbaHorus;
import 'inicio.dart';
import 'pdf_abertura_progressiva.dart';
import 'player_global.dart';
import 'player_notificacao.dart';
import 'numero_artigo_helper.dart';
import 'conta_servicos.dart';
import 'desktop_vacatio.dart';
import 'ferramentas_carrossel.dart';
import 'design_vacatio.dart';
import 'login.dart';
import 'notificacoes_conta.dart';
import 'aviso_boletim_novo.dart';
import 'onboarding.dart';
import 'player_audio.dart';
import 'professor_modelos.dart' show LeiProfessor, ModoProfessor;
import 'r2_compartilhado.dart';
import 'url_estrategia.dart';
import 'rotas_deferred.dart';
import 'filmes_capas.dart';
import 'icones_lei_pilulas.dart';
import 'versao_app.dart';

export 'rotas_deferred.dart' show TelaCompartilhadoVacatio;
export 'deep_links.dart'
    show
        DeepLinkBootstrapVacatio,
        EntregaDeepLinkVacatio,
        RotaDeepLinkVacatio,
        TipoRotaVacatio,
        analisarDeepLinkVacatio,
        destinoPushVacatio,
        urlArtigoCompartilhavelVacatio,
        urlSmartLinkVacatio;
export 'rotas_deferred.dart' show TelaNewsletterVacatio;
export 'rotas_deferred.dart' show TelaPerfilVacatio, TelaPlanosVacatio, TelaConfiguracoesVacatio;
export 'rotas_deferred.dart' show TelaEstudarVacatio, TelaPraticarVacatio;
export 'rotas_deferred.dart' show TelaEstudosVacatio;
export 'rotas_deferred.dart'
    show TelaPraticarAreaVacatio, TelaPraticarLeiVacatio, TelaPraticarSessaoVacatio;
export 'rotas_deferred.dart' show TelaChatHorus, TelaLicoes, TelaQuestoes;
export 'rotas_deferred.dart' show TelaPraticarOpcoesVacatio;
export 'rotas_deferred.dart' show TelaFeedDesktop;
export 'secoes_inicio.dart' show SecoesInicioVacatio;
export 'rotas_deferred.dart' show TelaFerramentasVacatio;
export 'ferramentas_painel.dart' show PainelFuncaoVacatio;
export 'rotas_deferred.dart' show TelaHorus;
export 'inicio.dart'
    show
        TelaInicio,
        SecaoAprendaDoSeuJeitoVacatio,
        atividadesNoDiaInicio,
        metaDiariaInicio,
        saudacaoInicio,
        semanaInicio,
        sequenciaDiasInicio;
export 'rotas_deferred.dart' show TelaApresentacaoLivro, TelaOutrasNormas;
export 'rotas_deferred.dart' show TelaProfessor;
export 'professor_modelos.dart' show ModoProfessor;
export 'player_global.dart' show PlayerGlobalVacatio, MiniplayerGlobalVacatio;
export 'rotas_deferred.dart' show TelaResumosJuridicos;
export 'rotas_deferred.dart' show TelaBoletins;
export 'rotas_deferred.dart' show TelaDicionario;
export 'rotas_deferred.dart' show TelaDocumentosPrime;
export 'rotas_deferred.dart' show TelaNovidades;
export 'rotas_deferred.dart'
    show
        TelaRadar,
        TelaRadares,
        TelaRadarLegislativo,
        TelaRadar360,
        TelaRadarDeputados,
        TelaRadarVotacoes,
        TelaRadarRankings,
        TelaRadarProposicoes,
        TelaRadarDeputadoDetalhe,
        TelaRadarPLDetalhe;
export 'rotas_deferred.dart'
    show TelaSuporteVacatio, TelaSobreVacatio, TelaDocumentoLegalDeferred;

part 'catalogo_leis.dart';

/// Configuracoes com Lembretes de estudo abrindo a tela real de
/// /ajustes/lembretes, user_reminders e agendamento no aparelho.
Widget telaConfiguracoesVacatio() => Builder(
      builder: (context) => TelaConfiguracoesVacatio(
        onLembretes: () => Navigator.push(
            context,
            MaterialPageRoute(
                builder: (_) => const TelaLembretesEstudoVacatio())),
      ),
    );

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Cache de imagens decodificadas com teto proprio: o padrao
  // guarda ate 1000 imagens e capas grandes expulsavam as
  // miniaturas da tela, forcando decodificar de novo ao rolar.
  PaintingBinding.instance.imageCache
    ..maximumSize = 240
    ..maximumSizeBytes = 72 << 20;
  configurarUrlEstudos();
  // Primeiro quadro imediato, ordem de Mason em 2026-12-23: a
  // splash do sistema com o icone nao fica segundos na tela
  // esperando Supabase e Firebase. A inicializacao corre atras
  // da splash Flutter com a logo redonda completa, e quem le
  // Supabase.instance ou FirebaseMessaging espera este sinal.
  InicializacaoEstudos.comecar();
  // Notificacao de midia igual a do Spotify: sair do aplicativo
  // nao para o audio do player global e a barra de notificacao
  // mostra capa, titulo e controles do que esta tocando.
  // Erro aqui nao derruba a abertura: a funcao registra e
  // limpa o futuro para tentar de novo no proximo play.
  // Aguardado antes do runApp, como a documentacao oficial do
  // audio_service pede: AudioService.init completo antes da
  // primeira tela. Correcao de 2026-12-23: sem await, o anuncio
  // de tocando podia sair antes de o tratador existir no
  // sistema e nenhuma notificacao aparecia ao sair do
  // aplicativo no Galaxy. Teto de 1,5 segundo para servico
  // travado nao segurar a splash: vencido, a inicializacao
  // continua atras e todo play aguarda o mesmo futuro pelo
  // gancho garantirNotificacaoMidia antes de tocar.
  try {
    await iniciarNotificacaoPlayerGlobal().timeout(
      const Duration(milliseconds: 1500),
    );
  } catch (_) {
    // Abertura segue; o play tenta de novo aguardando.
  }
  // Firebase e Supabase sobem em paralelo, nao um esperando o outro.
  final firebaseInicial = kIsWeb
      ? Future<void>.value()
      : () async {
          try {
            await Firebase.initializeApp()
                .timeout(const Duration(milliseconds: 900));
          } catch (erro, stack) {
            registrarErroEstudos(erro, stack, 'main');
          }
        }();
  // Sem await antes do runApp: backend lento ou fora nao prende
  // a primeira tela nem a splash do sistema. A splash Flutter
  // pinta na hora e so monta a tela de baixo, com o portao de
  // autenticacao, quando este futuro concluir. Teto de 1,8 s
  // igual ao anterior: vencido, o aplicativo abre e as telas
  // tratam a falta de sessao e de rede nos estados proprios.
  final supabaseInicial = supabaseAnonKey.isEmpty
      ? Future<void>.value()
      : () async {
          try {
            await Supabase.initialize(
                    url: supabaseUrl, publishableKey: supabaseAnonKey)
                .timeout(const Duration(milliseconds: 1800));
          } catch (erro, stack) {
            registrarErroEstudos(erro, stack, 'main-supabase');
          }
        }();
  unawaited(() async {
    await Future.wait([firebaseInicial, supabaseInicial]);
    InicializacaoEstudos.concluir();
    unawaited(atualizarQuantidadeNotificacoesEstudos());
    // Regra 536: abertura logada com permissao ja dada registra
    // o token de push, sem pedir permissao fora de contexto.
    // Canais de notificacao criados na abertura, sem permissao,
    // para push fechado cair no canal certo, preparo 2026-12-24.
    unawaited(LembreteService.garantirCanais());
    unawaited(PushService.registrarSePermitido());
    // Regra 699: notificacao local com barra de porcentagem
    // de livro e audiobook em andamento, reagendada na
    // abertura com a porcentagem fresca, piloto so nele.
    unawaited(notificacao_progresso.loadLibrary().then(
        (_) => notificacao_progresso.NotificacaoProgressoLeitura.reagendar()));
  }());
  // Nao segura o primeiro quadro nem a splash esperando o Firebase:
  // ServicosGoogleEstudos sobe assim que o Firebase terminar.
  unawaited(() async {
    await firebaseInicial;
    await ServicosGoogleEstudos.iniciar(navegador: _navegadorRaizVacatio);
  }());
  // Biblioteca instantanea: cache do aparelho e indice das capas
  // de livros empacotadas aquecidos na abertura, sem segurar a
  // primeira tela.
  // Grifo pronto nao baixa na abertura, so na lei aberta.
  WidgetsBinding.instance.addPostFrameCallback((_) {
    unawaited(BibliotecaCache.homePersistida());
    unawaited(CapasEmbutidas.carregar());
  });
  runApp(const VacatioApp());
}

final _navegadorRaizVacatio = GlobalKey<NavigatorState>();

/// URL e presença admin andam juntas. Toda troca de aba, item do
/// desktop, deep link e rota nomeada que sincroniza a barra de
/// endereço também atualiza a função atual do sinal online de 5
/// minutos, sem cada tela precisar lembrar de avisar.
void sincronizarUrlEpresencaEstudos(String caminho) {
  sincronizarUrlEstudos(caminho);
  RastreadorPresencaEstudos.atualizarRota(caminho);
}

/// Abrir o leitor da Biblioteca no deslize solido global, com
/// so a capa do livro voando pelo Hero padrao do Flutter, do
/// detalhe para a miniatura do leitor. As primeiras paginas do
/// PDF ja carregam na abertura progressiva do leitor.
AbrirPdfLivro abrirPdfLivroBiblioteca(BuildContext context,
        {NavigatorState? navegador}) =>
    (titulo, url, livro, {heroTagCapa}) {
      (navegador ?? Navigator.of(context)).push(
        RotaPaginaEstudos(
          builder: (_) => TelaPdf(
              titulo: titulo,
              url: url,
              livro: livro,
              heroTagCapa: heroTagCapa),
        ),
      );
    };

/// Roteador por URL: /biblioteca, /videoaulas,
/// /estudos/questoes e as demais funcoes abrem direto depois do
/// login. Publica abre direto; protegida espera na fila.
Route<dynamic> _gerarRotaEstudos(RouteSettings settings) {
          final nome = settings.name ?? '/';
          final apresentacao =
              RegExp(r'^/apresentacao/([^/]+)$').firstMatch(nome);
          if (apresentacao != null) {
            return MaterialPageRoute(
              settings: settings,
              builder: (_) => SplashVacatio(
                  child: PortaoAuthVacatio(
                      child: TelaApresentacaoLivro(
                          apresentacaoId: apresentacao.group(1)!))),
            );
          }
          final normas = RegExp(r'^/normas/([^/]+)$').firstMatch(nome);
          if (normas != null) {
            return MaterialPageRoute(
              settings: settings,
              builder: (_) => SplashVacatio(
                  child: PortaoAuthVacatio(
                      child: TelaOutrasNormas(slug: normas.group(1)!))),
            );
          }
          if (nome == '/termos' || nome == '/privacidade') {
            return MaterialPageRoute(
              settings: settings,
              builder: (_) => SplashVacatio(
                  child: TelaDocumentoLegalDeferred(
                      tipo: nome.substring(1))),
            );
          }
          if (nome == '/desktop') {
            return MaterialPageRoute(
              settings: settings,
              builder: (_) => const SplashVacatio(
                  child: PortaoAuthVacatio(
                      child: TelaDesktopPromoVacatio())),
            );
          }
          final rota = analisarDeepLinkVacatio(nome);
          Widget tela;
          if (rota == null || nome == '/') {
            tela = const SplashVacatio(
                child: PortaoAuthVacatio(child: TelaPrincipal()));
          } else if (rota.tipo == TipoRotaVacatio.desktopLink) {
            // Sem splash nesta rota: espera a inicializacao atras
            // do fundo aprovado, porque a tela le Supabase.instance.
            tela = _AguardandoInicializacao(
              child: TelaDesktopLinkVacatio(
                token: rota.token ?? '',
                onFechar: () => _navegadorRaizVacatio.currentState
                    ?.pushNamedAndRemoveUntil('/', (_) => false),
              ),
            );
          } else if (rota.tipo == TipoRotaVacatio.resetPassword) {
            tela = _AguardandoInicializacao(
              child: TelaResetSenhaDeepLinkVacatio(
                parametros: rota.parametros,
                onConcluido: () => _navegadorRaizVacatio.currentState
                    ?.pushNamedAndRemoveUntil('/', (_) => false),
              ),
            );
          } else {
            if (EntregaDeepLinkVacatio.temDestino) {
              // Rota nomeada com o aplicativo ja aberto entrega
              // para a casca viva e devolve rota vazia que se
              // remove, sem montar segunda casca inteira por
              // cima do destino. Auditoria de 2026-12-19.
              // Entrega no pos-quadro: entregar sincrono aqui
              // fazia setState, push e leitura herdada durante
              // a geracao da rota, no meio do build do Navigator.
              WidgetsBinding.instance.addPostFrameCallback(
                  (_) => EntregaDeepLinkVacatio.entregar(rota));
              return _RotaEntregaDeepLink(settings);
            }
            WidgetsBinding.instance.addPostFrameCallback(
                (_) => EntregaDeepLinkVacatio.entregar(rota));
            tela = const SplashVacatio(
                child: PortaoAuthVacatio(child: TelaPrincipal()));
          }
          return MaterialPageRoute(settings: settings, builder: (_) => tela);
}

/// Espera a inicializacao de Supabase e Firebase atras do fundo
/// aprovado, sem montar a tela que le Supabase.instance no
/// initState. So para rota inicial sem splash; nas demais a
/// propria SplashVacatio segura a tela de baixo.
class _AguardandoInicializacao extends StatefulWidget {
  const _AguardandoInicializacao({required this.child});

  final Widget child;

  @override
  State<_AguardandoInicializacao> createState() =>
      _AguardandoInicializacaoState();
}

class _AguardandoInicializacaoState extends State<_AguardandoInicializacao> {
  bool _pronto = InicializacaoEstudos.concluida;

  @override
  void initState() {
    super.initState();
    if (!_pronto) {
      unawaited(InicializacaoEstudos.pronta.then((_) {
        if (mounted) setState(() => _pronto = true);
      }));
    }
  }

  @override
  Widget build(BuildContext context) => _pronto
      ? widget.child
      : const ColoredBox(
          color: Color(0xFF160306),
          child: SizedBox.expand(key: Key('aguardando-inicializacao')),
        );
}

/// Rota vazia da entrega de deep link com a casca viva: nao
/// pinta nada, nao anima e se remove no primeiro quadro,
/// deixando so o destino empurrado pela casca.
class _RotaEntregaDeepLink extends PageRouteBuilder<void> {
  _RotaEntregaDeepLink(RouteSettings settings)
      : super(
          settings: settings,
          opaque: false,
          barrierColor: null,
          transitionDuration: Duration.zero,
          reverseTransitionDuration: Duration.zero,
          pageBuilder: (context, animation, secondaryAnimation) =>
              Builder(builder: (context) {
            // Rota lida no build, nunca no pos-quadro.
            final rota = ModalRoute.of(context);
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (rota != null && context.mounted) {
                Navigator.of(context).removeRoute(rota);
              }
            });
            return const SizedBox.shrink();
          }),
          transitionsBuilder:
              (context, animation, secondaryAnimation, child) => child,
        );
}

class _ObservadorUrlEstudos extends NavigatorObserver {
  void _sincronizar(Route<dynamic>? rota) {
    final nome = rota?.settings.name;
    if (nome != null && nome.startsWith('/'))
      sincronizarUrlEpresencaEstudos(canonicalizarRotaEstudos(nome));
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPush(route, previousRoute);
    _sincronizar(route);
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPop(route, previousRoute);
    _sincronizar(previousRoute);
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    super.didReplace(newRoute: newRoute, oldRoute: oldRoute);
    _sincronizar(newRoute);
  }
}

/// Observa a pilha da area de conteudo do desktop, regra
/// 630: pagina empurrada por cima do Inicio, como o Vade
/// Mecum aberto pelo card, nao e o Inicio, mesmo com a aba
/// e o item do menu lateral ainda em Inicio. Sem isto a
/// barra inferior do web aparecia fora do Inicio, print de
/// Wesley em 2026-12-25. Rota inicial zera a contagem, para
/// remontagem do Navigator nao herdar profundidade velha.
class _ObservadorRotaDesktopEstudos extends NavigatorObserver {
  _ObservadorRotaDesktopEstudos(this.aoMudar);
  final void Function(bool empurrada) aoMudar;
  int _profundidade = 0;

  void _avisar() => aoMudar(_profundidade > 1);

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPush(route, previousRoute);
    _profundidade = route.isFirst ? 1 : _profundidade + 1;
    _avisar();
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPop(route, previousRoute);
    _profundidade =
        (previousRoute?.isFirst ?? true) ? 1 : _profundidade - 1;
    if (_profundidade < 1) _profundidade = 1;
    _avisar();
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didRemove(route, previousRoute);
    if (!route.isFirst) {
      _profundidade =
          (previousRoute?.isFirst ?? true) ? 1 : _profundidade - 1;
      if (_profundidade < 1) _profundidade = 1;
    }
    _avisar();
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    super.didReplace(newRoute: newRoute, oldRoute: oldRoute);
    if (newRoute?.isFirst ?? false) _profundidade = 1;
    _avisar();
  }
}

class TelaRotaNaoEncontradaEstudos extends StatelessWidget {
  const TelaRotaNaoEncontradaEstudos({super.key, required this.caminho});
  final String caminho;
  @override
  Widget build(BuildContext context) => Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.search_off, size: 48, color: corPrincipal),
              const SizedBox(height: 16),
              const Text('Página não encontrada',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
              const SizedBox(height: 10),
              Text('O endereço $caminho não existe no Estudos Jurídicos.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: corMutedTexto, height: 1.45)),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: () {
                  sincronizarUrlEpresencaEstudos('/');
                  Navigator.of(context).popUntil((r) => r.isFirst);
                  VacatioNav.trocarAba?.call(0);
                },
                child: const Text('Voltar ao Início'),
              ),
            ]),
          ),
        ),
      );
}

class VacatioApp extends StatelessWidget {
  const VacatioApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        scrollBehavior: const ComportamentoRolagemVacatio(),
        navigatorKey: _navegadorRaizVacatio,
        navigatorObservers: [_ObservadorUrlEstudos()],
        onGenerateInitialRoutes: (rotaInicial) => [
          _gerarRotaEstudos(RouteSettings(name: rotaInicial)),
        ],
        onGenerateRoute: _gerarRotaEstudos,
        title: 'Estudos Jurídicos',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          brightness: Brightness.dark,
          fontFamily: 'Barlow',
          fontFamilyFallback: const ['Barlow', 'PlusJakartaSans'],
          scaffoldBackgroundColor: corFundo,
          colorScheme: const ColorScheme.dark(
            primary: corPrincipal,
            onPrimary: Colors.white,
            secondary: corPrincipalClara,
            surface: corCard,
            onSurface: corTexto,
            error: corPrincipal,
          ),
          appBarTheme: const AppBarTheme(
            backgroundColor: corFundo,
            foregroundColor: corTexto,
            elevation: 0,
            // Padrao unico do cabecalho fixo: 64 de altura,
            // icone 24 e alvo de toque 48 pelo IconButton.
            toolbarHeight: alturaCabecalhoFixoEstudos,
            iconTheme:
                IconThemeData(color: corTexto, size: iconeCabecalhoEstudos),
            actionsIconTheme:
                IconThemeData(color: corTexto, size: iconeCabecalhoEstudos),
            titleTextStyle: TextStyle(
              fontFamily: 'PlusJakartaSans',
              fontSize: tituloCabecalhoEstudos,
              fontWeight: FontWeight.w700,
              color: corTexto,
            ),
          ),
          textTheme: const TextTheme(
            headlineMedium: TextStyle(
                fontFamily: 'PlusJakartaSans',
                fontSize: 24,
                fontWeight: FontWeight.w800,
                color: corTexto),
            headlineSmall: TextStyle(
                fontFamily: 'PlusJakartaSans',
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: corTexto),
            titleLarge: TextStyle(
                fontFamily: 'PlusJakartaSans',
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: corTexto),
            titleMedium: TextStyle(
                fontFamily: 'PlusJakartaSans',
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: corTexto),
            bodyLarge: TextStyle(fontSize: 15, fontWeight: FontWeight.w400, color: corTexto),
            bodyMedium: TextStyle(fontSize: 15, fontWeight: FontWeight.w400, color: corTexto),
            bodySmall: TextStyle(fontSize: 13, fontWeight: FontWeight.w400, color: corMutedTexto),
          ),
          cardTheme: CardThemeData(
            color: corCard,
            elevation: 0,
            margin: EdgeInsets.zero,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: const BorderSide(color: corBorda),
            ),
          ),
          inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: corMuted,
            hintStyle: const TextStyle(color: corMutedTexto, fontWeight: FontWeight.w400),
            labelStyle: const TextStyle(color: corMutedTexto, fontWeight: FontWeight.w400),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: corBorda),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: corBorda),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: corPrincipal),
            ),
          ),
          // Largura minima finita de proposito: Size.fromHeight tem
          // largura infinita e, com o botao dentro de uma Row, espreme
          // o texto vizinho a um caractere por linha e empurra o botao
          // para fora da tela (Mapas Mentais, visao geral e subtema).
          // Botao de largura total continua vindo do Column stretch.
          filledButtonTheme: FilledButtonThemeData(
            style: FilledButton.styleFrom(
              backgroundColor: corPrincipal,
              foregroundColor: Colors.white,
              minimumSize: const Size(0, 56),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              textStyle: const TextStyle(
                  fontFamily: 'PlusJakartaSans', fontWeight: FontWeight.w400),
            ),
          ),
          outlinedButtonTheme: OutlinedButtonThemeData(
            style: OutlinedButton.styleFrom(
              foregroundColor: corTexto,
              minimumSize: const Size(0, 48),
              side: const BorderSide(color: corBorda),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
          ),
          chipTheme: ChipThemeData(
            backgroundColor: corMuted,
            selectedColor: corPrincipal,
            labelStyle: const TextStyle(color: corTexto, fontWeight: FontWeight.w400),
            side: const BorderSide(color: corBorda),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(999)),
          ),
          // Responsivo final: alvo minimo de toque de 48 em botoes
          // de icone e texto, sem encolher no celular pequeno.
          iconButtonTheme: IconButtonThemeData(
            style: IconButton.styleFrom(
              minimumSize: const Size(48, 48),
              tapTargetSize: MaterialTapTargetSize.padded,
            ),
          ),
          textButtonTheme: TextButtonThemeData(
            style: TextButton.styleFrom(
              minimumSize: const Size(0, 48),
              tapTargetSize: MaterialTapTargetSize.padded,
            ),
          ),
          // Folha e dialogo nao esticam pela tela inteira no tablet
          // e desktop, e mantem respiro lateral no celular.
          bottomSheetTheme: const BottomSheetThemeData(
            backgroundColor: corCardEscuro,
            constraints: BoxConstraints(maxWidth: 860),
          ),
          dialogTheme: const DialogThemeData(
            backgroundColor: corCardEscuro,
            insetPadding: EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            constraints: BoxConstraints(maxWidth: 720),
          ),
          dividerColor: corBorda,
          pageTransitionsTheme: const PageTransitionsTheme(
            builders: {
              TargetPlatform.android: TransicaoPaginaPadraoEstudos(),
              TargetPlatform.iOS: TransicaoPaginaPadraoEstudos(),
              TargetPlatform.linux: TransicaoPaginaPadraoEstudos(),
              TargetPlatform.macOS: TransicaoPaginaPadraoEstudos(),
              TargetPlatform.windows: TransicaoPaginaPadraoEstudos(),
              TargetPlatform.fuchsia: TransicaoPaginaPadraoEstudos(),
            },
          ),
        ),
        // Area segura global, ordem de Mason em 2026-12-17: nenhuma
        // tela fica por tras da barra de notificacao nem da barra
        // de navegacao, o botao voltar sempre alcancavel. O respiro
        // entra uma vez so aqui e o MediaQuery interno zera topo e
        // base, para painel, cabecalho e rodape que ja somam o inset
        // nao somarem duas vezes. Painel continua grudado, logo
        // abaixo da barra de notificacao, com o mesmo respiro
        // interno de antes.
        builder: (context, child) {
          final mq = MediaQuery.of(context);
          // Topo pelo maior entre padding e viewPadding: em aparelho
          // com barra de notificacao sobreposta o padding pode vir
          // zerado e o painel, como o da Biblioteca, ficava por
          // baixo dela com o voltar impossivel de apertar. O
          // viewPadding guarda a altura real da barra sempre.
          final topoSeguro = math.max(mq.padding.top, mq.viewPadding.top);
          final baseSegura =
              math.max(mq.padding.bottom, mq.viewPadding.bottom);
          // Paisagem e aparelho com recorte lateral: esquerda e
          // direita tambem entram uma vez so, sem somar de novo
          // dentro das telas.
          final esquerdaSegura =
              math.max(mq.padding.left, mq.viewPadding.left);
          final direitaSegura =
              math.max(mq.padding.right, mq.viewPadding.right);
          return ColoredBox(
            color: corFundo,
            child: Padding(
              padding: EdgeInsets.only(
                top: topoSeguro,
                bottom: baseSegura,
                left: esquerdaSegura,
                right: direitaSegura,
              ),
              child: MediaQuery(
                data: mq.copyWith(
                  // Regra 603: negrito forcado do aparelho desligado
                  // uma vez na raiz, titulo com peso proprio continua.
                  boldText: false,
                  padding: EdgeInsets.zero,
                  viewPadding: EdgeInsets.zero,
                  // Fonte do sistema respeitada ate 1,30. Acima disso
                  // cards de altura fixa, atalhos e carrosseis
                  // estouravam com overflow em celular pequeno.
                  textScaler: mq.textScaler.clamp(
                    minScaleFactor: 0.85,
                    maxScaleFactor: 1.30,
                  ),
                ),
                // Material global: tela sem Scaffold, como Dicionario e
                // Blog, ficava sem ancestral Material. O TextField
                // quebrava em tela vermelha e todo Text herdava o
                // estilo de erro com sublinhado amarelo. Transparente
                // para nao mudar fundo nem painel de nenhuma tela.
                child: Material(
                  type: MaterialType.transparency,
                  // Sem controle de rolagem global: ele fazia toda
                  // pagina herdar o meio da anterior. Cada rota e
                  // cada aba tem o seu, comecando no topo, em
                  // RolagemPaginaEstudos.
                  child: RastreadorPresencaEstudos(
                    child: DeepLinkBootstrapVacatio(
                      // Sem overlay proprio aqui: a entrada inicial
                      // dele captura o child da primeira
                      // construcao e nunca recebe o Navigator novo
                      // quando o builder reconstrói (MediaQuery,
                      // teclado, resize). O Navigator com GlobalKey
                      // ficava preso num ramo desativado e disparava
                      // '_dependents.isEmpty' na abertura. O
                      // miniplayer e so um Stack por cima do child,
                      // que continua filho direto e sempre atual.
                      child: PlayerGlobalOverlayVacatio(
                        margemInferior: 96,
                        aoAbrirFolha: () {
                          final contextoRaiz =
                              _navegadorRaizVacatio.currentContext;
                          if (contextoRaiz != null) {
                            abrirFolhaPlayerGlobal(contextoRaiz);
                          }
                        },
                        child: PortaoGoogleEstudos(
                          child: child ?? const SizedBox.shrink(),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      );
}

class VacatioNav {
  static void Function(int)? trocarAba;
  // Desktop igual ao Vacatio real: lei aberta esconde a navegacao padrao
  // e a esquerda inteira vira o indice de titulos e capitulos da lei.
  static final leiAbertaDesktop = ValueNotifier<bool>(false);
}

String caminhoItemEstudos(String id) => switch (id) {
      'inicio' => '/',
      'vade-mecum' || 'leis' => '/vade-mecum',
      'chat' => '/chat-juridico',
      'tutoriais' => '/tutoriais',
      'aulas' => '/aulas',
      'professor' => '/me-explique',
      'questoes' => '/estudos/questoes',
      'flashcards' => '/estudos/flashcards',
      'simulados' => '/estudos/simulado',
      'horus' => '/horus',
      'offline' => '/modo-offline',
      'offline-leis' => '/modo-offline/leis',
      'offline-livros' => '/modo-offline/livros',
      'busca' => '/buscar',
      'mapas-mentais' => '/mapas-mentais',
      'resumos' => '/resumos-juridicos',
      'pessoal-tematicas' => '/filmes-juridicos',
      _ => '/$id',
    };

/// Telas reais vivas das 8 etapas do tutorial de
/// introducao, uma casca inteira por etapa ja na aba
/// explicada. Ordem igual a das etapas: Início nas quatro
/// primeiras, depois Vade Mecum, Aulas, Biblioteca e
/// Tutoriais. Conserto do recorte antigo, que comecava no
/// carrossel de Pratique e fixe sem o painel de cima e
/// fora do formato de celular.
List<Widget> telasTutorialIntroducao() => [
      // Chave unica por etapa e nada de const repetido: as
      // quatro primeiras etapas sao a mesma aba, mas cada
      // gravacao tem estado e rolagem proprios. Instancia
      // const identica fazia o Flutter reaproveitar a tela
      // anterior ja rolada, comecando no Pratique e fixe
      // sem o painel de cima, como no print de Mason.
      for (var etapa = 0; etapa < 8; etapa++)
        TelaPrincipal(
          key: ValueKey('tutorial-gravacao-etapa-$etapa'),
          abaInicial: const [0, 0, 0, 0, 1, 2, 3, 4][etapa],
          embutidaTutorial: true,
        ),
    ];

/// Telas reais vivas dos 9 capitulos do tutorial Vade Mecum
/// completo, uma tela distinta por capitulo, regra 601.
/// Erro de Wesley em 2026-12-24: o tutorial repetia a casca
/// do Vade nos 9 capitulos e so a primeira tela aparecia,
/// artigo e favoritar nunca mostravam. Ordem igual a dos
/// capitulos: abrir o Vade, pesquisar, lei aberta, artigo
/// completo, grifar, favoritar, Lei Seca, mapa com questoes
/// e flashcards e voltar achando de novo na busca universal.
/// Codigo Penal artigo 1 como exemplo real, com Ideia,
/// Entenda, Exemplo e Pegadinhas do piloto.
List<Widget> telasTutorialVadeMecum() {
  final lei = catalogoInicial.firstWhere((l) => l.sigla == 'CP',
      orElse: () => catalogoInicial.first);
  final artigo = lei.artigos.firstWhere((a) => a.numero == 'Art. 1º',
      orElse: () => lei.artigos.isEmpty
          ? const Artigo('Art. 1º', 'Anterioridade da Lei',
              'Não há crime sem lei anterior que o defina. Não há pena sem prévia cominação legal.')
          : lei.artigos.first);
  return [
    const TelaPrincipal(
      key: ValueKey('tutorial-vade-capitulo-0'),
      abaInicial: 1,
      embutidaTutorial: true,
    ),
    const TelaVadeMecum(key: ValueKey('tutorial-vade-capitulo-1')),
    TelaLeiAberta(
        key: const ValueKey('tutorial-vade-capitulo-2'),
        lei: lei,
        artigoInicial: '1'),
    TelaArtigoAberto(
        key: const ValueKey('tutorial-vade-capitulo-3'),
        lei: lei,
        artigo: artigo,
        artigos: lei.artigos),
    TelaArtigoAberto(
        key: const ValueKey('tutorial-vade-capitulo-4'),
        lei: lei,
        artigo: artigo,
        artigos: lei.artigos),
    TelaArtigoAberto(
        key: const ValueKey('tutorial-vade-capitulo-5'),
        lei: lei,
        artigo: artigo,
        artigos: lei.artigos),
    const TelaLeiSecaAudioDeferred(
        key: ValueKey('tutorial-vade-capitulo-6'),
        leiSlugInicial: 'cp',
        artigoInicial: 1,
        leiNomeInicial: 'Código Penal'),
    TelaArtigoAberto(
        key: const ValueKey('tutorial-vade-capitulo-7'),
        lei: lei,
        artigo: artigo,
        artigos: lei.artigos),
    const TelaBuscaUniversal(key: ValueKey('tutorial-vade-capitulo-8')),
  ];
}

class TelaPrincipal extends StatefulWidget {
  const TelaPrincipal(
      {super.key, this.abaInicial = 0, this.embutidaTutorial = false});

  /// Aba que ja nasce escolhida. No tutorial de introducao
  /// cada etapa mostra a casca real inteira dentro do molde
  /// de celular, ja na aba explicada, com o painel de cima
  /// e o rodape reais.
  final int abaInicial;

  /// Casca embutida no molde do tutorial: nao registra
  /// troca de aba nem deep link, para nunca roubar a
  /// navegacao da casca de verdade que esta atras.
  final bool embutidaTutorial;
  @override
  State<TelaPrincipal> createState() => _TelaPrincipalState();
}

class _TelaPrincipalState extends State<TelaPrincipal> {
  int _aba = 0;
  // Nullable de proposito: campo novo em State ja montado entra
  // nulo no hot reload do preview e quebrava com TypeError Null
  // nao e subtipo de int. Null vale zero em todos os usos.
  int? _geracaoTopoAba;
  // Nullable pelo mesmo motivo do campo acima: hot reload do
  // preview nao pode quebrar ao entrar campo novo no State.
  int? _geracaoBrilhoRodape;
  final _abasVisitadas = <int>{0};
  // Desktop igual ao site: menu lateral esquerdo e, desde
  // 2026-12-21 por ordem de Mason, menu flutuante de rodape
  // igual ao Vacatio com Professor no centro.
  String _itemDesktop = 'inicio';
  String? _extraDesktopId;
  // Navegacao propria da area de conteudo do desktop: abrir lei, livro
  // ou qualquer tela empurrada acontece a direita do menu lateral, que
  // fica sempre visivel igual ao site. Nunca cobrir o menu.
  // Uma GlobalKey por geracao do Navigator desktop. Antes a
  // mesma GlobalKey vivia dentro de um KeyedSubtree com
  // ValueKey(geracao): trocar a geracao reparentava o Navigator
  // (com a pilha e os dependentes herdados) para o ramo novo no
  // mesmo quadro em que o ramo antigo desativava, gatilho da
  // assertion '_dependents.isEmpty'. Com chave nova por geracao
  // o Navigator antigo desmonta inteiro e o novo nasce limpo,
  // que e o comportamento pedido ao trocar de item do menu.
  final _chavesNavDesktop = <int, GlobalKey<NavigatorState>>{};
  int? _geracaoDesktop;
  GlobalKey<NavigatorState> get _chaveNavDesktop {
    final geracao = _geracaoDesktop ?? 0;
    _chavesNavDesktop.removeWhere((g, _) => g < geracao - 1);
    return _chavesNavDesktop.putIfAbsent(
        geracao, () => GlobalKey<NavigatorState>());
  }
  NavigatorState? get _navDesktop => _chaveNavDesktop.currentState;
  String? _caminhoDeepLinkAtual;
  final _perguntaChat = ValueNotifier<String>('');
  // Regra 630: barra inferior do web desktop so no Inicio
  // de verdade, sem pagina empurrada por cima dele. Nullable
  // pelo hot reload, null vale falso.
  bool? _rotaEmpurradaDesktop;
  bool? _rebuildRotaDesktopAgendado;
  late final _observadorRotaDesktop =
      _ObservadorRotaDesktopEstudos(_aoMudarRotaDesktop);

  void _aoMudarRotaDesktop(bool empurrada) {
    if ((_rotaEmpurradaDesktop ?? false) == empurrada) return;
    _rotaEmpurradaDesktop = empurrada;
    if (_rebuildRotaDesktopAgendado ?? false) return;
    _rebuildRotaDesktopAgendado = true;
    // Push e pop acontecem no meio da navegacao, reconstruir
    // so no pos-quadro para nunca setState durante o build.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _rebuildRotaDesktopAgendado = false;
      if (mounted) setState(() {});
    });
  }

  // Explosao leve de brilho no contorno da aba escolhida, ordem
  // de Mason em 2026-12-19. Troca de verdade dispara e
  // pressionar a aba ja aberta tambem, com brilho leve, sem
  // deixar de voltar ao topo. A geracao tambem cobre troca
  // vinda de card, busca, rota, voltar de tela e deep link.
  void _registrarExplosaoBrilhoRodape(int anterior, int nova,
      {bool pressionou = false}) {
    if (anterior != nova || pressionou) {
      _geracaoBrilhoRodape = (_geracaoBrilhoRodape ?? 0) + 1;
    }
  }

  // Menu lateral desktop sempre manda na area da direita:
  // tela empurrada dentro dela, como Mapas Mentais aberto
  // pelo card do Inicio, fecha antes da troca. Sem isto o
  // Navigator interno preservava a rota de cima e o clique
  // no menu trocava so a tela escondida embaixo, print de
  // Mason em 2026-12-20.
  void _fecharRotasInternasDesktop() {
    _navDesktop?.popUntil((r) => r.isFirst);
  }

  /// Aviso de boletim novo com maquina de escrever, emenda da
  /// regra 533: so no Inicio, sem rota empurrada por cima, que
  /// e onde moram prova, simulado, sessao de flashcards e
  /// player, e sem audio tocando. Fora disso espera a volta ao
  /// Inicio ou a proxima abertura, sem interromper estudo.
  void _verificarAvisoBoletimNovo() {
    if (widget.embutidaTutorial) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(mostrarAvisoBoletimNovoSeHouver(
        context,
        podeMostrar: () =>
            mounted &&
            _aba == 0 &&
            _extraDesktopId == null &&
            !PlayerGlobalVacatio.instancia.tocando &&
            !Navigator.of(context).canPop() &&
            !(_navDesktop?.canPop() ?? false),
        abrir: (boletim, cena) {
          final prefixo = switch (boletim.tipo) {
            'noticias' => '/boletins-noticias',
            'concursos' => '/boletins-concursos',
            _ => '/boletins',
          };
          _empurrarDeepLinkComCaminho(
            TelaBoletins(
              tipoInicial: boletim.tipo == 'juridico' ? null : boletim.tipo,
              boletimIdInicial: boletim.id,
              cenaInicial: cena,
            ),
            '$prefixo/${boletim.id}',
          );
        },
      ));
    });
  }

  void _voltarInicioPeloRodape() {
    _fecharRotasInternasDesktop();
    setState(() {
      // Ja estando no Inicio, voltar e troca de pagina: topo.
      // No desktop, remontar a area fecha rota interna aberta e
      // tambem comeca no topo, sem herdar o meio da Biblioteca
      // ou de qualquer outra aba.
      if (_aba == 0) _geracaoTopoAba = (_geracaoTopoAba ?? 0) + 1;
      _geracaoDesktop = (_geracaoDesktop ?? 0) + 1;
      _registrarExplosaoBrilhoRodape(_aba, 0);
      _aba = 0;
      _itemDesktop = 'inicio';
      _extraDesktopId = null;
    });
    _verificarAvisoBoletimNovo();
  }

  /// Tela extra do desktop construida fresca a cada uso,
  /// nunca instancia guardada remontada entre pais.
  Widget _telaExtraDesktop(String id) {
    return <String, Widget>{
      'feed': const TelaFeedDesktop(),
      'blog': const TelaBlogDeferred(),
      'radar': const TelaRadar(),
      'boletins': const TelaBoletins(),
      'novidades': const TelaNovidades(),
      'ferramentas': TelaFerramentasVacatio(
        onVoltar: () => _selecionarDesktop('inicio'),
        abrirBiblioteca: (context) => TelaBiblioteca(
          onVoltar: () => VacatioNav.trocarAba?.call(3),
          abrirPdf: (titulo, url) => Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (_) => TelaPdf(titulo: titulo, url: url))),
          abrirPdfLivro: abrirPdfLivroBiblioteca(context),
        ),
      ),
      'pilulas': const TelaPilulasVacatioDeferred(),
      'praticar': const TelaPraticarOpcoesVacatio(),
      'questoes': const TelaQuestoes(),
      'flashcards': const TelaFlashcards(),
      'simulados': const TelaSimuladosPrimePagina(),
      'estudar': const TelaEstudosVacatio(),
      'professor': Builder(builder: _telaProfessor),
      'horus': const TelaHorus(),
      'offline': const TelaOfflineVacatioDeferred(),
      'offline-leis': const TelaOfflineLeisVacatioDeferred(),
      'offline-livros': const TelaOfflineLivrosVacatioDeferred(),
      'biblioteca-offline': const TelaBibliotecaOfflineVacatioDeferred(),
      'planos': const TelaPlanosVacatio(),
      'jurisprudencia': const TelaJurisprudenciaDeferred(),
      'documentos': const TelaDocumentosPrime(),
      'audioaulas': const TelaAudioaulasMenuDeferred(),
      'resumos': TelaResumosJuridicos(
          onVoltar: () => _selecionarDesktop('inicio'),
          contagensLegislacao: contagensCatalogoVade,
          onAbrirLegislacao: (categoria) =>
              abrirCategoriaLegislacaoEstudos(context, categoria),
          onVerTodaLegislacao: () =>
              abrirCatalogoLegislacaoEstudos(context)),
      'mapas-mentais': const TelaMapasMentaisPrimeDeferred(),
      'busca': const TelaBuscaLeis(),
      'newsletter': const TelaNewsletterVacatio(),
      'compartilhado': const TelaCompartilhadoVacatio(),
      'favoritos': const TelaItensContaVacatio(tipo: TipoItemMeuEspaco.favorito),
      'grifos': const TelaItensContaVacatio(tipo: TipoItemMeuEspaco.grifo),
      'recentes': const TelaItensContaVacatio(tipo: TipoItemMeuEspaco.recente),
      'meu-espaco': const TelaMeuEspacoVacatio(),
      'anotacoes': const TelaAnotacoesVacatio(),
      'pessoal-leis': const TelaMinhasLeisVacatio(),
      'pessoal-artigos': const TelaMeusArtigosVacatio(),
      'pessoal-livros': const TelaMeusLivrosVacatio(),
      'pessoal-filmes': const TelaMeusFilmesVacatio(),
      'pessoal-avisos': const TelaMeusAvisosVacatio(),
      'pessoal-jurisprudencias': const TelaMinhasJurisprudenciasVacatio(),
      'pessoal-tematicas': const TelaFilmesJuridicosDeferred(abaInicial: 'favoritos'),
      'lembretes': const TelaMeusLembretesVacatio(),
      'lembretes-estudo': const TelaLembretesEstudoVacatio(),
      'lembretes-preferencias': const TelaPreferenciasLembretesVacatio(),
      'configuracoes': telaConfiguracoesVacatio(),
      'perfil': const TelaPerfilVacatio(),
    }[id] ?? const SizedBox.shrink();
  }

  void _selecionarDesktop(String id) {
    _fecharRotasInternasDesktop();
    // Chat Jurídico é tela toda dedicada também no desktop: entra
    // da direita para a esquerda no navegador raiz, cobrindo menu
    // lateral e conteúdo, sem ficar embutido na área da direita.
    if (id == 'chat') {
      final itemAnterior = _itemDesktop;
      setState(() => _itemDesktop = 'chat');
      sincronizarUrlEpresencaEstudos('/chat-juridico');
      abrirChatJuridicoDeferred(
        context,
        perguntaInicial: _perguntaChat.value,
        onAbrirPremium: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const TelaPlanosVacatio())),
      ).then((_) {
        if (!mounted || _itemDesktop != 'chat') return;
        // Voltar do Chat entrega a funcao anterior no topo,
        // igual a troca de aba, sem remontar a area do desktop.
        setState(() {
          _itemDesktop = itemAnterior;
          _geracaoTopoAba = (_geracaoTopoAba ?? 0) + 1;
        });
        sincronizarUrlEpresencaEstudos(caminhoItemEstudos(itemAnterior));
      });
      return;
    }
    if (id == _itemDesktop) {
      // Tocar no item ja aberto so volta ao topo, sem remontar
      // a area de conteudo inteira e repetir consultas.
      setState(() => _geracaoTopoAba = (_geracaoTopoAba ?? 0) + 1);
      return;
    }
    const abas = {
      'inicio': 0,
      'vade-mecum': 1,
      'leis': 1,
      'aulas': 2,
      'biblioteca': 3,
      'tutoriais': 4
    };
    const extras = <String>{
      'feed', 'blog', 'radar', 'boletins', 'novidades', 'ferramentas', 'pilulas', 'praticar', 'questoes', 'flashcards', 'simulados', 'estudar', 'professor', 'horus', 'offline', 'offline-leis', 'offline-livros', 'biblioteca-offline', 'planos', 'jurisprudencia', 'documentos', 'audioaulas', 'resumos', 'mapas-mentais', 'busca', 'newsletter', 'compartilhado', 'favoritos', 'grifos', 'recentes', 'meu-espaco', 'anotacoes', 'pessoal-leis', 'pessoal-artigos', 'pessoal-livros', 'pessoal-filmes', 'pessoal-avisos', 'pessoal-jurisprudencias', 'pessoal-tematicas', 'lembretes', 'lembretes-estudo', 'lembretes-preferencias', 'configuracoes', 'perfil',
    };

    setState(() {
      _itemDesktop = id;
      // Trocar de item no menu lateral volta a area de conteudo a raiz.
      _geracaoDesktop = (_geracaoDesktop ?? 0) + 1;
      if (abas.containsKey(id)) {
        _registrarExplosaoBrilhoRodape(_aba, abas[id]!);
        _aba = abas[id]!;
        _extraDesktopId = null;
      } else {
        _extraDesktopId = extras.contains(id) ? id : null;
      }
    });
    sincronizarUrlEpresencaEstudos(caminhoItemEstudos(id));
    if (id == 'inicio') _verificarAvisoBoletimNovo();
  }

  @override
  void initState() {
    super.initState();
    _aba = widget.abaInicial.clamp(0, 4);
    _abasVisitadas
      ..clear()
      ..add(_aba);
    _itemDesktop = const [
      'inicio',
      'vade-mecum',
      'aulas',
      'biblioteca',
      'tutoriais'
    ][_aba];
    if (widget.embutidaTutorial) return;
    // Aulas e Tutoriais sao abas deferred do rodape: pre-carregar
    // depois do primeiro quadro para o toque abrir direto, sem
    // indicador, sem segurar a abertura do site.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) precarregarAbasDeferredEstudos();
    });
    _verificarAvisoBoletimNovo();
    VacatioNav.trocarAba = (i) {
      if (!mounted) return;
      const itens = [
        'inicio',
        'vade-mecum',
        'aulas',
        'biblioteca',
        'tutoriais'
      ];
      // Trocar para uma aba central revela a casca principal:
      // fecha aula, materia ou qualquer rota empurrada
      // por cima dela, para o inicio da aba voltar com o menu de
      // rodape visivel no celular, ordem de Mason em 2026-12-19.
      // No desktop, fechar a rota interna da area da direita
      // e remontar mostra a aba ao lado do menu lateral.
      // A geracao nova troca a GlobalKey do Navigator interno,
      // entao a pilha antiga desmonta junto com o ramo.
      Navigator.of(context).popUntil((r) => r.isFirst);
      _fecharRotasInternasDesktop();
      setState(() {
        // Pedir a aba ja aberta e troca de pagina: volta ao topo.
        if (i == _aba) _geracaoTopoAba = (_geracaoTopoAba ?? 0) + 1;
        _registrarExplosaoBrilhoRodape(_aba, i);
        _aba = i;
        if (i >= 0 && i < itens.length) _itemDesktop = itens[i];
        _extraDesktopId = null;
        _geracaoDesktop = (_geracaoDesktop ?? 0) + 1;
      });
      if (i >= 0 && i < itens.length) {
        sincronizarUrlEpresencaEstudos(caminhoItemEstudos(itens[i]));
      }
      if (i == 0) _verificarAvisoBoletimNovo();
    };
    // Deep link e toque no push chegam por aqui, ja dentro da
    // conta. Rota guardada antes do login abre agora.
    EntregaDeepLinkVacatio.registrar(_abrirRotaDeepLink);
  }

  @override
  void dispose() {
    if (!widget.embutidaTutorial) {
      EntregaDeepLinkVacatio.desregistrar(_abrirRotaDeepLink);
    } 
    _perguntaChat.dispose();
    super.dispose();
  }

  void _empurrarDeepLinkComCaminho(Widget tela, String caminho) {
    _caminhoDeepLinkAtual = caminho;
    _empurrarDeepLink(tela);
  }

  void _empurrarDeepLink(Widget tela) {
    final navegador = ehDesktopVacatio(context)
        ? (_navDesktop ?? Navigator.of(context))
        : Navigator.of(context);
    navegador.push(MaterialPageRoute(
        settings: RouteSettings(name: _caminhoDeepLinkAtual),
        builder: (_) => tela));
    if (_caminhoDeepLinkAtual != null) {
      sincronizarUrlEpresencaEstudos(_caminhoDeepLinkAtual!);
    }
  }

  void _irAbaDeepLink(int aba, String itemDesktop) {
    if (ehDesktopVacatio(context)) {
      _selecionarDesktop(itemDesktop);
    } else if (mounted) {
      setState(() {
        // Deep link para a aba ja aberta tambem comeca no topo.
        if (aba == _aba) _geracaoTopoAba = (_geracaoTopoAba ?? 0) + 1;
        _registrarExplosaoBrilhoRodape(_aba, aba);
        _aba = aba;
        _itemDesktop = itemDesktop;
        _extraDesktopId = null;
      });
      sincronizarUrlEpresencaEstudos(
          _caminhoDeepLinkAtual ?? caminhoItemEstudos(itemDesktop));
    }
  }

  /// Dispatcher do roteador por URL: cada caminho interno do real
  /// abre a tela que o Flutter ja tem, sem Aprender e sem
  /// Legislacao Estadual.
  void _abrirRotaDeepLink(RotaDeepLinkVacatio rota) {
    if (!mounted) return;
    _caminhoDeepLinkAtual = rota.caminhoInterno;
    switch (rota.tipo) {
      case TipoRotaVacatio.inicio:
        Navigator.of(context).popUntil((r) => r.isFirst);
        _irAbaDeepLink(0, 'inicio');
      case TipoRotaVacatio.lei:
        final slug = (rota.slug ?? '').toLowerCase();
        Lei? lei;
        for (final l in catalogoCompleto) {
          if (l.id.toLowerCase() == slug ||
              l.tabela.toLowerCase() == slug ||
              l.sigla.toLowerCase() == slug) {
            lei = l;
            break;
          }
        }
        if (lei == null) {
          _irAbaDeepLink(1, 'vade-mecum');
        } else {
          _empurrarDeepLink(
              TelaLeiAberta(lei: lei, artigoInicial: rota.artigo));
        }
      case TipoRotaVacatio.noticia:
        if (rota.id == null || rota.id!.isEmpty) {
          _empurrarDeepLink(ehDesktopVacatio(context)
              ? const TelaFeedDesktop()
              : const TelaFeed());
        } else {
          _empurrarDeepLink(TelaFeed(noticiaIdInicial: rota.id));
        }
      case TipoRotaVacatio.feed:
        if (ehDesktopVacatio(context)) {
          _selecionarDesktop('feed');
        } else {
          _empurrarDeepLink(const TelaFeed());
        }
      case TipoRotaVacatio.feedPosts:
        _empurrarDeepLink(const TelaPostsResumidosVacatio());
      case TipoRotaVacatio.feedPost:
        _empurrarDeepLink(
            TelaPostsResumidosVacatio(postIdInicial: rota.id));
      case TipoRotaVacatio.boletins:
        _empurrarDeepLink(TelaBoletins(boletimIdInicial: rota.id));
      case TipoRotaVacatio.boletinsNoticias:
        _empurrarDeepLink(TelaBoletins(
            tipoInicial: 'noticias', boletimIdInicial: rota.id));
      case TipoRotaVacatio.boletinsConcursos:
        _empurrarDeepLink(TelaBoletins(
            tipoInicial: 'concursos', boletimIdInicial: rota.id));
      case TipoRotaVacatio.desktopLink:
        Navigator.of(context).push(MaterialPageRoute(
            builder: (_) =>
                TelaDesktopLinkVacatio(token: rota.token ?? '')));
      case TipoRotaVacatio.resetPassword:
        Navigator.of(context).push(MaterialPageRoute(
            builder: (_) => TelaResetSenhaDeepLinkVacatio(
                parametros: rota.parametros)));
      case TipoRotaVacatio.radar:
      case TipoRotaVacatio.radarPl:
      case TipoRotaVacatio.radarDeputado:
        _empurrarDeepLink(const TelaRadar());
      case TipoRotaVacatio.novidades:
        _empurrarDeepLink(const TelaNovidades());
      case TipoRotaVacatio.buscar:
        _empurrarDeepLink(const TelaBuscaLeis());
      case TipoRotaVacatio.chat:
        // Chat nao e mais aba do rodape, Tutoriais tomou o lugar.
        // O link direto abre o Chat Juridico como tela, com a
        // pergunta da URL preenchida sem enviar sozinha.
        _perguntaChat.value = rota.parametros['pergunta'] ?? '';
        // Link direto também abre a tela toda dedicada, da direita
        // para a esquerda, sem rodapé e sem menu lateral.
        abrirChatJuridicoDeferred(
          context,
          perguntaInicial: _perguntaChat.value,
          onAbrirPremium: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const TelaPlanosVacatio())),
        );
        sincronizarUrlEpresencaEstudos(rota.caminhoInterno);
      case TipoRotaVacatio.anotacoes:
        _empurrarDeepLink(const TelaAnotacoesVacatio());
      case TipoRotaVacatio.lembretes:
        _empurrarDeepLink(const TelaConfiguracoesVacatio());
      case TipoRotaVacatio.biblioteca:
        _irAbaDeepLink(3, 'biblioteca');
      case TipoRotaVacatio.resumos:
        _empurrarDeepLink(TelaResumosJuridicos(
          contagensLegislacao: contagensCatalogoVade,
          onAbrirLegislacao: (categoria) =>
              abrirCategoriaLegislacaoEstudos(context, categoria),
          onVerTodaLegislacao: () =>
              abrirCatalogoLegislacaoEstudos(context),
        ));
      case TipoRotaVacatio.dicionario:
        _empurrarDeepLink(const TelaDicionario());
      case TipoRotaVacatio.filme:
        _empurrarDeepLink(TelaFilmesJuridicosDeferred(obraIdInicial: rota.id));
      case TipoRotaVacatio.externa:
        break;
      case TipoRotaVacatio.generica:
        _abrirCaminhoGenericoDeepLink(rota.caminhoInterno);
    }
  }

  void _abrirCaminhoGenericoDeepLink(String caminho) {
    final base = canonicalizarRotaEstudos(caminho).split('?').first;
    // Aulas e aba central do rodape, nunca rota empurrada por cima
    // da casca: voltar da aula para o inicio das Aulas Interativas
    // mostra o menu de rodape, ordem de Mason em 2026-12-19.
    if (base == '/aulas' || base == '/aulas-interativas') {
      VacatioNav.trocarAba?.call(2);
      return;
    }
    final telas = <String, Widget Function()>{
      '/ferramentas': () => TelaFerramentasVacatio(
            abrirBiblioteca: (context) => TelaBiblioteca(
              onVoltar: () => VacatioNav.trocarAba?.call(3),
              abrirPdf: (titulo, url) => Navigator.push(context,
                  MaterialPageRoute(
                      builder: (_) => TelaPdf(titulo: titulo, url: url))),
              abrirPdfLivro: abrirPdfLivroBiblioteca(context),
            ),
          ),
      '/me-explique': () => Builder(builder: _telaProfessor),
      '/estudos/questoes': TelaQuestoes.new,
      '/estudos/flashcards': TelaFlashcards.new,
      '/estudos/simulado': TelaSimuladosPrimePagina.new,
      '/estudos/licoes': TelaLicoes.new,
      '/horus': TelaHorus.new,
      // Rota nomeada tambem leva as telas reais vivas do
      // tutorial. Sem isto ela caia na captura recortada
      // antiga, comecando no Pratique e fixe, sem o painel
      // de cima e com vazio preto embaixo do molde, print
      // de Mason em 2026-12-19 dizendo versao antiga.
      '/tutoriais': () =>
          TelaTutoriaisDeferred(
              telasTutorial: telasTutorialIntroducao(),
              telasTutorialVade: telasTutorialVadeMecum()),
      '/tutorial': () =>
          TelaTutoriaisDeferred(
              telasTutorial: telasTutorialIntroducao(),
              telasTutorialVade: telasTutorialVadeMecum()),
      '/chat-juridico': () => Builder(
          builder: (context) => TelaChatJuridicoDeferred(
                onAbrirPremium: () => Navigator.of(context).push(
                    MaterialPageRoute(
                        builder: (_) => const TelaPlanosVacatio())),
              )),
      '/locais-juridicos': TelaLugaresPertoEstudos.new,
      '/resumos-juridicos': TelaResumosJuridicos.new,
      '/vade-mecum': TelaVadeMecum.new,
      '/leis': TelaVadeMecum.new,
      '/pilulas': TelaPilulasVacatioDeferred.new,
      '/blog': TelaBlogDeferred.new,
      '/documentos': TelaDocumentosPrime.new,
      '/newsletter': TelaNewsletterVacatio.new,
      '/compartilhado': TelaCompartilhadoVacatio.new,
      '/jurisprudencia': () => const TelaJurisprudenciaDeferred(),
      // Rota antiga vira apelido do catalogo novo, nunca tela antiga.
      '/tematica-juridica': TelaFilmesJuridicosDeferred.new,
      '/filmes-juridicos': TelaFilmesJuridicosDeferred.new,
      '/audioaulas-menu': TelaAudioaulasMenuDeferred.new,
      '/audioaulas': TelaAudioaulasAcervoDeferred.new,
      '/sumulas-audio': () => const TelaSumulasAudioDeferred(),
      '/lei-seca-audio': () => const TelaLeiSecaAudioDeferred(),
      '/direito-desenhado/artigo-5-cp': () =>
          const TelaDireitoDesenhadoArtigo5CpDeferred(),
      '/direito-desenhado/artigo-1-cp': () =>
          const TelaDireitoDesenhadoArtigo1CpDeferred(),
      '/direito-desenhado/artigo-2-cp': () =>
          const TelaDireitoDesenhadoArtigo2CpDeferred(),
      '/questoes-comentadas-audio': () =>
          const TelaQuestoesComentadasAudioDeferred(),
      '/videoaulas': TelaVideoaulasDeferred.new,
      '/mapas-mentais': TelaMapasMentaisPrimeDeferred.new,
      '/google': TelaGoogleEstudos.new,
      '/lugares-perto': TelaLugaresPertoEstudos.new,
      '/ler-foto': TelaLerFotoEstudos.new,
      '/admin-google': TelaAdminGoogleEstudos.new,
      '/audio-aulas': TelaAudioaulasAcervoDeferred.new,
      '/praticar': TelaPraticarOpcoesVacatio.new,
      '/estudos': TelaEstudarVacatio.new,
      '/perfil': TelaPerfilVacatio.new,
      '/configuracoes': TelaConfiguracoesVacatio.new,
      '/assinatura': TelaPlanosVacatio.new,
      '/planos': TelaPlanosVacatio.new,
      '/suporte': TelaSuporteVacatio.new,
      '/sobre': TelaSobreVacatio.new,
      '/termos': () =>
          const TelaDocumentoLegalDeferred(tipo: 'termos'),
      '/privacidade': () =>
          const TelaDocumentoLegalDeferred(tipo: 'privacidade'),
      '/meu-espaco': TelaMeuEspacoVacatio.new,
      '/modo-offline': TelaOfflineVacatioDeferred.new,
      '/modo-offline/leis': TelaOfflineLeisVacatioDeferred.new,
      '/modo-offline/livros': TelaOfflineLivrosVacatioDeferred.new,
      '/biblioteca': () => Builder(
          builder: (context) => TelaBiblioteca(
                onVoltar: () => Navigator.of(context).maybePop(),
                abrirPdf: (titulo, url) => Navigator.of(context).push(
                    MaterialPageRoute(
                        builder: (_) => TelaPdf(titulo: titulo, url: url))),
              )),
      '/biblioteca-offline': TelaBibliotecaOfflineVacatioDeferred.new,
      '/questoes': TelaQuestoes.new,
      '/flashcards': TelaFlashcards.new,
      '/simulado': TelaSimuladosPrimePagina.new,
      '/licoes': TelaLicoes.new,
      '/ajustes/horus': TelaHorus.new,
      '/assistente-horus': TelaHorus.new,
      '/ajustes/lembretes': TelaLembretesEstudoVacatio.new,
      '/lembretes/preferencias': TelaPreferenciasLembretesVacatio.new,
      '/favoritos': () =>
          const TelaItensContaVacatio(tipo: TipoItemMeuEspaco.favorito),
      '/pessoal/favoritos': () =>
          const TelaItensContaVacatio(tipo: TipoItemMeuEspaco.favorito),
      '/pessoal/grifos': () =>
          const TelaItensContaVacatio(tipo: TipoItemMeuEspaco.grifo),
      '/pessoal/artigos': TelaMeusArtigosVacatio.new,
      '/pessoal/leis': TelaMinhasLeisVacatio.new,
      '/pessoal/livros': TelaMeusLivrosVacatio.new,
      '/pessoal/filmes': TelaMeusFilmesVacatio.new,
      '/pessoal/avisos': TelaMeusAvisosVacatio.new,
      '/pessoal/jurisprudencias': TelaMinhasJurisprudenciasVacatio.new,
      '/pessoal/tematicas': () =>
          const TelaFilmesJuridicosDeferred(abaInicial: 'favoritos'),
      '/pessoal/anotacoes': TelaAnotacoesVacatio.new,
      '/grafo-artigos': TelaGrafoArtigosDeferred.new,
      '/planos/ativos': TelaPlanosVacatio.new,
      // Telas que existiam e caiam no 404 por URL, auditoria
      // de todas as rotas em 2026-12-19.
      '/notificacoes': TelaCentralNotificacoes.new,
      '/admin-funcoes': TelaAdminFuncoesVacatioDeferred.new,
      '/admin-direito-desenhado': TelaDireitoDesenhadoAdminDeferred.new,
      '/admin-atlas-juridico': TelaAtlasJuridicoAdminDeferred.new,
      '/admin-animacoes': TelaAnimacaoJoaoLiteralDeferred.new,
      '/admin-clientes': TelaAdminClientesEstudosDeferred.new,
      '/admin-cadastros': TelaAdminCadastrosEstudosDeferred.new,
      '/admin-suporte': TelaAdminSuporteEstudosDeferred.new,
      '/admin-feedbacks': TelaAdminSuporteEstudosDeferred.new,
      '/admin-rotas': TelaTodasFuncoes.new,
      '/busca-universal': TelaBuscaUniversal.new,
      '/buscar': TelaBuscaLeis.new,
      '/landing': () => TelaLandingPageEstudos(
            onIniciarJornada: () => VacatioNav.trocarAba?.call(0),
            onEntrar: () => VacatioNav.trocarAba?.call(0),
          ),
      '/auth': TelaLogin.new,
      '/onboarding': () =>
          TelaOnboardingVacatio(onFinished: (_) => VacatioNav.trocarAba?.call(0)),
      '/feed-desktop': TelaFeedDesktop.new,
      '/feed/posts': TelaPostsResumidosVacatio.new,
      '/jurisprudencia/teses-stj': () =>
          const TelaTesesTribunalDeferred(tribunal: 'STJ'),
      '/jurisprudencia/teses-stf': () =>
          const TelaTesesTribunalDeferred(tribunal: 'STF'),
      '/estudos-catalogo': TelaEstudosVacatio.new,
      '/estatisticas': TelaEstatisticasPessoaDeferred.new,
      '/conta': TelaConta.new,
      '/anotacoes': TelaAnotacoesVacatio.new,
      '/checkout': TelaPlanosVacatio.new,
      '/admin': TelaAdminFuncoesVacatioDeferred.new,
      '/admin-horus': TelaAdminHorusEstudosDeferred.new,
      '/admin-cadastros': TelaAdminCadastrosEstudosDeferred.new,
      '/explicacao-lei': () => Builder(
          builder: (context) => TelaExplicacaoLeiDeferred(leis: [
                for (final lei in catalogoInicial)
                  (id: lei.id, nome: lei.nome, sigla: lei.sigla, tipo: lei.tipo, tabela: lei.tabela, cor: lei.cor),
              ])),
    };
    if (base == '/chat-juridico') {
      final pergunta = Uri.tryParse(caminho)?.queryParameters['pergunta'] ?? '';
      abrirChatJuridicoDeferred(
        context,
        perguntaInicial: pergunta,
        onAbrirPremium: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const TelaPlanosVacatio())),
      );
      sincronizarUrlEpresencaEstudos(caminho);
      return;
    }
    final fabrica = telas[base];
    if (fabrica != null) {
      _empurrarDeepLink(fabrica());
    } else {
      // Caminho desconhecido avisa, nunca finge que abriu o Inicio.
      _empurrarDeepLink(TelaRotaNaoEncontradaEstudos(caminho: base));
    }
  }

  // Rodape mobile: Inicio, Vade Mecum, Aulas, Biblioteca e
  // Tutoriais, ordem de Mason em 2026-12-19. Praticar saiu do
  // rodape e continua no Pratique e fixe do Inicio, no menu do
  // desktop e na rota /praticar. O Chat Juridico mora em
  // Ferramentas e no menu. A antiga tela Leis virou o Inicio, sem
  // Explorar Catalogo, com Pratique e fixe no topo, Ferramentas
  // logo depois, Para agora e Aprenda do seu jeito depois do Para
  // agora. Vade Mecum e a copia literal da antiga Leis.
  // Tocar Aulas abre as Aulas Interativas direto na aba central.
  Widget _telaProfessor(BuildContext context) => TelaProfessor(
        onVoltar: () {
          if (Navigator.of(context).canPop()) {
            Navigator.of(context).pop();
          } else {
            _voltarInicioPeloRodape();
          }
        },
        onAbrirPremium: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const TelaPlanosVacatio())),
        leisCatalogo: [
          for (final lei in catalogoCompleto)
            LeiProfessor(
                lei.id, lei.nome, lei.sigla, lei.descricao, lei.tabela,
                lei.tags),
        ],
      );
  // Cache anulavel, nunca late final: no hot reload do
  // preview a lista antiga ja inicializada continuava viva
  // com a TelaTutoriais sem telas reais, e o tutorial caia
  // na captura recortada antiga sem painel de cima, print
  // de Mason em 2026-12-19. Campo novo entra nulo no State
  // ja montado e a lista nasce de novo com as telas vivas.
  // Sem guardar instancia de Widget: a mesma instancia
  // remontada entre pais, celular e desktop, reparentava
  // subarvore com dependentes e disparava
  // '_dependents.isEmpty'. Estado preserva por posicao e
  // chave das abas, nao pela instancia.
  List<Widget> get _telas => <Widget>[
    const TelaLeis(inicio: true),
    const TelaVadeMecum(),
    TelaAulasInterativasDeferred(
      onVoltar: _voltarInicioPeloRodape,
    ),
    TelaBiblioteca(
      onVoltar: _voltarInicioPeloRodape,
      abrirPdf: (titulo, url) =>
          (_navDesktop ?? Navigator.of(context)).push(
              MaterialPageRoute(
                  builder: (_) => TelaPdf(titulo: titulo, url: url))),
      abrirPdfLivro: (titulo, url, livro, {heroTagCapa}) =>
          abrirPdfLivroBiblioteca(context,
                  navegador: _navDesktop)(
              titulo, url, livro,
              heroTagCapa: heroTagCapa),
    ),
    TelaTutoriaisDeferred(
              telasTutorial: telasTutorialIntroducao(),
              telasTutorialVade: telasTutorialVadeMecum()),
  ];
  // Cor cheia da selecao de cada aba combinando com a capa
  // da area, volta ao desenho de antes da onda, ordem de
  // Mason em 2026-12-19: Inicio e Biblioteca vermelhos com
  // icone e texto brancos, Vade Mecum verde do CF/88 com
  // branco, Aulas amarelo com icone e texto escuros para
  // contraste e Tutoriais azul com branco. Sem animacao de
  // onda, so a explosao leve de brilho ao alternar ou
  // pressionar.
  static const _abas = <(IconData?, String, Color, Color)>[
    (Icons.home_outlined, 'Início', corPrincipal, Colors.white),
    (Icons.balance_outlined, 'Vade Mecum', corVadeMecum, Colors.white),
    (Icons.school_outlined, 'Aulas', corAulas, Color(0xFF1C1603)),
    (null, 'Biblioteca', corPrincipal, Colors.white),
    (Icons.play_circle_outline, 'Tutoriais', corTutoriais, Colors.white),
  ];

  @override
  Widget build(BuildContext context) {
    // Regra de Mason: desktop igual ao site do Vacatio, menu lateral
    // esquerdo e menu flutuante de rodape com Professor no centro.
    // Dock de cinco abas so abaixo de 1024px.
    if (ehDesktopVacatio(context)) {
      final usuario = supabaseAnonKey.isEmpty
          ? null
          : Supabase.instance.client.auth.currentUser;
      final email = usuario?.email ?? '';
      final nome = (usuario?.userMetadata?['display_name'] ??
              usuario?.userMetadata?['full_name'] ??
              (email.isEmpty ? 'Usuário' : email.split('@').first))
          .toString();
      return Scaffold(
        body: ValueListenableBuilder<bool>(
          valueListenable: VacatioNav.leiAbertaDesktop,
          builder: (context, leiAberta, _) {
            // Rodape flutuante desktop so no Inicio, ordem de
            // Wesley em 2026-12-23 e regra 630 de 2026-12-25:
            // pagina empurrada por cima do Inicio, como o
            // Vade Mecum do print, tambem fica sem ele e sem
            // o respiro embaixo. Menu lateral continua e o
            // celular mantem o rodape normal.
            final mostrarMenuFlutuante = !leiAberta &&
                _extraDesktopId == null &&
                _aba == 0 &&
                _itemDesktop == 'inicio' &&
                !(_rotaEmpurradaDesktop ?? false);
            return Row(children: [
            if (!leiAberta)
              MenuLateralDesktopVacatio(
                itemAtivo: _itemDesktop,
                onSelecionar: _selecionarDesktop,
                nomePerfil: nome,
                avatarUrl: (usuario?.userMetadata?['avatar_url'] ??
                        usuario?.userMetadata?['picture'])
                    ?.toString(),
              ),
            Expanded(
              child: Stack(children: [
                Positioned.fill(
                  // Respiro embaixo para o menu flutuante nunca
                  // cobrir o ultimo item da rolagem.
                  bottom: mostrarMenuFlutuante ? 104 : 0,
                  child: Navigator(
                  key: _chaveNavDesktop,
                  observers: [_observadorRotaDesktop],
                  onGenerateRoute: (_) => MaterialPageRoute(
                      builder: (_) => RolagemPaginaEstudos(
                            // Desktop: trocar item do menu remonta a
                            // area e comeca no topo. Voltar de um
                            // livro preserva o meio so nas listas
                            // de livros, Biblioteca e offline.
                            preservarAoVoltar: _extraDesktopId == null
                                ? _aba == 3
                                : const {
                                    'offline-livros',
                                    'biblioteca-offline',
                                    'pessoal-livros',
                                  }.contains(_itemDesktop),
                            geracaoTopo: _geracaoTopoAba ?? 0,
                            child: _extraDesktopId == null
                                ? _telas[_aba]
                                : _telaExtraDesktop(_extraDesktopId!),
                          )),
                  ),
                ),
                if (mostrarMenuFlutuante)
                  Positioned(
                    left: 24,
                    right: 24,
                    bottom: 18,
                    child: Center(
                      child: MenuFlutuanteDesktopVacatio(
                        itemAtivo: _itemDesktop,
                        onSelecionar: _selecionarDesktop,
                      ),
                    ),
                  ),
              ]),
            ),
            ]);
          },
        ),
      );
    }
    _abasVisitadas.add(_aba);
    return Scaffold(
      body: SafeArea(
        top: false,
        bottom: false,
        // Aba visitada fica viva: voltar para a Biblioteca e
        // instantaneo, sem recarregar nem skeleton de novo. A troca
        // desliza na direcao do rodape, com fade e escala leve,
        // sem desmontar a tela anterior. Trocar de aba comeca no
        // topo. So a Biblioteca, lista de livros, preserva o meio
        // ao voltar do detalhe ou do leitor.
        child: TransicaoAbasEstudos(
          index: _aba,
          preservarIndices: const {3},
          geracaoTopo: _geracaoTopoAba ?? 0,
          children: [
            for (var i = 0; i < _telas.length; i++)
              _abasVisitadas.contains(i) ? _telas[i] : const SizedBox.shrink(),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
              top: false,
              child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 14),
          child: Container(
            constraints: const BoxConstraints(maxWidth: 440),
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
            decoration: BoxDecoration(
              color: corDock,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
              boxShadow: const [
                BoxShadow(
                    color: Color(0xBF000000),
                    blurRadius: 40,
                    offset: Offset(0, 14)),
              ],
            ),
            // Fundo selecionado maior e deslizante, ordem de
            // Mason em 2026-12-21: um fundo unico de 54 de
            // altura e largura do item mais 6 desliza de um
            // lado para o outro com estica leve no caminho e
            // mini explosao de faiscas ao chegar. Transform e
            // RepaintBoundary mantem o custo fora do layout,
            // para nao derrubar o FPS. Sem onda no rodape.
            child: LayoutBuilder(
              builder: (context, constraints) {
                final larguraItem = constraints.maxWidth / _abas.length;
                final semAnimacao =
                    MediaQuery.disableAnimationsOf(context);
                return Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned(
                      left: -3,
                      top: 4,
                      width: larguraItem + 6,
                      height: 54,
                      child: TweenAnimationBuilder<double>(
                        key: const Key('rodape-selecao-deslizante-movimento'),
                        tween: Tween(end: _aba.toDouble()),
                        duration: semAnimacao
                            ? Duration.zero
                            : const Duration(milliseconds: 480),
                        curve: Curves.easeOutBack,
                        builder: (context, posicao, child) {
                          final distancia =
                              (_aba - posicao).abs().clamp(0.0, 1.0);
                          return Transform.translate(
                            offset: Offset(posicao * larguraItem, 0),
                            child: Transform.scale(
                              scaleX: 1 + 0.10 * distancia,
                              scaleY: 1 - 0.06 * distancia,
                              child: child,
                            ),
                          );
                        },
                        child: RepaintBoundary(
                          child: AnimatedContainer(
                            key: const Key('rodape-selecao-deslizante'),
                            duration: semAnimacao
                                ? Duration.zero
                                : const Duration(milliseconds: 300),
                            curve: Curves.easeOutCubic,
                            decoration: BoxDecoration(
                              color: _abas[_aba].$3,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.22),
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: _abas[_aba].$3
                                      .withValues(alpha: 0.34),
                                  blurRadius: 16,
                                  spreadRadius: -2,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                for (var i = 0; i < _abas.length; i++)
                  // Cinco itens sempre com a mesma largura e a
                  // mesma altura, selecionado ou nao, correcao de
                  // Mason em 2026-12-19 a partir dos prints das
                  // Aulas e do Vade Mecum: o item expansivo e a
                  // pilula ocupando a altura inteira do dock
                  // desalinhavam as funcoes do rodape, com a
                  // pilula verde virando um circulo e icone e
                  // rotulo fora da linha dos vizinhos. Expanded
                  // igual para os cinco, sem animacao de largura,
                  // e pilula mais baixa e centrada no item.
                  Expanded(
                    child: Semantics(
                      label: _abas[i].$2,
                      button: true,
                      selected: _aba == i,
                      child: ExcludeSemantics(
                        child: InkWell(
                      key: Key('rodape-${_abas[i].$2.toLowerCase()}'),
                      // Ripple no mesmo canto arredondado de 18
                      // do fundo, com brilho leve ao pressionar.
                      borderRadius: BorderRadius.circular(20),
                      splashColor:
                          _abas[i].$3.withValues(alpha: 0.12),
                      highlightColor:
                          _abas[i].$3.withValues(alpha: 0.06),
                      onTap: () {
                        HapticFeedback.selectionClick();
                        const itens = [
                          'inicio',
                          'vade-mecum',
                          'aulas',
                          'biblioteca',
                          'tutoriais'
                        ];
                        setState(() {
                          if (i == _aba) {
                            _geracaoTopoAba = (_geracaoTopoAba ?? 0) + 1;
                          }
                          _registrarExplosaoBrilhoRodape(_aba, i,
                              pressionou: true);
                          _aba = i;
                          _itemDesktop = itens[i];
                          _extraDesktopId = null;
                        });
                        sincronizarUrlEpresencaEstudos(caminhoItemEstudos(itens[i]));
                      },
                      // Item com altura fixa e pilha expandida:
                      // o tamanho nunca nasce do rotulo nem de
                      // largura animada. A explosao de brilho
                      // fica atras da pilula, no mesmo retangulo
                      // dela, sem empurrar icone nem vizinho.
                      child: SizedBox(
                        height: 62,
                        child: Stack(
                        fit: StackFit.expand,
                        clipBehavior: Clip.none,
                        children: [
                          Positioned(
                            left: -4,
                            right: -4,
                            top: 2,
                            bottom: 2,
                            child: ExplosaoBrilhoRodape(
                              key: Key(
                                  'rodape-brilho-${_abas[i].$2.toLowerCase()}'),
                              cor: _abas[i].$3,
                              ativo: _aba == i,
                              geracao: _geracaoBrilhoRodape ?? 0,
                              raio: 20,
                            ),
                          ),
                          // Pilula de 46 dentro do item fixo de
                          // 58, respiro de 6 em cima e embaixo
                          // pelo Padding: deitada, nunca circulo
                          // nem cortada na borda do dock. O
                          // AnimatedContainer anima so a
                          // decoracao, cor, borda e sombra, sem
                          // width, height, margin nem alignment
                          // animados, que deixavam o tamanho
                          // depender do rotulo e desalinhavam
                          // Inicio, Vade e Aulas no print de
                          // Mason em 2026-12-19 depois da
                          // animacao de explosao do rodape.
                          Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 0, vertical: 4),
                            child: AnimatedContainer(
                              key: Key(
                                  'rodape-selecao-${_abas[i].$2.toLowerCase()}'),
                              duration:
                                  MediaQuery.disableAnimationsOf(context)
                                      ? Duration.zero
                                      : const Duration(milliseconds: 340),
                              curve: const Cubic(.22, 1, .36, 1),
                              // Respiro interno de 2 em cima e embaixo:
                              // a pilula tem 46, a coluna soma 38
                              // (icone 23, respiro 3, rotulo 12) e a
                              // borda de 1 em cima e embaixo tambem
                              // ocupa altura no Container. Com
                              // respiro de 4 a conta fechava em 48 e
                              // o rodape estourava 2 pixels embaixo,
                              // print de Mason em 2026-12-19. Com 2,
                              // sobram 2 de folga e a coluna centrada
                              // distribui 1 em cima e 1 embaixo.
                              // Cor cheia da aba selecionada, volta
                              // ao desenho de antes da onda, ordem
                              // de Mason em 2026-12-19: sem fundo
                              // claro, sem camadas de agua e sem
                              // pintor de onda atras do conteudo.
                              // Canto animado de 14 para 18 ao
                              // selecionar, mais arredondado e
                              // elegante, nunca estadio de raio
                              // 999. O respiro lateral de 7 compensa
                              // a curva na altura do rotulo e o
                              // FittedBox mantem Vade Mecum inteiro
                              // dentro do fundo, sem vazar V nem M.
                              // O respiro de 7 e 2 fica no conteudo
                              // para a conta de altura fechar.
                              padding: EdgeInsets.zero,
                              // Caixa do conteudo transparente: a
                              // cor mora no fundo unico deslizante
                              // atras da fileira, maior que o item.
                              decoration: BoxDecoration(
                                color: Colors.transparent,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Stack(
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 5, vertical: 3),
                                    // Sem escala diferente na aba
                                    // selecionada: 1.06 contra 0.98
                                    // subia o icone e descia o
                                    // rotulo da aba ativa, fora da
                                    // linha dos vizinhos. Destaque
                                    // fica no fundo deslizante de
                                    // 54 e na explosao de brilho.
                                    child: ZoomRapidoBiblioteca(
                                key: i == 3
                                    ? const Key('rodape-biblioteca-zoom')
                                    : null,
                                chaveEscala: i == 3
                                    ? const Key(
                                        'rodape-biblioteca-zoom-escala')
                                    : null,
                                habilitado: i == 3,
                                ativo: i == 3 && _aba == i,
                                child: Column(
                                // Altura toda disponivel para a
                                // folga de 2 ficar repartida em
                                // cima e embaixo, sem empurrar o
                                // icone para o topo da pilula.
                                mainAxisSize: MainAxisSize.max,
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  SizedBox(
                                    key: Key(
                                        'rodape-icone-caixa-${_abas[i].$2.toLowerCase()}'),
                                    width: double.infinity,
                                    height: 24,
                                    child: Center(
                                      child: _abas[i].$1 == null
                                      ? IconeBiblioteca(
                                          size: 24,
                                          color: _aba == i
                                              ? _abas[i].$4
                                              : Colors.white
                                                  .withValues(alpha: 0.75))
                                      : Icon(
                                          _abas[i].$1,
                                          key: i == 2
                                              ? const Key(
                                                  'rodape-icone-aulas')
                                              : null,
                                          size: 24,
                                          color: _aba == i
                                              ? _abas[i].$4
                                              : Colors.white
                                                  .withValues(alpha: 0.75)),
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  SizedBox(
                                    width: double.infinity,
                                    height: 12,
                                    child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      _abas[i].$2,
                                      maxLines: 1,
                                      softWrap: false,
                                    style: TextStyle(
                                      fontSize: 11,
                                      height: 1,
                                      fontWeight: _aba == i
                                          ? FontWeight.w400
                                          : FontWeight.w400,
                                      color: _aba == i
                                          ? _abas[i].$4
                                          : Colors.white
                                              .withValues(alpha: 0.75),
                                    ),
                                    ),
                                    ),
                                  ),
                                ],
                                ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                        ),
                      ),
                        ),
                      ),
                    ),
                  ),
              ],
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}


/// Mini explosao de brilho ao alternar ou pressionar uma
/// funcao no rodape, ordem de Mason em 2026-12-19: ao chegar
/// numa aba ou pressionar a ja aberta, um halo suave na cor
/// dela expande pelo contorno arredondado da pilula com dois
/// aneis e 18 faiscas ao redor, tudo leve e sumindo em
/// 620ms, sem blur para proteger o FPS. O efeito fica atras da pilula, nao muda altura nem
/// largura do rodape, nao captura toque e nao nasce na
/// abertura do app. Reducao de movimento nao explode, fica
/// no estado final invisivel.
class ExplosaoBrilhoRodape extends StatefulWidget {
  const ExplosaoBrilhoRodape({
    super.key,
    required this.cor,
    required this.ativo,
    required this.geracao,
    this.raio = 18,
  });
  final Color cor;
  final bool ativo;
  final int geracao;
  final double raio;
  @override
  State<ExplosaoBrilhoRodape> createState() =>
      _ExplosaoBrilhoRodapeState();
}

class _ExplosaoBrilhoRodapeState extends State<ExplosaoBrilhoRodape>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controle = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 620),
    value: 1,
  );

  @override
  bool _reduzirMovimento = false;

  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduzirMovimento = MediaQuery.disableAnimationsOf(context);
    if (_reduzirMovimento && _controle.isAnimating) {
      _controle.stop();
      _controle.value = 1;
    }
  }

  @override
  void didUpdateWidget(ExplosaoBrilhoRodape oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.ativo) {
      if (_controle.isAnimating) _controle.stop();
      _controle.value = 1;
      return;
    }
    if (widget.geracao != oldWidget.geracao && widget.geracao > 0) {
      if (_reduzirMovimento) {
        _controle.value = 1;
      } else {
        _controle.forward(from: 0);
      }
    }
  }

  @override
  void dispose() {
    _controle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
        child: IgnorePointer(
          child: AnimatedBuilder(
            animation: _controle,
            builder: (context, _) => CustomPaint(
              size: Size.infinite,
              painter: PintorExplosaoBrilhoRodape(
                cor: widget.cor,
                progresso: _controle.value,
                raio: widget.raio,
              ),
            ),
          ),
        ),
      );
}

class PintorExplosaoBrilhoRodape extends CustomPainter {
  const PintorExplosaoBrilhoRodape({
    required this.cor,
    required this.progresso,
    this.raio = 18,
  });
  final Color cor;
  final double progresso;
  final double raio;

  @override
  void paint(Canvas canvas, Size size) {
    if (progresso <= 0 || progresso >= 1 || size.isEmpty) return;
    final t = Curves.easeOutCubic.transform(progresso.clamp(0, 1));
    final some = 1 - t;
    final base = Offset.zero & size;
    // Halo sem blur: camada translucida chapada custa bem
    // menos que MaskFilter a cada quadro e mantem o FPS.
    canvas.drawRRect(
      RRect.fromRectAndRadius(base.inflate(2 + 5 * t),
          Radius.circular(raio + 2 + 5 * t)),
      Paint()..color = cor.withValues(alpha: 0.14 * some),
    );
    // Dois aneis expandindo pelo contorno e apagando.
    for (final anel in <(double, double, double)>[
      (2 + 6 * t, 0.55, 2.0),
      (4 + 11 * t, 0.28, 1.4),
    ]) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
            base.inflate(anel.$1), Radius.circular(raio + anel.$1)),
        Paint()
          ..color = cor.withValues(alpha: anel.$2 * some)
          ..style = PaintingStyle.stroke
          ..strokeWidth = anel.$3,
      );
    }
    // Faiscas curtas ao redor, saindo do contorno para fora.
    final centro = base.center;
    final raioX = size.width / 2 + 3 + 8 * t;
    final raioY = size.height / 2 + 2 + 6 * t;
    final faisca = Paint()
      ..color = cor.withValues(alpha: 0.62 * some)
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 1.8;
    final ponto = Paint()..color = cor.withValues(alpha: 0.72 * some);
    final nucleo = Paint()
      ..color = Colors.white.withValues(alpha: 0.85 * some);
    for (var i = 0; i < 18; i++) {
      final angulo = -math.pi / 2 + i * math.pi / 9;
      final direcao = Offset(math.cos(angulo), math.sin(angulo));
      final alcance = i.isEven ? 1.0 : 0.82;
      final fora = centro +
          Offset(direcao.dx * raioX * alcance, direcao.dy * raioY * alcance);
      final dentro = centro +
          Offset(direcao.dx * raioX * alcance * 0.88,
              direcao.dy * raioY * alcance * 0.88);
      canvas.drawLine(dentro, fora, faisca);
      canvas.drawCircle(fora, 0.7 + 1.5 * some, ponto);
      if (i.isEven) canvas.drawCircle(fora, 0.45 + 0.7 * some, nucleo);
    }
  }

  @override
  bool shouldRepaint(PintorExplosaoBrilhoRodape oldDelegate) =>
      oldDelegate.cor != cor ||
      oldDelegate.progresso != progresso ||
      oldDelegate.raio != raio;
}

class TelaSimples extends StatelessWidget {
  const TelaSimples(
      {super.key,
      required this.titulo,
      required this.icone,
      required this.texto});
  final String titulo;
  final IconData icone;
  final String texto;
  @override
  Widget build(BuildContext context) => PaginaRolavelVacatio(
        titulo: titulo,
        icone: icone,
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(texto),
            ),
          ),
        ],
      );
}

class PainelArea extends StatelessWidget {
  const PainelArea(
      {super.key,
      required this.titulo,
      required this.icone,
      this.acao,
      this.mostrarMenu = true,
      this.mostrarAcoesPainel = true});
  final String titulo;
  final IconData icone;
  final Widget? acao;
  final bool mostrarMenu;

  /// Inicio sem acoes completas no painel: so o sino de
  /// notificacoes na capa. Desktop saiu do painel na regra
  /// 678, ordem de Wesley em 2026-12-30, desempenho e
  /// professor ficam na fileira.
  final bool mostrarAcoesPainel;
  @override
  Widget build(BuildContext context) {
    final biblioteca = titulo == 'Biblioteca';
    return PainelHeroVacatio(
      titulo: titulo == 'Início' || titulo == 'Vade Mecum'
          ? null
          : biblioteca
              ? 'Biblioteca Jurídica'
              : titulo,
      icone: icone,
      capaVadeMecum: titulo == 'Vade Mecum',
      mostrarLogo: titulo == 'Início',
      animarCapa: titulo != 'Início',
      mostrarMenu: mostrarMenu,
      // So o Inicio tem a chave inicio-menu: aba visitada fica
      // viva e chave repetida em outro painel duplicaria.
      chaveBotaoMenu:
          titulo == 'Início' ? const Key('inicio-menu') : null,
      onMenu: () => Navigator.push(
          context, MaterialPageRoute(builder: (_) => const TelaMenuLateral())),
      onNotificacoes: () => mostrarNotificacoesVacatio(context),
      // Icone de estatistica no lugar do coracao do painel
      // vermelho, ordem de Mason em 2026-12-20.
      onFavoritos: () => Navigator.push(
          context,
          MaterialPageRoute(
              settings: const RouteSettings(name: '/estatisticas'),
              builder: (_) => const TelaEstatisticasPessoaDeferred())),
      onDesktop: () => Navigator.push(
          context,
          MaterialPageRoute(
              settings: const RouteSettings(name: '/desktop'),
              builder: (_) => const TelaDesktopPromoVacatio())),
      acoes: !mostrarAcoesPainel
          ? [
              (
                Icons.notifications_none,
                'Notificações',
                () => mostrarNotificacoesVacatio(context)
              ),
            ]
          : biblioteca
              ? [
              (
                Icons.menu_book_outlined,
                'Leitura',
                () => Navigator.of(context).pushNamed('/biblioteca')
              ),
              (
                Icons.favorite_border,
                'Favoritos',
                () => Navigator.of(context).pushNamed('/pessoal/livros')
              ),
              (
                Icons.drive_folder_upload_outlined,
                'Personalizável',
                () => Navigator.of(context).pushNamed('/meu-espaco')
              ),
            ]
          : null,
    );
  }
}

/// Etapa 7: painel vermelho dentro da rolagem, sobe junto ao rolar,
/// igual ao Vacatio real. Nunca fixo fora da lista.
class PaginaRolavelVacatio extends StatelessWidget {
  const PaginaRolavelVacatio(
      {super.key,
      required this.titulo,
      required this.icone,
      required this.children,
      this.paddingConteudo =
          const EdgeInsets.fromLTRB(margemSeguranca, 16, margemSeguranca, 48)});
  final String titulo;
  final IconData icone;
  final List<Widget> children;
  final EdgeInsets paddingConteudo;
  @override
  Widget build(BuildContext context) => ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.zero,
        children: [
          PainelArea(titulo: titulo, icone: icone),
          Padding(
            padding: paddingConteudo,
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: children),
          ),
        ],
      );
}

/// Sino do painel abre a central em tela toda, da direita para a
/// esquerda, com cada noticia que chegou e cada boletim pronto
/// como notificacao propria, ordem de Mason em 2026-12-19.
/// Tocar no item abre aquela noticia ou aquele boletim.
void mostrarNotificacoesVacatio(BuildContext context) {
  abrirCentralNotificacoesEstudosDeferred(
    context,
    onAbrirItem: (contextoItem, item) {
      if (item.tipo == 'suporte') {
        Navigator.of(contextoItem).push(
          MaterialPageRoute<void>(
            settings: const RouteSettings(name: '/suporte'),
            builder: (_) => const TelaSuporteVacatio(),
          ),
        );
        return;
      }
      if (item.tipo == 'boletim') {
        final prefixo = switch (item.variante) {
          'noticias' => '/boletins-noticias',
          'concursos' => '/boletins-concursos',
          _ => '/boletins',
        };
        Navigator.of(contextoItem).push(
          MaterialPageRoute<void>(
            settings: RouteSettings(name: '$prefixo/${item.destinoId}'),
            builder: (_) => TelaBoletins(
              tipoInicial: switch (item.variante) {
                'noticias' => 'noticias',
                'concursos' => 'concursos',
                _ => null,
              },
              boletimIdInicial:
                  item.destinoId.isEmpty ? null : item.destinoId,
            ),
          ),
        );
        return;
      }
      Navigator.of(contextoItem).push(
        MaterialPageRoute<void>(
          settings: const RouteSettings(name: '/noticias'),
          builder: (_) => TelaFeed(
            noticiaIdInicial: item.destinoId.isEmpty ? null : item.destinoId,
          ),
        ),
      );
    },
  );
}

Future<void> abrirArtigoFolhaVacatio(
    BuildContext context, Lei lei, Artigo artigo, List<Artigo> artigos) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: .72),
    builder: (_) =>
        TelaArtigoAberto(lei: lei, artigo: artigo, artigos: artigos),
  );
}

/// Etapa 10 Leis: catalogo completo de 138 leis convertido do
/// LEIS_CATALOG real, com artigos de amostra so onde ja existiam.
const _amostrasArtigos = <String, List<Artigo>>{
  'CF/88': [
    Artigo('Art. 5º', 'Dos Direitos e Garantias Fundamentais',
        'Todos são iguais perante a lei, sem distinção de qualquer natureza, garantindo-se aos brasileiros e aos estrangeiros residentes no País a inviolabilidade do direito à vida, à liberdade, à igualdade, à segurança e à propriedade.'),
  ],
  'CC': [
    Artigo('Art. 2º', 'Da Personalidade e da Capacidade',
        'A personalidade civil da pessoa começa do nascimento com vida; mas a lei põe a salvo, desde a concepção, os direitos do nascituro.'),
    Artigo('Art. 186', 'Dos Atos Ilícitos',
        'Aquele que, por ação ou omissão voluntária, negligência ou imprudência, violar direito e causar dano a outrem, ainda que exclusivamente moral, comete ato ilícito.'),
  ],
  'CP': [
    Artigo('Art. 1º', 'Anterioridade da Lei',
        'Não há crime sem lei anterior que o defina. Não há pena sem prévia cominação legal.'),
    Artigo('Art. 4º', 'Tempo do Crime',
        'Considera-se praticado o crime no momento da ação ou omissão, ainda que outro seja o momento do resultado.'),
    Artigo('Art. 5º', 'Territorialidade',
        'Aplica-se a lei brasileira, sem prejuízo de convenções, tratados e regras de direito internacional, ao crime cometido no território nacional.'),
    Artigo('Art. 6º', 'Lugar do Crime',
        'Considera-se praticado o crime no lugar em que ocorreu a ação ou omissão, no todo ou em parte, bem como onde se produziu ou deveria produzir-se o resultado.'),
    Artigo('Art. 121', 'Homicídio',
        'Matar alguém. Pena, reclusão, de seis a vinte anos.'),
    Artigo('Art. 155', 'Furto',
        'Subtrair, para si ou para outrem, coisa alheia móvel. Pena, reclusão, de um a quatro anos, e multa.'),
  ],
};

final catalogoInicial = <Lei>[
  for (final lei in catalogoCompleto)
    Lei(
      id: lei.id,
      nome: lei.nome,
      sigla: lei.sigla,
      descricao: lei.descricao,
      tipo: lei.tipo,
      tabela: lei.tabela,
      cor: lei.cor,
      urlPlanalto: lei.urlPlanalto,
      tags: lei.tags,
      artigos: _amostrasArtigos[lei.sigla] ?? const [],
    ),
];

/// Textos das 138 leis dentro da build, regra 611, ordem de
/// Wesley em 2026-12-24: clicar numa lei abre a lista de
/// artigos na hora, sem carregando e sem esperar rede. O
/// pacote assets/leis, 13.825.804 bytes crus e cerca de
/// 3,7 MB comprimidos, volta ao pubspec. Cache do banco no
/// aparelho, quando existe, vem primeiro por ser mais novo, e
/// o Supabase atualiza em segundo plano para a proxima
/// abertura. Midia pesada continua fora, no R2.
class LeisRemotas {
  // Cache da lei aberta com prazo: antes a primeira leitura
  // ficava a sessao inteira sem revalidar e lei corrigida no
  // banco so aparecia fechando o aplicativo.
  static final _cache = <String, (DateTime, Future<List<Artigo>>)>{
  };
  static const _prazoCache = Duration(minutes: 30);

  static Future<List<Artigo>> carregar(Lei lei) {
    final guardado = _cache.remove(lei.id);
    if (guardado != null) {
      _cache[lei.id] = guardado;
      if (DateTime.now().difference(guardado.$1) >= _prazoCache) {
        // Previa imediata do ja visto e revalidacao em segundo
        // plano para a proxima abertura, sem segurar o toque.
        unawaited(() async {
          final artigos = await _ler(lei);
          if (artigos.isNotEmpty) {
            _cache[lei.id] = (DateTime.now(), Future.value(artigos));
          }
        }());
      }
      return guardado.$2;
    }
    final futuro = () async {
      final artigos = await _ler(lei);
      // Falha nao fica presa: sem rede na primeira tentativa,
      // a proxima abertura tenta de novo.
      if (artigos.isEmpty) _cache.remove(lei.id);
      return artigos;
    }();
    _cache[lei.id] = (DateTime.now(), futuro);
    return futuro;
  }

  /// Leis ja abertas nesta sessao, sem baixar nada. Reserva da
  /// busca sem rede: procura so no que ja esta na memoria, nunca
  /// baixa o catalogo inteiro para buscar.
  static Future<Map<String, List<Artigo>>> carregadasEmMemoria() async {
    final saida = <String, List<Artigo>>{};
    for (final entrada in _cache.entries.toList()) {
      try {
        final artigos = await entrada.value.$2;
        if (artigos.isNotEmpty) saida[entrada.key] = artigos;
      } catch (_) {
        // Lei que falhou nao entra na reserva.
      }
    }
    return saida;
  }

  static Future<List<Artigo>> _ler(Lei lei) async {
    // Cache do banco ja baixado abre na hora e atualiza em
    // segundo plano dentro de buscarArtigosLeiRemota.
    final slugBanco = slugBancoLeiEstudos(lei.id, tabela: lei.tabela);
    final emCache =
        await CacheConteudoRemoto.lerJsonCache(
          'vade_mecum_artigos_v2/$slugBanco',
        );
    if (emCache is List && emCache.isNotEmpty) {
      unawaited(
        buscarArtigosLeiRemota(
          slug: lei.id,
          tabela: lei.tabela,
          nome: lei.nome,
        ),
      );
      return _converter(
        emCache
            .whereType<Map>()
            .map((l) => Map<String, dynamic>.from(l))
            .toList(),
      );
    }
    // Sem cache, texto embutido na build abre instantaneo e o
    // banco enche o cache em segundo plano, sem segurar a tela.
    final daBuild = await _lerDaBuild(lei);
    if (daBuild.isNotEmpty) {
      unawaited(
        buscarArtigosLeiRemota(
          slug: lei.id,
          tabela: lei.tabela,
          nome: lei.nome,
        ),
      );
      return daBuild;
    }
    final linhas = await buscarArtigosLeiRemota(
      slug: lei.id,
      tabela: lei.tabela,
      nome: lei.nome,
    );
    return _converter(linhas);
  }

  /// Texto integral da lei empacotado em assets/leis, um JSON
  /// por lei do catalogo, artigos como [numero, epigrafe,
  /// texto] na ordem da lei, estrutura incluida.
  static Future<List<Artigo>> _lerDaBuild(Lei lei) async {
    try {
      final bruto = await rootBundle.loadString('assets/leis/${lei.id}.json');
      final mapa = jsonDecode(bruto);
      if (mapa is! Map) return const [];
      final registros = mapa['artigos'];
      if (registros is! List) return const [];
      return _converter([
        for (final r in registros)
          if (r is List && r.length >= 3)
            <String, dynamic>{
              'numero': '${r[0]}',
              'epigrafe': '${r[1]}',
              'texto': '${r[2]}',
            },
      ]);
    } catch (_) {
      return const [];
    }
  }

  static List<Artigo> _converter(List<Map<String, dynamic>> linhas) {
    final artigos = <Artigo>[];
    var capitulo = '';
    for (final linha in linhas) {
      final titulo = '${linha['epigrafe'] ?? ''}'.trim();
      final texto = '${linha['texto'] ?? ''}'.trim();
      // Artigo com letra, como 2-A, 3-A, 7-A e 7-B do
      // Estatuto da OAB, pode vir com o numero repetido do
      // anterior. O numero real sai do cabecalho do texto
      // pela mesma funcao unica dos Mapas, para o Vade Mecum
      // mostrar o artigo certo e Funcoes abrir o mapa mental
      // dele, nao o do anterior.
      final numeroBruto = numeroArtigoEmbutidoMapaPrime(
        '${linha['numero'] ?? ''}',
        texto,
      );
      if (numeroBruto.isEmpty || texto.isEmpty) continue;
      final ehArtigo = RegExp(r'^\d').hasMatch(numeroBruto);
      final capituloLinha = '${linha['capitulo'] ?? ''}'.trim();
      if (capituloLinha.isNotEmpty) capitulo = capituloLinha;
      if (!ehArtigo) capitulo = texto.split('\n').join(' · ');
      artigos.add(
        Artigo(
          ehArtigo ? 'Art. $numeroBruto' : numeroBruto,
          titulo,
          texto,
          capitulo: ehArtigo ? capitulo : '',
        ),
      );
    }
    return artigos;
  }

}

/// Nome antigo mantido para quem ja chamava, agora a fonte e
/// remota com cache e nao asset empacotado.
typedef LeisEmbutidas = LeisRemotas;

/// Categoria do Explorar Catalogo, regra unica convertida de
/// categoriaCatalogo do leisCatalog.ts real.
String categoriaCatalogoLei(Lei lei) {
  const penais = {
    'lep',
    'lmp',
    'ld',
    'loc',
    'laa',
    'lit',
    'lat',
    'lch',
    'ltort',
    'lca',
    'lrac',
    'llav',
    'lcsf',
    'lci',
    'lcp',
    'lei-identificacao-criminal',
    'lei-crimes-responsabilidade',
    'lei-crimes-tributario',
    'lei-prisao-temporaria',
    'lei-pacote-anticrime',
    'lei-henry-borel',
    'lei-escuta-protegida',
    'lpt',
  };
  const especiais = {
    'lgpd',
    'mci',
    'lf',
    'la',
    'li',
    'lrp',
    'lai',
    'ldb',
    'lsa',
    'lpi',
    'lda',
    'lcon',
    'lppp',
    'lbio',
    'lsus',
    'lpsu',
    'lalp',
    'lalim',
    'lcade',
    'lle',
    'lei-residuos-solidos',
    'lei-superendividamento',
    'lei-greve',
    'lei-meio-ambiente',
    'lei-recursos-hidricos',
    'lei-mediacao',
    'lei-oscip',
    'lei-governo-digital',
  };
  if (lei.tipo == 'constituicao') return 'Constituições';
  if (lei.tipo == 'codigo') return 'Códigos';
  if (lei.tipo == 'oab') return 'OAB';
  if (lei.tipo == 'estatuto' || lei.nome.startsWith('Estatuto')) {
    return 'Estatutos';
  }
  if (penais.contains(lei.id)) return 'Leis Penais';
  final d = lei.descricao;
  if (RegExp(r'^LC\b|Lei Complementar', caseSensitive: false).hasMatch(d)) {
    return 'Complementares';
  }
  if (d.startsWith('Decreto-Lei')) return 'Decretos-Leis';
  if (d.startsWith('Decreto')) return 'Decretos';
  if (d.contains('Medida Provisória') || d.startsWith('MP')) {
    return 'Medidas Provisórias';
  }
  if (especiais.contains(lei.id)) return 'Leis Especiais';
  return 'Ordinárias';
}

/// Quantidade real de cada categoria do Explorar Catalogo,
/// calculada uma vez do catalogo embutido pela mesma regra que abre
/// a categoria, para a descricao do card do Vade mostrar so a
/// quantidade de leis, ordem de Mason em 2026-12-19, nunca numero
/// escrito a mao. Sumulas nao tem lei no catalogo e abre
/// Jurisprudencia, entao conta as colecoes reais de la.
final contagensCatalogoVade = <String, int>{
  for (final item in itensCatalogoVacatio)
    item.nome: catalogoInicial
        .where((lei) => categoriaCatalogoLei(lei) == item.nome)
        .length,
  'Súmulas': quantidadeColecoesJurisprudenciaEstudos,
};

/// Destino real do Explorar Catalogo de legislacao dentro dos
/// Resumos, igual ao Vade Mecum: categoria de leis abre a lista
/// da categoria e Sumulas abre a Jurisprudencia.
void abrirCategoriaLegislacaoEstudos(
    BuildContext context, String categoria) {
  if (categoria == 'Súmulas') {
    abrirSumulasFolhaEstudosDeferred(context);
    return;
  }
  Navigator.push(
    context,
    MaterialPageRoute(
        builder: (_) => TelaCategoriaLeis(categoria: categoria)),
  );
}

void abrirCatalogoLegislacaoEstudos(BuildContext context) {
  Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => const TelaCatalogoCompleto()),
  );
}

/// Categorias da alternancia do Catalogo completo, ordem de Mason
/// em 2026-12-19: Todos primeiro e depois as categorias do
/// Explorar Catalogo que tem lei de verdade. Sumulas fica fora
/// porque nao e categoria de leis e abre Jurisprudencia, entao a
/// aba nunca nasce vazia nem promete lei que nao existe aqui.
const categoriasCatalogoCompleto = <String>[
  'Todos',
  'Constituições',
  'Códigos',
  'Estatutos',
  'Leis Penais',
  'OAB',
  'Ordinárias',
  'Complementares',
  'Decretos',
  'Decretos-Leis',
  'Leis Especiais',
];

/// Ano de publicacao da lei para a descricao do card do catalogo,
/// ordem de Mason em 2026-12-19. Nasce da descricao oficial do
/// catalogo, Lei numero e ano, Decreto-Lei numero e ano ou ano por
/// extenso, depois do ano curto da descricao ou da sigla, como
/// 8.906/94 e PROV. 205/21, e por fim do ano no nome. O
/// Regulamento Geral da OAB e o unico sem ano em nenhum campo e
/// foi aprovado e publicado em 1994, conferido na fonte da OAB.
int? anoPublicacaoLei(Lei lei) {
  if (lei.id == 'reg_oab') return 1994;
  int? ultimoAno(String texto, RegExp padrao) {
    final achados = padrao.allMatches(texto).toList();
    return achados.isEmpty ? null : int.parse(achados.last.group(1)!);
  }

  return ultimoAno(lei.descricao, RegExp(r'/((?:18|19|20)\d\d)\b')) ??
      ultimoAno(lei.descricao, RegExp(r'\bde ((?:18|19|20)\d\d)\b')) ??
      ultimoAno(lei.descricao, RegExp(r'\(((?:18|19|20)\d\d)\)')) ??
      () {
        final curto = ultimoAno(lei.descricao, RegExp(r'/(\d\d)\b')) ??
            ultimoAno(lei.sigla, RegExp(r'/(\d\d)\b'));
        if (curto == null) return null;
        return curto <= 30 ? 2000 + curto : 1900 + curto;
      }() ??
      ultimoAno(lei.nome, RegExp(r'\b((?:18|19|20)\d\d)\b'));
}

/// Descricao da lei nas listas, correcao de Mason em 2026-12-21:
/// nunca so o ano de publicacao, sempre a identificacao oficial
/// com numero e ano, Lei no 10.406/2002, Decreto-Lei no
/// 2.848/1940. Constituicao nao tem numero de lei, mostra a
/// descricao com o ano. Provimento e resolucao da OAB tiram
/// numero e ano da sigla, porque a descricao deles e o tema.
String descricaoNumeroAnoLei(Lei lei) {
  final ano = anoPublicacaoLei(lei);
  final prov = RegExp(r'^PROV\.\s*(\d+)').firstMatch(lei.sigla);
  if (prov != null && ano != null) {
    return 'Provimento nº ${prov.group(1)}/$ano';
  }
  final res = RegExp(r'^RES\.\s*(\d+)').firstMatch(lei.sigla);
  if (res != null && ano != null) {
    return 'Resolução nº ${res.group(1)}/$ano';
  }
  final oficial = RegExp(
          r'\b(Lei Complementar|Lei|Decreto-Lei|Decreto|Medida Provisória|Resolução)\s+(?:nº\s*)?([\d.]+)/(\d{2,4})\b')
      .firstMatch(lei.descricao);
  if (oficial != null) {
    final anoOficial = oficial.group(3)!.length == 2 && ano != null
        ? '$ano'
        : oficial.group(3);
    return '${oficial.group(1)} nº ${oficial.group(2)}/$anoOficial';
  }
  if (lei.descricao.isEmpty) {
    return ano == null ? categoriaCatalogoLei(lei) : '$ano';
  }
  if (ano != null && !lei.descricao.contains('$ano')) {
    return '${lei.descricao} · $ano';
  }
  return lei.descricao;
}

/// Leis mais buscadas primeiro no Catalogo completo e na lista da
/// categoria, ordem de Mason em 2026-12-19: as do Dia a Dia e as
/// mais procuradas de estudo vem antes, depois a ordem das
/// categorias do Explorar Catalogo e por fim a ordem original do
/// catalogo, para a pessoa achar a lei conhecida sem rolar tudo.
int prioridadeLeiCatalogo(Lei lei) {
  const maisBuscadas = [
    'cf88',
    'cp',
    'cc',
    'cpc',
    'cpp',
    'cdc',
    'clt',
    'ctn',
    'eca',
    'eoab',
    'ctb',
    'lep',
    'lgpd',
    'lmp',
    'ld',
    'ei',
    'epd',
    'lindb',
    'lia',
    'nll',
  ];
  final indice = maisBuscadas.indexOf(lei.id);
  if (indice != -1) return indice;
  final categoria = categoriasCatalogoCompleto.indexOf(
      categoriaCatalogoLei(lei));
  return 100 + (categoria == -1 ? 99 : categoria);
}

/// Ordena sem perder a ordem original dentro da mesma prioridade,
/// porque sort do Dart nao promete estabilidade.
List<Lei> ordenarLeisCatalogo(Iterable<Lei> leis) {
  final comIndice = leis.toList().asMap().entries.toList();
  comIndice.sort((a, b) {
    final prioridade =
        prioridadeLeiCatalogo(a.value) - prioridadeLeiCatalogo(b.value);
    return prioridade != 0 ? prioridade : a.key - b.key;
  });
  return [for (final entrada in comIndice) entrada.value];
}

/// Alternancia da busca por numero. Leis Especiais reune tudo que nao
/// e Constituicao, Codigo nem Estatuto, para a pessoa separar rapido
/// os muitos resultados do mesmo artigo sem perder lei nenhuma.
bool leiNaCategoriaBuscaNumero(Lei lei, String categoria) {
  if (categoria == 'Todos') return true;
  final categoriaLei = categoriaCatalogoLei(lei);
  if (categoria == 'Leis Especiais') {
    return categoriaLei != 'Constituições' &&
        categoriaLei != 'Códigos' &&
        categoriaLei != 'Estatutos';
  }
  return categoriaLei == categoria;
}

/// Icone que representa a lei no lado esquerdo do resultado da busca.
/// Reaproveita o mapa ja usado nas Pilulas e completa pelo tema e pela
/// categoria, para nenhuma lei cair num icone generico sem sentido.
IconData iconeLeiBusca(Lei lei) {
  final conhecido = iconesLeiPilulas[lei.id];
  if (conhecido != null) return conhecido;
  final texto = normalizarBuscaLei(
      '${lei.id} ${lei.nome} ${lei.sigla} ${lei.descricao} ${lei.tags.join(' ')}');
  bool tem(List<String> termos) => termos.any(texto.contains);
  if (tem(['transito', 'veiculo', 'motorista'])) {
    return Icons.directions_car;
  }
  if (tem(['eleitoral', 'eleicao', 'voto'])) return Icons.how_to_vote;
  if (tem(['consumidor'])) return Icons.shopping_bag;
  if (tem(['crianca', 'adolescente'])) return Icons.child_care;
  if (tem(['deficiencia', 'acessibilidade'])) return Icons.accessibility;
  if (tem(['saude', 'cancer', 'sus'])) {
    return Icons.health_and_safety_outlined;
  }
  if (tem(['ambiente', 'florestal', 'agua', 'clima', 'residuos'])) {
    return Icons.eco;
  }
  if (tem(['educacao', 'escola', 'ensino'])) return Icons.school;
  if (tem(['trabalho', 'emprego', 'trabalhador'])) return Icons.work;
  if (tem(['tribut', 'fiscal', 'imposto'])) return Icons.receipt_long;
  if (tem(['previdencia', 'aposentadoria', 'beneficio'])) {
    return Icons.account_balance_wallet;
  }
  if (tem(['militar'])) return Icons.shield;
  if (tem(['digital', 'internet', 'dados', 'privacidade'])) {
    return Icons.lock_outline;
  }
  if (tem(['empresa', 'sociedade', 'comercial', 'falencia'])) {
    return Icons.business;
  }
  if (tem(['familia', 'casamento', 'sucessao'])) return Icons.people;
  if (tem(['imovel', 'moradia', 'terra', 'locacao'])) {
    return Icons.home_outlined;
  }
  if (tem(['penal', 'crime', 'pena', 'prisao'])) return Icons.gavel;
  if (tem(['processo', 'judicial'])) return Icons.description;
  if (tem(['civil', 'contrato'])) return Icons.balance;
  return switch (categoriaCatalogoLei(lei)) {
    'Constituições' => Icons.account_balance,
    'Códigos' => Icons.menu_book,
    'Estatutos' => Icons.groups_outlined,
    'Leis Penais' => Icons.gavel,
    'OAB' => Icons.balance,
    'Decretos' || 'Decretos-Leis' => Icons.description,
    _ => Icons.article_outlined,
  };
}

String normalizarBuscaLei(String texto) {
  const mapa = {
    'á': 'a',
    'à': 'a',
    'â': 'a',
    'ã': 'a',
    'é': 'e',
    'ê': 'e',
    'í': 'i',
    'ó': 'o',
    'ô': 'o',
    'õ': 'o',
    'ú': 'u',
    'ç': 'c',
    'º': '',
    '°': '',
  };
  var saida = texto.toLowerCase();
  mapa.forEach((k, v) => saida = saida.replaceAll(k, v));
  return saida.trim();
}

bool leiCasaBusca(Lei lei, String busca) {
  final termo = normalizarBuscaLei(busca);
  if (termo.isEmpty) return true;
  final alvo = normalizarBuscaLei(
      '${lei.nome} ${lei.sigla} ${lei.descricao} ${lei.tags.join(' ')}');
  return termo.split(RegExp(r'\s+')).every(alvo.contains);
}

/// Favoritos de lei e artigo numa verdade so: gaveta com dono,
/// migracao do legado uma vez e exclusao registrada, para a conta
/// seguinte nao herdar e o apagado nao ressuscitar.
class Favoritos {
  static Future<Set<String>> ler() async {
    final excluidos =
        (await lerListaComDono('favoritos_excluidos_v1')).toSet();
    return (await lerListaComDono('favoritos'))
        .toSet()
        .difference(excluidos);
  }

  static Future<Set<String>> alternar(String id) async {
    final atual = await ler();
    atual.contains(id) ? atual.remove(id) : atual.add(id);
    await gravarListaComDono('favoritos', atual.toList());
    await registrarExclusaoFavorito('favoritos_excluidos_v1', id,
        excluido: !atual.contains(id));
    return atual;
  }
}

/// Vade Mecum: antiga tela Leis sem o carrossel de Ferramentas,
/// que ja vive no Inicio. Explorar Catalogo e Areas do Direito
/// continuam aqui, na ordem de sempre.
class TelaVadeMecum extends StatelessWidget {
  const TelaVadeMecum({super.key});
  @override
  Widget build(BuildContext context) => const TelaLeis();
}

/// Etapa 6: Leis convertido de MobileHomeSections do Vacatio real.
/// Com inicio true vira a home principal de Mason: sem Dia a Dia e
/// sem Explorar Catalogo, porque as oito leis ja vivem no Vade
/// Mecum. Hierarquia de uso diario, ordem de Mason em
/// 2026-12-23: Pratique e fixe, Aprenda em audio, Ferramentas,
/// Audiobooks e Para agora. Mergulhe e Fique por
/// dentro fora do Inicio, ja em Ferramentas. Sem
/// inicio e o Vade Mecum, com Dia a Dia e sem repetir Ferramentas
/// porque ela ja esta no Inicio.
class _TelaEmAltaVadeMecum extends StatefulWidget {
  const _TelaEmAltaVadeMecum({required this.itens, required this.leiDoItem});
  final List<ItemDiaADia> itens;
  final Lei Function(ItemDiaADia) leiDoItem;
  @override
  State<_TelaEmAltaVadeMecum> createState() => _TelaEmAltaVadeMecumState();
}

class _TelaEmAltaVadeMecumState extends State<_TelaEmAltaVadeMecum> {
  String _busca = '';
  final _rolagem = ScrollController();
  @override
  void dispose() { _rolagem.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    final termo = _busca.trim().toLowerCase();
    final itens = widget.itens.where((item) {
      if (termo.isEmpty) return true;
      final lei = widget.leiDoItem(item);
      return '${lei.nome} ${item.sigla} ${item.area}'.toLowerCase().contains(termo);
    }).toList();
    return Scaffold(
      key: const Key('vade-em-alta-tela-dedicada'),
      backgroundColor: const Color(0xFF181819),
      appBar: AppBar(
        backgroundColor: const Color(0xFF181819),
        leading: leadingBotaoVoltarEstudos(onPressed: () => Navigator.pop(context)),
        leadingWidth: 64,
        title: const Text('Leis em alta'),
      ),
      floatingActionButton: AnimatedBuilder(
        animation: _rolagem,
        builder: (_, __) => (_rolagem.hasClients && _rolagem.offset > 600)
            ? FloatingActionButton.small(
                onPressed: () => _rolagem.animateTo(0, duration: const Duration(milliseconds: 300), curve: Curves.easeOut),
                child: const Icon(Icons.arrow_upward),
              )
            : const SizedBox.shrink(),
      ),
      body: ListView.builder(
        controller: _rolagem,
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        itemCount: itens.length + 2,
        itemBuilder: (context, indice) {
          if (indice == 0) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: TextField(
                key: const Key('vade-em-alta-busca'),
                onChanged: (v) => setState(() => _busca = v),
                decoration: const InputDecoration(
                  hintText: 'Buscar lei em alta',
                  prefixIcon: Icon(Icons.search),
                ),
              ),
            );
          }
          if (indice == 1) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(itens.isEmpty ? 'Nenhuma lei em alta encontrada nesta busca.' : 'As leis mais acessadas do dia a dia.', style: const TextStyle(color: corMutedTexto, fontSize: 13)),
            );
          }
          final item = itens[indice - 2];
          final lei = widget.leiDoItem(item);
          return Card(
            color: const Color(0xFF2E3036),
            child: ListTile(
              key: Key('vade-em-alta-${item.sigla}'),
              leading: Container(
                width: 52, height: 40, alignment: Alignment.center,
                decoration: BoxDecoration(color: item.cor, borderRadius: BorderRadius.circular(12)),
                child: Text(item.sigla, style: const TextStyle(fontSize: 13)),
              ),
              title: Text(lei.nome, maxLines: 2, overflow: TextOverflow.ellipsis),
              subtitle: Text(item.area),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => TelaLeiAberta(lei: lei))),
            ),
          );
        },
      ),
    );
  }
}

class TelaLeis extends StatelessWidget {
  const TelaLeis({super.key, this.inicio});
  // Nulo no hot reload de instancia antiga vira Vade Mecum, sem
  // derrubar a tela com Null nao sendo bool.
  final bool? inicio;
  bool get ehInicio => inicio == true;

  Lei _leiDiaADia(ItemDiaADia item) => catalogoInicial.firstWhere(
        (l) => l.sigla == item.sigla,
        orElse: () => catalogoInicial.first,
      );

  /// Em Alta do Vade abre tela nova dedicada, regra 543, nunca folha.
  void _mostrarEmAltaVade(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _TelaEmAltaVadeMecum(
          itens: itensDiaADia,
          leiDoItem: _leiDiaADia,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final desktop = MediaQuery.sizeOf(context).width >= 1024;
    final insetTopo = desktop ? 0.0 : MediaQuery.paddingOf(context).top;
    final alturaPainel = desktop ? 225.0 : 250.0 + insetTopo;
    // Secoes do Inicio em duas partes, hierarquia de uso diario
    // de Mason em 2026-12-23: Pratique e Aprenda em audio no
    // topo, Ferramentas entre as partes, Audiobooks e Para
    // agora no restante.
    Widget secoesInicio(String parte) => Padding(
          padding: EdgeInsets.symmetric(
              horizontal: desktop ? 32 : margemSeguranca),
          child: SecoesInicioVacatio(
            parteInicio: parte,
            abrirBiblioteca: (_) => VacatioNav.trocarAba?.call(3),
            abrirAulas: (_) => VacatioNav.trocarAba?.call(2),
            abrirLivro: (c, livro) => mostrarDetalheLivroDeferred(
              c,
              livro,
              abrirPdf: (titulo, url) => Navigator.push(
                  c,
                  MaterialPageRoute(
                      builder: (_) => TelaPdf(titulo: titulo, url: url))),
              abrirPdfLivro: abrirPdfLivroBiblioteca(c),
            ),
          ),
        );
    // Regra 629: desktop, Horus, Desempenho, Professor e Chat
    // Juridico a direita na mesma linha da busca, fundo circular.
    // Celular mantem a fileira abaixo da busca.
    Widget acoesInicio({required bool compacto}) => AcoesInicioVacatio(
          compactoLinhaBusca: compacto,
          onHorus: () => Navigator.push(
              context,
              MaterialPageRoute(
                  settings: const RouteSettings(name: '/horus'),
                  builder: (_) => const TelaHorus())),
          onDesempenho: () => Navigator.push(
              context,
              MaterialPageRoute(
                  settings: const RouteSettings(name: '/estatisticas'),
                  builder: (_) => const TelaEstatisticasPessoaDeferred())),
          onProfessor: () => Navigator.push(
              context,
              RotaProfessorInstantanea(
                builder: (_) => TelaProfessor(
                  onVoltar: () => Navigator.pop(context),
                  onAbrirPremium: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const TelaPlanosVacatio())),
                  leisCatalogo: [
                    for (final lei in catalogoCompleto)
                      LeiProfessor(lei.id, lei.nome, lei.sigla, lei.descricao,
                          lei.tabela, lei.tags),
                  ],
                ),
              )),
          onChatJuridico: () => abrirChatJuridicoDeferred(
            context,
            onAbrirPremium: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const TelaPlanosVacatio())),
          ),
        );
    return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 48),
        children: [
          // Busca encaixada atras do painel vermelho, sem faixa preta
          // entre os dois: o bloco cinza sobe 32 por tras dos cantos
          // arredondados do painel e a juncao fica continua.
          // Regra 689: painel vermelho e busca com fronteira
          // de pintura propria, igual as secoes isoladas da
          // regra 688. Eram os unicos filhos da lista da home
          // sem isolamento, repintando junto com a secao
          // vizinha ao rolar. Visual igual.
          RepaintBoundary(
            key: const Key('inicio-painel-busca-isolado'),
            child: Stack(clipBehavior: Clip.none, children: [
            Padding(
              padding: EdgeInsets.only(
                  top: desktop ? alturaPainel : alturaPainel - 32),
              child: BuscaVacatio(
                // Inicio usa a busca universal de funcoes, leis e
                // artigos. Vade Mecum nao repete a barra do Inicio,
                // ordem de Mason em 2026-12-19: tocar abre a busca
                // de leis com buraco negro, comecando pelo numero do
                // artigo e com os modos Lei e Palavra-chave.
                onTap: () => ehInicio
                    ? abrirBuscaUniversalEstudosDeferred(
                        context,
                        onAbrirFuncao: (id) {
                          // Toda funcao da busca redireciona para a
                          // tela real, ordem de Mason em 2026-12-20.
                          // Antes so aulas-interativas tinha destino
                          // e as outras 15 fechavam a busca sem abrir
                          // nada. Aba do rodape nunca vira copia.
                          void abrir(Widget tela) => Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => tela));
                          switch (id) {
                            case 'vade-mecum':
                              VacatioNav.trocarAba?.call(1);
                            case 'biblioteca':
                              VacatioNav.trocarAba?.call(3);
                            case 'aulas-interativas':
                              VacatioNav.trocarAba?.call(2);
                            case 'resumos':
                              abrir(TelaResumosJuridicos(
                                contagensLegislacao:
                                    contagensCatalogoVade,
                                onAbrirLegislacao: (categoria) =>
                                    abrirCategoriaLegislacaoEstudos(
                                        context, categoria),
                                onVerTodaLegislacao: () =>
                                    abrirCatalogoLegislacaoEstudos(
                                        context),
                              ));
                            case 'mapas-mentais':
                              abrir(const TelaMapasMentaisPrimeDeferred());
                            case 'audioaulas':
                              abrir(const TelaAudioaulasMenuDeferred());
                            case 'videoaulas':
                              abrir(const TelaVideoaulasDeferred());
                            case 'praticar':
                              abrir(const TelaPraticarOpcoesVacatio());
                            case 'dicionario':
                              abrir(const TelaDicionario());
                            case 'documentos':
                              abrir(const TelaDocumentosPrime());
                            case 'horus':
                              abrir(const TelaHorus());
                            case 'chat-juridico':
                              abrirChatJuridicoDeferred(
                                context,
                                onAbrirPremium: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                        builder: (_) =>
                                            const TelaPlanosVacatio())),
                              );
                            case 'noticias':
                              abrir(const TelaFeed());
                            case 'boletins':
                              abrir(const TelaBoletins());
                            case 'boletins-noticias':
                              abrir(const TelaBoletins(
                                  tipoInicial: 'noticias'));
                            case 'boletins-concursos':
                              abrir(const TelaBoletins(
                                  tipoInicial: 'concursos'));
                            case 'radar-juridico':
                              abrir(const TelaRadar360());
                            case 'blog':
                              abrir(const TelaBlogDeferred());
                            case 'offline':
                              abrir(const TelaOfflineVacatioDeferred());
                            case 'locais-juridicos':
                              abrir(const TelaLugaresPertoEstudos());
                          }
                        },
                      )
                    : abrirBuscaLeisVacatioDeferred(context),
                titulo: ehInicio
                    ? 'Tudo do Direito, em segundos'
                    : 'Busque a lei pelo número',
                placeholder: ehInicio
                    ? 'Digite lei, artigo ou tema...'
                    : 'Número do artigo, lei ou palavra-chave...',
                subtitulo: ehInicio
                    ? 'Busque rapidamente por número do artigo, sigla do código ou palavra-chave'
                    : 'Buraco negro: número, sigla da lei ou palavra-chave em todas as leis',
                corDestaque: ehInicio ? corPrincipal : corVadeMecum,
                acoesLinhaDesktop: ehInicio && desktop
                    ? acoesInicio(compacto: true)
                    : null,
              ),
            ),
            // Menu lateral principal fica na capa do Inicio. Vade
            // Mecum nao repete o botao, mantem notificacoes e acoes.
            PainelArea(
                titulo: ehInicio ? 'Início' : 'Vade Mecum',
                icone:
                    ehInicio ? Icons.home_outlined : Icons.balance_outlined,
                mostrarMenu: ehInicio,
                mostrarAcoesPainel: !ehInicio),
            ]),
          ),
          if (ehInicio && !desktop) ...[
            const SizedBox(height: 8),
            RepaintBoundary(
              key: const Key('inicio-acoes-isoladas'),
              child: Padding(
                padding: EdgeInsets.symmetric(
                    horizontal: desktop ? 32 : margemSeguranca),
                child: acoesInicio(compacto: false),
              ),
            ),
          ],
          // Fileira de funcoes do Vade abaixo da busca, ordem de
          // Mason em 2026-12-19 igual ao desenho das Aulas:
          // Favoritos e Recentes reais da conta, Em Alta com as
          // leis mais acessadas e Radar com as movimentacoes
          // legislativas do dia. No painel fica so o sino.
          if (!ehInicio) ...[
            const SizedBox(height: 8),
            Padding(
              padding: EdgeInsets.symmetric(
                  horizontal: desktop ? 32 : margemSeguranca),
              child: AcoesVadeMecumVacatio(
                onFavoritos: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const TelaItensContaVacatio(
                            tipo: TipoItemMeuEspaco.favorito))),
                onEmAlta: () => _mostrarEmAltaVade(context),
                onRecentes: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const TelaItensContaVacatio(
                            tipo: TipoItemMeuEspaco.recente))),
                // Radar do Vade abre os Radares, com tramitacao e
                // Resenha Diaria do DOU dentro, ordem de Mason em
                // 2026-12-19.
                onRadar: () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const TelaRadares())),
              ),
            ),
          ],
          const SizedBox(height: 24),
          // Dia a Dia, as oito leis, fica so no Vade Mecum. No Inicio
          // ele repetia o Vade e Mason mandou tirar em 2026-12-18,
          // com Ferramentas subindo para o topo, logo depois da
          // busca. Margem igual ao Vacatio real: celular px-4,
          // desktop px-8. O titulo soma px-1 dentro da secao, entao
          // Dia a Dia e Explorar Catalogo alinham titulo e conteudo.
          if (!ehInicio)
            Padding(
              padding: EdgeInsets.symmetric(
                  horizontal: desktop ? 32 : margemSeguranca),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    GradeDiaADia(
                      onItem: (item) => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) =>
                                  TelaLeiAberta(lei: _leiDiaADia(item)))),
                    ),
                    const SizedBox(height: 24),
                    const Divider(color: Color(0x1AFFFFFF), height: 1),
                    const SizedBox(height: 24),
                    ExplorarCatalogoVacatio(
                      contagens: contagensCatalogoVade,
                      onVerTodos: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const TelaCatalogoCompleto())),
                      onItem: (item) => item.nome == 'Súmulas'
                          ? abrirSumulasFolhaEstudosDeferred(context)
                          : Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => TelaCategoriaLeis(
                                      categoria: item.nome))),
                    ),
                  ]),
            ),
          // Hierarquia de uso diario, ordem de Mason em
          // 2026-12-23: Pratique e Aprenda em audio, Ferramentas,
          // Audiobooks, depois Para agora. Ferramentas sem
          // padding lateral no celular: carrossel encosta nas
          // bordas esquerda e direita, card cortado nas duas,
          // infinito sem margem esquerda, ordem de Mason em
          // 2026-12-23. Titulo recua dentro da secao.
          if (ehInicio) ...[
            // Regra 688: cada secao do topo e filho proprio da
            // lista da home, com o mesmo respiro de 34 de
            // antes, em vez de um bloco unico gigante montando
            // e descartando Pratique, Aprenda, Licoes e
            // Resumos juntos ao rolar. Visual igual.
            secoesInicio('pratique'),
            const SizedBox(height: 34),
            secoesInicio('aprenda'),
            const SizedBox(height: 34),
            secoesInicio('licoes-resumos'),
            const SizedBox(height: 24),
            const Divider(
                color: Color(0x1AFFFFFF),
                height: 1,
                indent: margemSeguranca,
                endIndent: margemSeguranca),
            const SizedBox(height: 24),
            // Regra 677, ordem de Wesley em 2026-12-30: o
            // carrossel de Ferramentas volta ao Inicio como era
            // antes da regra 665, entre Aprenda em audio e
            // Audiobooks, no celular e no desktop. Menu desktop,
            // buscas e tutoriais seguem sem Ferramentas pela
            // regra 665, so o carrossel do Inicio voltou.
            Padding(
              padding: EdgeInsets.only(
                  left: desktop ? 32 - 3.8 : 0,
                  right: desktop ? 32 : 0),
              child: const FerramentasVacatio(),
            ),
            const SizedBox(height: 34),
            secoesInicio('restante'),
          ],
          // Areas do Direito fica so no Vade Mecum, onde vivem as
          // leis. No Inicio ela repetia o Vade e Mason mandou tirar.
          if (!ehInicio)
            Padding(
              padding: EdgeInsets.symmetric(
                  horizontal: desktop ? 32 : margemSeguranca),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 24),
                    const Divider(color: Color(0x1AFFFFFF), height: 1),
                    const SizedBox(height: 24),
                    const AreasDireitoVacatio(),
                  ]),
            ),
        ],
      );
  }
}

/// FerramentasHomeCarousel convertido em ferramentas_carrossel.dart,
/// carrossel infinito com elemento flutuando e borda direita livre.
class FerramentasVacatio extends StatelessWidget {
  const FerramentasVacatio({super.key});
  @override
  Widget build(BuildContext context) => FerramentasCarrosselVacatio(
        onAbrir: (label) {
          void abrir(Widget tela) => Navigator.push(
              context, MaterialPageRoute(builder: (_) => tela));
          switch (label) {
            case 'Dicionário':
              abrir(const TelaDicionario());
            case 'Documentos':
              abrir(const TelaDocumentosPrime());
            case 'Notícias':
              abrir(const TelaFeed());
            case 'Boletins':
              abrir(const TelaBoletins());
            case 'Radar Jurídico':
              abrir(const TelaRadar360());
            case 'Blog':
              abrir(const TelaBlogDeferred());
            case 'Temática':
              abrir(const TelaFilmesJuridicosDeferred());
            case 'Locais Jurídicos':
              abrir(const TelaLugaresPertoEstudos());
            case 'Chat Jurídico':
              abrirChatJuridicoDeferred(
                context,
                onAbrirPremium: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const TelaPlanosVacatio())),
              );
            case 'Desktop':
              Navigator.push(
                  context,
                  MaterialPageRoute(
                      settings: const RouteSettings(name: '/desktop'),
                      builder: (_) => const TelaDesktopPromoVacatio()));
          }
        },
      );
}

class AreasDireitoVacatio extends StatelessWidget {
  const AreasDireitoVacatio({super.key});
  // HomeAreasDireitoSection do Vacatio real: mesma ordem, cor,
  // icone proprio de cada area e descricao embaixo do nome.
  static const areas = <(String, Color, String, String, IconData)>[
    ('Penal', Color(0xFFEF4444), 'penal crime', 'Crimes e execução penal', Icons.shield_outlined),
    ('Civil', Color(0xFF3B82F6), 'civil contrato família', 'Pessoas, contratos e família', Icons.home_outlined),
    ('Tributário', Color(0xFF10B981), 'tributário imposto', 'Tributos e finanças públicas', Icons.monetization_on_outlined),
    ('Constitucional', Color(0xFFFACC15), 'constituição direitos fundamentais', 'Normas e direitos fundamentais', Icons.account_balance_outlined),
    ('Processual Civil', Color(0xFFF59E0B), 'processual civil processo', 'Prazos, recursos e ritos cíveis', Icons.description_outlined),
    ('Processual Penal', Color(0xFFF97316), 'processual penal inquérito', 'Investigação, ritos e recursos', Icons.verified_user_outlined),
    ('Trabalho', Color(0xFF8B5CF6), 'trabalho emprego', 'Relações de emprego e direitos', Icons.work_outline),
    ('Empresarial', Color(0xFFA855F7), 'empresa comercial falência', 'Sociedades e direito empresarial', Icons.storefront_outlined),
    ('Administrativo', Color(0xFF06B6D4), 'servidor licitação improbidade', 'Servidores e gestão pública', Icons.business_outlined),
    ('Eleitoral', Color(0xFF6366F1), 'eleitoral eleição', 'Partidos e processo eleitoral', Icons.how_to_vote_outlined),
    ('Previdenciário', Color(0xFF14B8A6), 'previdência aposentadoria benefício', 'Benefícios e seguridade social', Icons.favorite_border),
    ('Ambiental', Color(0xFF16A34A), 'ambiental meio ambiente floresta', 'Meio ambiente e sustentabilidade', Icons.park_outlined),
    ('Consumidor', Color(0xFFEC4899), 'consumidor', 'Direitos e relações de consumo', Icons.shopping_cart_outlined),
    ('Criança, Idoso e PCD', Color(0xFFF43F5E), 'criança adolescente idoso deficiência', 'Proteção integral e inclusão', Icons.child_care_outlined),
    ('Militar', Color(0xFF64748B), 'militar', 'Direito e processo penal militar', Icons.military_tech_outlined),
    ('Internacional', Color(0xFF0891B2), 'migração refugiado estrangeiro', 'Tratados e migração', Icons.public_outlined),
  ];

  void _abrir(BuildContext context, (String, Color, String, String, IconData) area) {
    final termos = area.$3.split(' ');
    final leis = catalogoInicial.where((l) {
      final texto =
          normalizarBuscaLei('${l.nome} ${l.sigla} ${l.tags.join(' ')}');
      return termos.any((t) => texto.contains(normalizarBuscaLei(t)));
    }).toList();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF2E3036),
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
      builder: (context) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: .82,
        maxChildSize: .96,
        builder: (context, controller) => ListView(
          controller: controller,
          padding: const EdgeInsets.fromLTRB(
              margemSeguranca, 16, margemSeguranca, 24),
          children: [
            Center(
              child: Container(
                width: 44,
                height: 5,
                decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: .35),
                    borderRadius: BorderRadius.circular(999)),
              ),
            ),
            const SizedBox(height: 16),
            // Cabecalho igual ao real HomeAreasDireitoSection: icone
            // da area, nome e contagem a esquerda, botao fechar
            // circular 40 white/10 com X 20 a direita, visivel e
            // apertavel. Antes so tinha a alca de arrastar, sem
            // fechar, ordem de Mason em 2026-12-17. Arrastar e tocar
            // fora continuam fechando.
            Row(children: [
              Icon(area.$5, color: area.$2, size: 24),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(area.$1,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontFamily: 'PlusJakartaSans',
                              fontSize: 24,
                              fontWeight: FontWeight.w800)),
                      Text('${leis.length} leis nesta área',
                          style: const TextStyle(color: corMutedTexto)),
                    ]),
              ),
              const SizedBox(width: 12),
              Semantics(
                button: true,
                label: 'Fechar área',
                child: GestureDetector(
                  key: const Key('fechar-area-direito'),
                  behavior: HitTestBehavior.opaque,
                  onTap: () => Navigator.of(context).pop(),
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: .10)),
                    child: Icon(Icons.close,
                        size: 20,
                        color: Colors.white.withValues(alpha: .85)),
                  ),
                ),
              ),
            ]),
            const SizedBox(height: 16),
            for (final lei in leis) ...[
              CardLeiVacatio(lei: lei),
              const SizedBox(height: 10),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Site desktop: grade lg 2 colunas, xl 3, cartao grafite min 70px.
    final larguraTela = MediaQuery.sizeOf(context).width;
    if (larguraTela >= 1024) {
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const TituloSecaoVacatio('Áreas do Direito',
            corRisquinho: corVadeMecum),
        const SizedBox(height: 14),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: larguraTela >= 1280 ? 3 : 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            mainAxisExtent: 70,
          ),
          itemCount: areas.length,
          itemBuilder: (context, i) {
            final area = areas[i];
            return InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => _abrir(context, area),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: corFundoBotaoCatalogoAreaVacatio,
                  borderRadius: BorderRadius.circular(16),
                  border:
                      Border.all(color: corBordaBotaoCatalogoAreaVacatio),
                ),
                child: Row(children: [
                  Icon(area.$5, color: area.$2, size: 24),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(area.$1,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontFamily: 'PlusJakartaSans',
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w400,
                                  color: Colors.white)),
                          const SizedBox(height: 2),
                          Text(area.$4,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                  fontFamily: 'Barlow',
                                  fontSize: 12,
                                  color: Colors.white.withValues(alpha: .5))),
                        ]),
                  ),
                  Icon(Icons.chevron_right,
                      size: 16, color: Colors.white.withValues(alpha: .35)),
                ]),
              ),
            );
          },
          ),
        ),
      ]);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const TituloSecaoVacatio('Áreas do Direito',
            corRisquinho: corVadeMecum),
        const SizedBox(height: 14),
        // Real mobile: lista unica agrupada, px-1 da secao sobre
        // px-4 da pagina, margem total 20, bloco no cinza claro do
        // token unico, mesma cor dos botoes do Explorar Catalogo,
        // ordem de Mason em 2026-12-19, raio 16, borda e divisorias
        // na borda do token, linha min 64, px 16 py 14.
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Container(
            decoration: BoxDecoration(
              color: corFundoBotaoCatalogoAreaVacatio,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: corBordaBotaoCatalogoAreaVacatio),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Material(
                color: corFundoBotaoCatalogoAreaVacatio,
                child: Column(children: [
                  for (var i = 0; i < areas.length; i++) ...[
                    if (i > 0)
                      const Divider(
                          height: 1,
                          thickness: 1,
                          color: corBordaBotaoCatalogoAreaVacatio),
                    InkWell(
                      onTap: () => _abrir(context, areas[i]),
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 64),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 14),
                        child: Row(children: [
                          Icon(areas[i].$5, color: areas[i].$2, size: 24),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(areas[i].$1,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                          fontFamily: 'PlusJakartaSans',
                                          fontSize: 15,
                                          fontWeight: FontWeight.w400,
                                          color: Colors.white)),
                                  Text(areas[i].$4,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                          fontFamily: 'Barlow',
                                          fontSize: 12,
                                          color: Colors.white
                                              .withValues(alpha: .55))),
                                ]),
                          ),
                          const SizedBox(width: 12),
                          Icon(Icons.chevron_right,
                              size: 16,
                              color: Colors.white.withValues(alpha: .40)),
                        ]),
                      ),
                    ),
                  ],
                ]),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class CardLeiVacatio extends StatelessWidget {
  const CardLeiVacatio({super.key, required this.lei});
  final Lei lei;

  static const altura = 86.0;

  @override
  Widget build(BuildContext context) {
    final descricao = descricaoNumeroAnoLei(lei);
    final ehCodigo = lei.tipo == 'codigo';
    return Semantics(
      button: true,
      label: '${lei.nome}, $descricao',
      child: Card(
        key: Key('catalogo-lei-${lei.id}'),
        margin: EdgeInsets.zero,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => Navigator.push(context,
              MaterialPageRoute(builder: (_) => TelaLeiAberta(lei: lei))),
          child: SizedBox(
            height: altura,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [lei.cor, shadeVacatio(lei.cor, -.45)],
                    ),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  alignment: Alignment.center,
                  child: ehCodigo
                      ? FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Padding(
                            padding:
                                const EdgeInsets.symmetric(horizontal: 4),
                            child: Text(lei.sigla,
                                key: Key('catalogo-lei-sigla-${lei.id}'),
                                maxLines: 1,
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w400,
                                    fontSize: 13)),
                          ),
                        )
                      : Icon(iconeLeiBusca(lei),
                          key: Key('catalogo-lei-icone-${lei.id}'),
                          size: 27,
                          color: Colors.white),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(lei.nome,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 15,
                              height: 1.15,
                              fontWeight: FontWeight.w400)),
                      const SizedBox(height: 4),
                      Text(
                          descricao,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 12.5, color: corMutedTexto)),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(Icons.chevron_right, color: corMutedTexto),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

/// Categoria do Explorar Catalogo com a regra real: cada lei cai em
/// exatamente uma categoria, busca na categoria com mais de 8 leis e

/// Lei aberta convertida de CategoriaLegislacao: capa na cor da lei,
/// busca em faixa clara, artigos em card, favorito e salvar offline.
/// Busca dentro da lei aberta igual ao LocalSearchOverlay real:
/// diferente da busca geral, nao tem aba Lei porque a lei ja esta
/// aberta. Abas Numero e Palavra-chave, buraco negro com visor,

const rotasAlunoVacatio = <String>[
  '/',
  '/feed',
  '/vade-mecum',
  '/legislacao/codigos',
  '/legislacao/estatutos',
  '/legislacao/:tipo/:leiSlug',
  '/legislacao/:tipo/:leiSlug/:artigoNumero',
  '/biblioteca',
  '/biblioteca/:colecaoId',
  '/pilulas',
  '/ferramentas',
  '/estudos',
  '/me-explique',
  '/chat-juridico',
  '/tutoriais',
  '/blog',
  '/boletins',
  '/boletins-noticias',
  '/boletins-concursos',
  '/radar',
  '/radar-legislativo',
  '/radar-360',
  '/radares',
  '/radar/deputados',
  '/radar/votacoes',
  '/radar/rankings',
  '/radar/proposicoes',
  '/radar/deputado/:id',
  '/radar/pl/:id',
  '/jurisprudencia',
  '/jurisprudencia/:slugLei/:numeroArtigo',
  '/jurisprudencia/prontas/:tribunal',
  '/jurisprudencia/prontas/:tribunal/:slug',
  '/jurisprudencia/teses-stj',
  '/jurisprudencia/teses-stf',
  '/praticar',
  '/praticar/area/:areaSlug',
  '/praticar/:leiSlug',
  '/praticar/:leiSlug/sessao',
  '/estudos/flashcards',
  '/estudos/questoes',
  '/apresentacao/:id',
  '/normas/:slug',
  '/ajustes/horus',
  '/resumos-juridicos',
  '/mapas-mentais',
  '/audioaulas-menu',
  '/audioaulas',
  '/aulas',
  '/favoritos',
  '/anotacoes',
  '/filmes-juridicos',
  '/tematica-juridica',
  '/novidades',
  '/noticias',
  '/modo-offline',
  '/newsletter',
  '/compartilhado',
  '/perfil',
  '/assinatura',
  '/planos/ativos',
  '/suporte',
  '/sobre',
  '/configuracoes',
  '/pessoal/avisos',
  '/pessoal/grifos',
  '/pessoal/artigos',
  '/pessoal/favoritos',
  '/pessoal/leis',
  '/pessoal/anotacoes',
  '/pessoal/livros',
  '/pessoal/filmes',
  '/pessoal/jurisprudencias',
  '/pessoal/tematicas',
  '/ajustes/lembretes',
  '/meus-lembretes',
  '/grafo-artigos',
  '/explicacao-lei',
  '/lembretes/preferencias',
  '/termos',
  '/privacidade',
];
