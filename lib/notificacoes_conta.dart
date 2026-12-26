import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'dart:convert';

import 'auth_config.dart';
import 'notificacoes_modelo.dart';
import 'registro_erros.dart';

const chaveNotificacoesApagadas = 'notificacoes_apagadas_ids_v1';
const chaveNotificacoesLidas = 'notificacoes_lidas_ids_v1';
const _chaveQuantidade = 'notificacoes_nao_lidas_quantidade_v1';

/// Bolinha do sino, regra 470: quantidade real de notificacoes
/// nao lidas e nao apagadas. So zera em Limpar ou Ver todas.
final quantidadeNotificacoesNaoLidasEstudos = ValueNotifier<int>(0);
bool _atualizando = false;

String _texto(Object? v) => v?.toString().trim() ?? '';

/// Linhas do upsert de notificacoes_estado, uma por item.
/// Item em lidas e apagadas ao mesmo tempo entra uma vez so,
/// como apagada: duas linhas com a mesma chave no mesmo
/// comando fazem o Postgres recusar o lote inteiro com
/// erro 21000 e nada daquele lote salva.
List<Map<String, Object>> linhasEstadoNotificacoesEstudos({
  required String usuarioId,
  required Set<String> lidas,
  required Set<String> apagadas,
}) {
  final estadoPorItem = <String, String>{
    for (final id in lidas)
      if (id.isNotEmpty) id: 'lida',
    for (final id in apagadas)
      if (id.isNotEmpty) id: 'apagada',
  };
  return [
    for (final entrada in estadoPorItem.entries)
      {
        'user_id': usuarioId,
        'item_id': entrada.key,
        'estado': entrada.value,
      },
  ];
}

Future<({Set<String> lidas, Set<String> apagadas})>
estadoNotificacoesEstudos() async {
  final prefs = await SharedPreferences.getInstance();
  var lidas = (prefs.getStringList(chaveNotificacoesLidas) ?? []).toSet();
  var apagadas = (prefs.getStringList(chaveNotificacoesApagadas) ?? []).toSet();
  quantidadeNotificacoesNaoLidasEstudos.value =
      prefs.getInt(_chaveQuantidade) ??
      quantidadeNotificacoesNaoLidasEstudos.value;
  if (supabaseAnonKeyVacatio.isEmpty) return (lidas: lidas, apagadas: apagadas);
  try {
    final cliente = Supabase.instance.client;
    final usuario = cliente.auth.currentUser;
    if (usuario == null) {
      return (lidas: lidas, apagadas: apagadas);
    }
    // Paginado e so do dono: o teto de 500 fazia notificacao
    // lida ou apagada antiga voltar a contar como nova.
    final linhas = <dynamic>[];
    var inicio = 0;
    while (true) {
      final lote = await cliente
          .from('notificacoes_estado')
          .select('item_id,estado')
          .eq('user_id', usuario.id)
          .order('item_id')
          .range(inicio, inicio + 999);
      linhas.addAll(lote as List);
      if (lote.length < 1000) break;
      inicio += 1000;
    }
    for (final r in linhas.whereType<Map>()) {
      final id = _texto(r['item_id']);
      if (id.isEmpty) continue;
      if (r['estado'] == 'apagada') {
        apagadas.add(id);
      } else {
        lidas.add(id);
      }
    }
    // Apagada manda sobre lida: o mesmo item nao fica nos
    // dois conjuntos, senao o upsert em lote e recusado.
    lidas.removeAll(apagadas);
    // Reserva do aparelho sobe para a conta sem apagar a conta.
    await gravarEstadoNotificacoesEstudos(
      lidas: lidas,
      apagadas: apagadas,
      somenteConta: true,
    );
    await prefs.setStringList(chaveNotificacoesLidas, lidas.toList());
    await prefs.setStringList(chaveNotificacoesApagadas, apagadas.toList());
  } catch (erro, stack) {
    registrarErroEstudos(erro, stack, 'notificacoes_estado_conta');
  }
  return (lidas: lidas, apagadas: apagadas);
}

Future<void> gravarEstadoNotificacoesEstudos({
  Set<String> lidas = const {},
  Set<String> apagadas = const {},
  bool somenteConta = false,
}) async {
  if (!somenteConta) {
    final prefs = await SharedPreferences.getInstance();
    final l = (prefs.getStringList(chaveNotificacoesLidas) ?? []).toSet()
      ..addAll(lidas);
    final a = (prefs.getStringList(chaveNotificacoesApagadas) ?? []).toSet()
      ..addAll(apagadas);
    l.removeAll(a);
    await prefs.setStringList(chaveNotificacoesLidas, l.toList());
    await prefs.setStringList(chaveNotificacoesApagadas, a.toList());
  }
  if (supabaseAnonKeyVacatio.isEmpty) return;
  try {
    final cliente = Supabase.instance.client;
    final usuario = cliente.auth.currentUser;
    if (usuario == null) return;
    final linhas = linhasEstadoNotificacoesEstudos(
      usuarioId: usuario.id,
      lidas: lidas,
      apagadas: apagadas,
    );
    for (var i = 0; i < linhas.length; i += 200) {
      await cliente
          .from('notificacoes_estado')
          .upsert(
            linhas.sublist(
              i,
              i + 200 > linhas.length ? linhas.length : i + 200,
            ),
            onConflict: 'user_id,item_id',
          );
    }
  } catch (erro, stack) {
    registrarErroEstudos(erro, stack, 'notificacoes_gravar_conta');
  }
}

Future<void> definirQuantidadeNotificacoesEstudos(int quantidade) async {
  quantidadeNotificacoesNaoLidasEstudos.value = quantidade < 0 ? 0 : quantidade;
  final prefs = await SharedPreferences.getInstance();
  await prefs.setInt(
    _chaveQuantidade,
    quantidadeNotificacoesNaoLidasEstudos.value,
  );
}

/// Conta no banco os mesmos itens da central: noticias dos
/// ultimos 15 dias, sem repetir link, e boletins prontos.
Future<void> atualizarQuantidadeNotificacoesEstudos() async {
  if (_atualizando || supabaseAnonKeyVacatio.isEmpty) return;
  _atualizando = true;
  try {
    final prefs = await SharedPreferences.getInstance();
    quantidadeNotificacoesNaoLidasEstudos.value =
        prefs.getInt(_chaveQuantidade) ?? 0;
    final cliente = Supabase.instance.client;
    final ids = <String>{};
    final noticias = await cliente
        .from('noticias_juridicas')
        .select('id,link,data_publicacao')
        .not('titulo', 'is', null)
        .order('data_publicacao', ascending: false)
        .limit(60);
    final corte = DateTime.now().subtract(const Duration(days: 15));
    final links = <String>{};
    for (final r in noticias.whereType<Map>()) {
      final data = DateTime.tryParse(_texto(r['data_publicacao']))?.toLocal();
      final link = _texto(r['link']);
      if (data == null || data.isBefore(corte)) continue;
      if (link.isNotEmpty && !links.add(link)) continue;
      ids.add('noticia:${r['id']}');
    }
    try {
      // Mesmo recorte da central, regra 533: 20 por tipo, Leis,
      // Noticias e Concursos contados sem misturar.
      for (final tipoBoletim in const ['juridico', 'noticias', 'concursos']) {
        final boletins = await cliente
            .from('boletins_juridicos')
            .select('id')
            .inFilter(
              'status',
              tipoBoletim == 'juridico' ? ['pronto', 'sem_leis'] : ['pronto'],
            )
            .eq('tipo', tipoBoletim)
            .order('data_ref', ascending: false)
            .limit(20);
        for (final r in boletins.whereType<Map>()) {
          ids.add('boletim:${r['id']}');
        }
      }
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'notificacoes_conta_boletins');
    }
    final estado = await estadoNotificacoesEstudos();
    // Boletim visto completo nao volta para a bolinha do sino,
    // regra 533 emenda 21:43: boletim-visto:<id> exclui o
    // boletim:<id> correspondente mesmo sem abrir a central.
    final vistosCompletos = estado.lidas
        .where((id) => id.startsWith('boletim-visto:'))
        .map((id) => 'boletim:${id.substring('boletim-visto:'.length)}')
        .toSet();
    final quantidade = ids
        .where(
          (id) =>
              !estado.lidas.contains(id) &&
              !estado.apagadas.contains(id) &&
              !vistosCompletos.contains(id),
        )
        .length;
    await definirQuantidadeNotificacoesEstudos(quantidade);
  } catch (erro, stack) {
    registrarErroEstudos(erro, stack, 'notificacoes_quantidade');
  } finally {
    _atualizando = false;
  }
}


const _chaveCacheItens = 'notificacoes_cache_itens_v1';

/// Cache da ultima lista da central no aparelho, regra 620:
/// abrir o sino mostra o conteudo na hora e a rede so atualiza
/// em segundo plano, sem spinner esperando consulta.
Future<List<ItemNotificacaoEstudos>> cacheItensNotificacoesEstudos() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final bruto = prefs.getString(_chaveCacheItens);
    if (bruto == null || bruto.isEmpty) return const [];
    final lista = jsonDecode(bruto);
    if (lista is! List) return const [];
    return lista
        .whereType<Map>()
        .map(ItemNotificacaoEstudos.deJson)
        .where((e) => e.id.isNotEmpty && e.titulo.isNotEmpty)
        .toList();
  } catch (erro, stack) {
    registrarErroEstudos(erro, stack, 'notificacoes_cache_ler');
    return const [];
  }
}

Future<void> gravarCacheItensNotificacoesEstudos(
    List<ItemNotificacaoEstudos> itens) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        _chaveCacheItens, jsonEncode(itens.map((e) => e.paraJson()).toList()));
  } catch (erro, stack) {
    registrarErroEstudos(erro, stack, 'notificacoes_cache_gravar');
  }
}
