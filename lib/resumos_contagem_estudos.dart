// Contagens reais vindas do servidor, sem mapa fixo e sem
// zero falso na tela.
//
// Tres RPCs do Supabase Estudos alimentam as telas que antes
// liam quantidade de mapa embutido no aplicativo:
//
//   audioaulas_resumo_leis()
//     lei_slug, total numerados, com_audioaula, com_narracao
//   sumulas_resumo_tribunais()
//     tribunal, tipo, total, com_audio
//   pilulas_lei_area_resumo()
//     lei_id, area_id, total
//
// Regra unica de reserva: RPC que falha, nao existe ainda ou
// volta vazia nao vira zero. Quem chamou mantem o comportamento
// atual com reserva datada nomeada no codigo, ou omite o numero
// ate o banco responder. Zero so aparece quando o banco contou
// zero de verdade naquela linha.
//
// A leitura de coluna e tolerante a grafia, total, total_cards,
// total_numerados e irmaos, porque a RPC nasce no servidor em
// paralelo e o aplicativo nao pode quebrar por nome de coluna.
import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_config.dart';

/// Data da ultima contagem conferida no banco que serve de
/// reserva quando a RPC nao responde, 2026-12-29.
const dataReservaContagensEstudos = '2026-12-29';

/// Reserva datada da Lei Seca em audio, conferida em
/// 2026-12-29: 14.038 audioaulas em 150 leis e 20.676 artigos
/// com audio somando audioaula e narracao em 170 leis. So o
/// total agregado e reserva, contagem por lei sem RPC e numero
/// omitido, nunca o 3 fixo dos pilotos antigos.
const totalAudioaulasReservaEstudos = 14038;
const leisComAudioaulaReservaEstudos = 150;
const totalArtigosComAudioReservaEstudos = 20676;
const leisComAudioReservaEstudos = 170;

/// Cliente Supabase quando a build tem chave publica e o
/// Supabase ja inicializou. Null e reserva honesta de quem
/// chamou, nunca erro na cara da pessoa.
SupabaseClient? _clienteResumos() {
  if (supabaseAnonKeyVacatio.isEmpty) return null;
  try {
    return Supabase.instance.client;
  } catch (_) {
    return null;
  }
}

String _textoResumo(Object? valor) => valor?.toString().trim() ?? '';

int _inteiroResumo(Object? valor) =>
    valor is num ? valor.toInt() : int.tryParse(_textoResumo(valor)) ?? 0;

/// Primeiro inteiro presente entre os nomes aceitos da coluna.
/// Null quando nenhum nome veio na linha, para zero contado nao
/// se confundir com coluna ausente.
int? _inteiroDe(Map<String, dynamic> linha, List<String> nomes) {
  for (final nome in nomes) {
    if (linha.containsKey(nome) && linha[nome] != null) {
      return _inteiroResumo(linha[nome]);
    }
  }
  return null;
}

List<Map<String, dynamic>> _linhasResumo(Object? bruto) => bruto is List
    ? [
        for (final linha in bruto)
          if (linha is Map) Map<String, dynamic>.from(linha),
      ]
    : const [];

/// Chama a RPC com prazo curto. Falha, prazo estourado, RPC
/// ainda nao aplicada no servidor ou resposta vazia voltam
/// lista vazia e quem chamou usa a reserva datada.
Future<List<Map<String, dynamic>>> _rpcResumo(String nome) async {
  final cliente = _clienteResumos();
  if (cliente == null) return const [];
  try {
    final bruto = await cliente.rpc(nome).timeout(const Duration(seconds: 10));
    return _linhasResumo(bruto);
  } catch (_) {
    return const [];
  }
}

/// Resumo de audio de uma lei da Lei Seca, contado no servidor.
class ResumoAudioLeiEstudos {
  const ResumoAudioLeiEstudos({
    required this.leiSlug,
    required this.totalNumerados,
    required this.comAudioaula,
    required this.comNarracao,
  });

  final String leiSlug;

  /// Artigos numerados da lei no banco, denominador da tela.
  final int totalNumerados;

  /// Artigos com audioaula pronta, formato do art. 13 do CP.
  final int comAudioaula;

  /// Artigos com narracao pronta, leitura do artigo.
  final int comNarracao;

  /// Artigos com algum audio. Audioaula e narracao podem morar
  /// no mesmo artigo, entao a soma nunca passa do total
  /// numerado quando ele veio contado.
  int get comAudio {
    final soma = comAudioaula + comNarracao;
    if (totalNumerados > 0 && soma > totalNumerados) {
      return totalNumerados;
    }
    return soma;
  }
}

/// Le as linhas de audioaulas_resumo_leis. Linha sem slug sai,
/// linha com zero contado fica, porque zero do banco e fato.
Map<String, ResumoAudioLeiEstudos> resumoAudioLeisDeLinhas(
  Iterable<Map<String, dynamic>> linhas,
) {
  final mapa = <String, ResumoAudioLeiEstudos>{};
  for (final linha in linhas) {
    final slug = _textoResumo(
      linha['lei_slug'] ?? linha['slug'] ?? linha['lei_id'],
    ).toLowerCase();
    if (slug.isEmpty) continue;
    mapa[slug] = ResumoAudioLeiEstudos(
      leiSlug: slug,
      totalNumerados:
          _inteiroDe(linha, const [
            'total_numerados',
            'total_artigos',
            'total',
            'numerados',
          ]) ??
          0,
      comAudioaula:
          _inteiroDe(linha, const [
            'com_audioaula',
            'total_audioaulas',
            'audioaulas',
            'com_audio_aula',
          ]) ??
          0,
      comNarracao:
          _inteiroDe(linha, const [
            'com_narracao',
            'total_narracoes',
            'narracoes',
            'com_narracoes',
          ]) ??
          0,
    );
  }
  return mapa;
}

Map<String, ResumoAudioLeiEstudos>? _cacheResumoAudioLeis;
Future<Map<String, ResumoAudioLeiEstudos>>? _buscaResumoAudioLeis;

/// Resumo de audio por lei, da RPC audioaulas_resumo_leis, com
/// cache de sessao. Mapa vazio e RPC sem resposta, quem chamou
/// usa a reserva datada e omite contagem por lei.
Future<Map<String, ResumoAudioLeiEstudos>> carregarResumoAudioLeis() {
  final emCache = _cacheResumoAudioLeis;
  if (emCache != null) return Future.value(emCache);
  return _buscaResumoAudioLeis ??= () async {
    final mapa = resumoAudioLeisDeLinhas(
      await _rpcResumo('audioaulas_resumo_leis'),
    );
    _buscaResumoAudioLeis = null;
    if (mapa.isNotEmpty) _cacheResumoAudioLeis = mapa;
    return mapa;
  }();
}

/// Resumo de sumulas de um tribunal e tipo, contado no servidor.
class ResumoSumulasTribunalEstudos {
  const ResumoSumulasTribunalEstudos({
    required this.tribunal,
    required this.tipo,
    required this.total,
    required this.comAudio,
  });

  final String tribunal;
  final String tipo;

  /// Sumulas da colecao no banco, denominador do catalogo.
  final int total;

  /// Sumulas com audioaula pronta, denominador do progresso,
  /// porque so essas a pessoa consegue concluir ouvindo.
  final int comAudio;
}

/// Le as linhas de sumulas_resumo_tribunais, chave
/// tribunal|tipo em caixa baixa.
Map<String, ResumoSumulasTribunalEstudos> resumoSumulasDeLinhas(
  Iterable<Map<String, dynamic>> linhas,
) {
  final mapa = <String, ResumoSumulasTribunalEstudos>{};
  for (final linha in linhas) {
    final tribunal = _textoResumo(linha['tribunal']).toUpperCase();
    final tipo = _textoResumo(linha['tipo']).toLowerCase();
    if (tribunal.isEmpty || tipo.isEmpty) continue;
    mapa['${tribunal.toLowerCase()}|$tipo'] = ResumoSumulasTribunalEstudos(
      tribunal: tribunal,
      tipo: tipo,
      total:
          _inteiroDe(linha, const ['total', 'total_sumulas', 'quantidade']) ??
          0,
      comAudio:
          _inteiroDe(linha, const [
            'com_audio',
            'total_com_audio',
            'com_audioaula',
            'audioaulas',
          ]) ??
          0,
    );
  }
  return mapa;
}

/// Soma o resumo das colecoes pedidas, por exemplo Vinculantes
/// junta vinculante e proposta_vinculante do STF. Null quando
/// nenhuma das colecoes veio na RPC, para a tela manter a
/// reserva datada em vez de mostrar zero.
({int total, int comAudio})? somarResumoSumulas(
  Map<String, ResumoSumulasTribunalEstudos> resumo, {
  required String tribunal,
  required List<String> tipos,
}) {
  var total = 0;
  var comAudio = 0;
  var achou = false;
  for (final tipo in tipos) {
    final linha = resumo['${tribunal.toLowerCase()}|${tipo.toLowerCase()}'];
    if (linha == null) continue;
    achou = true;
    total += linha.total;
    comAudio += linha.comAudio;
  }
  if (!achou) return null;
  return (total: total, comAudio: comAudio);
}

Map<String, ResumoSumulasTribunalEstudos>? _cacheResumoSumulas;
Future<Map<String, ResumoSumulasTribunalEstudos>>? _buscaResumoSumulas;

/// Resumo de sumulas por tribunal e tipo, da RPC
/// sumulas_resumo_tribunais, com cache de sessao. Mapa vazio e
/// RPC sem resposta, quem chamou mantem a reserva datada.
Future<Map<String, ResumoSumulasTribunalEstudos>>
carregarResumoSumulasTribunais() {
  final emCache = _cacheResumoSumulas;
  if (emCache != null) return Future.value(emCache);
  return _buscaResumoSumulas ??= () async {
    final mapa = resumoSumulasDeLinhas(
      await _rpcResumo('sumulas_resumo_tribunais'),
    );
    _buscaResumoSumulas = null;
    if (mapa.isNotEmpty) _cacheResumoSumulas = mapa;
    return mapa;
  }();
}

/// Ligacao de uma lei com a area dela nas Pilulas, contada no
/// servidor a partir de pilulas_catalogo.
class ResumoPilulasLeiAreaEstudos {
  const ResumoPilulasLeiAreaEstudos({
    required this.leiId,
    required this.areaId,
    required this.total,
  });

  final String leiId;
  final String areaId;

  /// Pilulas prontas desta lei nesta area.
  final int total;
}

/// Le as linhas de pilulas_lei_area_resumo. Lei pode aparecer
/// em mais de uma area, vale a de maior total como area da lei,
/// e o total da lei soma todas as areas dela.
({Map<String, String> areaPorLei, Map<String, int> totalPorLei})
resumoPilulasLeiAreaDeLinhas(Iterable<Map<String, dynamic>> linhas) {
  final areaPorLei = <String, String>{};
  final totalPorLei = <String, int>{};
  final maiorPorLei = <String, int>{};
  for (final linha in linhas) {
    final leiId = _textoResumo(
      linha['lei_id'] ?? linha['lei_slug'] ?? linha['slug'],
    ).toLowerCase();
    final areaId = _textoResumo(linha['area_id'] ?? linha['area']);
    final total =
        _inteiroDe(linha, const ['total', 'total_pilulas', 'quantidade']) ?? 0;
    if (leiId.isEmpty || areaId.isEmpty || total <= 0) continue;
    totalPorLei[leiId] = (totalPorLei[leiId] ?? 0) + total;
    if (total > (maiorPorLei[leiId] ?? 0)) {
      maiorPorLei[leiId] = total;
      areaPorLei[leiId] = areaId;
    }
  }
  return (areaPorLei: areaPorLei, totalPorLei: totalPorLei);
}

({Map<String, String> areaPorLei, Map<String, int> totalPorLei})?
_cacheResumoPilulasLeiArea;
Future<({Map<String, String> areaPorLei, Map<String, int> totalPorLei})>?
_buscaResumoPilulasLeiArea;

/// Ligacao lei e area das Pilulas, da RPC
/// pilulas_lei_area_resumo, com cache de sessao. Mapa vazio e
/// RPC sem resposta, quem chamou mantem o mapa reserva datado.
Future<({Map<String, String> areaPorLei, Map<String, int> totalPorLei})>
carregarResumoPilulasLeiArea() {
  final emCache = _cacheResumoPilulasLeiArea;
  if (emCache != null) return Future.value(emCache);
  return _buscaResumoPilulasLeiArea ??= () async {
    final resumo = resumoPilulasLeiAreaDeLinhas(
      await _rpcResumo('pilulas_lei_area_resumo'),
    );
    _buscaResumoPilulasLeiArea = null;
    if (resumo.areaPorLei.isNotEmpty) _cacheResumoPilulasLeiArea = resumo;
    return resumo;
  }();
}
