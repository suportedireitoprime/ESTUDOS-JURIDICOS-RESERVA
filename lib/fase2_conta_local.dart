// Fase 2 da refatoracao: dado local com dono e migracao, fila offline
// que drena com dedupe, favoritos numa verdade so, backup do Drive com
// lista fechada e estado de erro com tentar de novo.
//
// Regra central: nenhuma chave pessoal mora sem dono. A chave antiga,
// sem dono, migra uma unica vez para a primeira conta que abrir depois
// da atualizacao e some do aparelho, para a conta seguinte nao herdar
// favorito, progresso nem recente da anterior.
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Id da conta atual, ou null sem sessao. Nunca lanca.
String? usuarioAtualIdFase2() {
  try {
    return Supabase.instance.client.auth.currentUser?.id;
  } catch (_) {
    return null;
  }
}

/// Chave local com dono. Sem conta, cai numa gaveta separada que nunca
/// mistura com a de nenhuma conta.
String chaveComDono(String base, String? userId) =>
    'u:${userId ?? 'sem-conta'}:$base';

String _chaveMigracao(String base, String? userId) =>
    'migracao_dono_v1:${userId ?? 'sem-conta'}:$base';

/// Migra a chave legada [base] para a chave com dono, uma vez.
///
/// Se a gaveta com dono ja tem valor, ela vence e o legado e apagado.
/// Se a migracao ja rodou para esta conta, legado reaparecido de outra
/// conta nunca entra. Retorna a chave com dono para uso imediato.
Future<String> migrarChaveLegada(
  SharedPreferences prefs,
  String base,
  String? userId,
) async {
  final destino = chaveComDono(base, userId);
  final marcador = _chaveMigracao(base, userId);
  if (prefs.getBool(marcador) == true) {
    if (prefs.containsKey(base)) await prefs.remove(base);
    return destino;
  }
  if (!prefs.containsKey(destino) && prefs.containsKey(base)) {
    final valor = prefs.get(base);
    if (valor is String) {
      await prefs.setString(destino, valor);
    } else if (valor is bool) {
      await prefs.setBool(destino, valor);
    } else if (valor is int) {
      await prefs.setInt(destino, valor);
    } else if (valor is double) {
      await prefs.setDouble(destino, valor);
    } else if (valor is List<String>) {
      await prefs.setStringList(destino, valor);
    }
  }
  if (prefs.containsKey(base)) await prefs.remove(base);
  await prefs.setBool(marcador, true);
  return destino;
}

/// Le lista de textos ja com dono e migracao do legado.
Future<List<String>> lerListaComDono(
  String base, {
  String? userId,
  SharedPreferences? prefs,
}) async {
  final p = prefs ?? await SharedPreferences.getInstance();
  final chave = await migrarChaveLegada(
    p,
    base,
    userId ?? usuarioAtualIdFase2(),
  );
  return p.getStringList(chave) ?? const [];
}

/// Grava lista de textos ja com dono e migracao do legado.
Future<void> gravarListaComDono(
  String base,
  List<String> valor, {
  String? userId,
  SharedPreferences? prefs,
}) async {
  final p = prefs ?? await SharedPreferences.getInstance();
  final chave = await migrarChaveLegada(
    p,
    base,
    userId ?? usuarioAtualIdFase2(),
  );
  await p.setStringList(chave, valor);
}

/// Le texto ja com dono e migracao do legado.
Future<String?> lerTextoComDono(
  String base, {
  String? userId,
  SharedPreferences? prefs,
}) async {
  final p = prefs ?? await SharedPreferences.getInstance();
  final chave = await migrarChaveLegada(
    p,
    base,
    userId ?? usuarioAtualIdFase2(),
  );
  return p.getString(chave);
}

/// Grava texto ja com dono e migracao do legado.
Future<void> gravarTextoComDono(
  String base,
  String valor, {
  String? userId,
  SharedPreferences? prefs,
}) async {
  final p = prefs ?? await SharedPreferences.getInstance();
  final chave = await migrarChaveLegada(
    p,
    base,
    userId ?? usuarioAtualIdFase2(),
  );
  await p.setString(chave, valor);
}

const int maximoFilaOfflineFase2 = 500;

/// Junta [nova] na fila. Item com a mesma chave de dedupe substitui o
/// anterior, entao o estado final vence e toque duplo nao duplica.
/// Fila cheia descarta o mais antigo, nunca o novo.
List<Map<String, dynamic>> mesclarFilaOffline(
  List<Map<String, dynamic>> fila,
  Map<String, dynamic> nova, {
  int maximo = maximoFilaOfflineFase2,
}) {
  final dedupe = nova['_dedupe']?.toString() ?? '';
  final saida = [
    for (final item in fila)
      if (dedupe.isEmpty || item['_dedupe']?.toString() != dedupe) item,
    nova,
  ];
  if (saida.length > maximo) {
    saida.removeRange(0, saida.length - maximo);
  }
  return saida;
}

List<Map<String, dynamic>> _decodificarFila(List<String> brutos) {
  final itens = <Map<String, dynamic>>[];
  for (final bruto in brutos) {
    try {
      final dado = jsonDecode(bruto);
      if (dado is Map) itens.add(Map<String, dynamic>.from(dado));
    } catch (_) {
      // Item corrompido sai da fila em vez de travar a drenagem inteira.
    }
  }
  return itens;
}

/// Enfileira [item] na fila [base], com dono, dedupe e teto.
Future<void> enfileirarOffline(
  String base,
  Map<String, dynamic> item, {
  String? userId,
  int maximo = maximoFilaOfflineFase2,
}) async {
  final prefs = await SharedPreferences.getInstance();
  final dono = userId ?? usuarioAtualIdFase2();
  final chave = await migrarChaveLegada(prefs, base, dono);
  final fila = _decodificarFila(prefs.getStringList(chave) ?? const []);
  final comDono = {...item, if (dono != null) 'user_id': dono};
  final proxima = mesclarFilaOffline(fila, comDono, maximo: maximo);
  await prefs.setStringList(chave, [for (final i in proxima) jsonEncode(i)]);
}

/// Drena a fila [base] da conta atual, na ordem.
///
/// Item de outra conta fica guardado para quando ela voltar, sem subir
/// na conta errada. Para no primeiro erro de rede. Retorna quantos
/// subiram e quantos restaram.
Future<({int enviados, int restantes})> drenarFilaOffline(
  String base, {
  required Future<void> Function(Map<String, dynamic> item) enviar,
  String? userId,
}) async {
  final prefs = await SharedPreferences.getInstance();
  final dono = userId ?? usuarioAtualIdFase2();
  final chave = await migrarChaveLegada(prefs, base, dono);
  final fila = _decodificarFila(prefs.getStringList(chave) ?? const []);
  if (fila.isEmpty) return (enviados: 0, restantes: 0);
  final restantes = <Map<String, dynamic>>[];
  var enviados = 0;
  var redeFalhou = false;
  for (final item in fila) {
    final donoItem = item['user_id']?.toString();
    if (redeFalhou || (donoItem != null && donoItem != dono)) {
      restantes.add(item);
      continue;
    }
    try {
      final limpo = {...item}..remove('_dedupe');
      await enviar(limpo);
      enviados++;
    } catch (_) {
      redeFalhou = true;
      restantes.add(item);
    }
  }
  if (restantes.isEmpty) {
    await prefs.remove(chave);
  } else {
    await prefs.setStringList(chave, [
      for (final i in restantes) jsonEncode(i),
    ]);
  }
  return (enviados: enviados, restantes: restantes.length);
}

/// Itens ainda na fila da conta, sem duplicata por dedupe. Quem chama
/// junta por identidade, nunca soma contagem bruta por cima da conta.
Future<List<Map<String, dynamic>>> itensFilaOffline(
  String base, {
  String? userId,
}) async {
  final prefs = await SharedPreferences.getInstance();
  final dono = userId ?? usuarioAtualIdFase2();
  final chave = await migrarChaveLegada(prefs, base, dono);
  final fila = _decodificarFila(prefs.getStringList(chave) ?? const []);
  var saida = <Map<String, dynamic>>[];
  for (final item in fila) {
    final donoItem = item['user_id']?.toString();
    if (donoItem != null && donoItem != dono) continue;
    saida = mesclarFilaOffline(saida, item);
  }
  return saida;
}

/// Mescla conta e aparelho numa verdade so: uniao menos exclusoes.
/// Exclusao registrada vence os dois lados, entao favorito apagado sem
/// rede nunca ressuscita na sincronizacao seguinte.
Set<String> mesclarFavoritos({
  required Set<String> daConta,
  required Set<String> doAparelho,
  required Set<String> excluidos,
}) => {...daConta, ...doAparelho}.difference(excluidos);

/// Registra ou desfaz a exclusao de um favorito, com dono.
Future<Set<String>> registrarExclusaoFavorito(
  String baseExcluidos,
  String referencia, {
  required bool excluido,
  String? userId,
}) async {
  final atual = (await lerListaComDono(baseExcluidos, userId: userId)).toSet();
  excluido ? atual.add(referencia) : atual.remove(referencia);
  await gravarListaComDono(baseExcluidos, atual.toList(), userId: userId);
  return atual;
}

/// Unicas chaves que podem entrar ou sair do backup do Drive:
/// progresso, grifos, favoritos, recentes e cadernos. Historico de
/// chat, telefone, e-mail, token e chave plantada ficam fora.
const Set<String> chavesBackupDrivePermitidas = {
  'favoritos',
  'pilulas_favoritos_v1',
  'pilulas_recentes_v1',
  'questoes_favoritas_v1',
  'questoes_cadernos_locais_v1',
  'flashcards_favoritos_v1',
  'flashcards_favoritos_areas',
  'flashcards_recentes_areas_v1',
  'aa_favoritos',
  'aa_recentes_v1',
  'aa_progresso_v1',
  'videoaulas_favoritas_v1',
  'videoaulas_recentes_v1',
  'tematica_favoritos_local_v1',
  'aulas_interativas_favoritos_v1',
  'aulas_interativas_progresso_v1',
  'biblioteca_favoritos_v1',
  'biblioteca_recentes_v1',
  'leis_recentes_v1',
  'busca_geral_recentes_v1',
  'blog_lidos_v1',
  'blog_favoritos_v1',
  'blog_baixados_v1',
  'blog_avaliacoes_v1',
  'blog_comentarios_v1',
};

const List<String> prefixosBackupDrivePermitidos = [
  'grifo_',
  'grifos_trechos_',
  'recentes_',
];

const int _maximoTextoBackup = 262144;
const int _maximoItensListaBackup = 5000;
const int _maximoItemListaBackup = 8192;

/// Nome base da chave, tirando o prefixo de dono quando existe.
String nomeBaseChaveLocal(String chave) {
  if (!chave.startsWith('u:')) return chave;
  final corte = chave.indexOf(':', 2);
  return corte < 0 ? chave : chave.substring(corte + 1);
}

/// Verdadeiro somente para chave da lista fechada com formato e
/// tamanho conferidos. Backup adulterado nao planta chave nem valor
/// gigante nas preferencias.
bool valorBackupDriveValido(String chave, Object? valor) {
  final base = nomeBaseChaveLocal(chave);
  final permitida =
      chavesBackupDrivePermitidas.contains(base) ||
      prefixosBackupDrivePermitidos.any(base.startsWith);
  if (!permitida) return false;
  if (valor is String) return valor.length <= _maximoTextoBackup;
  if (valor is bool || valor is int || valor is double) return true;
  if (valor is List) {
    if (valor.length > _maximoItensListaBackup) return false;
    return valor.every(
      (item) => item is String && item.length <= _maximoItemListaBackup,
    );
  }
  return false;
}

/// Filtra um mapa de backup pela lista fechada, ja com o nome base,
/// sem dono de outra conta grudado.
Map<String, Object?> filtrarBackupDrive(Map<dynamic, dynamic> dados) {
  final saida = <String, Object?>{};
  for (final entrada in dados.entries) {
    final chave = entrada.key.toString();
    if (!valorBackupDriveValido(chave, entrada.value)) continue;
    final valor = entrada.value;
    saida[nomeBaseChaveLocal(chave)] = valor is List
        ? [for (final item in valor) item.toString()]
        : valor;
  }
  return saida;
}

/// Estado de erro de carregamento, com tentar de novo. Vazio de
/// verdade usa texto proprio da tela, nunca este widget. Erro tecnico
/// cru nunca entra.
class ErroTentarDeNovo extends StatelessWidget {
  const ErroTentarDeNovo({
    super.key,
    required this.onTentar,
    this.titulo = 'Não consegui carregar',
    this.texto =
        'Pode ser a conexão. Nada foi apagado, toque para tentar de novo.',
  });

  final VoidCallback onTentar;
  final String titulo;
  final String texto;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off_outlined,
              size: 44,
              color: Color(0xFFFB7185),
            ),
            const SizedBox(height: 14),
            Text(
              titulo,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              texto,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Color(0xFFB8B2BE), fontSize: 14),
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: onTentar,
              icon: const Icon(Icons.refresh),
              label: const Text('Tentar de novo'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Vazio de verdade, sem botao de tentar, para nao confundir com erro.
class VazioCarregamento extends StatelessWidget {
  const VazioCarregamento({super.key, required this.texto});

  final String texto;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Text(
          texto,
          textAlign: TextAlign.center,
          style: const TextStyle(color: Color(0xFFB8B2BE), fontSize: 15),
        ),
      ),
    );
  }
}
