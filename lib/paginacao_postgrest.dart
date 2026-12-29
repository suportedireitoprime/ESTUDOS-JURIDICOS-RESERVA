// Paginacao completa do PostgREST, regra 664: o servidor corta
// qualquer consulta em 1000 linhas, mesmo com limit maior. Quem
// precisa da lista inteira ou de total derivado da lista busca
// por range em loop, igual ao padrao de conteudo_remoto.dart de
// 400 em 400. Quem so precisa do total usa count exact no
// servidor, nunca o length de uma pagina cortada.
//
// A consulta de cada pagina precisa de ordem estavel, com
// desempate por chave unica quando a ordem principal repete,
// senao linha pode repetir ou sumir entre paginas.
import 'package:material_ui/material_ui.dart';

/// Fundo padrao das telas do Estudos.
const fundoPaginacaoEstudos = Color(0xFF181819);

/// Busca todas as linhas chamando [buscarPagina] com inicio e
/// fim inclusivos de cada pagina, ate vir pagina menor que o
/// tamanho pedido. [limiteTotal] so quando o teto e assumido
/// pela tela, por exemplo historico recente exibido.
Future<List<Map<String, dynamic>>> paginarPostgrest(
  Future<Object?> Function(int inicio, int fim) buscarPagina, {
  int tamanhoPagina = 1000,
  int? limiteTotal,
}) async {
  final pagina = tamanhoPagina.clamp(1, 1000);
  final todas = <Map<String, dynamic>>[];
  while (limiteTotal == null || todas.length < limiteTotal) {
    final restante = limiteTotal == null
        ? pagina
        : (limiteTotal - todas.length).clamp(1, pagina);
    final resposta =
        await buscarPagina(todas.length, todas.length + restante - 1);
    final lote = resposta is List
        ? resposta
              .whereType<Map>()
              .map((linha) => Map<String, dynamic>.from(linha))
              .toList()
        : <Map<String, dynamic>>[];
    todas.addAll(lote);
    if (lote.length < restante) break;
  }
  return todas;
}
