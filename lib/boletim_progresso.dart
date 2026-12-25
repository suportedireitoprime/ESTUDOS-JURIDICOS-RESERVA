// Progresso e visto completo dos boletins, pedido de Wesley em
// 2026-12-23 as 21:43, emenda da regra 533.
//
// Criterio claro de visto completo, nunca so abrir: concluiu a
// ultima cena, ou concluiu pelo menos 90 por cento das cenas.
// Cena pulada pelo botao proxima nao conta como concluida.
// Progresso fica no aparelho e na conta, tabela
// boletim_progresso com RLS do dono, e o visto completo tambem
// entra no estado das notificacoes como boletim-visto:<id>,
// para a bolinha do sino, a central e o aviso flutuante nao
// repetirem quem ja viu o boletim inteiro. Arquivo leve, sem
// importar boletins.dart deferred.
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_config.dart';
import 'notificacoes_conta.dart';
import 'registro_erros.dart';

const chaveProgressoBoletinsAparelho = 'boletins_progresso_v1';
const fracaoMinimaVistoCompletoBoletim = 0.9;

String chaveVistoCompletoBoletim(String boletimId) =>
    'boletim-visto:$boletimId';

/// Visto completo pelo criterio da regra 533: ultima cena
/// concluida ou 90 por cento das cenas concluidas. Abrir o
/// player e pular cenas nao marca visto.
bool boletimVistoCompleto({
  required Set<int> cenasConcluidas,
  required int totalCenas,
}) {
  if (totalCenas <= 0 || cenasConcluidas.isEmpty) return false;
  if (cenasConcluidas.contains(totalCenas - 1)) return true;
  final validas = cenasConcluidas.where((i) => i >= 0 && i < totalCenas).length;
  return validas / totalCenas >= fracaoMinimaVistoCompletoBoletim;
}

class ProgressoBoletim {
  const ProgressoBoletim({
    required this.boletimId,
    required this.cenaAtual,
    required this.totalCenas,
    required this.cenasConcluidas,
    required this.completo,
    this.atualizadoEm,
  });

  final String boletimId;

  /// Cena para retomar onde parou. Completo volta para o inicio
  /// quando a pessoa quiser rever.
  final int cenaAtual;
  final int totalCenas;
  final Set<int> cenasConcluidas;
  final bool completo;
  final DateTime? atualizadoEm;

  int get cenaRetomar =>
      completo ? 0 : cenaAtual.clamp(0, totalCenas <= 0 ? 0 : totalCenas - 1);

  Map<String, dynamic> toJson() => {
    'boletim_id': boletimId,
    'cena_atual': cenaAtual,
    'total_cenas': totalCenas,
    'cenas_concluidas': cenasConcluidas.toList()..sort(),
    'completo': completo,
    'atualizado_em': atualizadoEm?.toUtc().toIso8601String(),
  };

  factory ProgressoBoletim.fromJson(Map<String, dynamic> j) {
    final concluidas = ((j['cenas_concluidas'] as List?) ?? [])
        .map((e) => (e as num?)?.toInt())
        .whereType<int>()
        .toSet();
    final total = (j['total_cenas'] as num?)?.toInt() ?? 0;
    return ProgressoBoletim(
      boletimId: '${j['boletim_id'] ?? ''}',
      cenaAtual: (j['cena_atual'] as num?)?.toInt() ?? 0,
      totalCenas: total,
      cenasConcluidas: concluidas,
      completo:
          j['completo'] == true ||
          boletimVistoCompleto(cenasConcluidas: concluidas, totalCenas: total),
      atualizadoEm: DateTime.tryParse('${j['atualizado_em'] ?? ''}'),
    );
  }

  ProgressoBoletim mesclar(ProgressoBoletim outro) {
    final concluidas = {...cenasConcluidas, ...outro.cenasConcluidas};
    final total = totalCenas > outro.totalCenas ? totalCenas : outro.totalCenas;
    final maisNovo =
        (outro.atualizadoEm ?? DateTime(2000)).isAfter(
          atualizadoEm ?? DateTime(2000),
        )
        ? outro
        : this;
    return ProgressoBoletim(
      boletimId: boletimId,
      cenaAtual: maisNovo.cenaAtual,
      totalCenas: total,
      cenasConcluidas: concluidas,
      completo:
          completo ||
          outro.completo ||
          boletimVistoCompleto(cenasConcluidas: concluidas, totalCenas: total),
      atualizadoEm: maisNovo.atualizadoEm,
    );
  }
}

Future<Map<String, ProgressoBoletim>> _progressoAparelho() async {
  final prefs = await SharedPreferences.getInstance();
  final raw = prefs.getString(chaveProgressoBoletinsAparelho);
  if (raw == null || raw.isEmpty) return {};
  try {
    final mapa = (jsonDecode(raw) as Map).cast<String, dynamic>();
    return {
      for (final e in mapa.entries)
        e.key: ProgressoBoletim.fromJson(
          (e.value as Map).cast<String, dynamic>(),
        ),
    };
  } catch (_) {
    return {};
  }
}

Future<void> _gravarAparelho(Map<String, ProgressoBoletim> mapa) async {
  final prefs = await SharedPreferences.getInstance();
  // Teto de 200 boletins guardados, mais novos primeiro.
  final ordenados = mapa.values.toList()
    ..sort(
      (a, b) => (b.atualizadoEm ?? DateTime(2000)).compareTo(
        a.atualizadoEm ?? DateTime(2000),
      ),
    );
  await prefs.setString(
    chaveProgressoBoletinsAparelho,
    jsonEncode({for (final p in ordenados.take(200)) p.boletimId: p.toJson()}),
  );
}

/// Progresso do aparelho mesclado com o da conta. Sem login ou
/// sem tabela, vale o aparelho, sem erro na tela.
Future<Map<String, ProgressoBoletim>> progressoBoletinsEstudos() async {
  final mapa = await _progressoAparelho();
  if (supabaseAnonKeyVacatio.isEmpty) return mapa;
  try {
    final cliente = Supabase.instance.client;
    final usuario = cliente.auth.currentUser;
    if (usuario == null) return mapa;
    final linhas = await cliente
        .from('boletim_progresso')
        .select(
          'boletim_id,cena_atual,total_cenas,cenas_concluidas,completo,atualizado_em',
        )
        .eq('user_id', usuario.id)
        .order('atualizado_em', ascending: false)
        .limit(200);
    for (final r in (linhas as List).whereType<Map>()) {
      final p = ProgressoBoletim.fromJson(r.cast<String, dynamic>());
      if (p.boletimId.isEmpty) continue;
      mapa[p.boletimId] = mapa[p.boletimId]?.mesclar(p) ?? p;
    }
    // Visto completo vindo do estado das notificacoes, gravado
    // em outro aparelho, tambem conta.
    final estado = await estadoNotificacoesEstudos();
    for (final id in estado.lidas) {
      if (!id.startsWith('boletim-visto:')) continue;
      final boletimId = id.substring('boletim-visto:'.length);
      final atual = mapa[boletimId];
      if (atual != null && !atual.completo) {
        mapa[boletimId] = ProgressoBoletim(
          boletimId: boletimId,
          cenaAtual: atual.cenaAtual,
          totalCenas: atual.totalCenas,
          cenasConcluidas: atual.cenasConcluidas,
          completo: true,
          atualizadoEm: atual.atualizadoEm,
        );
      } else if (atual == null) {
        mapa[boletimId] = ProgressoBoletim(
          boletimId: boletimId,
          cenaAtual: 0,
          totalCenas: 0,
          cenasConcluidas: const {},
          completo: true,
        );
      }
    }
    await _gravarAparelho(mapa);
  } catch (erro, stack) {
    registrarErroEstudos(erro, stack, 'boletim_progresso_ler');
  }
  return mapa;
}

/// Grava progresso no aparelho e na conta. Completo tambem
/// marca boletim-visto e a notificacao do boletim como lida,
/// para sino, central e aviso nao repetirem.
Future<ProgressoBoletim> gravarProgressoBoletim(ProgressoBoletim p) async {
  final mapa = await _progressoAparelho();
  final mesclado = mapa[p.boletimId]?.mesclar(p) ?? p;
  mapa[p.boletimId] = mesclado;
  await _gravarAparelho(mapa);
  if (mesclado.completo) {
    await gravarEstadoNotificacoesEstudos(
      lidas: {
        chaveVistoCompletoBoletim(p.boletimId),
        'boletim:${p.boletimId}',
        'boletim-aviso:${p.boletimId}',
      },
    );
  }
  if (supabaseAnonKeyVacatio.isEmpty) return mesclado;
  try {
    final cliente = Supabase.instance.client;
    final usuario = cliente.auth.currentUser;
    if (usuario == null) return mesclado;
    await cliente.from('boletim_progresso').upsert({
      'user_id': usuario.id,
      'boletim_id': mesclado.boletimId,
      'cena_atual': mesclado.cenaAtual,
      'total_cenas': mesclado.totalCenas,
      'cenas_concluidas': mesclado.cenasConcluidas.toList()..sort(),
      'completo': mesclado.completo,
      'atualizado_em': DateTime.now().toUtc().toIso8601String(),
    }, onConflict: 'user_id,boletim_id');
  } catch (erro, stack) {
    registrarErroEstudos(erro, stack, 'boletim_progresso_gravar');
  }
  return mesclado;
}
