import 'meu_espaco.dart' show clienteContaVacatio;
import 'meu_espaco_modelos.dart';
import 'pessoal.dart' show LayoutPessoalVacatio, avisoSnackVacatio, confirmarVacatio, horaCurtaVacatio, corAzulPessoal, corVerdePessoal, corAmbarPessoal;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'registro_erros.dart';
import 'dart:async';
import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'fase2_conta_local.dart';
import 'inicializacao.dart';
import 'tema_estudos.dart';
import 'biblioteca_modelo.dart';
import 'modelos_lei.dart';
import 'splash.dart';
import 'transicoes_pagina.dart';
import 'rolagem_fluida.dart';
import 'artigo_texto_vacatio.dart';
import 'formula_artefato.dart';
import 'formula_cp1a5.dart';
import 'offline_downloads.dart'
    show ServicoDownloadsOfflineVacatio;
import 'constituicoes_antigas.dart';
import 'artigo_lista_animacao_vacatio.dart';
import 'artigo_micro_animacao.dart';
import 'catalogo_rotas.dart';
import 'google_servicos.dart';
import 'google_leitura.dart';
import 'google_lugares.dart';
import 'motion_cenas_estudos.dart';
import 'videoaula_artigo.dart';
import 'busca_buraco_negro.dart';
import 'busca_universal.dart';
import 'conteudo_remoto.dart';
import 'deep_links.dart';
import 'compartilhado.dart';
import 'inicio.dart';
import 'pdf_abertura_progressiva.dart';
import 'player_global.dart';
import 'player_notificacao.dart';
import 'numero_artigo_helper.dart';
import 'conta_servicos.dart';
import 'desktop_promo.dart';
import 'desktop_vacatio.dart';
import 'ferramentas_carrossel.dart';
import 'design_vacatio.dart';
import 'login.dart';
import 'onboarding.dart';
import 'player_audio.dart';
import 'notificacoes_central.dart';
import 'r2_compartilhado.dart';
import 'url_estrategia.dart';
import 'rotas_deferred.dart';
import 'filmes_capas.dart';
import 'icones_lei_pilulas.dart';
import 'versao_app.dart';
import 'captura_audio.dart';
import 'voz_vacatio.dart';
import 'main.dart';
import 'rotas_deferred.dart';


/// Lembretes completos do Vacatio real: Lembretes.tsx
/// (/ajustes/lembretes, user_reminders), MeusLembretes.tsx
/// (/meus-lembretes, reading_reminders) com LembreteSheet, e
/// PreferenciasLembretes.tsx (/lembretes/preferencias,
/// user_reminder_preferences e reminder_dispatch_log).
/// Agendamento local igual ao real, ids 9999 mais weekday nos
/// lembretes de estudo e faixa 88000 nos de leitura, pelo
/// LembreteService de conta.dart.

const diasLembreteEstudoVacatio = [
  ('seg', 'S'),
  ('ter', 'T'),
  ('qua', 'Q'),
  ('qui', 'Q'),
  ('sex', 'S'),
  ('sab', 'S'),
  ('dom', 'D'),
];

/// Mensagens do Lembretes.tsx real, por estilo.
const mensagensLembreteEstudoVacatio = <String, List<(String, String)>>{
  'geral': [
    ('📚 Hora do estudo', 'Que tal 15 minutos de Vade Mecum agora?'),
    ('⚖️ Bora estudar', 'Sua rotina de leitura te espera em Estudos Jurídicos.'),
    ('💡 Foco jurídico', 'Um artigo por dia constrói a aprovação.'),
  ],
  'oab': [
    ('📖 Foco na OAB', 'Revise um artigo da CF agora e fortaleça sua base.'),
    ('🎯 Reta final', 'Que tal 5 questões antes de dormir?'),
  ],
  'concurso': [
    ('📝 Concurso à vista', 'Revisão diária faz a diferença. Vamos?'),
  ],
};

/// Horario sempre HH:MM valido. Valor torto vindo da base, como
/// 25:99 ou 9h, nao quebra o agendamento nem a tela: cai para o
/// padrao ou fica dentro do relogio.
String horarioCurtoLembreteVacatio(Object? valor,
    {String padrao = '20:00'}) {
  final partes = '${valor ?? ''}'.trim().split(':');
  final hora = int.tryParse(partes.first.trim());
  final minuto =
      partes.length > 1 ? int.tryParse(partes[1].trim()) : 0;
  if (hora == null || minuto == null) return padrao;
  final h = hora.clamp(0, 23).toString().padLeft(2, '0');
  final m = minuto.clamp(0, 59).toString().padLeft(2, '0');
  return '$h:$m';
}

class ConfigLembreteEstudoVacatio {
  const ConfigLembreteEstudoVacatio({
    this.id,
    this.ativo = true,
    this.dias = const ['seg', 'ter', 'qua', 'qui', 'sex'],
    this.horario = '20:00',
    this.mensagemTipo = 'geral',
  });
  final String? id;
  final bool ativo;
  final List<String> dias;
  final String horario;
  final String mensagemTipo;

  factory ConfigLembreteEstudoVacatio.deMapa(Map<String, dynamic> m) =>
      ConfigLembreteEstudoVacatio(
        id: m['id']?.toString(),
        ativo: m['ativo'] != false,
        dias: m['dias'] is List
            ? (m['dias'] as List)
                .map((e) => '$e')
                .where((d) =>
                    diasLembreteEstudoVacatio.any((dia) => dia.$1 == d))
                .toSet()
                .toList()
            : const [],
        horario: horarioCurtoLembreteVacatio(m['horario']),
        mensagemTipo: '${m['mensagem_tipo'] ?? 'geral'}',
      );

  Map<String, dynamic> paraSalvar(String userId, List<int> idsLocais) => {
        'user_id': userId,
        'dias': dias.toSet().toList(),
        'horario': '${horarioCurtoLembreteVacatio(horario)}:00',
        'ativo': ativo,
        'mensagem_tipo': mensagemTipo,
        'local_notification_ids': idsLocais,
      };

  ConfigLembreteEstudoVacatio copiar({
    String? id,
    bool? ativo,
    List<String>? dias,
    String? horario,
    String? mensagemTipo,
  }) =>
      ConfigLembreteEstudoVacatio(
        id: id ?? this.id,
        ativo: ativo ?? this.ativo,
        dias: dias ?? this.dias,
        horario: horario ?? this.horario,
        mensagemTipo: mensagemTipo ?? this.mensagemTipo,
      );
}

class LembreteLeituraVacatio {
  const LembreteLeituraVacatio({
    this.id,
    this.enabled = true,
    this.livroId,
    this.livroArea,
    this.livroTitulo,
    this.livroCapa,
    this.title = 'Rotina de leitura',
    this.timeOfDay = '20:00',
    this.timezone = 'America/Sao_Paulo',
    this.preset = 'daily',
    this.daysOfWeek = const [0, 1, 2, 3, 4, 5, 6],
    this.channels = const ['local'],
    this.nextFireAt,
    this.createdAt,
  });
  final String? id;
  final bool enabled;
  final String? livroId;
  final String? livroArea;
  final String? livroTitulo;
  final String? livroCapa;
  final String title;
  final String timeOfDay;
  final String timezone;
  final String preset;
  final List<int> daysOfWeek;
  final List<String> channels;
  final DateTime? nextFireAt;
  final DateTime? createdAt;

  String get tituloExibicao => (livroTitulo != null && livroTitulo!.isNotEmpty)
      ? livroTitulo!
      : 'Rotina de leitura';

  factory LembreteLeituraVacatio.deMapa(Map<String, dynamic> m) =>
      LembreteLeituraVacatio(
        id: m['id']?.toString(),
        enabled: m['enabled'] != false,
        livroId: m['livro_id']?.toString(),
        livroArea: m['livro_area']?.toString(),
        livroTitulo: m['livro_titulo']?.toString(),
        livroCapa: m['livro_capa']?.toString(),
        title: '${m['title'] ?? ''}',
        timeOfDay: horarioCurtoLembreteVacatio(m['time_of_day']),
        timezone: '${m['timezone'] ?? 'America/Sao_Paulo'}',
        preset: '${m['preset'] ?? 'daily'}',
        daysOfWeek: m['days_of_week'] is List
            ? (m['days_of_week'] as List)
                .map((e) => e is num ? e.toInt() : int.tryParse('$e'))
                .whereType<int>()
                .where((d) => d >= 0 && d <= 6)
                .toSet()
                .toList()
            : const [],
        channels: m['channels'] is List
            ? (m['channels'] as List).map((e) => '$e').toSet().toList()
            : const [],
        nextFireAt: DateTime.tryParse('${m['next_fire_at'] ?? ''}'),
        createdAt: DateTime.tryParse('${m['created_at'] ?? ''}'),
      );

  Map<String, dynamic> paraSalvar(String userId,
          {required List<String> canais}) =>
      {
        'user_id': userId,
        'livro_id': livroId,
        'livro_area': livroArea,
        'livro_titulo': livroTitulo,
        'livro_capa': livroCapa,
        'title': title,
        'time_of_day': '${horarioCurtoLembreteVacatio(timeOfDay)}:00',
        'timezone': timezone,
        'preset': preset,
        'days_of_week': daysOfWeek.toSet().toList()..sort(),
        'channels': canais,
        'message_style': 'padrao',
        // Editar lembrete desligado nao religa a notificacao que a
        // pessoa desligou. Novo ja nasce ligado pelo padrao da classe.
        'enabled': enabled,
        'next_fire_at': null,
      };

  LembreteLeituraVacatio copiar({
    String? id,
    bool? enabled,
    String? title,
    String? timeOfDay,
    String? preset,
    List<int>? daysOfWeek,
  }) =>
      LembreteLeituraVacatio(
        id: id ?? this.id,
        enabled: enabled ?? this.enabled,
        livroId: livroId,
        livroArea: livroArea,
        livroTitulo: livroTitulo,
        livroCapa: livroCapa,
        title: title ?? this.title,
        timeOfDay: timeOfDay ?? this.timeOfDay,
        timezone: timezone,
        preset: preset ?? this.preset,
        daysOfWeek: daysOfWeek ?? this.daysOfWeek,
        channels: channels,
        nextFireAt: nextFireAt,
        createdAt: createdAt,
      );
}

/// Dias de cada preset do LembreteSheet real, 0 domingo a 6 sabado.
List<int> diasDoPresetLembreteVacatio(String preset) => switch (preset) {
      'daily' => const [0, 1, 2, 3, 4, 5, 6],
      'weekdays' => const [1, 2, 3, 4, 5],
      'weekends' => const [0, 6],
      _ => const [],
    };

String rotuloPresetLembreteVacatio(String preset) => switch (preset) {
      'daily' => 'Todos os dias',
      'weekdays' => 'Dias da semana',
      'weekends' => 'Fins de semana',
      _ => 'Personalizado',
    };

class PreferenciasLembretesVacatio {
  const PreferenciasLembretesVacatio({
    this.timezone = 'America/Sao_Paulo',
    this.defaultTime = '09:00',
    this.pushEnabled = true,
    this.horusEnabled = false,
    this.failureAlerts = true,
  });
  final String timezone;
  final String defaultTime;
  final bool pushEnabled;
  final bool horusEnabled;
  final bool failureAlerts;

  factory PreferenciasLembretesVacatio.deMapa(Map<String, dynamic> m) =>
      PreferenciasLembretesVacatio(
        timezone: '${m['timezone'] ?? 'America/Sao_Paulo'}',
        defaultTime: horarioCurtoLembreteVacatio(m['default_time'],
            padrao: '09:00'),
        pushEnabled: m['push_enabled'] != false,
        horusEnabled: m['horus_enabled'] == true,
        failureAlerts: m['failure_alerts'] != false,
      );

  Map<String, dynamic> paraSalvar(String userId) => {
        'user_id': userId,
        'timezone': timezone,
        'default_time': defaultTime,
        'push_enabled': pushEnabled,
        'horus_enabled': horusEnabled,
        'failure_alerts': failureAlerts,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      };

  PreferenciasLembretesVacatio copiar({
    String? timezone,
    String? defaultTime,
    bool? pushEnabled,
    bool? horusEnabled,
    bool? failureAlerts,
  }) =>
      PreferenciasLembretesVacatio(
        timezone: timezone ?? this.timezone,
        defaultTime: defaultTime ?? this.defaultTime,
        pushEnabled: pushEnabled ?? this.pushEnabled,
        horusEnabled: horusEnabled ?? this.horusEnabled,
        failureAlerts: failureAlerts ?? this.failureAlerts,
      );
}

class DisparoLembreteVacatio {
  const DisparoLembreteVacatio({
    required this.id,
    required this.tipo,
    required this.canal,
    required this.status,
    this.erro,
    this.retry = 0,
    this.livroTitulo,
    this.artigoTitulo,
    this.criadoEm,
  });
  final String id;
  final String tipo;
  final String canal;
  final String status;
  final String? erro;
  final int retry;
  final String? livroTitulo;
  final String? artigoTitulo;
  final DateTime? criadoEm;

  String get rotuloTipo => switch (tipo) {
        'reading' => 'Leitura',
        'article_time' => 'Artigo · horário',
        'location' => 'Artigo · local',
        _ => tipo,
      };

  factory DisparoLembreteVacatio.deMapa(Map<String, dynamic> m) =>
      DisparoLembreteVacatio(
        id: '${m['id'] ?? ''}',
        tipo: '${m['reminder_type'] ?? ''}',
        canal: '${m['canal'] ?? ''}',
        status: '${m['status'] ?? ''}',
        erro: m['error']?.toString(),
        retry: (m['retry_attempt'] as num?)?.toInt() ?? 0,
        livroTitulo: m['livro_titulo']?.toString(),
        artigoTitulo: m['article_titulo']?.toString(),
        criadoEm: DateTime.tryParse('${m['created_at'] ?? ''}'),
      );
}

abstract class FonteLembretesVacatio {
  Future<ConfigLembreteEstudoVacatio?> configEstudo();
  Future<String?> salvarConfigEstudo(
      ConfigLembreteEstudoVacatio config, List<int> idsLocais);
  Future<List<LembreteLeituraVacatio>> lembretesLeitura();
  Future<String> salvarLeitura(LembreteLeituraVacatio lembrete);
  Future<void> alternarLeitura(LembreteLeituraVacatio lembrete);
  Future<void> excluirLeitura(LembreteLeituraVacatio lembrete);
  Future<PreferenciasLembretesVacatio> preferencias();
  Future<void> salvarPreferencias(PreferenciasLembretesVacatio prefs);
  Future<List<DisparoLembreteVacatio>> historico();
}

class FonteLembretesSupabase implements FonteLembretesVacatio {
  SupabaseClient? get _db => clienteContaVacatio();
  String? get _uid => _db?.auth.currentUser?.id;

  (SupabaseClient, String) get _conta {
    final db = _db;
    final uid = _uid;
    if (db == null || uid == null) throw StateError('sem-login');
    return (db, uid);
  }

  @override
  Future<ConfigLembreteEstudoVacatio?> configEstudo() async {
    final db = _db;
    final uid = _uid;
    if (db == null || uid == null) return null;
    // Limite 1 em vez de maybeSingle: duplicata antiga na base nao
    // pode quebrar a tela inteira de lembretes.
    final dados = await db
        .from('user_reminders')
        .select('*')
        .eq('user_id', uid)
        .limit(1);
    final linhas = dados as List;
    if (linhas.isEmpty) return null;
    return ConfigLembreteEstudoVacatio.deMapa(
        Map<String, dynamic>.from(linhas.first as Map));
  }

  @override
  Future<String?> salvarConfigEstudo(
      ConfigLembreteEstudoVacatio config, List<int> idsLocais) async {
    final (db, uid) = _conta;
    final payload = config.paraSalvar(uid, idsLocais);
    // Sem id na tela mas ja existe config da conta: atualiza a que
    // existe em vez de criar outra e duplicar o lembrete.
    final idExistente = config.id ?? (await configEstudo())?.id;
    if (idExistente != null) {
      await db.from('user_reminders').update(payload).eq('id', idExistente);
      return idExistente;
    }
    final dados =
        await db.from('user_reminders').insert(payload).select('id').single();
    return '${dados['id']}';
  }

  @override
  Future<List<LembreteLeituraVacatio>> lembretesLeitura() async {
    final db = _db;
    final uid = _uid;
    if (db == null || uid == null) return const [];
    final dados = await db
        .from('reading_reminders')
        .select(
          'id, enabled, livro_id, livro_area, livro_titulo, livro_capa, '
          'title, time_of_day, timezone, preset, days_of_week, channels, '
          'next_fire_at, created_at',
        )
        .eq('user_id', uid)
        .order('created_at', ascending: false)
        .limit(200);
    return [
      for (final linha in dados as List)
        LembreteLeituraVacatio.deMapa(Map<String, dynamic>.from(linha as Map)),
    ];
  }

  @override
  Future<String> salvarLeitura(LembreteLeituraVacatio lembrete) async {
    final (db, uid) = _conta;
    final payload = lembrete.paraSalvar(uid,
        canais: kIsWeb ? const ['push'] : const ['local']);
    if (lembrete.id != null) {
      await db.from('reading_reminders').update(payload).eq('id', lembrete.id!);
      return lembrete.id!;
    }
    // Novo identico a um ja ativo, mesmo livro, mensagem, horario e
    // dias: devolve o que existe. Criar outro dispararia duas
    // notificacoes iguais no mesmo minuto.
    final diasNovos = lembrete.daysOfWeek.toSet();
    for (final existente in await lembretesLeitura()) {
      if (!existente.enabled || existente.id == null) continue;
      final mesmoLivro = (existente.livroId ?? '') == (lembrete.livroId ?? '');
      final mesmaMensagem = existente.title.trim().toLowerCase() ==
          lembrete.title.trim().toLowerCase();
      final mesmoHorario =
          horarioCurtoLembreteVacatio(existente.timeOfDay) ==
              horarioCurtoLembreteVacatio(lembrete.timeOfDay);
      final mesmosDias = existente.daysOfWeek.toSet().length ==
              diasNovos.length &&
          existente.daysOfWeek.toSet().containsAll(diasNovos);
      if (mesmoLivro && mesmaMensagem && mesmoHorario && mesmosDias) {
        return existente.id!;
      }
    }
    final dados = await db
        .from('reading_reminders')
        .insert(payload)
        .select('id')
        .single();
    return '${dados['id']}';
  }

  @override
  Future<void> alternarLeitura(LembreteLeituraVacatio lembrete) async {
    final (db, _) = _conta;
    await db
        .from('reading_reminders')
        .update({'enabled': !lembrete.enabled, 'next_fire_at': null}).eq(
            'id', lembrete.id!);
  }

  @override
  Future<void> excluirLeitura(LembreteLeituraVacatio lembrete) async {
    final (db, _) = _conta;
    await db.from('reading_reminders').delete().eq('id', lembrete.id!);
  }

  @override
  Future<PreferenciasLembretesVacatio> preferencias() async {
    final db = _db;
    final uid = _uid;
    if (db == null || uid == null) {
      return const PreferenciasLembretesVacatio();
    }
    final dados = await db
        .from('user_reminder_preferences')
        .select('*')
        .eq('user_id', uid)
        .limit(1);
    final linhas = dados as List;
    if (linhas.isEmpty) return const PreferenciasLembretesVacatio();
    return PreferenciasLembretesVacatio.deMapa(
        Map<String, dynamic>.from(linhas.first as Map));
  }

  @override
  Future<void> salvarPreferencias(PreferenciasLembretesVacatio prefs) async {
    final (db, uid) = _conta;
    await db.from('user_reminder_preferences').upsert(prefs.paraSalvar(uid));
  }

  @override
  Future<List<DisparoLembreteVacatio>> historico() async {
    final db = _db;
    final uid = _uid;
    if (db == null || uid == null) return const [];
    final dados = await db
        .from('reminder_dispatch_log')
        .select('*')
        .eq('user_id', uid)
        .order('created_at', ascending: false)
        .limit(50);
    final vistos = <String>{};
    return [
      for (final linha in dados as List)
        if (vistos.add('${(linha as Map)['id'] ?? ''}'))
          DisparoLembreteVacatio.deMapa(
              Map<String, dynamic>.from(linha)),
    ];
  }
}

/// Agendamento no aparelho, injetavel para teste.
abstract class AgendadorLembretesVacatio {
  Future<List<int>> agendarEstudo(ConfigLembreteEstudoVacatio config);
  Future<void> agendarLeitura(LembreteLeituraVacatio lembrete);
  Future<void> cancelarLeitura(String id);
}

class AgendadorLembretesLocal implements AgendadorLembretesVacatio {
  const AgendadorLembretesLocal();

  @override
  Future<List<int>> agendarEstudo(ConfigLembreteEstudoVacatio config) =>
      LembreteService.agendarEstudoSemanal(
        dias: config.dias,
        horario: config.horario,
        tipo: config.mensagemTipo,
        ativo: config.ativo,
      );

  @override
  Future<void> agendarLeitura(LembreteLeituraVacatio lembrete) async {
    if (lembrete.id == null) return;
    if (!lembrete.enabled || lembrete.daysOfWeek.isEmpty) {
      await LembreteService.cancelarLeitura(lembrete.id!);
      return;
    }
    if (kIsWeb) {
      await LembreteService.cancelarLeitura(lembrete.id!);
      return;
    }
    await LembreteService.agendarLeitura(
      reminderId: lembrete.id!,
      titulo: 'Lembrete de Estudos Jurídicos',
      corpo: lembrete.title,
      horario: lembrete.timeOfDay,
      diasSemana: lembrete.daysOfWeek,
    );
  }

  @override
  Future<void> cancelarLeitura(String id) =>
      LembreteService.cancelarLeitura(id);
}

/// Interruptor do real, trilho de 48 por 28 com bolinha branca.
class InterruptorLembreteVacatio extends StatelessWidget {
  const InterruptorLembreteVacatio({
    super.key,
    required this.valor,
    required this.aoMudar,
    this.pequeno = false,
  });
  final bool valor;
  final ValueChanged<bool>? aoMudar;
  final bool pequeno;

  @override
  Widget build(BuildContext context) {
    final largura = pequeno ? 40.0 : 48.0;
    final altura = pequeno ? 24.0 : 28.0;
    final bola = pequeno ? 20.0 : 24.0;
    return InkWell(
      onTap: aoMudar == null ? null : () => aoMudar!(!valor),
      borderRadius: BorderRadius.circular(999),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: largura,
        height: altura,
        decoration: BoxDecoration(
          color: valor ? corPrincipal : corMuted,
          borderRadius: BorderRadius.circular(999),
        ),
        child: AnimatedAlign(
          duration: const Duration(milliseconds: 180),
          alignment: valor ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            width: bola,
            height: bola,
            margin: const EdgeInsets.symmetric(horizontal: 2),
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(color: Colors.black26, blurRadius: 4),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

Widget _cartaoLembreteVacatio({required Widget filho}) => Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: corCard,
        border: Border.all(color: corBorda),
        borderRadius: BorderRadius.circular(16),
      ),
      child: filho,
    );

/// /ajustes/lembretes, Lembretes.tsx: ativar, horario, dias da semana
/// e estilo da mensagem, salvando em user_reminders e agendando no
/// aparelho.
class TelaLembretesEstudoVacatio extends StatefulWidget {
  const TelaLembretesEstudoVacatio(
      {super.key, this.fonte, this.agendador, this.inicial});
  final FonteLembretesVacatio? fonte;
  final AgendadorLembretesVacatio? agendador;
  final ConfigLembreteEstudoVacatio? inicial;
  @override
  State<TelaLembretesEstudoVacatio> createState() =>
      _TelaLembretesEstudoVacatioState();
}

class _TelaLembretesEstudoVacatioState
    extends State<TelaLembretesEstudoVacatio> {
  late final FonteLembretesVacatio _fonte =
      widget.fonte ?? FonteLembretesSupabase();
  late final AgendadorLembretesVacatio _agendador =
      widget.agendador ?? const AgendadorLembretesLocal();
  ConfigLembreteEstudoVacatio _config = const ConfigLembreteEstudoVacatio();
  ConfigLembreteEstudoVacatio? _configSalva;
  bool _carregando = true;
  bool _salvando = false;

  @override
  void initState() {
    super.initState();
    if (widget.inicial != null) {
      _config = widget.inicial!;
      _configSalva = widget.inicial;
      _carregando = false;
    } else {
      _carregar();
    }
  }

  Future<void> _carregar() async {
    try {
      final config = await _fonte.configEstudo();
      if (mounted) {
        setState(() {
          if (config != null) {
            _config = config;
            _configSalva = config;
          }
          _carregando = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _carregando = false);
    }
  }

  Future<void> _salvar() async {
    if (_salvando) return;
    if (_config.ativo && _config.dias.isEmpty) {
      avisoSnackVacatio(context, 'Escolha ao menos 1 dia');
      return;
    }
    setState(() => _salvando = true);
    try {
      final ids = await _agendador.agendarEstudo(_config);
      final String? id;
      try {
        id = await _fonte.salvarConfigEstudo(_config, ids);
      } catch (_) {
        // Conta nao salvou: volta o agendamento do aparelho para o
        // que estava valendo, sem notificacao orfa da tentativa.
        final anterior = _configSalva;
        try {
          await _agendador.agendarEstudo(
              anterior ?? _config.copiar(ativo: false));
        } catch (erro, stack) { registrarErroEstudos(erro, stack, 'lembretes'); }
        rethrow;
      }
      if (!mounted) return;
      setState(() {
        _config = _config.copiar(id: id);
        _configSalva = _config;
      });
      avisoSnackVacatio(context,
          _config.ativo ? 'Lembretes agendados!' : 'Lembretes desativados.');
    } catch (e) {
      if (mounted) {
        avisoSnackVacatio(
            context, 'Erro ao salvar: ${e is StateError ? 'faça login' : e}');
      }
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  TimeOfDay get _hora {
    final partes = _config.horario.split(':');
    return TimeOfDay(
        hour: int.tryParse(partes.first) ?? 20,
        minute: partes.length > 1 ? int.tryParse(partes[1]) ?? 0 : 0);
  }

  @override
  Widget build(BuildContext context) {
    final ativo = _config.ativo;
    return LayoutPessoalVacatio(
      titulo: 'Lembretes de estudo',
      icone: Icons.notifications_outlined,
      corpo:
          _carregando ? const Center(child: CircularProgressIndicator()) : null,
      filhos: [
        _cartaoLembreteVacatio(
          filho: Row(children: [
            const Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Ativar lembretes',
                        style: TextStyle(
                            fontSize: 14, fontWeight: FontWeight.w400)),
                    SizedBox(height: 2),
                    Text('Notificação recorrente pra te lembrar de estudar.',
                        style: TextStyle(fontSize: 12, color: corMutedTexto)),
                  ]),
            ),
            InterruptorLembreteVacatio(
              valor: ativo,
              aoMudar: (v) =>
                  setState(() => _config = _config.copiar(ativo: v)),
            ),
          ]),
        ),
        const SizedBox(height: 16),
        _cartaoLembreteVacatio(
          filho:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Row(children: [
              Icon(Icons.schedule_outlined, size: 16, color: corPrincipal),
              SizedBox(width: 8),
              Text('Horário',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w400)),
            ]),
            const SizedBox(height: 8),
            InkWell(
              onTap: ativo
                  ? () async {
                      final escolhida = await showTimePicker(
                          context: context, initialTime: _hora);
                      if (escolhida != null && mounted) {
                        setState(() => _config = _config.copiar(
                            horario:
                                '${escolhida.hour.toString().padLeft(2, '0')}:'
                                '${escolhida.minute.toString().padLeft(2, '0')}'));
                      }
                    }
                  : null,
              borderRadius: BorderRadius.circular(8),
              child: Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: corFundo,
                  border: Border.all(color: corBorda),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(_config.horario,
                    style: TextStyle(
                        fontSize: 18,
                        fontFeatures: const [FontFeature.tabularFigures()],
                        color:
                            ativo ? corTexto : corTexto.withValues(alpha: .5))),
              ),
            ),
          ]),
        ),
        const SizedBox(height: 16),
        _cartaoLembreteVacatio(
          filho:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Dias da semana',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w400)),
            const SizedBox(height: 12),
            Row(children: [
              for (final (id, rotulo) in diasLembreteEstudoVacatio)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: AspectRatio(
                      aspectRatio: 1,
                      child: InkWell(
                        onTap: ativo
                            ? () => setState(() {
                                  final dias = [..._config.dias];
                                  dias.contains(id)
                                      ? dias.remove(id)
                                      : dias.add(id);
                                  _config = _config.copiar(dias: dias);
                                })
                            : null,
                        borderRadius: BorderRadius.circular(8),
                        child: Container(
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: _config.dias.contains(id)
                                ? corPrincipal
                                : corMuted,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(rotulo,
                              style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w400,
                                  color: _config.dias.contains(id)
                                      ? Colors.white
                                      : corMutedTexto.withValues(
                                          alpha: ativo ? 1 : .4))),
                        ),
                      ),
                    ),
                  ),
                ),
            ]),
          ]),
        ),
        const SizedBox(height: 16),
        _cartaoLembreteVacatio(
          filho:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Estilo da mensagem',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w400)),
            const SizedBox(height: 12),
            for (final (id, rotulo) in const [
              ('geral', 'Geral, motivacional'),
              ('oab', 'Foco OAB'),
              ('concurso', 'Foco Concurso'),
            ])
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: InkWell(
                  onTap: ativo
                      ? () => setState(
                          () => _config = _config.copiar(mensagemTipo: id))
                      : null,
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 10),
                    decoration: BoxDecoration(
                      color: _config.mensagemTipo == id
                          ? corPrincipal.withValues(alpha: .15)
                          : corMuted,
                      border: Border.all(
                          color: _config.mensagemTipo == id
                              ? corPrincipal
                              : Colors.transparent),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(rotulo,
                        style: TextStyle(
                            fontSize: 14,
                            color: _config.mensagemTipo == id
                                ? corTexto
                                : corMutedTexto.withValues(
                                    alpha: ativo ? 1 : .4))),
                  ),
                ),
              ),
          ]),
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          height: 48,
          child: FilledButton(
            onPressed: _salvando ? null : _salvar,
            style: FilledButton.styleFrom(
                backgroundColor: corPrincipal,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12))),
            child: _salvando
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.white))
                : const Text('Salvar',
                    style:
                        TextStyle(fontSize: 14, fontWeight: FontWeight.w400)),
          ),
        ),
        if (kIsWeb)
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Text(
                'Lembretes locais só funcionam no app instalado (Android/iOS).',
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: 12,
                    fontStyle: FontStyle.italic,
                    color: corMutedTexto)),
          ),
      ],
    );
  }
}

/// /meus-lembretes, MeusLembretes.tsx: novo lembrete tracejado, lista
/// com capa, dias, canais, proximo disparo, excluir e ligar, e menu
/// inferior de filtros Todos, Horario, Leitura e Areas.
class TelaMeusLembretesVacatio extends StatefulWidget {
  const TelaMeusLembretesVacatio(
      {super.key, this.fonte, this.agendador, this.iniciais});
  final FonteLembretesVacatio? fonte;
  final AgendadorLembretesVacatio? agendador;
  final List<LembreteLeituraVacatio>? iniciais;
  @override
  State<TelaMeusLembretesVacatio> createState() =>
      _TelaMeusLembretesVacatioState();
}

class _TelaMeusLembretesVacatioState extends State<TelaMeusLembretesVacatio> {
  late final FonteLembretesVacatio _fonte =
      widget.fonte ?? FonteLembretesSupabase();
  late final AgendadorLembretesVacatio _agendador =
      widget.agendador ?? const AgendadorLembretesLocal();
  List<LembreteLeituraVacatio> _lembretes = const [];
  final _alternando = <String>{};
  bool _carregando = true;
  String _filtro = 'all';

  static const _diasCurtos = ['D', 'S', 'T', 'Q', 'Q', 'S', 'S'];

  @override
  void initState() {
    super.initState();
    if (widget.iniciais != null) {
      _lembretes = widget.iniciais!;
      _carregando = false;
    } else {
      _carregar();
    }
  }

  Future<void> _carregar() async {
    try {
      final lista = await _fonte.lembretesLeitura();
      if (mounted) {
        setState(() {
          _lembretes = lista;
          _carregando = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _carregando = false);
    }
  }

  List<LembreteLeituraVacatio> get _filtrados => _lembretes.where((l) {
        if (_filtro == 'reading') return l.livroId != null;
        if (_filtro == 'time') return l.livroId == null;
        return true;
      }).toList();

  Future<void> _abrirFolha([LembreteLeituraVacatio? lembrete]) async {
    final salvo = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: corCard,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => _FolhaLembreteVacatio(
          fonte: _fonte, agendador: _agendador, inicial: lembrete),
    );
    if (salvo == true && mounted && widget.iniciais == null) _carregar();
  }

  Future<void> _alternar(LembreteLeituraVacatio lembrete) async {
    // Toque duplo no interruptor nao alterna duas vezes com o mesmo
    // estado antigo, o que deixava conta e aparelho desencontrados.
    final chave = lembrete.id ?? lembrete.title;
    if (!_alternando.add(chave)) return;
    try {
      await _fonte.alternarLeitura(lembrete);
      if (lembrete.enabled && lembrete.id != null) {
        await _agendador.cancelarLeitura(lembrete.id!);
      } else {
        await _agendador.agendarLeitura(lembrete.copiar(enabled: true));
      }
      if (mounted) {
        setState(() {
          _lembretes = [
            for (final l in _lembretes)
              l.id == lembrete.id ? l.copiar(enabled: !l.enabled) : l,
          ];
        });
      }
    } catch (e) {
      if (mounted) avisoSnackVacatio(context, '$e');
    } finally {
      _alternando.remove(chave);
    }
  }

  Future<void> _excluir(LembreteLeituraVacatio lembrete) async {
    final ok = await confirmarVacatio(
      context,
      titulo: 'Excluir lembrete?',
      descricao: 'Tem certeza que deseja excluir o lembrete '
          '"${lembrete.tituloExibicao}"? Esta ação não pode ser desfeita.',
    );
    if (!ok || !mounted) return;
    try {
      // Conta primeiro: se excluir falhar, a notificacao continua
      // combinando com o lembrete que ainda existe.
      await _fonte.excluirLeitura(lembrete);
      if (lembrete.id != null) {
        try {
          await _agendador.cancelarLeitura(lembrete.id!);
        } catch (erro, stack) { registrarErroEstudos(erro, stack, 'lembretes'); }
      }
      if (!mounted) return;
      setState(() =>
          _lembretes = _lembretes.where((l) => l.id != lembrete.id).toList());
      avisoSnackVacatio(context, 'Lembrete removido');
    } catch (e) {
      if (mounted) avisoSnackVacatio(context, '$e');
    }
  }

  String _proximo(LembreteLeituraVacatio lembrete) {
    if (!lembrete.enabled) return 'Desativado';
    final proximo = lembrete.nextFireAt?.toLocal();
    if (proximo == null) return 'Agendando…';
    const dias = ['dom.', 'seg.', 'ter.', 'qua.', 'qui.', 'sex.', 'sáb.'];
    final dia = dias[proximo.weekday % 7];
    return 'Próximo: $dia ${horaCurtaVacatio(proximo)}';
  }

  Widget _seloCanal(IconData icone, String rotulo) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(
            color: corMuted, borderRadius: BorderRadius.circular(999)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icone, size: 12, color: corMutedTexto),
          const SizedBox(width: 4),
          Text(rotulo,
              style: const TextStyle(fontSize: 10, color: corMutedTexto)),
        ]),
      );

  Widget _cartao(LembreteLeituraVacatio lembrete) => Container(
        decoration: BoxDecoration(
          color: corCard,
          border: Border.all(color: corBorda),
          borderRadius: BorderRadius.circular(16),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(children: [
          InkWell(
            onTap: () => _abrirFolha(lembrete),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: SizedBox(
                    width: 56,
                    height: 80,
                    child: (lembrete.livroCapa ?? '').startsWith('http')
                        ? Image.network(lembrete.livroCapa!,
                            cacheWidth: 168,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Container(
                                color: corMuted,
                                child: const Icon(Icons.menu_book_outlined,
                                    size: 24, color: corMutedTexto)))
                        : Container(
                            color: corMuted.withValues(alpha: .6),
                            child: const Icon(Icons.menu_book_outlined,
                                size: 24, color: corMutedTexto)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(lembrete.tituloExibicao,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 15, fontWeight: FontWeight.w400)),
                        const SizedBox(height: 4),
                        Row(children: [
                          const Icon(Icons.schedule_outlined,
                              size: 14, color: corMutedTexto),
                          const SizedBox(width: 6),
                          Text(lembrete.timeOfDay,
                              style: const TextStyle(
                                  fontSize: 12.5, color: corMutedTexto)),
                        ]),
                        const SizedBox(height: 10),
                        Row(children: [
                          for (var i = 0; i < 7; i++)
                            Padding(
                              padding: const EdgeInsets.only(right: 4),
                              child: Container(
                                width: 20,
                                height: 20,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: lembrete.daysOfWeek.contains(i)
                                      ? corPrincipal.withValues(alpha: .8)
                                      : corMuted,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(_diasCurtos[i],
                                    style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w400,
                                        color: lembrete.daysOfWeek.contains(i)
                                            ? Colors.white
                                            : corMutedTexto.withValues(
                                                alpha: .5))),
                              ),
                            ),
                        ]),
                        const SizedBox(height: 8),
                        Wrap(spacing: 6, children: [
                          if (lembrete.channels.contains('push'))
                            _seloCanal(Icons.notifications_outlined, 'Push'),
                          if (lembrete.channels.contains('local'))
                            _seloCanal(Icons.smartphone_outlined, 'App'),
                          if (lembrete.channels.contains('horus_whatsapp'))
                            _seloCanal(Icons.chat_bubble_outline, 'WhatsApp'),
                        ]),
                      ]),
                ),
              ]),
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: corBorda))),
            child: Row(children: [
              InkWell(
                onTap: () => _excluir(lembrete),
                customBorder: const CircleBorder(),
                child: Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: corPrincipal.withValues(alpha: .1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.delete_outline,
                      size: 14, color: corPrincipal),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(_proximo(lembrete),
                    style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w400,
                        color: corMutedTexto)),
              ),
              InterruptorLembreteVacatio(
                valor: lembrete.enabled,
                pequeno: true,
                aoMudar: (_) => _alternar(lembrete),
              ),
            ]),
          ),
        ]),
      );

  Widget _abaFiltro(IconData icone, String rotulo, String id, {Color? cor}) {
    final ativa = _filtro == id;
    final corAtiva = cor ?? corPrincipal;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _filtro = id),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(children: [
            Icon(icone, size: 28, color: ativa ? corAtiva : corTexto),
            const SizedBox(height: 6),
            Text(rotulo,
                style: TextStyle(
                    fontSize: 11,
                    fontWeight: ativa ? FontWeight.w400 : FontWeight.w400,
                    color: ativa ? corAtiva : corTexto)),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filtrados = _filtrados;
    final corNovo = _filtro == 'reading' ? corAzulPessoal : corPrincipal;
    return Scaffold(
      body: Column(children: [
        Expanded(
          child: LayoutPessoalVacatio(
            titulo: 'Meus Lembretes',
            corpo: _carregando
                ? const Center(child: CircularProgressIndicator())
                : null,
            filhos: [
              InkWell(
                onTap: () => _abrirFolha(),
                borderRadius: BorderRadius.circular(16),
                child: CustomPaint(
                  painter: _PintorTracejadoVacatio(corNovo),
                  child: Container(
                    height: 56,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: corNovo.withValues(alpha: .05),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.add, size: 20, color: corNovo),
                          const SizedBox(width: 8),
                          Text('Novo lembrete',
                              style: TextStyle(
                                  fontWeight: FontWeight.w400, color: corNovo)),
                        ]),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              if (filtrados.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 64),
                  child: Column(children: [
                    Icon(Icons.auto_awesome_outlined,
                        size: 40, color: corMutedTexto.withValues(alpha: .5)),
                    const SizedBox(height: 8),
                    // Fatia decorativa motion: floreio de papel
                    // no estado vazio, uma vez so, sem loop.
                    FloreioMotion(
                      visivel: true,
                      cor: corNovo,
                      tamanho: const Size(220, 48),
                    ),
                    const SizedBox(height: 4),
                    const Text('Ainda sem lembretes nesta categoria.',
                        style: TextStyle(fontSize: 14, color: corMutedTexto)),
                  ]),
                )
              else
                for (final lembrete in filtrados)
                  Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _cartao(lembrete)),
            ],
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: corCard.withValues(alpha: .95),
            border: const Border(top: BorderSide(color: corBorda)),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: SafeArea(
            top: false,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 512),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                  child: Row(children: [
                    _abaFiltro(Icons.grid_view_outlined, 'Todos', 'all'),
                    _abaFiltro(Icons.alarm_outlined, 'Horário', 'time'),
                    _abaFiltro(Icons.menu_book_outlined, 'Leitura', 'reading',
                        cor: corAzulPessoal),
                    Expanded(
                      child: InkWell(
                        onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => TelaBiblioteca(
                                      onVoltar: () => Navigator.pop(context),
                                      abrirPdf: (titulo, url) => Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                              builder: (_) => TelaPdf(
                                                  titulo: titulo, url: url))),
                                      abrirPdfLivro:
                                          abrirPdfLivroBiblioteca(context),
                                    ))),
                        child: const Padding(
                          padding: EdgeInsets.symmetric(vertical: 6),
                          child: Column(children: [
                            Icon(Icons.layers_outlined, size: 28),
                            SizedBox(height: 6),
                            Text('Áreas', style: TextStyle(fontSize: 11)),
                          ]),
                        ),
                      ),
                    ),
                  ]),
                ),
              ),
            ),
          ),
        ),
      ]),
    );
  }
}

/// Borda tracejada do botao Novo lembrete.
class _PintorTracejadoVacatio extends CustomPainter {
  const _PintorTracejadoVacatio(this.cor);
  final Color cor;
  @override
  void paint(Canvas canvas, Size size) {
    final caminho = Path()
      ..addRRect(RRect.fromRectAndRadius(
          Offset.zero & size, const Radius.circular(16)));
    final tinta = Paint()
      ..color = cor.withValues(alpha: .5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    for (final metrica in caminho.computeMetrics()) {
      var distancia = 0.0;
      while (distancia < metrica.length) {
        final fim = (distancia + 6).clamp(0, metrica.length);
        canvas.drawPath(metrica.extractPath(distancia, fim.toDouble()), tinta);
        distancia += 11;
      }
    }
  }

  @override
  bool shouldRepaint(_PintorTracejadoVacatio old) => old.cor != cor;
}

/// LembreteSheet do real: folha de 90 por cento com Horario, Repetir
/// e Mensagem em sub telas, alarme no celular e salvar ou apagar.
class _FolhaLembreteVacatio extends StatefulWidget {
  const _FolhaLembreteVacatio(
      {required this.fonte, required this.agendador, this.inicial});
  final FonteLembretesVacatio fonte;
  final AgendadorLembretesVacatio agendador;
  final LembreteLeituraVacatio? inicial;
  @override
  State<_FolhaLembreteVacatio> createState() => _FolhaLembreteVacatioState();
}

class _FolhaLembreteVacatioState extends State<_FolhaLembreteVacatio> {
  String _vista = 'main';
  late String _hora = widget.inicial?.timeOfDay ?? '20:00';
  late String _preset = widget.inicial?.preset ?? 'daily';
  late List<int> _dias =
      widget.inicial?.daysOfWeek ?? diasDoPresetLembreteVacatio('daily');
  late final TextEditingController _mensagem = TextEditingController(
      text: widget.inicial?.title.isNotEmpty == true
          ? widget.inicial!.title
          : (widget.inicial?.livroTitulo != null
              ? 'Ler ${widget.inicial!.livroTitulo}'
              : 'Rotina de leitura'));
  bool _salvando = false;

  static const _diasFolha = [
    (0, 'D'),
    (1, 'S'),
    (2, 'T'),
    (3, 'Q'),
    (4, 'Q'),
    (5, 'S'),
    (6, 'S'),
  ];

  @override
  void dispose() {
    _mensagem.dispose();
    super.dispose();
  }

  LembreteLeituraVacatio get _lembrete =>
      (widget.inicial ?? const LembreteLeituraVacatio()).copiar(
        title: _mensagem.text,
        timeOfDay: _hora,
        preset: _preset,
        daysOfWeek: _dias,
      );

  Future<void> _salvar() async {
    if (_salvando) return;
    if (_dias.isEmpty) {
      avisoSnackVacatio(context, 'Escolha ao menos 1 dia');
      return;
    }
    if (_mensagem.text.trim().isEmpty) {
      avisoSnackVacatio(context, 'A mensagem não pode estar vazia');
      return;
    }
    setState(() => _salvando = true);
    try {
      final id = await widget.fonte.salvarLeitura(_lembrete);
      final salvo = _lembrete.copiar(id: id);
      if (salvo.enabled) {
        await widget.agendador.agendarLeitura(salvo);
      } else {
        await widget.agendador.cancelarLeitura(id);
      }
      if (!mounted) return;
      avisoSnackVacatio(context, 'Lembrete salvo!');
      Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        avisoSnackVacatio(
            context, 'Erro ao salvar: ${e is StateError ? 'faça login' : e}');
      }
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  Future<void> _excluir() async {
    final inicial = widget.inicial;
    if (inicial?.id == null) return;
    final ok = await confirmarVacatio(context,
        titulo: 'Apagar este lembrete?', confirmar: 'Apagar');
    if (!ok || !mounted) return;
    try {
      await widget.fonte.excluirLeitura(inicial!);
      try {
        await widget.agendador.cancelarLeitura(inicial.id!);
      } catch (erro, stack) { registrarErroEstudos(erro, stack, 'lembretes'); }
    } catch (e) {
      if (mounted) {
        avisoSnackVacatio(
            context, 'Erro ao excluir: ${e is StateError ? 'faça login' : e}');
      }
      return;
    }
    if (!mounted) return;
    avisoSnackVacatio(context, 'Lembrete removido');
    Navigator.pop(context, true);
  }

  Widget _linha(
          IconData icone, String rotulo, String valor, VoidCallback aoTocar) =>
      InkWell(
        onTap: aoTocar,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(children: [
            Icon(icone, size: 20, color: corMutedTexto),
            const SizedBox(width: 12),
            Text(rotulo,
                style:
                    const TextStyle(fontSize: 14, fontWeight: FontWeight.w400)),
            const Spacer(),
            Flexible(
              child: Text(valor,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 14, color: corMutedTexto)),
            ),
            const SizedBox(width: 8),
            Icon(Icons.chevron_right,
                size: 16, color: corMutedTexto.withValues(alpha: .5)),
          ]),
        ),
      );

  Widget _cabecalhoSub(String titulo) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
        child: Row(children: [
          BotaoVoltarEstudos(onPressed: () => setState(() => _vista = 'main')),
          const SizedBox(width: 12),
          Text(titulo,
              style: const TextStyle(
                  fontFamily: 'PlusJakartaSans',
                  fontSize: 18,
                  fontWeight: FontWeight.w700)),
        ]),
      );

  Widget _confirmarSub() => Padding(
        padding: const EdgeInsets.all(16),
        child: SizedBox(
          width: double.infinity,
          height: 48,
          child: FilledButton(
            onPressed: () => setState(() => _vista = 'main'),
            style: FilledButton.styleFrom(
                backgroundColor: corPrincipal,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12))),
            child: const Text('Confirmar',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: MediaQuery.sizeOf(context).height * .9,
      child: Stack(children: [
        Column(children: [
          Container(
            width: 40,
            height: 6,
            margin: const EdgeInsets.only(top: 8, bottom: 4),
            decoration: BoxDecoration(
                color: corMutedTexto.withValues(alpha: .3),
                borderRadius: BorderRadius.circular(999)),
          ),
          Expanded(
            child: switch (_vista) {
              'horario' => _vistaHorario(),
              'repetir' => _vistaRepetir(),
              'mensagem' => _vistaMensagem(),
              _ => _vistaPrincipal(),
            },
          ),
        ]),
        Positioned(
          top: 12,
          right: 16,
          child: InkWell(
            onTap: () => Navigator.pop(context, false),
            customBorder: const CircleBorder(),
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                  color: corMuted.withValues(alpha: .8),
                  shape: BoxShape.circle),
              child: const Icon(Icons.close, size: 20, color: corMutedTexto),
            ),
          ),
        ),
      ]),
    );
  }

  Widget _vistaPrincipal() => Column(children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            children: [
              Text(
                  widget.inicial?.id != null
                      ? 'Editar Lembrete'
                      : 'Novo Lembrete',
                  style: const TextStyle(
                      fontFamily: 'PlusJakartaSans',
                      fontSize: 20,
                      fontWeight: FontWeight.w700)),
              const SizedBox(height: 2),
              const Text('Configure as opções do seu lembrete.',
                  style: TextStyle(fontSize: 14, color: corMutedTexto)),
              const SizedBox(height: 20),
              Container(
                decoration: BoxDecoration(
                  color: corMuted.withValues(alpha: .4),
                  border: Border.all(color: corBorda),
                  borderRadius: BorderRadius.circular(16),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(children: [
                  _linha(Icons.schedule_outlined, 'Horário', _hora,
                      () => setState(() => _vista = 'horario')),
                  const Divider(height: 1, indent: 16, endIndent: 16),
                  _linha(
                      Icons.calendar_month_outlined,
                      'Repetir',
                      rotuloPresetLembreteVacatio(_preset),
                      () => setState(() => _vista = 'repetir')),
                  const Divider(height: 1, indent: 16, endIndent: 16),
                  _linha(Icons.edit_outlined, 'Mensagem', _mensagem.text,
                      () => setState(() => _vista = 'mensagem')),
                ]),
              ),
              const SizedBox(height: 20),
              Opacity(
                opacity: .7,
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: corMuted.withValues(alpha: .4),
                    border: Border.all(color: corBorda),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(children: [
                    const Icon(Icons.smartphone_outlined,
                        size: 20, color: corMutedTexto),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Alarme no celular',
                                style: TextStyle(
                                    fontSize: 14, fontWeight: FontWeight.w400)),
                            SizedBox(height: 2),
                            Text('Notificação padrão ativada',
                                style: TextStyle(
                                    fontSize: 11, color: corMutedTexto)),
                          ]),
                    ),
                    const InterruptorLembreteVacatio(
                        valor: true, pequeno: true, aoMudar: null),
                  ]),
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: corBorda))),
          child: Row(children: [
            if (widget.inicial?.id != null) ...[
              InkWell(
                onTap: _excluir,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: corPrincipal.withValues(alpha: .1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.delete_outline,
                      size: 20, color: Color(0xFFF87171)),
                ),
              ),
              const SizedBox(width: 8),
            ],
            Expanded(
              child: SizedBox(
                height: 48,
                child: FilledButton(
                  onPressed: _salvando ? null : _salvar,
                  style: FilledButton.styleFrom(
                      backgroundColor: corPrincipal,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12))),
                  child: _salvando
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white))
                      : const Text('Salvar lembrete',
                          style: TextStyle(fontWeight: FontWeight.w400)),
                ),
              ),
            ),
          ]),
        ),
      ]);

  Widget _vistaHorario() {
    final partes = _hora.split(':');
    final atual = TimeOfDay(
        hour: int.tryParse(partes.first) ?? 20,
        minute: partes.length > 1 ? int.tryParse(partes[1]) ?? 0 : 0);
    return Column(children: [
      _cabecalhoSub('Horário'),
      Expanded(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 48),
          child: Center(
            child: InkWell(
              onTap: () async {
                final escolhida =
                    await showTimePicker(context: context, initialTime: atual);
                if (escolhida != null && mounted) {
                  setState(() =>
                      _hora = '${escolhida.hour.toString().padLeft(2, '0')}:'
                          '${escolhida.minute.toString().padLeft(2, '0')}');
                }
              },
              borderRadius: BorderRadius.circular(16),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 32),
                decoration: BoxDecoration(
                  color: corMuted.withValues(alpha: .4),
                  border: Border.all(color: corBorda),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(_hora,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 48,
                        fontFeatures: [FontFeature.tabularFigures()])),
              ),
            ),
          ),
        ),
      ),
      _confirmarSub(),
    ]);
  }

  Widget _vistaRepetir() => Column(children: [
        _cabecalhoSub('Repetir'),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
            children: [
              for (final (id, rotulo) in const [
                ('daily', 'Todos os dias'),
                ('weekdays', 'Dias da semana'),
                ('weekends', 'Fins de semana'),
                ('custom', 'Personalizado'),
              ])
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: InkWell(
                    onTap: () => setState(() {
                      _preset = id;
                      if (id != 'custom') {
                        _dias = diasDoPresetLembreteVacatio(id);
                      }
                    }),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 16),
                      decoration: BoxDecoration(
                        color: _preset == id
                            ? corPrincipal.withValues(alpha: .1)
                            : corMuted.withValues(alpha: .4),
                        border: Border.all(
                            color: _preset == id ? corPrincipal : corBorda),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(rotulo,
                          style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w400,
                              color: _preset == id
                                  ? corPrincipalClara
                                  : corTexto)),
                    ),
                  ),
                ),
              if (_preset == 'custom')
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Row(children: [
                    for (final (id, rotulo) in _diasFolha)
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 3),
                          child: AspectRatio(
                            aspectRatio: 1,
                            child: InkWell(
                              onTap: () => setState(() {
                                _dias = _dias.contains(id)
                                    ? _dias.where((d) => d != id).toList()
                                    : [..._dias, id];
                              }),
                              borderRadius: BorderRadius.circular(8),
                              child: Container(
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: _dias.contains(id)
                                      ? corPrincipal
                                      : corMuted,
                                  border: Border.all(
                                      color: _dias.contains(id)
                                          ? corPrincipal
                                          : corBorda),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(rotulo,
                                    style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w400,
                                        color: _dias.contains(id)
                                            ? Colors.white
                                            : corMutedTexto)),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ]),
                ),
            ],
          ),
        ),
        _confirmarSub(),
      ]);

  Widget _vistaMensagem() => Column(children: [
        _cabecalhoSub('Mensagem'),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: TextField(
              controller: _mensagem,
              maxLines: null,
              expands: true,
              textAlignVertical: TextAlignVertical.top,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                hintText: 'Ex: Preciso estudar Direito Penal...',
              ),
              style: const TextStyle(fontSize: 16),
            ),
          ),
        ),
        _confirmarSub(),
      ]);
}

/// /lembretes/preferencias, PreferenciasLembretes.tsx: sua conta com
/// fuso, horario padrao e interruptores, mais historico de disparos.
class TelaPreferenciasLembretesVacatio extends StatefulWidget {
  const TelaPreferenciasLembretesVacatio(
      {super.key, this.fonte, this.iniciais, this.historicoInicial});
  final FonteLembretesVacatio? fonte;
  final PreferenciasLembretesVacatio? iniciais;
  final List<DisparoLembreteVacatio>? historicoInicial;
  @override
  State<TelaPreferenciasLembretesVacatio> createState() =>
      _TelaPreferenciasLembretesVacatioState();
}

class _TelaPreferenciasLembretesVacatioState
    extends State<TelaPreferenciasLembretesVacatio> {
  late final FonteLembretesVacatio _fonte =
      widget.fonte ?? FonteLembretesSupabase();
  PreferenciasLembretesVacatio _prefs = const PreferenciasLembretesVacatio();
  late final TextEditingController _fuso =
      TextEditingController(text: _prefs.timezone);
  List<DisparoLembreteVacatio> _historico = const [];
  bool _carregando = true;
  bool _salvando = false;

  @override
  void initState() {
    super.initState();
    if (widget.iniciais != null) {
      _prefs = widget.iniciais!;
      _fuso.text = _prefs.timezone;
      _historico = widget.historicoInicial ?? const [];
      _carregando = false;
    } else {
      _carregar();
    }
  }

  @override
  void dispose() {
    _fuso.dispose();
    super.dispose();
  }

  Future<void> _carregar() async {
    try {
      final resultados = await Future.wait([
        _fonte.preferencias(),
        _fonte.historico(),
      ]);
      if (mounted) {
        setState(() {
          _prefs = resultados[0] as PreferenciasLembretesVacatio;
          _fuso.text = _prefs.timezone;
          _historico = resultados[1] as List<DisparoLembreteVacatio>;
          _carregando = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _carregando = false);
    }
  }

  Future<void> _salvar() async {
    setState(() => _salvando = true);
    try {
      await _fonte
          .salvarPreferencias(_prefs.copiar(timezone: _fuso.text.trim()));
      if (mounted) {
        avisoSnackVacatio(context, 'Preferências salvas.');
      }
    } catch (e) {
      if (mounted) {
        avisoSnackVacatio(context, e is StateError ? 'Faça login' : '$e');
      }
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  Widget _interruptor(String titulo, String descricao, bool valor,
          ValueChanged<bool> aoMudar) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(children: [
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(titulo,
                  style: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w400)),
              const SizedBox(height: 2),
              Text(descricao,
                  style: const TextStyle(fontSize: 12, color: corMutedTexto)),
            ]),
          ),
          Switch(
            value: valor,
            onChanged: aoMudar,
            activeThumbColor: Colors.white,
            activeTrackColor: corPrincipal,
          ),
        ]),
      );

  Icon _iconeStatus(String status) => switch (status) {
        'sent' => const Icon(Icons.check_circle_outline,
            size: 16, color: corVerdePessoal),
        'error' =>
          const Icon(Icons.cancel_outlined, size: 16, color: corPrincipal),
        _ => const Icon(Icons.warning_amber_outlined,
            size: 16, color: corAmbarPessoal),
      };

  String _dataHora(DateTime? data) {
    if (data == null) return '';
    final local = data.toLocal();
    return '${local.day.toString().padLeft(2, '0')}/'
        '${local.month.toString().padLeft(2, '0')}/${local.year}, '
        '${horaCurtaVacatio(local)}';
  }

  @override
  Widget build(BuildContext context) {
    final partes = _prefs.defaultTime.split(':');
    final horaPadrao = TimeOfDay(
        hour: int.tryParse(partes.first) ?? 9,
        minute: partes.length > 1 ? int.tryParse(partes[1]) ?? 0 : 0);
    return LayoutPessoalVacatio(
      titulo: 'Preferências de lembretes',
      corpo:
          _carregando ? const Center(child: CircularProgressIndicator()) : null,
      filhos: [
        _cartaoLembreteVacatio(
          filho:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Sua conta',
                style: TextStyle(
                    fontFamily: 'PlusJakartaSans',
                    fontSize: 18,
                    fontWeight: FontWeight.w700)),
            const SizedBox(height: 16),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Fuso horário',
                          style: TextStyle(
                              fontSize: 14, fontWeight: FontWeight.w400)),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _fuso,
                        decoration: const InputDecoration(
                            hintText: 'America/Sao_Paulo', isDense: true),
                        style: const TextStyle(fontSize: 14),
                      ),
                      const SizedBox(height: 4),
                      const Text('Detectado: America/Sao_Paulo',
                          style: TextStyle(fontSize: 11, color: corMutedTexto)),
                    ]),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Horário padrão',
                          style: TextStyle(
                              fontSize: 14, fontWeight: FontWeight.w400)),
                      const SizedBox(height: 6),
                      InkWell(
                        onTap: () async {
                          final escolhida = await showTimePicker(
                              context: context, initialTime: horaPadrao);
                          if (escolhida != null && mounted) {
                            setState(() => _prefs = _prefs.copiar(
                                defaultTime:
                                    '${escolhida.hour.toString().padLeft(2, '0')}:'
                                    '${escolhida.minute.toString().padLeft(2, '0')}'));
                          }
                        },
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          height: 44,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          alignment: Alignment.centerLeft,
                          decoration: BoxDecoration(
                            color: corMuted,
                            border: Border.all(color: corBorda),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(_prefs.defaultTime,
                              style: const TextStyle(fontSize: 14)),
                        ),
                      ),
                    ]),
              ),
            ]),
            const SizedBox(height: 12),
            _interruptor(
                'Push (celular)',
                'Notificações no aparelho.',
                _prefs.pushEnabled,
                (v) => setState(() => _prefs = _prefs.copiar(pushEnabled: v))),
            _interruptor(
                'WhatsApp (Horus)',
                'Requer número verificado no Horus.',
                _prefs.horusEnabled,
                (v) => setState(() => _prefs = _prefs.copiar(horusEnabled: v))),
            _interruptor(
                'Avisar quando um envio falhar',
                'Cria um aviso no app se push/WhatsApp não sair '
                    'mesmo após novas tentativas.',
                _prefs.failureAlerts,
                (v) =>
                    setState(() => _prefs = _prefs.copiar(failureAlerts: v))),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 44,
              child: FilledButton(
                onPressed: _salvando ? null : _salvar,
                style: FilledButton.styleFrom(
                    backgroundColor: corPrincipal,
                    foregroundColor: Colors.white),
                child: _salvando
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white))
                    : const Text('Salvar preferências'),
              ),
            ),
          ]),
        ),
        const SizedBox(height: 32),
        const Text('Histórico de disparos',
            style: TextStyle(
                fontFamily: 'PlusJakartaSans',
                fontSize: 18,
                fontWeight: FontWeight.w700)),
        const SizedBox(height: 4),
        const Text('Últimos 50 envios de qualquer lembrete seu.',
            style: TextStyle(fontSize: 12, color: corMutedTexto)),
        const SizedBox(height: 12),
        if (_historico.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: corCard.withValues(alpha: .4),
              border: Border.all(color: corBorda),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(children: [
              Icon(Icons.schedule_outlined,
                  size: 24, color: corMutedTexto.withValues(alpha: .4)),
              const SizedBox(height: 8),
              const Text('Nenhum disparo registrado ainda.',
                  style: TextStyle(fontSize: 14, color: corMutedTexto)),
            ]),
          )
        else
          for (final disparo in _historico)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: corCard,
                  border: Border.all(color: corBorda),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: _iconeStatus(disparo.status)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                  disparo.artigoTitulo ??
                                      disparo.livroTitulo ??
                                      'Lembrete',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w400)),
                              Text(
                                  '${disparo.rotuloTipo} · ${disparo.canal} · '
                                  '${_dataHora(disparo.criadoEm)}'
                                  '${disparo.retry > 0 ? ' · retry ${disparo.retry}' : ''}',
                                  style: const TextStyle(
                                      fontSize: 12, color: corMutedTexto)),
                              if (disparo.status != 'sent' &&
                                  disparo.erro != null)
                                Padding(
                                  padding: const EdgeInsets.only(top: 4),
                                  child: Text(disparo.erro!,
                                      style: const TextStyle(
                                          fontSize: 12,
                                          color: corPrincipalClara)),
                                ),
                            ]),
                      ),
                    ]),
              ),
            ),
      ],
    );
  }
}
