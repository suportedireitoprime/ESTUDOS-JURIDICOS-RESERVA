// Contrato unico de IA com o servidor, Fase 1 da refatoracao.
//
// O cliente pede pelo recurso e manda as mensagens. Destino, modelo,
// trava Premium e cota diaria sao decisao do servidor, na funcao
// assistente-juridica. Nenhum endereco interno e nenhum nome de
// modelo viajam mais pelo aplicativo: conta gratuita chamando por
// fora recebe recusa do servidor, e trocar modelo nao pede build nova.
import 'dart:convert';

/// Recursos de IA que o servidor conhece. Recurso fora da lista e
/// erro de programacao e para aqui, antes de gastar rede.
const recursosIaServidorVacatio = <String>{
  'chat',
  'chat_anexo',
  'resumos',
  'radar',
};

Map<String, dynamic> corpoIaServidorVacatio({
  required String recurso,
  required List<Map<String, dynamic>> mensagens,
}) {
  if (!recursosIaServidorVacatio.contains(recurso)) {
    throw ArgumentError.value(recurso, 'recurso', 'Recurso de IA desconhecido');
  }
  return {
    'mode': 'ia_servidor',
    'recurso': recurso,
    'messages': mensagens,
  };
}

/// Texto da resposta da funcao, no formato OpenAI ou nos campos
/// simples reply, answer e text. Vazio quando nao veio resposta.
String textoRespostaIaServidorVacatio(Object? dados) {
  var valor = dados;
  if (valor is String) {
    final bruto = valor;
    try {
      valor = jsonDecode(bruto);
    } catch (_) {
      return bruto.trim();
    }
  }
  if (valor is Map) {
    final escolhas = valor['choices'];
    if (escolhas is List && escolhas.isNotEmpty && escolhas.first is Map) {
      final mensagem = (escolhas.first as Map)['message'];
      if (mensagem is Map) {
        final texto = '${mensagem['content'] ?? ''}'.trim();
        if (texto.isNotEmpty) return texto;
      }
    }
    return '${valor['reply'] ?? valor['answer'] ?? valor['text'] ?? ''}'
        .trim();
  }
  return '${valor ?? ''}'.trim();
}
