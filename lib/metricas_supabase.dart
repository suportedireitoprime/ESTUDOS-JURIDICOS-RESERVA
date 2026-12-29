// Metricas e favoritos da conta no Supabase novo.
// study_sessions alimenta desempenho, feature_usage guarda uso de
// funcao, tempo e favoritos genericos sem tabela nova. Falha de rede
// nunca trava a tela e nunca perde o registro: o que nao sobe fica
// numa fila local persistente, por conta, e tenta de novo na proxima
// chamada de qualquer funcao daqui, inclusive ao ler favoritos.
// Favorito repetido nao duplica linha: ligar apaga o anterior igual
// antes de inserir, e na fila so fica o estado final de cada item.
import 'registro_erros.dart';
import 'dart:async';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_config.dart';
import 'paginacao_postgrest.dart';

SupabaseClient? get _dbMetricas {
  if (supabaseAnonKeyVacatio.isEmpty) return null;
  try {
    return Supabase.instance.client;
  } catch (_) {
    return null;
  }
}

const _chaveFilaMetricas = 'metricas_fila_v1';
const _maximoFilaMetricas = 200;
const _tempoLimiteMetrica = Duration(seconds: 6);

/// Junta uma operacao nova na fila local. Operacao com a mesma chave
/// de dedupe substitui a anterior, entao ligar e desligar favorito
/// sem rede guarda so o estado final. Sem chave, cada sessao de
/// estudo conta, mesmo com numeros iguais. Fila cheia descarta a
/// operacao mais antiga, nunca a nova.
List<Map<String, dynamic>> mesclarFilaMetricas(
  List<Map<String, dynamic>> fila,
  Map<String, dynamic> nova, {
  int maximo = _maximoFilaMetricas,
}) {
  final dedupe = nova['dedupe']?.toString() ?? '';
  final saida = [
    for (final item in fila)
      if (dedupe.isEmpty || item['dedupe']?.toString() != dedupe) item,
    nova,
  ];
  if (saida.length > maximo) {
    saida.removeRange(0, saida.length - maximo);
  }
  return saida;
}

/// Aplica os favoritos ainda na fila sobre o conjunto lido da conta,
/// para a tela mostrar o estado certo mesmo sem rede e apos reabrir.
Set<String> aplicarFavoritosPendentes(
  Set<String> daConta,
  List<Map<String, dynamic>> fila,
  String tipo,
  String userId,
) {
  final saida = {...daConta};
  for (final item in fila) {
    if (item['user_id']?.toString() != userId) continue;
    final dados = item['dados'];
    if (dados is! Map) continue;
    if (dados['feature_key']?.toString() != 'favorito_$tipo') continue;
    final referencia = dados['scope_value']?.toString() ?? '';
    if (referencia.isEmpty) continue;
    if (item['acao'] == 'favorito_ligar') {
      saida.add(referencia);
    } else if (item['acao'] == 'favorito_desligar') {
      saida.remove(referencia);
    }
  }
  return saida;
}

Future<void> _cadeiaMetricas = Future<void>.value();

/// Serializa fila e envios: duas telas registrando ao mesmo tempo
/// nao leem a mesma fila, nao duplicam envio e nao perdem item.
Future<T> _serializarMetricas<T>(Future<T> Function() acao) {
  final resultado = _cadeiaMetricas.then((_) => acao());
  _cadeiaMetricas = resultado.then<void>((_) {}, onError: (_) {});
  return resultado;
}

Future<List<Map<String, dynamic>>> _lerFilaMetricas() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final bruto = prefs.getString(_chaveFilaMetricas);
    if (bruto == null || bruto.isEmpty) return const [];
    return (jsonDecode(bruto) as List)
        .whereType<Map>()
        .map((m) => Map<String, dynamic>.from(m))
        .toList();
  } catch (_) {
    return const [];
  }
}

Future<void> _gravarFilaMetricas(List<Map<String, dynamic>> fila) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    if (fila.isEmpty) {
      await prefs.remove(_chaveFilaMetricas);
    } else {
      await prefs.setString(_chaveFilaMetricas, jsonEncode(fila));
    }
  } catch (erro, stack) { registrarErroEstudos(erro, stack, 'metricas_supabase'); }
}

Future<bool> _enviarOperacaoMetrica(
    SupabaseClient db, Map<String, dynamic> operacao) async {
  final dados = operacao['dados'];
  if (dados is! Map) return true;
  final payload = Map<String, dynamic>.from(dados);
  try {
    switch (operacao['acao']) {
      case 'favorito_ligar':
        // Apaga duplicatas antigas do mesmo favorito antes de inserir
        // a linha unica. Se cair no meio, a fila repete os dois passos.
        await db
            .from('feature_usage')
            .delete()
            .eq('user_id', payload['user_id'])
            .eq('feature_key', payload['feature_key'])
            .eq('scope_value', payload['scope_value'])
            .timeout(_tempoLimiteMetrica);
        await db
            .from('feature_usage')
            .insert(payload)
            .timeout(_tempoLimiteMetrica);
      case 'favorito_desligar':
        await db
            .from('feature_usage')
            .delete()
            .eq('user_id', payload['user_id'])
            .eq('feature_key', payload['feature_key'])
            .eq('scope_value', payload['scope_value'])
            .timeout(_tempoLimiteMetrica);
      default:
        await db
            .from(operacao['tabela']?.toString() ?? '')
            .insert(payload)
            .timeout(_tempoLimiteMetrica);
    }
    return true;
  } catch (_) {
    return false;
  }
}

/// Tenta subir a fila da conta atual, na ordem. Item de outra conta
/// fica guardado para quando ela voltar, sem vazar para esta. Para
/// no primeiro erro de rede, para nao martelar sem conexao.
Future<List<Map<String, dynamic>>> _drenarFilaMetricas(
    SupabaseClient db, String userId) async {
  var fila = await _lerFilaMetricas();
  if (fila.isEmpty) return fila;
  final restantes = <Map<String, dynamic>>[];
  var redeFalhou = false;
  for (final operacao in fila) {
    if (redeFalhou || operacao['user_id']?.toString() != userId) {
      restantes.add(operacao);
      continue;
    }
    if (!await _enviarOperacaoMetrica(db, operacao)) {
      redeFalhou = true;
      restantes.add(operacao);
    }
  }
  fila = restantes;
  await _gravarFilaMetricas(fila);
  return fila;
}

const _chaveUsoRecenteMetricas = 'metricas_uso_recente_v1';

/// Verdadeiro quando este uso ja foi registrado nos ultimos dois
/// minutos. Guarda a marca mesmo se o envio cair para a fila, porque
/// a fila ja carrega a operacao uma unica vez.
Future<bool> _usoJaRegistrado(String dedupe) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final bruto = prefs.getString(_chaveUsoRecenteMetricas);
    final marcas = <String, int>{};
    if (bruto != null && bruto.isNotEmpty) {
      final dados = jsonDecode(bruto);
      if (dados is Map) {
        for (final e in dados.entries) {
          final quando = (e.value as num?)?.toInt();
          if (quando != null) marcas['${e.key}'] = quando;
        }
      }
    }
    final agora = DateTime.now().millisecondsSinceEpoch;
    marcas.removeWhere((_, quando) => agora - quando > 120000);
    final jaTinha = marcas.containsKey(dedupe);
    marcas[dedupe] = agora;
    await prefs.setString(_chaveUsoRecenteMetricas, jsonEncode(marcas));
    return jaTinha;
  } catch (_) {
    return false;
  }
}

/// Envia agora ou guarda na fila local. Antes, drena o que ficou de
/// tentativas anteriores, para o progresso antigo subir primeiro.
Future<void> _registrarMetrica(Map<String, dynamic> operacao) {
  return _serializarMetricas(() async {
    final db = _dbMetricas;
    final user = db?.auth.currentUser;
    if (db == null || user == null) return;
    if (operacao['user_id']?.toString() != user.id) return;
    final dedupe = operacao['dedupe']?.toString() ?? '';
    if (dedupe.startsWith('uso:') && await _usoJaRegistrado(dedupe)) {
      return;
    }
    final fila = await _drenarFilaMetricas(db, user.id);
    if (await _enviarOperacaoMetrica(db, operacao)) return;
    await _gravarFilaMetricas(mesclarFilaMetricas(fila, operacao));
  });
}

Future<void> registrarSessaoEstudo({
  required String mode,
  required int total,
  required int correct,
  String tabelaNome = '',
  String artigoNumero = '',
}) async {
  final user = _dbMetricas?.auth.currentUser;
  if (user == null || total <= 0) return;
  await _registrarMetrica({
    'acao': 'insert',
    'tabela': 'study_sessions',
    'user_id': user.id,
    'dados': {
      'user_id': user.id,
      'tabela_nome': tabelaNome,
      'artigo_numero': artigoNumero,
      'mode': mode,
      'total': total,
      'correct': correct.clamp(0, total),
    },
  });
}

Future<void> registrarUsoFuncao(String funcao,
    {String referencia = '', int segundos = 0}) async {
  final user = _dbMetricas?.auth.currentUser;
  if (user == null || funcao.isEmpty) return;
  // Toque duplo ou tela reconstruida no mesmo minuto nao conta duas
  // vezes o mesmo uso. Uso em outro minuto conta de novo.
  final agora = DateTime.now();
  final minuto = '${agora.year}-${agora.month}-${agora.day}'
      '-${agora.hour}-${agora.minute}';
  await _registrarMetrica({
    'acao': 'insert',
    'tabela': 'feature_usage',
    'user_id': user.id,
    'dedupe': 'uso:$funcao:$referencia:$segundos:$minuto',
    'dados': {
      'user_id': user.id,
      'feature_key': 'uso_$funcao',
      'scope_value': referencia.isEmpty ? null : referencia,
      'ref_key': segundos > 0 ? 'segundos:$segundos' : null,
    },
  });
}

Future<Set<String>> lerFavoritosConta(String tipo) async {
  final db = _dbMetricas;
  final user = db?.auth.currentUser;
  if (db == null || user == null) return const {};
  return _serializarMetricas(() async {
    final fila = await _drenarFilaMetricas(db, user.id);
    var daConta = <String>{};
    try {
      final linhas = await paginarPostgrest(
        (inicio, fim) => db
            .from('feature_usage')
            .select('id,scope_value')
            .eq('user_id', user.id)
            .eq('feature_key', 'favorito_$tipo')
            .order('scope_value', ascending: true)
            .order('id', ascending: true)
            .range(inicio, fim)
            .timeout(_tempoLimiteMetrica),
      );
      daConta = linhas
          .map((l) => l['scope_value']?.toString() ?? '')
          .where((v) => v.isNotEmpty)
          .toSet();
    } catch (_) {
      // Sem rede, vale o espelho pendente sobre conjunto vazio. A tela
      // que ja tinha favoritos locais continua com os dela.
    }
    return aplicarFavoritosPendentes(daConta, fila, tipo, user.id);
  });
}

Future<void> gravarFavoritoConta(
    String tipo, String referencia, bool favorito) async {
  final user = _dbMetricas?.auth.currentUser;
  if (user == null || referencia.isEmpty) return;
  await _registrarMetrica({
    'acao': favorito ? 'favorito_ligar' : 'favorito_desligar',
    'tabela': 'feature_usage',
    'user_id': user.id,
    'dedupe': 'favorito:$tipo:$referencia',
    'dados': {
      'user_id': user.id,
      'feature_key': 'favorito_$tipo',
      'scope_value': referencia,
      'ref_key': referencia,
    },
  });
}
