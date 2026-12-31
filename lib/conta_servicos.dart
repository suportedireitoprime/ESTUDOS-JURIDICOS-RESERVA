import 'dart:async';

import 'auth_config.dart';
import 'package:material_ui/material_ui.dart';
// Servicos leves de lembrete e push usados na abertura,
// separados de conta.dart na leva deferred de 2026-12-23.
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'plataforma.dart';

class LembreteService {
  static final _plugin = FlutterLocalNotificationsPlugin();
  static Future<void>? _inicializacao;

  static Future<void> _iniciar() {
    if (kIsWeb) return Future<void>.value();
    // Uma inicializacao compartilhada: chamadas juntas, como
    // primeiro play e lembrete, nao inicializam o plugin duas
    // vezes nem pedem permissao em dobro.
    return _inicializacao ??= () async {
      tzdata.initializeTimeZones();
      tz.setLocalLocation(tz.getLocation('America/Sao_Paulo'));
      await _plugin.initialize(
        onDidReceiveNotificationResponse: tratarRespostaNotificacao,
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@drawable/ic_notificacao_balanca'),
          // Sem pedir permissao ao inicializar: no iOS o
          // padrao do plugin pede alerta, selo e som na hora,
          // fora de contexto. Quem pede e pedirPermissao, no
          // gesto de ativar lembrete, push ou primeiro play.
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
        ),
      );
      await _criarCanaisAndroid();
      // Regra 700: clique em notificacao local com o
      // aplicativo fechado nao passa pelo callback, o plugin
      // guarda nos detalhes de abertura. Sem ler aqui, livro
      // e audiobook so abriam o aplicativo sem destino.
      try {
        final abertura =
            await _plugin.getNotificationAppLaunchDetails();
        final resposta = abertura?.notificationResponse;
        if ((abertura?.didNotificationLaunchApp ?? false) &&
            resposta != null) {
          tratarRespostaNotificacao(resposta);
        }
      } catch (_) {
        // Sem detalhe de abertura, o toque normal segue.
      }
    }();
  }

  /// Canais criados na abertura, regra 539: push com o
  /// aplicativo fechado cai no canal padrao do manifesto e o
  /// Android descarta ou joga no canal generico do FCM se o
  /// canal ainda nao existir no aparelho. Criar canal nao pede
  /// permissao e nao mostra nada para a pessoa.
  static Future<void> _criarCanaisAndroid() async {
    if (!ehAndroid) return;
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (android == null) return;
    for (final canal in const [
      AndroidNotificationChannel(
        'estudos_juridicos_push',
        'Estudos Jurídicos',
        description: 'Boletins, lembretes e novidades',
        importance: Importance.high,
      ),
      AndroidNotificationChannel(
        'boletins_estudos',
        'Boletins',
        description: 'Boletim de Leis, Concursos e Notícias',
        importance: Importance.high,
      ),
      AndroidNotificationChannel(
        'noticias_estudos',
        'Notícias jurídicas',
        description: 'Notícias e novidades do Direito',
        importance: Importance.defaultImportance,
      ),
      AndroidNotificationChannel(
        'suporte_estudos',
        'Suporte',
        description: 'Respostas da equipe de suporte',
        importance: Importance.high,
      ),
      AndroidNotificationChannel(
        'lembrete_estudo',
        'Lembrete de estudo',
        description: 'Lembrete diário de estudo em Estudos Jurídicos',
        importance: Importance.high,
      ),
      AndroidNotificationChannel(
        'continuar_leitura',
        'Continuar lendo e ouvindo',
        description:
            'Livro e audiobook em andamento, com a barra de porcentagem',
        importance: Importance.defaultImportance,
      ),
      AndroidNotificationChannel(
        'downloads_offline',
        'Downloads Offline',
        description: 'Progresso dos downloads para usar sem internet',
        importance: Importance.low,
      ),
    ]) {
      await android.createNotificationChannel(canal);
    }
  }

  /// Garante canais criados na abertura, sem pedir permissao.
  /// Antes o canal so nascia em gesto de lembrete, download ou
  /// permissao, e push com o aplicativo fechado podia cair fora
  /// do canal certo em aparelho que nunca fez esses gestos.
  static Future<void> garantirCanais() => _iniciar();

  /// Cancelamentos de download registrados pelo servico
  /// Offline, acionados pelo botao Cancelar da notificacao de
  /// progresso. Chave e o id do item baixando.
  static final cancelamentosDownload = <String, void Function()>{};

  /// Navegacao do toque em push de primeiro plano, registrada
  /// pelos servicos Google. Fica aqui para o toque funcionar
  /// igual, nao importa qual inicializacao do plugin venceu,
  /// lembrete ou push de primeiro plano.
  static void Function(String caminho)? aoTocarCaminho;

  /// Clique local que chegou antes de a navegacao registrar,
  /// regra 700: guardado e entregue no registro, nunca
  /// descartado em silencio.
  static String? _caminhoPendente;

  static void registrarAoTocarCaminho(
      void Function(String caminho) aoTocar) {
    aoTocarCaminho = aoTocar;
    final pendente = _caminhoPendente;
    if (pendente != null) {
      _caminhoPendente = null;
      scheduleMicrotask(() => aoTocar(pendente));
    }
  }

  static void tratarRespostaNotificacao(NotificationResponse resposta) {
    if (resposta.actionId == 'cancelar_download') {
      final id = resposta.payload ?? '';
      cancelamentosDownload[id]?.call();
      return;
    }
    final caminho = resposta.payload ?? '';
    if (!caminho.startsWith('/')) return;
    final aoTocar = aoTocarCaminho;
    if (aoTocar != null) {
      aoTocar(caminho);
    } else {
      _caminhoPendente = caminho;
    }
  }

  static int _idNotificacaoDownload(String id) =>
      77000 + (id.hashCode & 0x3ffff);

  /// Barra de progresso real na notificacao do download
  /// Offline, regra 539: mesma notificacao atualizada no
  /// lugar, sem som a cada pedaco, fixa enquanto baixa e com
  /// botao Cancelar. Sem permissao de notificacao o Android
  /// simplesmente nao mostra e o download segue igual.
  static Future<void> mostrarProgressoDownload({
    required String id,
    required String titulo,
    required int carregados,
    required int total,
  }) async {
    if (kIsWeb || !ehAndroid) return;
    await _iniciar();
    final pct = total > 0 ? (carregados * 100 ~/ total).clamp(0, 100) : 0;
    await _plugin.show(
      id: _idNotificacaoDownload(id),
      title: 'Baixando para Offline',
      body: total > 0 ? '$titulo · $pct%' : titulo,
      payload: id,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          'downloads_offline',
          'Downloads Offline',
          channelDescription:
              'Progresso dos downloads para usar sem internet',
          importance: Importance.low,
          priority: Priority.low,
          onlyAlertOnce: true,
          icon: '@drawable/ic_notificacao_balanca',
          color: Color(0xFFDC2626),
          ongoing: true,
          autoCancel: false,
          showProgress: true,
          maxProgress: 100,
          progress: pct,
          indeterminate: total <= 0,
          actions: const [
            AndroidNotificationAction(
              'cancelar_download',
              'Cancelar',
              showsUserInterface: false,
              cancelNotification: false,
            ),
          ],
        ),
      ),
    );
  }

  static Future<void> concluirDownload({
    required String id,
    required String titulo,
    required bool sucesso,
  }) async {
    if (kIsWeb || !ehAndroid) return;
    await _iniciar();
    await _plugin.show(
      id: _idNotificacaoDownload(id),
      title: sucesso ? 'Download concluído' : 'Download não concluído',
      body: titulo,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'downloads_offline',
          'Downloads Offline',
          channelDescription:
              'Progresso dos downloads para usar sem internet',
          importance: Importance.low,
          priority: Priority.low,
          onlyAlertOnce: true,
          icon: '@drawable/ic_notificacao_balanca',
          color: Color(0xFFDC2626),
        ),
      ),
    );
  }


  /// Notificacao local com barra de porcentagem, regra 699:
  /// livro e audiobook em andamento no horario do cronograma
  /// da pessoa, agendada no aparelho sem depender do
  /// servidor na hora de disparar. Android mostra a barra
  /// com showProgress e a porcentagem lida ou ouvida parada
  /// no lugar, sem ongoing, a pessoa descarta quando
  /// quiser. iOS nao tem barra de progresso em notificacao
  /// local, limite do sistema: a porcentagem vai no texto e
  /// no subtitulo. Clique abre o caminho interno do payload.
  static Future<void> agendarProgressoLocal({
    required int id,
    required String titulo,
    required String corpo,
    required int percentual,
    required DateTime quando,
    required String caminho,
  }) async {
    if (kIsWeb) return;
    await _iniciar();
    final pct = percentual.clamp(0, 100);
    await _plugin.zonedSchedule(
      id: id,
      title: titulo,
      body: corpo,
      scheduledDate: tz.TZDateTime.from(quando, tz.local),
      payload: caminho,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          'continuar_leitura',
          'Continuar lendo e ouvindo',
          channelDescription:
              'Livro e audiobook em andamento, com a barra de porcentagem',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
          icon: '@drawable/ic_notificacao_balanca',
          color: Color(0xFFDC2626),
          showProgress: true,
          maxProgress: 100,
          progress: pct,
          indeterminate: false,
          onlyAlertOnce: true,
        ),
        iOS: DarwinNotificationDetails(subtitle: '$pct por cento'),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }

  static Future<void> cancelarProgressoLocal(int id) async {
    if (kIsWeb) return;
    await _iniciar();
    await _plugin.cancel(id: id);
  }

  static Future<bool> pedirPermissao() async {
    await _iniciar();
    if (kIsWeb) return false;
    var permitido = false;
    if (ehAndroid) {
      permitido = await _plugin
              .resolvePlatformSpecificImplementation<
                  AndroidFlutterLocalNotificationsPlugin>()
              ?.requestNotificationsPermission() ??
          false;
    } else if (ehIOS) {
      permitido = await _plugin
              .resolvePlatformSpecificImplementation<
                  IOSFlutterLocalNotificationsPlugin>()
              ?.requestPermissions(alert: true, badge: true, sound: true) ??
          false;
    }
    // Regra 536: permissao dada em qualquer gesto, primeiro play
    // da regra 479 incluido, registra o token de push na conta.
    // Antes so onboarding e botao manual registravam e a tabela
    // device_tokens ficou com zero tokens validos.
    if (permitido) unawaited(PushService.registrarSePermitido());
    return permitido;
  }

  static const _detalhes = NotificationDetails(
    android: AndroidNotificationDetails(
      'lembrete_estudo',
      'Lembrete de estudo',
      channelDescription: 'Lembrete diário de estudo em Estudos Jurídicos',
      importance: Importance.high,
      priority: Priority.high,
      icon: '@drawable/ic_notificacao_balanca',
      color: Color(0xFFDC2626),
    ),
    iOS: DarwinNotificationDetails(),
  );

  static Future<void> agendarDiario(TimeOfDay hora) async {
    await _iniciar();
    final agora = tz.TZDateTime.now(tz.local);
    var quando = tz.TZDateTime(
        tz.local, agora.year, agora.month, agora.day, hora.hour, hora.minute);
    if (!quando.isAfter(agora)) quando = quando.add(const Duration(days: 1));
    await _plugin.zonedSchedule(
      id: 3001,
      title: 'Hora de estudar',
      body: 'Abra Estudos Jurídicos e continue de onde parou.',
      scheduledDate: quando,
      notificationDetails: _detalhes,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  static Future<void> cancelar() async {
    await _iniciar();
    await _plugin.cancel(id: 3001);
  }

  /// Weekday do Capacitor, 1 domingo a 7 sabado, igual ao
  /// WEEKDAY_MAP do Lembretes.tsx real.
  static const weekdayEstudo = <String, int>{
    'dom': 1,
    'seg': 2,
    'ter': 3,
    'qua': 4,
    'qui': 5,
    'sex': 6,
    'sab': 7,
  };

  static tz.TZDateTime _proximaOcorrencia(
      int weekdayDart, int hora, int minuto) {
    final agora = tz.TZDateTime.now(tz.local);
    var quando = tz.TZDateTime(
        tz.local, agora.year, agora.month, agora.day, hora, minuto);
    while (quando.weekday != weekdayDart || !quando.isAfter(agora)) {
      quando = quando.add(const Duration(days: 1));
    }
    return quando;
  }

  /// Lembretes de estudo semanais, ids 9999 mais weekday, cancelando
  /// os antigos antes, igual ao agendarNotificacoes do real. Devolve
  /// os ids agendados para gravar em local_notification_ids.
  static Future<List<int>> agendarEstudoSemanal({
    required List<String> dias,
    required String horario,
    required String tipo,
    required bool ativo,
  }) async {
    await _iniciar();
    if (kIsWeb) return const [];
    for (var weekday = 1; weekday <= 7; weekday++) {
      await _plugin.cancel(id: int.parse('9999$weekday'));
    }
    if (!ativo || dias.isEmpty) return const [];
    await pedirPermissao();
    final partes = horario.split(':');
    final hora = int.tryParse(partes.first) ?? 20;
    final minuto = partes.length > 1 ? int.tryParse(partes[1]) ?? 0 : 0;
    const mensagens = <String, List<(String, String)>>{
      'geral': [
        ('📚 Hora do estudo', 'Que tal 15 minutos de Vade Mecum agora?'),
        ('⚖️ Bora estudar', 'Sua rotina de leitura te espera em Estudos Jurídicos.'),
        ('💡 Foco jurídico', 'Um artigo por dia constrói a aprovação.'),
      ],
      'oab': [
        (
          '📖 Foco na OAB',
          'Revise um artigo da CF agora e fortaleça sua base.'
        ),
        ('🎯 Reta final', 'Que tal 5 questões antes de dormir?'),
      ],
      'concurso': [
        ('📝 Concurso à vista', 'Revisão diária faz a diferença. Vamos?'),
      ],
    };
    final opcoes = mensagens[tipo] ?? mensagens['geral']!;
    final ids = <int>[];
    for (final dia in dias) {
      final weekday = weekdayEstudo[dia];
      if (weekday == null) continue;
      final id = int.parse('9999$weekday');
      final mensagem = opcoes[weekday % opcoes.length];
      // Dart: 1 segunda a 7 domingo. Capacitor: 1 domingo a 7 sabado.
      final weekdayDart = weekday == 1 ? 7 : weekday - 1;
      await _plugin.zonedSchedule(
        id: id,
        title: mensagem.$1,
        body: mensagem.$2,
        scheduledDate: _proximaOcorrencia(weekdayDart, hora, minuto),
        notificationDetails: _detalhes,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
      );
      ids.add(id);
    }
    return ids;
  }

  /// Id estavel do lembrete de leitura, faixa 88000 do
  /// localReminder.ts real, hash do UUID mais weekday 1 a 7.
  static int idLeitura(String reminderId, int weekday) {
    var hash = 0;
    for (var i = 0; i < reminderId.length; i++) {
      hash = ((hash << 5) - hash + reminderId.codeUnitAt(i)) & 0xFFFFFFFF;
      if (hash > 0x7FFFFFFF) hash -= 0x100000000;
    }
    return 88000 + (hash.abs() % 10000) * 10 + weekday;
  }

  /// Lembrete de leitura semanal, dias 0 domingo a 6 sabado.
  static Future<List<int>> agendarLeitura({
    required String reminderId,
    required String titulo,
    required String corpo,
    required String horario,
    required List<int> diasSemana,
  }) async {
    await _iniciar();
    if (kIsWeb) return const [];
    await pedirPermissao();
    await cancelarLeitura(reminderId);
    final partes = horario.split(':');
    final hora = int.tryParse(partes.first) ?? 20;
    final minuto = partes.length > 1 ? int.tryParse(partes[1]) ?? 0 : 0;
    final ids = <int>[];
    for (final dia in diasSemana) {
      final weekday = dia + 1;
      final id = idLeitura(reminderId, weekday);
      final weekdayDart = dia == 0 ? 7 : dia;
      await _plugin.zonedSchedule(
        id: id,
        title: titulo,
        body: corpo,
        scheduledDate: _proximaOcorrencia(weekdayDart, hora, minuto),
        notificationDetails: _detalhes,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
      );
      ids.add(id);
    }
    return ids;
  }

  static Future<void> cancelarLeitura(String reminderId) async {
    await _iniciar();
    if (kIsWeb) return;
    for (var weekday = 1; weekday <= 7; weekday++) {
      await _plugin.cancel(id: idLeitura(reminderId, weekday));
    }
  }

  static Future<void> testarAgora() async {
    await _iniciar();
    await _plugin.show(
      id: 3002,
      title: 'Estudos Jurídicos',
      body: 'Lembrete de estudo funcionando neste aparelho.',
      notificationDetails: _detalhes,
    );
  }
}

class PushService {
  static bool _ouvindoToken = false;
  static bool _ouvindoConta = false;
  static Future<void>? _registrando;

  /// Registra o token sem pedir permissao de novo, regra 536.
  /// Chamada na abertura com a conta logada, na troca de conta,
  /// depois da permissao do primeiro play e ao ligar um boletim
  /// nas configuracoes. Sem permissao dada, sem conta ou sem
  /// Firebase nesta build, nao faz nada e nao pede nada fora de
  /// contexto. Causa do zero em device_tokens: o registro so
  /// existia no onboarding e no botao manual da conta, quem ja
  /// estava logado ou permitiu pelo play nunca registrava.
  static Future<void> registrarSePermitido() {
    if (kIsWeb) return Future<void>.value();
    return _registrando ??= () async {
      try {
        if (Firebase.apps.isEmpty) await Firebase.initializeApp();
        final messaging = FirebaseMessaging.instance;
        final permissao = await messaging.getNotificationSettings();
        final status = permissao.authorizationStatus;
        if (status != AuthorizationStatus.authorized &&
            status != AuthorizationStatus.provisional) {
          return;
        }
        _ouvirTrocas(messaging);
        if (supabaseAnonKeyVacatio.isEmpty) return;
        final usuario = Supabase.instance.client.auth.currentUser;
        if (usuario == null) return;
        final registro =
            messaging.onRegistered.first.timeout(const Duration(seconds: 20));
        await messaging.register();
        final token = await registro;
        if (token.isEmpty) return;
        await _registrar(token, usuario.id);
      } catch (_) {
        // Sem Firebase configurado nesta build o push fica
        // aguardando, igual ao estado honesto ja mostrado.
      } finally {
        _registrando = null;
      }
    }();
  }

  /// Troca de token e troca de conta registram de novo, sempre
  /// na conta logada na hora, nunca na conta antiga capturada.
  static void _ouvirTrocas(FirebaseMessaging messaging) {
    if (!_ouvindoToken) {
      _ouvindoToken = true;
      messaging.onRegistered.listen((novo) {
        if (supabaseAnonKeyVacatio.isEmpty) return;
        final usuario = Supabase.instance.client.auth.currentUser;
        if (usuario != null && novo.isNotEmpty) {
          unawaited(_registrar(novo, usuario.id));
        }
      });
    }
    if (!_ouvindoConta && supabaseAnonKeyVacatio.isNotEmpty) {
      _ouvindoConta = true;
      Supabase.instance.client.auth.onAuthStateChange.listen((estado) {
        if (estado.session?.user != null) {
          unawaited(registrarSePermitido());
        }
      });
    }
  }

  static Future<String> preparar() async {
    if (kIsWeb) return 'Push do aparelho fica para Android e iOS.';
    try {
      await Firebase.initializeApp();
      final messaging = FirebaseMessaging.instance;
      final permissao = await messaging.requestPermission(
          alert: true, badge: true, sound: true);
      if (permissao.authorizationStatus == AuthorizationStatus.denied) {
        return 'Permissão de notificação negada neste aparelho.';
      }
      final registro =
          messaging.onRegistered.first.timeout(const Duration(seconds: 20));
      await messaging.register();
      final token = await registro;
      if (token.isEmpty) {
        return 'Firebase respondeu sem token de push.';
      }
      final usuario = supabaseAnonKeyVacatio.isEmpty
          ? null
          : Supabase.instance.client.auth.currentUser;
      if (usuario == null) {
        return 'Push pronto neste aparelho. Entre na conta para registrar o aparelho.';
      }
      await _registrar(token, usuario.id);
      _ouvirTrocas(messaging);
      return 'Push registrado neste aparelho e na mesma conta de Estudos Jurídicos.';
    } catch (e) {
      return 'Push preparado no código, mas falta a configuração do Firebase '
          'para o pacote br.com.app.gpu2675756.gpu0e7509bfb7bde52aef412888bb17a456: google-services.json '
          'no Android e GoogleService-Info.plist no iOS.';
    }
  }

  /// Auditoria 2 de 4, 2026-12-31: sair da conta sem
  /// desregistrar o token deixava o aparelho recebendo push
  /// da conta antiga. Apaga so a linha deste aparelho, com
  /// prazo curto e sem travar a saida se a rede falhar. A
  /// politica device_tokens_delete_dono ja permite apagar a
  /// propria linha.
  static Future<void> desregistrarAoSair() async {
    if (kIsWeb || supabaseAnonKeyVacatio.isEmpty) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('push_token_atual') ?? '';
      final usuario = Supabase.instance.client.auth.currentUser;
      if (token.isNotEmpty && usuario != null) {
        await Supabase.instance.client
            .from('device_tokens')
            .delete()
            .eq('token', token)
            .eq('user_id', usuario.id)
            .timeout(const Duration(seconds: 5));
      }
      await prefs.remove('push_token_atual');
    } catch (_) {
      // Rede falhou, a saida segue. O proximo registro na
      // conta nova move o token pela RPC registrar_device_token.
    }
  }

  static Future<void> _registrar(String token, String userId) async {
    final plataforma = nomePlataforma;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('push_token_atual', token);
    } catch (_) {}
    try {
      // RPC do servidor, preparo de 2026-12-24: user_id vem do
      // JWT e token de outra conta no mesmo aparelho passa para
      // a conta atual. Upsert direto fica de reserva.
      await Supabase.instance.client.rpc('registrar_device_token',
          params: {'p_token': token, 'p_platform': plataforma});
    } catch (_) {
      await Supabase.instance.client.from('device_tokens').upsert(
        {
          'user_id': userId,
          'token': token,
          'platform': plataforma,
          'invalidated_at': null,
          'invalid_reason': null,
        },
        onConflict: 'token',
      );
    }
  }
}

