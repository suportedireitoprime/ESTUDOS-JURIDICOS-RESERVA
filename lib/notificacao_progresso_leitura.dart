// Notificacao local com barra de porcentagem, regra 699,
// ordem de Wesley em 2026-12-31 as 05h34: continuar livro,
// e-book e audiobook na notificacao local do aparelho, com
// a barra de porcentagem junto na barra de notificacao,
// titulo, pagina ou capitulo onde parou e clique abrindo a
// Biblioteca para retomar.
//
// A barra e o showProgress do Android, o mesmo desenho ja
// provado no download Offline da regra 539, agora com a
// porcentagem lida ou ouvida parada no lugar, sem fingir
// download: ongoing desligado, a pessoa descarta quando
// quiser. No iOS nao existe barra de progresso em
// notificacao local, limite do sistema: a porcentagem vai
// no texto e no subtitulo, sem barra inventada.
//
// Local de verdade: agendada no aparelho no horario do
// cronograma da pessoa regra 698, 18h30 audiobook e 19h30
// livro no piloto, sem depender do servidor na hora de
// disparar. A leitura dos dados acontece na abertura do
// aplicativo, que reagenda a proxima ocorrencia com a
// porcentagem fresca. Silencio se ja leu ou ouviu hoje,
// preferencia por tipo da tabela push_cronograma_pessoa e
// teto de 2 pessoais por dia contando os envios do servidor
// em push_envios_gerais mais os locais ja agendados para
// hoje neste aparelho. O servidor para de enviar estes
// dois tipos na funcao push-cronograma, para nao duplicar:
// quem entrega livro e audiobook e a local, com barra.
// Piloto so na conta de Wesley: so agenda com linha
// piloto=true, igual ao servidor. Valer para todos e
// decisao dele junto da tela de preferencias.
import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'conta_servicos.dart' show LembreteService;
import 'inicializacao.dart';
import 'registro_erros.dart';

/// Item em andamento que vira notificacao com barra.
class ItemProgressoLeitura {
  const ItemProgressoLeitura({
    required this.tipo,
    required this.titulo,
    required this.percentual,
    this.paginaAtual,
    this.totalPaginas,
    this.atualizadoEm,
  });

  /// continuar_livro ou audiobook, igual ao cronograma 698.
  final String tipo;
  final String titulo;

  /// Porcentagem de 0 a 100, ja normalizada.
  final int percentual;
  final int? paginaAtual;
  final int? totalPaginas;
  final DateTime? atualizadoEm;

  bool get emAndamento => percentual > 0 && percentual < 100;
}

/// Porcentagem do livro: coluna percentual do banco ja e de
/// 0 a 100, com trava no schema. Sem ela, pagina sobre
/// total. Nada inventado sem pagina nem percentual.
int percentualLivro({num? percentual, num? pagina, num? total}) {
  if (percentual != null && percentual > 0) {
    return percentual.round().clamp(0, 100);
  }
  final p = pagina?.toDouble() ?? 0;
  final t = total?.toDouble() ?? 0;
  if (p <= 0 || t <= 0) return 0;
  return (p / t * 100).round().clamp(0, 100);
}

/// Porcentagem do audiobook: a conta guarda fracao de 0 a 1,
/// como a tela le com clamp 0 a 1, e valor acima de 1 ja e
/// porcentagem pronta. Normaliza os dois sem inventar.
int percentualAudiobook(num? valor) {
  final v = valor?.toDouble() ?? 0;
  if (v <= 0) return 0;
  if (v <= 1) return (v * 100).round().clamp(0, 100);
  return v.round().clamp(0, 100);
}

/// Titulo e corpo da notificacao, funcao pura para a trava.
/// A porcentagem aparece no corpo nos dois sistemas e na
/// barra so no Android.
({String titulo, String corpo}) textoProgressoLeitura(
  ItemProgressoLeitura item,
) {
  if (item.tipo == 'audiobook') {
    return (
      titulo: 'Continue ouvindo',
      corpo:
          '${item.titulo} parou em ${item.percentual} por cento. '
          'Toque para continuar de onde parou.',
    );
  }
  final pagina = item.paginaAtual != null && item.paginaAtual! > 0
      ? ' Voce parou na pagina ${item.paginaAtual}'
            '${item.totalPaginas != null && item.totalPaginas! > 0 ? ' de ${item.totalPaginas}' : ''}.'
      : '';
  return (
    titulo: 'Continue seu livro',
    corpo:
        '${item.titulo} esta em ${item.percentual} por cento.$pagina '
        'Toque para continuar lendo.',
  );
}

/// Decisao de agendar, funcao pura para a trava: devolve o
/// instante da proxima ocorrencia ou null para silencio,
/// com o motivo nomeado. Teto de 2 pessoais por dia fora
/// boletins, contando servidor e local, regra 698.
({DateTime? quando, String motivo}) decidirNotificacaoProgresso({
  required DateTime agora,
  required int hora,
  required int minuto,
  required bool ativo,
  required bool piloto,
  required ItemProgressoLeitura? item,
  required int pessoaisHoje,
}) {
  if (!piloto) return (quando: null, motivo: 'fora_do_piloto');
  if (!ativo) return (quando: null, motivo: 'tipo_desligado');
  if (item == null || !item.emAndamento) {
    return (quando: null, motivo: 'nada_em_andamento');
  }
  final hoje = DateTime(agora.year, agora.month, agora.day);
  final atualizado = item.atualizadoEm?.toLocal();
  final jaFezHoje =
      atualizado != null &&
      DateTime(atualizado.year, atualizado.month, atualizado.day) == hoje;
  var quando = DateTime(agora.year, agora.month, agora.day, hora, minuto);
  if (!quando.isAfter(agora) || jaFezHoje) {
    // Ja passou do horario ou ja leu e ouviu hoje: silencio
    // hoje, proxima ocorrencia amanha no mesmo horario,
    // reagendada na abertura com a porcentagem fresca.
    quando = quando.add(const Duration(days: 1));
    return (quando: quando, motivo: jaFezHoje ? 'ja_fez_hoje' : 'amanha');
  }
  if (pessoaisHoje >= 2) {
    return (
      quando: quando.add(const Duration(days: 1)),
      motivo: 'teto_de_2_hoje',
    );
  }
  return (quando: quando, motivo: 'hoje');
}

class NotificacaoProgressoLeitura {
  static const idLivro = 3101;
  static const idAudiobook = 3102;
  static const _kAgendados = 'notif_progresso_local_agendados_v1';

  static int idDoTipo(String tipo) =>
      tipo == 'audiobook' ? idAudiobook : idLivro;

  /// Reagenda livro e audiobook na abertura do aplicativo.
  /// Sem sessao, sem linha do cronograma ou fora do piloto,
  /// cancela o que estiver agendado e nao mostra nada.
  static Future<void> reagendar() async {
    if (kIsWeb) return;
    try {
      await InicializacaoEstudos.pronta;
      final cliente = Supabase.instance.client;
      final uid = cliente.auth.currentUser?.id;
      if (uid == null) {
        // Sem sessao nada fica agendado da conta anterior.
        await LembreteService.cancelarProgressoLocal(idLivro);
        await LembreteService.cancelarProgressoLocal(idAudiobook);
        return;
      }
      final linhas = await cliente
          .from('push_cronograma_pessoa')
          .select('tipo,ativo,horario,piloto')
          .eq('user_id', uid)
          .inFilter('tipo', ['continuar_livro', 'audiobook']);
      final prefs = await SharedPreferences.getInstance();
      final agora = DateTime.now();
      final hoje = _dia(agora);
      // Locais ja agendados para hoje neste aparelho contam
      // no teto junto dos envios do servidor.
      final agendados = <String, String>{};
      for (final entrada in prefs.getStringList(_kAgendados) ?? const []) {
        final partes = entrada.split('|');
        if (partes.length == 2 && partes[1] == hoje) {
          agendados[partes[0]] = partes[1];
        }
      }
      final doServidor = await _pessoaisHojeServidor(cliente, uid, hoje);
      final novosAgendados = <String>[];
      // Tipo sem linha no cronograma nao fica agendado de
      // uma abertura anterior.
      final tiposPresentes = {
        for (final linha in linhas as List) '${(linha as Map)['tipo']}',
      };
      for (final tipo in ['continuar_livro', 'audiobook']) {
        if (!tiposPresentes.contains(tipo)) {
          await LembreteService.cancelarProgressoLocal(idDoTipo(tipo));
        }
      }
      for (final linha in linhas as List) {
        final mapa = Map<String, dynamic>.from(linha as Map);
        final tipo = '${mapa['tipo']}';
        final item = tipo == 'audiobook'
            ? await _audiobookEmAndamento(cliente, uid)
            : await _livroEmAndamento(cliente, uid);
        final partes = '${mapa['horario'] ?? ''}'.split(':');
        final outrosLocaisHoje = agendados.keys
            .where((t) => t != tipo)
            .length;
        final decisao = decidirNotificacaoProgresso(
          agora: agora,
          hora: int.tryParse(partes.first) ?? 19,
          minuto: partes.length > 1 ? int.tryParse(partes[1]) ?? 30 : 30,
          ativo: mapa['ativo'] == true,
          piloto: mapa['piloto'] == true,
          item: item,
          pessoaisHoje: doServidor + outrosLocaisHoje,
        );
        await LembreteService.cancelarProgressoLocal(idDoTipo(tipo));
        final quando = decisao.quando;
        if (quando == null || item == null) continue;
        final texto = textoProgressoLeitura(item);
        await LembreteService.agendarProgressoLocal(
          id: idDoTipo(tipo),
          titulo: texto.titulo,
          corpo: texto.corpo,
          percentual: item.percentual,
          quando: quando,
          caminho: '/biblioteca',
        );
        if (_dia(quando) == hoje) {
          novosAgendados.add('$tipo|$hoje');
          agendados[tipo] = hoje;
        }
      }
      await prefs.setStringList(_kAgendados, novosAgendados);
    } catch (erro, pilha) {
      registrarErroEstudos(erro, pilha, 'notificacao-progresso-leitura');
    }
  }

  static String _dia(DateTime data) =>
      '${data.year}-${data.month.toString().padLeft(2, '0')}-'
      '${data.day.toString().padLeft(2, '0')}';

  /// Envios pessoais de hoje que o servidor ja fez, lidos da
  /// trava unica. O dono le a propria linha, RLS regra 545.
  static Future<int> _pessoaisHojeServidor(
    SupabaseClient cliente,
    String uid,
    String hoje,
  ) async {
    try {
      final linhas = await cliente
          .from('push_envios_gerais')
          .select('automation_key')
          .eq('user_id', uid)
          .eq('status', 'enviado')
          .ilike('automation_key', 'cronograma:%:$hoje');
      return (linhas as List).length;
    } catch (_) {
      return 0;
    }
  }

  static Future<ItemProgressoLeitura?> _livroEmAndamento(
    SupabaseClient cliente,
    String uid,
  ) async {
    final linha = await cliente
        .from('biblioteca_leitura_progresso')
        .select('titulo,pagina_atual,total_paginas,percentual,updated_at')
        .eq('user_id', uid)
        .gt('percentual', 0)
        .lt('percentual', 100)
        .order('updated_at', ascending: false)
        .limit(1)
        .maybeSingle();
    if (linha == null) return null;
    final titulo = '${linha['titulo'] ?? ''}'.trim();
    if (titulo.isEmpty) return null;
    return ItemProgressoLeitura(
      tipo: 'continuar_livro',
      titulo: titulo,
      percentual: percentualLivro(
        percentual: linha['percentual'] as num?,
        pagina: linha['pagina_atual'] as num?,
        total: linha['total_paginas'] as num?,
      ),
      paginaAtual: (linha['pagina_atual'] as num?)?.toInt(),
      totalPaginas: (linha['total_paginas'] as num?)?.toInt(),
      atualizadoEm: DateTime.tryParse('${linha['updated_at'] ?? ''}'),
    );
  }

  static Future<ItemProgressoLeitura?> _audiobookEmAndamento(
    SupabaseClient cliente,
    String uid,
  ) async {
    final linha = await cliente
        .from('audiobooks_progresso')
        .select('slug,percentual,concluido,ultimo_play_em')
        .eq('user_id', uid)
        .eq('concluido', false)
        .gt('percentual', 0)
        .order('ultimo_play_em', ascending: false, nullsFirst: false)
        .limit(1)
        .maybeSingle();
    if (linha == null) return null;
    final slug = '${linha['slug'] ?? ''}'.trim();
    if (slug.isEmpty) return null;
    final nome = slug
        .replaceAll('-', ' ')
        .split(' ')
        .where((p) => p.isNotEmpty)
        .map((p) => '${p[0].toUpperCase()}${p.substring(1)}')
        .join(' ');
    return ItemProgressoLeitura(
      tipo: 'audiobook',
      titulo: nome,
      percentual: percentualAudiobook(linha['percentual'] as num?),
      atualizadoEm: DateTime.tryParse('${linha['ultimo_play_em'] ?? ''}'),
    );
  }
}
