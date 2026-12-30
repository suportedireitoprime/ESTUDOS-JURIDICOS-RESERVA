// Legenda remota SRT dos audiobooks do catalogo, player unico
// igual aos Exploradores, ordem de Wesley em 2026-12-23: cada
// trecho das 23 obras tem SRT real no R2, no caminho
// srt_caminho_r2 do catalogo, e a legenda que aparece e a do
// trecho que esta tocando, com tempo real de inicio e fim.
//
// Sem SRT respondendo, vazio ou ilegivel, a tela mostra estado
// honesto de legenda indisponivel. Nunca legenda inventada,
// nunca texto do livro fingindo ser a narracao, regra 446.
//
// Cache em duas camadas: memoria da sessao, para trocar de
// trecho e voltar nao baixar de novo, e aparelho por 7 dias,
// para reabrir a obra sem esperar a rede. SRT regerado no
// mesmo caminho entra sozinho depois do prazo do cache.
//
// So entra pela tela de audiobooks, deferred fora da abertura,
// regra 442.
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'audiobook_legendas.dart' show TrechoLegendaAudiobook;

/// Busca o texto do SRT. Teste injeta uma falsa; no aplicativo
/// vale a busca real no R2.
typedef BuscadorSrtAudiobook = Future<String?> Function(String url);

Future<String?> _buscarSrtReal(String url) async {
  final resposta = await http
      .get(Uri.parse(url))
      .timeout(const Duration(seconds: 12));
  if (resposta.statusCode != 200) return null;
  return utf8.decode(resposta.bodyBytes, allowMalformed: true);
}

double? _segundosSrt(String valor) {
  final partes = valor.trim().replaceAll(',', '.').split(':');
  if (partes.length != 3) return null;
  final horas = int.tryParse(partes[0]);
  final minutos = int.tryParse(partes[1]);
  final segundos = double.tryParse(partes[2]);
  if (horas == null || minutos == null || segundos == null) return null;
  return horas * 3600 + minutos * 60 + segundos;
}

/// Le um SRT de verdade: numero, tempo de inicio e fim e o
/// texto do trecho, na ordem. Bloco sem tempo ou sem texto
/// fica fora, sem inventar trecho. Marcacao de estilo sai do
/// texto mostrado.
List<TrechoLegendaAudiobook> lerSrtAudiobook(String srt) {
  final trechos = <TrechoLegendaAudiobook>[];
  final blocos = srt
      .replaceAll('\r\n', '\n')
      .replaceAll('\r', '\n')
      .split(RegExp(r'\n\s*\n'));
  final tempo = RegExp(
    r'(\d{1,2}:\d{2}:\d{2}[,.]\d{1,3})\s*-->\s*'
    r'(\d{1,2}:\d{2}:\d{2}[,.]\d{1,3})',
  );
  for (final bloco in blocos) {
    final linhas = bloco
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();
    if (linhas.isEmpty) continue;
    var indiceTempo = -1;
    Match? casamento;
    for (var i = 0; i < linhas.length; i++) {
      casamento = tempo.firstMatch(linhas[i]);
      if (casamento != null) {
        indiceTempo = i;
        break;
      }
    }
    if (casamento == null || indiceTempo < 0) continue;
    final inicio = _segundosSrt(casamento.group(1)!);
    final fim = _segundosSrt(casamento.group(2)!);
    if (inicio == null || fim == null || fim < inicio) continue;
    final texto = linhas
        .sublist(indiceTempo + 1)
        .join(' ')
        .replaceAll(RegExp(r'<[^>]+>'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (texto.isEmpty) continue;
    trechos.add(TrechoLegendaAudiobook(inicio, fim, texto));
  }
  trechos.sort((a, b) => a.inicio.compareTo(b.inicio));
  return trechos;
}

/// Cache de legenda SRT por URL, memoria da sessao e aparelho.
class CacheLegendaSrtAudiobook {
  CacheLegendaSrtAudiobook._();

  static final Map<String, List<TrechoLegendaAudiobook>> _memoria = {};
  static final Map<String, Future<List<TrechoLegendaAudiobook>>> _emVoo = {};

  static const _prazoAparelho = Duration(days: 7);
  static const _tetoAparelho = 400000;

  static void _guardarMemoria(
    String url,
    List<TrechoLegendaAudiobook> trechos,
  ) {
    _memoria.remove(url);
    _memoria[url] = trechos;
    while (_memoria.length > 12) {
      _memoria.remove(_memoria.keys.first);
    }
  }

  static String _chave(String url) =>
      'legenda_srt_v1_${base64Url.encode(utf8.encode(url))}';

  /// Limpa so a memoria da sessao. Teste usa para provar o
  /// cache do aparelho sem baixar de novo.
  static void limparMemoria() {
    _memoria.clear();
    _emVoo.clear();
  }

  /// Legenda do trecho pela URL do SRT. Vazia quando nao ha
  /// SRT real respondendo, nunca legenda inventada.
  static Future<List<TrechoLegendaAudiobook>> carregar(
    String url, {
    BuscadorSrtAudiobook? buscador,
  }) {
    if (url.isEmpty) return Future.value(const []);
    final pronta = _memoria[url];
    if (pronta != null) return Future.value(pronta);
    return _emVoo[url] ??= _carregar(url, buscador).whenComplete(() {
      _emVoo.remove(url);
    });
  }

  static Future<List<TrechoLegendaAudiobook>> _carregar(
    String url,
    BuscadorSrtAudiobook? buscador,
  ) async {
    SharedPreferences? prefs;
    try {
      prefs = await SharedPreferences.getInstance();
      final guardado = prefs.getString(_chave(url));
      if (guardado != null) {
        final quebra = guardado.indexOf('\n');
        final quando = quebra < 0
            ? null
            : int.tryParse(guardado.substring(0, quebra));
        if (quando != null &&
            DateTime.now().millisecondsSinceEpoch - quando <
                _prazoAparelho.inMilliseconds) {
          final trechos = lerSrtAudiobook(guardado.substring(quebra + 1));
          if (trechos.isNotEmpty) {
            _guardarMemoria(url, trechos);
            return trechos;
          }
        }
      }
    } catch (_) {
      // Sem cache do aparelho, busca na rede do mesmo jeito.
    }
    String? srt;
    try {
      srt = await (buscador ?? _buscarSrtReal)(url);
    } catch (_) {
      srt = null;
    }
    if (srt == null || srt.trim().isEmpty) return const [];
    final trechos = lerSrtAudiobook(srt);
    if (trechos.isEmpty) return const [];
    _guardarMemoria(url, trechos);
    if (prefs != null && srt.length <= _tetoAparelho) {
      try {
        await prefs.setString(
          _chave(url),
          '${DateTime.now().millisecondsSinceEpoch}\n$srt',
        );
      } catch (_) {
        // Guardar e reserva: falhar aqui nao apaga a legenda.
      }
    }
    return trechos;
  }
}
