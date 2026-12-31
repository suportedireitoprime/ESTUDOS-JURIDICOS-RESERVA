// Servicos Google do Estudos Juridicos.
//
// Avaliacao apos a quarta entrada, sem recompensa; atualizacao
// obrigatoria por Remote Config e Play; push em primeiro plano;
// Analytics, Crashlytics e Remote Config; backup no Drive;
// compartilhamento e acessibilidade. As telas de Lugares e de
// leitura por foto ficam em arquivos proprios. Nenhum segredo aqui:
// chaves publicas de cliente entram por --dart-define na build e
// google-services.json / GoogleService-Info.plist no pacote.
import 'conta_servicos.dart' show LembreteService;
import 'registro_erros.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:ui' as ui;

import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;
import 'package:in_app_review_pro/in_app_review_pro.dart';
import 'package:in_app_update/in_app_update.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import 'auth_config.dart';
import 'fase2_conta_local.dart';
import 'inicializacao.dart';

const fundoGoogleEstudos = Color(0xFF181819);
const cardGoogleEstudos = Color(0xFF2E3036);
const bordaGoogleEstudos = Color(0xFF444852);
const mutedGoogleEstudos = Color(0xFF9E9E9E);
const vermelhoGoogleEstudos = Color(0xFFE61942);

/// Chave publica do Maps/Places. Sem ela, Lugares usa a busca do
/// Google Maps pelo navegador e nao inventa resultado perto.
const googleMapsApiKey = String.fromEnvironment('GOOGLE_MAPS_API_KEY');

/// Link publico do aplicativo, usado em compartilhamento e App Links.
const urlPublicaEstudos = 'https://direitoprime.com.br';

/// Pacote oficial do Estudos na Google Play, o mesmo do aplicativo
/// antigo que a versao nova atualiza.
const pacotePlayEstudos =
    'br.com.app.gpu2675756.gpu0e7509bfb7bde52aef412888bb17a456';

/// Pagina do aplicativo na loja Android. E o destino do Avaliar o
/// app no menu, no Android, no site e em qualquer tela.
const urlLojaAndroidEstudos =
    'https://play.google.com/store/apps/details?id=$pacotePlayEstudos';

/// Link direto para o aplicativo da Play abrir a ficha, sem passar
/// pelo navegador, quando o aparelho e Android.
const urlLojaAndroidDiretaEstudos = 'market://details?id=$pacotePlayEstudos';

/// Comparacao numerica de versao, 1.40.0 maior que 1.9.9.
int compararVersaoGoogle(String a, String b) {
  List<int> partes(String v) => v
      .split('+')
      .first
      .split('.')
      .map((p) => int.tryParse(p.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0)
      .toList();
  final pa = partes(a);
  final pb = partes(b);
  for (var i = 0; i < 3; i++) {
    final x = i < pa.length ? pa[i] : 0;
    final y = i < pb.length ? pb[i] : 0;
    if (x != y) return x.compareTo(y);
  }
  return 0;
}

/// Deve pedir avaliacao nesta entrada? Regra de Mason: a partir da
/// quarta entrada, uma vez por versao, sem recompensa nenhuma.
bool devePedirAvaliacaoGoogle({
  required int entradas,
  required String versaoAtual,
  required String? versaoJaPedida,
}) =>
    entradas >= 4 && versaoJaPedida != versaoAtual;

/// Estado remoto lido do Remote Config, com padrao seguro local.
class ConfigGoogleEstudos {
  const ConfigGoogleEstudos({
    this.versaoMinima = '0.0.0',
    this.versaoMaisNova = '0.0.0',
    this.atualizacaoObrigatoria = true,
    this.manutencao = false,
    this.mensagemManutencao = '',
    this.funcoes = const {},
    this.modeloFirebaseAiProfessor = '',
    this.limiteFirebaseAiProfessorDia = 5,
  });

  final String versaoMinima;
  final String versaoMaisNova;
  final bool atualizacaoObrigatoria;
  final bool manutencao;
  final String mensagemManutencao;
  final Map<String, bool> funcoes;

  /// Modelo vigente do Firebase AI Logic para os cards do Professor.
  /// Vazio por padrao: sem modelo definido no Remote Config, nenhuma
  /// chamada acontece e nenhuma quota e gasta.
  final String modeloFirebaseAiProfessor;

  /// Teto local diario de chamadas Firebase AI neste aparelho.
  final int limiteFirebaseAiProfessorDia;

  bool funcaoAtiva(String nome) {
    // Firebase AI gasta quota ou custo, entao o padrao e desligado.
    // As demais funcoes seguem liberadas no padrao local.
    if (nome == 'firebase_ai_professor') return funcoes[nome] ?? false;
    return funcoes[nome] ?? true;
  }

  bool bloqueiaVersao(String atual) =>
      compararVersaoGoogle(atual, versaoMinima) < 0 ||
      (atualizacaoObrigatoria &&
          compararVersaoGoogle(atual, versaoMaisNova) < 0);
}

const funcoesRemotasGoogle = <String>[
  'videoaulas',
  'audioaulas',
  'professor',
  'horus',
  'questoes',
  'flashcards',
  'resumos',
  'mapas_mentais',
  'lugares_perto',
  'ler_foto',
  'backup_drive',
  'push',
  'firebase_ai_professor',
];

/// Servico central. Toda chamada externa e protegida: sem Firebase
/// configurado nesta build, o aplicativo segue com o padrao local e
/// o admin mostra o estado honesto, sem fingir conectado.
class ServicosGoogleEstudos {
  ServicosGoogleEstudos._();

  static final config = ValueNotifier<ConfigGoogleEstudos>(
      const ConfigGoogleEstudos());
  static final fonteEscala = ValueNotifier<double>(1);
  static final reduzirMovimento = ValueNotifier<bool>(false);
  static final textoNegrito = ValueNotifier<bool>(false);

  static bool _iniciado = false;
  static bool firebasePronto = false;
  static String estadoFirebase = 'Ainda nao conferido';
  static String estadoPush = 'Ainda nao conferido';
  static GlobalKey<NavigatorState>? _navegador;
  static final _notificacoes = FlutterLocalNotificationsPlugin();
  static StreamSubscription<RemoteMessage>? _pushFrente;
  static bool _ouvindoRemoteConfig = false;

  static void _aplicarRemoteConfig(FirebaseRemoteConfig remoto) {
    config.value = ConfigGoogleEstudos(
      versaoMinima: remoto.getString('versao_minima'),
      versaoMaisNova: remoto.getString('versao_mais_nova'),
      atualizacaoObrigatoria: remoto.getBool('atualizacao_obrigatoria'),
      manutencao: remoto.getBool('manutencao'),
      mensagemManutencao: remoto.getString('mensagem_manutencao'),
      funcoes: {
        for (final f in funcoesRemotasGoogle) f: remoto.getBool('funcao_$f'),
      },
      modeloFirebaseAiProfessor:
          remoto.getString('firebase_ai_modelo_professor'),
      limiteFirebaseAiProfessorDia:
          remoto.getInt('firebase_ai_limite_dia_professor'),
    );
  }

  static bool funcaoAtiva(String nome) => config.value.funcaoAtiva(nome);

  static Future<void>? _iniciando;

  /// Chamadas juntas, do main e do portao global, dividem a mesma
  /// inicializacao: duas disputando Firebase.initializeApp faziam
  /// a segunda cair em aplicativo duplicado e desligar o servico.
  static Future<void> iniciar({
    GlobalKey<NavigatorState>? navegador,
  }) {
    _navegador = navegador ?? _navegador;
    return _iniciando ??= _iniciarUmaVez();
  }

  static Future<void> _iniciarUmaVez() async {
    final prefs = await SharedPreferences.getInstance();
    fonteEscala.value =
        (prefs.getDouble('acessibilidade_fonte_escala') ?? 1)
            .clamp(.9, 1.3)
            .toDouble();
    reduzirMovimento.value =
        prefs.getBool('acessibilidade_reduzir_movimento') ?? false;
    textoNegrito.value = prefs.getBool('acessibilidade_negrito') ?? false;
    if (_iniciado) return;
    _iniciado = true;
    if (kIsWeb) {
      // Sem firebase_options web nesta build: nao buscar SDK no
      // gstatic em toda tela. Login Google web segue pelo OAuth
      // do Supabase, push e Crashlytics ficam no aparelho.
      firebasePronto = false;
      estadoFirebase = 'Firebase fica no Android e no iOS nesta build';
      estadoPush = 'Push do aparelho fica para Android e iOS';
      return;
    }
    try {
      if (Firebase.apps.isEmpty) await Firebase.initializeApp();
      firebasePronto = true;
      estadoFirebase = 'Firebase conectado nesta build';
    } catch (_) {
      firebasePronto = false;
      estadoFirebase =
          'Falta google-services.json no Android ou GoogleService-Info.plist no iOS';
      return;
    }
    await Future.wait([
      _iniciarAnalyticsCrashlytics(),
      _iniciarRemoteConfig(),
      _iniciarPushFrente(),
    ]);
  }

  static Future<void> _iniciarAnalyticsCrashlytics() async {
    try {
      await FirebaseAnalytics.instance
          .setAnalyticsCollectionEnabled(!kDebugMode);
      await FirebaseAnalytics.instance.logAppOpen();
    } catch (erro, stack) { registrarErroEstudos(erro, stack, 'google_servicos'); }
    if (kIsWeb) return;
    try {
      await FirebaseCrashlytics.instance
          .setCrashlyticsCollectionEnabled(!kDebugMode);
      final anteriorFlutter = FlutterError.onError;
      FlutterError.onError = (detalhes) {
        anteriorFlutter?.call(detalhes);
        unawaited(FirebaseCrashlytics.instance.recordFlutterFatalError(detalhes));
      };
      final anteriorPlataforma = ui.PlatformDispatcher.instance.onError;
      ui.PlatformDispatcher.instance.onError = (erro, pilha) {
        unawaited(FirebaseCrashlytics.instance.recordError(erro, pilha,
            fatal: true));
        return anteriorPlataforma?.call(erro, pilha) ?? true;
      };
    } catch (erro, stack) { registrarErroEstudos(erro, stack, 'google_servicos'); }
  }

  static Future<void> registrarEvento(String nome,
      [Map<String, Object>? parametros]) async {
    if (!firebasePronto) return;
    try {
      await FirebaseAnalytics.instance
          .logEvent(name: nome, parameters: parametros);
    } catch (erro, stack) { registrarErroEstudos(erro, stack, 'google_servicos'); }
  }

  static Future<void> registrarErroNaoFatal(Object erro,
      [StackTrace? pilha]) async {
    if (!firebasePronto || kIsWeb) return;
    try {
      await FirebaseCrashlytics.instance
          .recordError(erro, pilha, fatal: false);
    } catch (erro, stack) { registrarErroEstudos(erro, stack, 'google_servicos'); }
  }

  static Future<void> _iniciarRemoteConfig() async {
    try {
      final remoto = FirebaseRemoteConfig.instance;
      await remoto.setConfigSettings(RemoteConfigSettings(
        fetchTimeout: const Duration(seconds: 8),
        minimumFetchInterval:
            kDebugMode ? Duration.zero : const Duration(hours: 1),
      ));
      await remoto.setDefaults({
        'versao_minima': '0.0.0',
        'versao_mais_nova': '0.0.0',
        'atualizacao_obrigatoria': true,
        'manutencao': false,
        'mensagem_manutencao': '',
        for (final f in funcoesRemotasGoogle)
          'funcao_$f': f != 'firebase_ai_professor',
        'firebase_ai_modelo_professor': '',
        'firebase_ai_limite_dia_professor': 5,
      });
      await remoto.fetchAndActivate().timeout(const Duration(seconds: 10));
      _aplicarRemoteConfig(remoto);
      if (!_ouvindoRemoteConfig) {
        _ouvindoRemoteConfig = true;
        remoto.onConfigUpdated.listen((_) async {
          await remoto.activate();
          _aplicarRemoteConfig(remoto);
        });
      }
    } catch (_) {
      // Sem Remote Config, padrao local libera tudo e nao bloqueia.
    }
  }

  static Future<void> recarregarRemoteConfig() => _iniciarRemoteConfig();

  /// Push responsivo em primeiro plano: titulo, texto longo expansivel
  /// e toque abrindo o caminho interno do payload. O toque com o
  /// aplicativo fechado continua no DeepLinkBootstrap existente.
  static Future<void> _iniciarPushFrente() async {
    if (kIsWeb) {
      estadoPush = 'Push do aparelho fica para Android e iOS';
      return;
    }
    try {
      // Canais na abertura e navegacao do toque registradas no
      // servico unico, preparo de 2026-12-24: inicializacao do
      // lembrete depois desta nao apaga mais o toque do push.
      LembreteService.registrarAoTocarCaminho((caminho) {
        _navegador?.currentState?.pushNamed(caminho);
      });
      await LembreteService.garantirCanais();
      await _notificacoes.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@drawable/ic_notificacao_balanca'),
          // Sem pedir permissao na abertura, regra 481: no
          // iOS o padrao do plugin pede ao inicializar. O
          // pedido fica no contexto, cadastro, conta ou play.
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
        ),
        onDidReceiveNotificationResponse:
            LembreteService.tratarRespostaNotificacao,
      );
      // Nao pede permissao na abertura: o passo de notificacoes do
      // cadastro e a tela Conta ja pedem no momento certo.
      final permissao =
          await FirebaseMessaging.instance.getNotificationSettings();
      estadoPush = switch (permissao.authorizationStatus) {
        AuthorizationStatus.authorized => 'Push autorizado neste aparelho',
        AuthorizationStatus.provisional =>
          'Push provisório autorizado neste aparelho',
        AuthorizationStatus.denied => 'Permissão de notificação negada',
        AuthorizationStatus.deniedPermanently =>
          'Push bloqueado nas configurações do aparelho',
        AuthorizationStatus.notDetermined =>
          'Permissão de notificação ainda não decidida',
      };
      await FirebaseMessaging.instance
          .setForegroundNotificationPresentationOptions(
              alert: false, badge: true, sound: false);
      await _pushFrente?.cancel();
      _pushFrente = FirebaseMessaging.onMessage.listen((mensagem) async {
        if (!funcaoAtiva('push')) return;
        final notificacao = mensagem.notification;
        final titulo = notificacao?.title ?? mensagem.data['title'] ?? '';
        final corpo = notificacao?.body ?? mensagem.data['body'] ?? '';
        if (titulo.toString().isEmpty && corpo.toString().isEmpty) return;
        final caminho =
            (mensagem.data['deep_link'] ?? mensagem.data['url'] ?? '')
                .toString();
        // Regra 536: capa grande tambem com o aplicativo aberto.
        // A imagem vem do payload, primeira cena do boletim, e
        // falha de rede volta para o texto longo, nunca segura
        // a notificacao.
        final imagemUrl = (mensagem.data['image'] ??
                notificacao?.android?.imageUrl ??
                notificacao?.apple?.imageUrl ??
                '')
            .toString();
        StyleInformation estilo =
            BigTextStyleInformation(corpo.toString());
        if (imagemUrl.startsWith('http')) {
          try {
            final resposta = await http
                .get(Uri.parse(imagemUrl))
                .timeout(const Duration(seconds: 6));
            if (resposta.statusCode == 200 &&
                resposta.bodyBytes.isNotEmpty) {
              estilo = BigPictureStyleInformation(
                ByteArrayAndroidBitmap(resposta.bodyBytes),
                contentTitle: titulo.toString(),
                summaryText: corpo.toString(),
              );
            }
          } catch (_) {
            // Sem capa baixada, texto longo segue valendo.
          }
        }
        await _notificacoes.show(
          id: mensagem.hashCode & 0x7fffffff,
          title: titulo.toString(),
          body: corpo.toString(),
          payload: caminho.startsWith('/') ? caminho : null,
          notificationDetails: NotificationDetails(
            android: AndroidNotificationDetails(
              // Canal por tipo, regra 539: a pessoa silencia
              // noticia sem silenciar boletim e suporte.
              switch ((mensagem.data['content_type'] ??
                      mensagem.data['tipo'] ??
                      '')
                  .toString()) {
                'boletim' || 'boletins' => 'boletins_estudos',
                'noticia' || 'noticias' => 'noticias_estudos',
                'suporte' => 'suporte_estudos',
                'lembrete' || 'estudo' => 'lembrete_estudo',
                _ => 'estudos_juridicos_push',
              },
              'Estudos Jurídicos',
              channelDescription: 'Boletins, lembretes e novidades',
              importance: Importance.high,
              priority: Priority.high,
              styleInformation: estilo,
            ),
            iOS: const DarwinNotificationDetails(
                presentAlert: true, presentBadge: true, presentSound: true),
          ),
        );
      });
    } catch (_) {
      estadoPush = 'Push aguardando configuração do Firebase nesta build';
    }
  }

  static Future<String> versaoAtual() async {
    try {
      final info = await PackageInfo.fromPlatform();
      return info.version;
    } catch (_) {
      return '0.0.0';
    }
  }

  /// Atualizacao imediata da Play quando disponivel. Fora da Play,
  /// abre a loja ou recarrega a versao web.
  static Future<bool> atualizarAgora() async {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      try {
        final info = await InAppUpdate.checkForUpdate();
        if (info.updateAvailability == UpdateAvailability.updateAvailable &&
            info.immediateUpdateAllowed) {
          await InAppUpdate.performImmediateUpdate();
          return true;
        }
      } catch (erro, stack) { registrarErroEstudos(erro, stack, 'google_servicos'); }
    }
    final destino = kIsWeb
        ? Uri.parse(urlPublicaEstudos)
        : Uri.parse(
            urlLojaAndroidEstudos);
    return launchUrl(destino, mode: LaunchMode.externalApplication);
  }

  static Future<bool> pedirAvaliacaoSeDevido() async {
    if (kIsWeb) return false;
    final prefs = await SharedPreferences.getInstance();
    final entradas = prefs.getInt('google_entradas_app') ?? 0;
    final versao = await versaoAtual();
    if (!devePedirAvaliacaoGoogle(
      entradas: entradas,
      versaoAtual: versao,
      versaoJaPedida: prefs.getString('google_avaliacao_versao'),
    )) {
      return false;
    }
    try {
      final avaliacao = InAppReview.instance;
      if (!await avaliacao.isAvailable()) return false;
      await avaliacao.requestReview();
      await prefs.setString('google_avaliacao_versao', versao);
      await registrarEvento('avaliacao_pedida', {'versao': versao});
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Avaliar o app abre a ficha na loja Android, ordem de Mason em
  /// 2026-12-21. No Android tenta primeiro o aplicativo da Play pelo
  /// market:// e, se ele nao responder, a pagina da Play no navegador.
  /// No site e no desktop abre a mesma pagina da Play. No iOS usa a
  /// ficha da App Store quando o id entra na build. Nunca so aviso.
  static Future<bool> abrirLojaParaAvaliar() async {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
      const appStoreId = String.fromEnvironment('APP_STORE_ID');
      if (appStoreId.isNotEmpty) {
        try {
          await InAppReview.instance.openStoreListing(appStoreId: appStoreId);
          return true;
        } catch (erro, stack) {
          registrarErroEstudos(erro, stack, 'google_servicos');
        }
      }
    }
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      try {
        final abriu = await launchUrl(
          Uri.parse(urlLojaAndroidDiretaEstudos),
          mode: LaunchMode.externalApplication,
        );
        if (abriu) return true;
      } catch (erro, stack) {
        registrarErroEstudos(erro, stack, 'google_servicos');
      }
    }
    try {
      return await launchUrl(
        Uri.parse(urlLojaAndroidEstudos),
        mode: LaunchMode.externalApplication,
      );
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'google_servicos');
      return false;
    }
  }

  static Future<void> compartilhar(String texto, {String? assunto}) async {
    await SharePlus.instance.share(ShareParams(
      text: texto,
      subject: assunto ?? 'Estudos Jurídicos',
    ));
    await registrarEvento('compartilhou');
  }

  static Future<void> salvarAcessibilidade() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(
        'acessibilidade_fonte_escala', fonteEscala.value);
    await prefs.setBool(
        'acessibilidade_reduzir_movimento', reduzirMovimento.value);
    await prefs.setBool('acessibilidade_negrito', textoNegrito.value);
  }
}

/// Portao global: conta a entrada, bloqueia versao antiga ou
/// manutencao do Remote Config e pede avaliacao na quarta entrada.
class PortaoGoogleEstudos extends StatefulWidget {
  const PortaoGoogleEstudos({super.key, required this.child});
  final Widget child;

  @override
  State<PortaoGoogleEstudos> createState() => _PortaoGoogleEstudosState();
}

class _PortaoGoogleEstudosState extends State<PortaoGoogleEstudos> {
  String _versao = '';
  bool _conferido = false;
  static bool _entradaContada = false;
  // Relogio da avaliacao guardado para cancelar ao sair: sem
  // cancelar, ele sobrevivia a tela desmontada e o teste do
  // menu desktop caia em timer pendente depois do descarte.
  Timer? _relogioAvaliacao;

  @override
  void initState() {
    super.initState();
    unawaited(_preparar());
  }

  @override
  void dispose() {
    _relogioAvaliacao?.cancel();
    super.dispose();
  }

  Future<void> _preparar() async {
    // Atras da splash: nao disputa Firebase.initializeApp com o
    // main nem segura o primeiro quadro.
    await InicializacaoEstudos.pronta;
    if (!mounted) return;
    await ServicosGoogleEstudos.iniciar();
    _versao = await ServicosGoogleEstudos.versaoAtual();
    final prefs = await SharedPreferences.getInstance();
    if (!_entradaContada) {
      _entradaContada = true;
      final entradas = (prefs.getInt('google_entradas_app') ?? 0) + 1;
      await prefs.setInt('google_entradas_app', entradas);
    }
    if (mounted) setState(() => _conferido = true);
    // Avaliacao so depois de a pessoa ja estar usando, nunca na
    // abertura nem em troca de recompensa.
    _relogioAvaliacao?.cancel();
    _relogioAvaliacao = Timer(const Duration(seconds: 25), () {
      if (mounted) unawaited(ServicosGoogleEstudos.pedirAvaliacaoSeDevido());
    });
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ConfigGoogleEstudos>(
      valueListenable: ServicosGoogleEstudos.config,
      builder: (context, config, _) {
        // Bloqueio sobrepoe, nunca substitui o child: trocar o
        // Navigator de GlobalKey pela tela de bloqueio desativava
        // a subarvore inteira com dependentes registrados fora
        // dela e disparava '_dependents.isEmpty'.
        final bloqueio = !_conferido
            ? null
            : config.manutencao
                ? _TelaBloqueioGoogle(
                    titulo: 'Voltamos já',
                    texto: config.mensagemManutencao.isEmpty
                        ? 'Estamos fazendo uma manutenção rápida para melhorar o aplicativo.'
                        : config.mensagemManutencao,
                    botao: 'Tentar de novo',
                    onBotao: ServicosGoogleEstudos.recarregarRemoteConfig,
                  )
                : (_versao.isNotEmpty && config.bloqueiaVersao(_versao))
                    ? _TelaBloqueioGoogle(
                        titulo: 'Atualize para continuar',
                        texto:
                            'Saiu uma versão nova do Estudos Jurídicos. Atualize para entrar com as correções e funções mais recentes.',
                        botao: 'Atualizar agora',
                        onBotao: ServicosGoogleEstudos.atualizarAgora,
                      )
                    : null;
        return Stack(
          children: [
            ValueListenableBuilder<double>(
          valueListenable: ServicosGoogleEstudos.fonteEscala,
          builder: (context, escala, _) =>
              ValueListenableBuilder<bool>(
            valueListenable: ServicosGoogleEstudos.reduzirMovimento,
            builder: (context, reduzir, _) =>
                ValueListenableBuilder<bool>(
              valueListenable: ServicosGoogleEstudos.textoNegrito,
              builder: (context, negrito, _) {
                final mq = MediaQuery.of(context);
                return MediaQuery(
                  data: mq.copyWith(
                    textScaler: TextScaler.linear(
                        (mq.textScaler.scale(1) * escala).clamp(.85, 1.45)),
                    disableAnimations: mq.disableAnimations || reduzir,
                    boldText: mq.boldText || negrito,
                  ),
                  child: widget.child,
                );
              },
            ),
          ),
            ),
            if (bloqueio != null) Positioned.fill(child: bloqueio),
          ],
        );
      },
    );
  }
}

class _TelaBloqueioGoogle extends StatelessWidget {
  const _TelaBloqueioGoogle({
    required this.titulo,
    required this.texto,
    required this.botao,
    required this.onBotao,
  });
  final String titulo;
  final String texto;
  final String botao;
  final Future<void> Function() onBotao;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: fundoGoogleEstudos,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.system_update_alt,
                    size: 64, color: vermelhoGoogleEstudos),
                const SizedBox(height: 20),
                Text(titulo,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                        color: Colors.white)),
                const SizedBox(height: 12),
                Text(texto,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 16, color: mutedGoogleEstudos)),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () => unawaited(onBotao()),
                    style: FilledButton.styleFrom(
                        backgroundColor: vermelhoGoogleEstudos,
                        padding: const EdgeInsets.symmetric(vertical: 16)),
                    child: Text(botao),
                  ),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

/// Backup e restauracao no Google Drive, arquivo criado pelo aplicativo
/// (escopo drive.file, sem varrer o Drive da pessoa). Guarda progresso, grifos e favoritos que vivem
/// nas preferencias locais. Tokens e senhas nunca entram no arquivo.
class BackupDriveEstudos {
  static const _escopo = 'https://www.googleapis.com/auth/drive.file';
  static const _nomeArquivo = 'estudos-juridicos-backup.json';

  static Future<String> _token() async {
    final google = GoogleSignIn.instance;
    try {
      await google.initialize(serverClientId: googleWebClientIdVacatio);
    } catch (_) {
      // Login Google ja inicializou nesta abertura.
    }
    final conta = await google.authenticate(scopeHint: [_escopo]);
    final existente =
        await conta.authorizationClient.authorizationForScopes([_escopo]);
    final autorizacao = existente ??
        await conta.authorizationClient.authorizeScopes([_escopo]);
    return autorizacao.accessToken;
  }

  static Future<Map<String, Object?>> _coletar() async {
    final prefs = await SharedPreferences.getInstance();
    // Lista fechada da Fase 2: so progresso, grifos, favoritos,
    // recentes e cadernos. Historico de chat, telefone, e-mail e
    // token nunca entram, e a chave vai sem o dono grudado.
    final dados = filtrarBackupDrive({
      for (final chave in prefs.getKeys()) chave: prefs.get(chave),
    });
    return {
      'formato': 2,
      'gerado_em': DateTime.now().toIso8601String(),
      'dados': dados,
    };
  }

  static Future<String?> _idArquivo(String token) async {
    final busca = Uri.https('www.googleapis.com', '/drive/v3/files', {
      'q': "name='$_nomeArquivo'",
      'fields': 'files(id,name,modifiedTime)',
    });
    final resposta = await http.get(busca, headers: {
      'Authorization': 'Bearer $token',
    });
    if (resposta.statusCode != 200) {
      throw StateError('Drive respondeu ${resposta.statusCode} na busca');
    }
    final arquivos =
        (jsonDecode(resposta.body) as Map<String, dynamic>)['files'] as List;
    return arquivos.isEmpty ? null : arquivos.first['id'] as String;
  }

  static Future<String> salvar() async {
    final token = await _token();
    final conteudo = jsonEncode(await _coletar());
    final id = await _idArquivo(token);
    final fronteira = 'estudos${DateTime.now().microsecondsSinceEpoch}';
    final metadados = jsonEncode({
      'name': _nomeArquivo,
      'mimeType': 'application/json',
    });
    final corpo = '--$fronteira\r\n'
        'Content-Type: application/json; charset=UTF-8\r\n\r\n'
        '$metadados\r\n'
        '--$fronteira\r\n'
        'Content-Type: application/json\r\n\r\n'
        '$conteudo\r\n'
        '--$fronteira--';
    final uri = Uri.parse(id == null
        ? 'https://www.googleapis.com/upload/drive/v3/files?uploadType=multipart'
        : 'https://www.googleapis.com/upload/drive/v3/files/$id?uploadType=multipart');
    final resposta = await (id == null ? http.post : http.patch)(
      uri,
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'multipart/related; boundary=$fronteira',
      },
      body: corpo,
    );
    if (resposta.statusCode < 200 || resposta.statusCode >= 300) {
      throw StateError('Drive respondeu ${resposta.statusCode} ao salvar');
    }
    await ServicosGoogleEstudos.registrarEvento('backup_drive_salvo');
    return 'Backup salvo no seu Google Drive.';
  }

  static Future<String> restaurar() async {
    final token = await _token();
    final id = await _idArquivo(token);
    if (id == null) return 'Nenhum backup encontrado neste Drive.';
    final resposta = await http.get(
      Uri.parse('https://www.googleapis.com/drive/v3/files/$id?alt=media'),
      headers: {'Authorization': 'Bearer $token'},
    );
    if (resposta.statusCode != 200) {
      throw StateError('Drive respondeu ${resposta.statusCode} ao baixar');
    }
    final pacote = jsonDecode(resposta.body) as Map<String, dynamic>;
    final brutos = (pacote['dados'] as Map?) ?? const {};
    // Lista fechada com formato e tamanho conferidos: chave plantada
    // em backup adulterado nao entra. O que entra vai para a gaveta
    // da conta atual, nunca para a chave sem dono.
    final dados = filtrarBackupDrive(brutos);
    final prefs = await SharedPreferences.getInstance();
    final dono = usuarioAtualIdFase2();
    var restaurados = 0;
    for (final entrada in dados.entries) {
      final chave = chaveComDono(entrada.key, dono);
      final valor = entrada.value;
      if (valor is String) {
        await prefs.setString(chave, valor);
      } else if (valor is int) {
        await prefs.setInt(chave, valor);
      } else if (valor is double) {
        await prefs.setDouble(chave, valor);
      } else if (valor is bool) {
        await prefs.setBool(chave, valor);
      } else if (valor is List) {
        await prefs.setStringList(
            chave, valor.map((e) => e.toString()).toList());
      } else {
        continue;
      }
      restaurados++;
    }
    await ServicosGoogleEstudos.registrarEvento('backup_drive_restaurado');
    final ignorados = brutos.length - restaurados;
    return 'Backup restaurado: $restaurados itens'
        '${ignorados > 0 ? ', $ignorados fora da lista fechada ignorados' : ''}. '
        'Feche e abra o aplicativo para ver tudo.';
  }
}

/// Tela de funcao desligada pelo Remote Config.
