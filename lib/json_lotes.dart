import 'dart:convert';

/// Decodificacao de JSON grande em lotes, regra 185.
///
/// No web, que e o preview, compute nao roda em isolate separado:
/// roda no mesmo event loop da tela. Um jsonDecode unico de
/// catalogo grande segura os quadros da transicao de entrada,
/// igual acontecia no Dicionario antes da regra 184.
///
/// Catalogo embutido grande vive em NDJSON, um objeto por linha,
/// e e decodificado lote a lote com respiro de um turno do
/// event loop entre lotes, para o navegador continuar pintando
/// a transicao enquanto o resto carrega.
Future<List<Map<String, dynamic>>> decodificarObjetosEmLotes(
  String bruto, {
  int tamanhoLote = 120,
}) async {
  final linhas = bruto.split('\n');
  final objetos = <Map<String, dynamic>>[];
  var noLote = 0;
  for (final linha in linhas) {
    final texto = linha.trim();
    if (texto.isEmpty) continue;
    final decodificado = jsonDecode(texto);
    if (decodificado is Map) {
      objetos.add(decodificado.cast<String, dynamic>());
    }
    noLote++;
    if (noLote >= tamanhoLote) {
      noLote = 0;
      // Respiro entre lotes: a transicao pinta o proximo quadro
      // antes de decodificar o lote seguinte.
      await Future<void>.delayed(Duration.zero);
    }
  }
  return objetos;
}

/// Respiro de um turno do event loop entre etapas pesadas de
/// carga, para nao segurar a transicao de entrada da tela.
Future<void> respiroEntreLotes() =>
    Future<void>.delayed(Duration.zero);
