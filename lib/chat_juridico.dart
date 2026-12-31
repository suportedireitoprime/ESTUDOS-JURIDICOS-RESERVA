// Chat Jurídico do Vacatio, separado do Horus.
//
// Conversão da rota /chat-juridico do Vacatio real, que abre o
// AssistenteOverlay em tela cheia: cabeçalho em degradê vinho com voltar,
// análise em tempo real e histórico, estado vazio com sugestões, conversa
// com markdown e fontes, histórico local persistido e trava Premium.
// O envio vai para a função assistente-juridica com a sessão do
// usuário, só recurso e mensagens: destino, modelo, Premium e cota
// são do servidor. Sem pacote novo: markdown
// simples próprio, negrito, itálico, código, listas, títulos, tabelas e
// links clicáveis.
import 'registro_erros.dart';
import 'motion_estudo_estudos.dart';
import 'tema_estudos.dart' show leadingBotaoVoltarEstudos, larguraLeadingBotaoVoltarEstudos, BotaoVoltarEstudos;
import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:camera/camera.dart';
import 'package:http/http.dart' as http;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import 'auth_config.dart';
import 'ia_servidor.dart';
import 'design_vacatio.dart'
    show PesoNormalSemNegritoForcadoEstudos, SomenteVisivelEstudos, voltarEstudos;
import 'conta_planos.dart'
    show ehEmailAdminVacatio, planoPerfilPremiumVacatio, valorPremiumVacatio;
import 'captura_audio.dart';
import 'chat_praticar.dart';
import 'voz_vacatio.dart';

// Identidade Vacatio, mesma do aplicativo real. Nada de verde WhatsApp
// aqui, verde é só do Horus em horus.dart.
const _principal = Color(0xFFE61942);
const _fundo = Color(0xFF181819);
const _card = Color(0xFF2E3036);
const _secundario = Color(0xFF242424);
const _muted = Color(0xFF9E9E9E);
const _borda = Color(0xFF444852);
const _mutedFundo = Color(0xFF34373E);
const _ambar = Color(0xFFFDE68A);
const _margem = 16.0;

/// Tamanhos da resposta do Chat Juridico, regra 592. Um numero acima
/// do desenho anterior, mantendo corpo, titulo, tabela, codigo e
/// marcador em peso normal pela regra 541.
const tamanhoFonteCorpoRespostaChatJuridico = 16.0;
const tamanhoFonteTituloRespostaChatJuridico = 19.0;
const tamanhoFonteSubtituloRespostaChatJuridico = 17.0;
const tamanhoFonteTabelaRespostaChatJuridico = 14.0;
const tamanhoFonteCodigoRespostaChatJuridico = 14.0;

/// Mesma chave do Vacatio real, chat_juridico_hist_v2.
const chaveHistoricoChatJuridico = 'chat_juridico_hist_v2';

/// Sugestões reais do AssistenteOverlay, sorteadas de 4 em 4 ao abrir.
const sugestoesChatJuridico = <String>[
  'O que é habeas corpus?',
  'Explique o Art. 5º da CF',
  'Diferença entre dolo e culpa',
  'O que é usucapião?',
  'Como funciona a legítima defesa?',
  'Princípios do direito administrativo',
  'O que é súmula vinculante?',
  'Prescrição no direito penal',
  'Diferença entre furto e roubo',
  'Responsabilidade civil objetiva',
  'Como funciona o mandado de segurança?',
  'O que são cláusulas pétreas?',
  'Princípio da anterioridade tributária',
  'O que é boa-fé objetiva?',
  'Diferença entre STF e STJ',
  'O que é improbidade administrativa?',
  'Explique o devido processo legal',
  'O que é coisa julgada?',
];


/// Regra 617: resposta exibida sempre com acentuacao completa em
/// pt-BR. O modelo as vezes devolve texto sem acento, violencia,
/// subtracao, ameaca, e o historico sem acento reforca o erro na
/// proxima resposta. Reparo seguro so troca palavra inteira sem
/// acento por grafia unica conhecida, nunca inventa palavra nem
/// mexe em link, codigo ou palavra ja acentuada. Busca sem acento
/// continua so no indice de consulta, nunca na resposta exibida.
const _reparoAcentuacaoChatJuridico = <String, String>{
  'acao': 'ação',
  'acoes': 'ações',
  'acordao': 'acórdão',
  'acusacao': 'acusação',
  'administracao': 'administração',
  'aeronautico': 'aeronáutico',
  'agencia': 'agência',
  'agrario': 'agrário',
  'alem': 'além',
  'alimentacao': 'alimentação',
  'alvara': 'alvará',
  'ameaca': 'ameaça',
  'analise': 'análise',
  'anulavel': 'anulável',
  'apelacao': 'apelação',
  'aplicacao': 'aplicação',
  'apos': 'após',
  'associacao': 'associação',
  'ate': 'até',
  'atencao': 'atenção',
  'atraves': 'através',
  'audiencia': 'audiência',
  'autorizacao': 'autorização',
  'basica': 'básica',
  'basico': 'básico',
  'beneficio': 'benefício',
  'beneficios': 'benefícios',
  'brasil': 'Brasil',
  'camara': 'câmara',
  'capitulo': 'capítulo',
  'caracteristica': 'característica',
  'certidao': 'certidão',
  'cidadao': 'cidadão',
  'cidadaos': 'cidadãos',
  'citacao': 'citação',
  'clausula': 'cláusula',
  'clausulas': 'cláusulas',
  'codigo': 'código',
  'codigos': 'códigos',
  'competencia': 'competência',
  'conclusao': 'conclusão',
  'consorcio': 'consórcio',
  'constituicao': 'Constituição',
  'contemporaneo': 'contemporâneo',
  'conteudo': 'conteúdo',
  'conteudos': 'conteúdos',
  'contratacao': 'contratação',
  'contribuicao': 'contribuição',
  'controversia': 'controvérsia',
  'crianca': 'criança',
  'critica': 'crítica',
  'culpavel': 'culpável',
  'duvida': 'dúvida',
  'ha': 'há',
  'decadencia': 'decadência',
  'decisao': 'decisão',
  'decisoes': 'decisões',
  'definicao': 'definição',
  'denuncia': 'denúncia',
  'detencao': 'detenção',
  'determinacao': 'determinação',
  'devera': 'deverá',
  'diferenca': 'diferença',
  'disponiveis': 'disponíveis',
  'disponivel': 'disponível',
  'divorcio': 'divórcio',
  'educacao': 'educação',
  'eficacia': 'eficácia',
  'eleicao': 'eleição',
  'eleicoes': 'eleições',
  'eletronica': 'eletrônica',
  'eletronico': 'eletrônico',
  'escrivao': 'escrivão',
  'especie': 'espécie',
  'especifica': 'específica',
  'especifico': 'específico',
  'estao': 'estão',
  'evidencia': 'evidência',
  'evolucao': 'evolução',
  'excecao': 'exceção',
  'execucao': 'execução',
  'exercicio': 'exercício',
  'exercicios': 'exercícios',
  'existencia': 'existência',
  'familia': 'família',
  'federacao': 'federação',
  'ferias': 'férias',
  'fianca': 'fiança',
  'fiscalizacao': 'fiscalização',
  'funcao': 'função',
  'funcionario': 'funcionário',
  'funcoes': 'funções',
  'fundacao': 'fundação',
  'genero': 'gênero',
  'heranca': 'herança',
  'heterogeneo': 'heterogêneo',
  'historia': 'história',
  'homogeneo': 'homogêneo',
  'ilicito': 'ilícito',
  'impossivel': 'impossível',
  'imprescritivel': 'imprescritível',
  'inafiancavel': 'inafiançável',
  'indenizacao': 'indenização',
  'independencia': 'independência',
  'inquerito': 'inquérito',
  'instancia': 'instância',
  'instrucao': 'instrução',
  'interpretacao': 'interpretação',
  'intimacao': 'intimação',
  'introducao': 'introdução',
  'invalido': 'inválido',
  'inventario': 'inventário',
  'investigacao': 'investigação',
  'ja': 'já',
  'judiciario': 'judiciário',
  'juridica': 'jurídica',
  'juridicas': 'jurídicas',
  'juridico': 'jurídico',
  'juridicos': 'jurídicos',
  'jurisdicao': 'jurisdição',
  'jurisprudencia': 'jurisprudência',
  'justica': 'justiça',
  'legislacao': 'legislação',
  'legitima': 'legítima',
  'legitimo': 'legítimo',
  'lesao': 'lesão',
  'lesoes': 'lesões',
  'licenca': 'licença',
  'licitacao': 'licitação',
  'licito': 'lícito',
  'maritimo': 'marítimo',
  'materia': 'matéria',
  'materias': 'matérias',
  'maximo': 'máximo',
  'mes': 'mês',
  'minerario': 'minerário',
  'minimo': 'mínimo',
  'ministerio': 'ministério',
  'municipio': 'município',
  'municipios': 'municípios',
  'nao': 'não',
  'necessaria': 'necessária',
  'necessario': 'necessário',
  'notificacao': 'notificação',
  'numero': 'número',
  'numeros': 'números',
  'obrigacao': 'obrigação',
  'obrigacoes': 'obrigações',
  'obrigatoria': 'obrigatória',
  'obrigatorio': 'obrigatório',
  'observacao': 'observação',
  'oficio': 'ofício',
  'opiniao': 'opinião',
  'orcamentario': 'orçamentário',
  'orgao': 'órgão',
  'orgaos': 'órgãos',
  'paragrafo': 'parágrafo',
  'pericia': 'perícia',
  'petrea': 'pétrea',
  'petreas': 'pétreas',
  'podera': 'poderá',
  'polemica': 'polêmica',
  'politica': 'política',
  'politico': 'político',
  'portugues': 'português',
  'possivel': 'possível',
  'pratica': 'prática',
  'pratico': 'prático',
  'precatoria': 'precatória',
  'prescricao': 'prescrição',
  'previdencia': 'previdência',
  'previdenciario': 'previdenciário',
  'principio': 'princípio',
  'principios': 'princípios',
  'prisao': 'prisão',
  'protecao': 'proteção',
  'provisorio': 'provisório',
  'proxima': 'próxima',
  'proximo': 'próximo',
  'publica': 'pública',
  'publico': 'público',
  'punivel': 'punível',
  'questao': 'questão',
  'questoes': 'questões',
  'reclusao': 'reclusão',
  'regulamentacao': 'regulamentação',
  'relacao': 'relação',
  'relatorio': 'relatório',
  'republica': 'república',
  'resolucao': 'resolução',
  'reu': 'réu',
  'revogacao': 'revogação',
  'rogatoria': 'rogatória',
  'salario': 'salário',
  'sao': 'são',
  'saude': 'saúde',
  'secao': 'seção',
  'seguranca': 'segurança',
  'semelhanca': 'semelhança',
  'sentenca': 'sentença',
  'sera': 'será',
  'serao': 'serão',
  'servico': 'serviço',
  'servicos': 'serviços',
  'simultaneo': 'simultâneo',
  'sintese': 'síntese',
  'situacao': 'situação',
  'subtitulo': 'subtítulo',
  'subtracao': 'subtração',
  'sucessao': 'sucessão',
  'sumula': 'súmula',
  'sumulas': 'súmulas',
  'tambem': 'também',
  'temporario': 'temporário',
  'tendencia': 'tendência',
  'teorico': 'teórico',
  'territorio': 'território',
  'titulo': 'título',
  'topico': 'tópico',
  'topicos': 'tópicos',
  'transito': 'trânsito',
  'tres': 'três',
  'tributaria': 'tributária',
  'tributario': 'tributário',
  'ultima': 'última',
  'ultimo': 'último',
  'uniao': 'união',
  'unica': 'única',
  'unico': 'único',
  'urbanistico': 'urbanístico',
  'urgencia': 'urgência',
  'usucapiao': 'usucapião',
  'valida': 'válida',
  'valido': 'válido',
  'vigencia': 'vigência',
  'violencia': 'violência',
  'vitima': 'vítima',
  'vitimas': 'vítimas',
};

String repararAcentuacaoChatJuridico(String texto) {
  if (texto.isEmpty) return texto;
  return texto.replaceAllMapped(
    RegExp(r'[A-Za-z]+'),
    (m) {
      final palavra = m.group(0)!;
      final reparo = _reparoAcentuacaoChatJuridico[palavra.toLowerCase()];
      if (reparo == null) return palavra;
      if (palavra == palavra.toUpperCase()) return reparo.toUpperCase();
      if (palavra[0] == palavra[0].toUpperCase()) {
        return reparo[0].toUpperCase() + reparo.substring(1);
      }
      return reparo;
    },
  );
}

class FonteChatJuridico {
  const FonteChatJuridico(this.rotulo, {this.url});
  final String rotulo;
  final String? url;

  Map<String, dynamic> toJson() => {'rotulo': rotulo, 'url': url};

  static FonteChatJuridico? deJson(Object? v) {
    if (v is String && v.trim().isNotEmpty) return FonteChatJuridico(v.trim());
    if (v is Map) {
      final rotulo =
          '${v['rotulo'] ?? v['title'] ?? v['label'] ?? v['name'] ?? ''}'
              .trim();
      final url = '${v['url'] ?? v['link'] ?? ''}'.trim();
      if (rotulo.isEmpty && url.isEmpty) return null;
      return FonteChatJuridico(rotulo.isEmpty ? url : rotulo,
          url: url.isEmpty ? null : url);
    }
    return null;
  }
}

/// Anexo do chat, igual ao attachment do real: mime, base64 e nome.
/// Limite de 8MB igual ao handleFile do AssistenteOverlay.
class AnexoChatJuridico {
  const AnexoChatJuridico(
      {required this.mime, required this.dadosBase64, required this.nome});
  final String mime;
  final String dadosBase64;
  final String nome;
  bool get ehImagem => mime.startsWith('image/');
  bool get ehPdf => mime == 'application/pdf';
  bool get ehAudio => mime.startsWith('audio/');
}


/// Chat rapido: historico enxuto no envio. Antes iam 12 mensagens
/// sem teto de caracteres e o base64 de anexo ja respondido era
/// reenviado a cada pergunta, pesando no provedor sem ajudar.
/// Agora vao no maximo 6 mensagens, com teto total de caracteres,
/// mensagem antiga longa cortada e anexo so na pergunta atual.
const limiteMensagensHistoricoChatJuridico = 6;
const limiteCaracteresHistoricoChatJuridico = 12000;
const limiteCaracteresMensagemAntigaChatJuridico = 4000;

List<MensagemChatJuridico> historicoEnxutoChatJuridico(
    List<MensagemChatJuridico> historico) {
  final recentes = historico.length > limiteMensagensHistoricoChatJuridico
      ? historico.sublist(
          historico.length - limiteMensagensHistoricoChatJuridico)
      : historico;
  var total = 0;
  final mantidas = <MensagemChatJuridico>[];
  for (final m in recentes.reversed) {
    final tamanho = m.texto.length > limiteCaracteresMensagemAntigaChatJuridico
        ? limiteCaracteresMensagemAntigaChatJuridico
        : m.texto.length;
    // A pergunta atual entra sempre, mesmo se ela sozinha for longa.
    if (mantidas.isNotEmpty &&
        total + tamanho > limiteCaracteresHistoricoChatJuridico) {
      break;
    }
    mantidas.add(m);
    total += tamanho;
  }
  return mantidas.reversed.toList(growable: false);
}

/// Mensagens do envio, iguais no streaming e no envio fechado:
/// instrucao do sistema, historico enxuto, anexo com base64 so na
/// ultima mensagem e anexo antigo virando so o nome do arquivo.
List<Map<String, dynamic>> mensagensEnvioChatJuridico(
  List<MensagemChatJuridico> historico, {
  required bool analiseTempoReal,
}) {
  final recentes = historicoEnxutoChatJuridico(historico);
  return <Map<String, dynamic>>[
    {'role': 'system', 'content': _instrucaoSistemaChatJuridico(analiseTempoReal)},
    for (var i = 0; i < recentes.length; i++)
      if (recentes[i].anexo != null && i == recentes.length - 1)
        {
          'role': recentes[i].papel,
          'content': [
            {
              'type': 'text',
              'text': recentes[i].texto.isEmpty
                  ? '[Arquivo Anexado: ${recentes[i].anexo!.nome}]'
                  : '${recentes[i].texto}\n\n[Arquivo Anexado: ${recentes[i].anexo!.nome}]',
            },
            parteAnexoChatJuridico(recentes[i].anexo!),
          ],
        }
      else
        {
          'role': recentes[i].papel,
          'content': _textoHistoricoChatJuridico(
              recentes[i], i == recentes.length - 1),
        },
  ];
}

String _textoHistoricoChatJuridico(MensagemChatJuridico m, bool ehUltima) {
  var texto = m.texto;
  if (!ehUltima &&
      texto.length > limiteCaracteresMensagemAntigaChatJuridico) {
    texto =
        '${texto.substring(0, limiteCaracteresMensagemAntigaChatJuridico)}…';
  }
  final nomeAnexo = m.anexo?.nome ?? m.anexoNome;
  if (!ehUltima && nomeAnexo != null) {
    texto = texto.isEmpty
        ? '[Arquivo Anexado: $nomeAnexo]'
        : '$texto\n\n[Arquivo Anexado: $nomeAnexo]';
  }
  return texto;
}

/// Streaming de verdade: servidor repassa SSE do provedor e o texto
/// surge em partes. Se vier JSON fechado, devolve o texto dele.
Future<RespostaChatJuridico> enviarMensagemChatJuridicoStreaming(
  List<MensagemChatJuridico> historico,
  void Function(String parcial) aoReceber,
) async {
  final sessao = Supabase.instance.client.auth.currentSession;
  if (sessao == null) {
    throw const ChatJuridicoException('Entre na sua conta para usar o Chat Jurídico.');
  }
  final mensagens =
      mensagensEnvioChatJuridico(historico, analiseTempoReal: true);
  final cliente = http.Client();
  try {
    final pedido = http.Request('POST', Uri.parse('$supabaseUrlVacatio/functions/v1/assistente-juridica'))
      ..headers.addAll({
        'Content-Type': 'application/json',
        'apikey': supabaseAnonKeyVacatio,
        'Authorization': 'Bearer ${sessao.accessToken}',
      })
      ..body = jsonEncode({...corpoIaServidorVacatio(recurso: 'chat', mensagens: mensagens), 'stream': true});
    // Ociosidade de 25 s: sem primeiro texto nem pedaco novo nesse
    // tempo, para com tentar de novo em vez de girar sem fim. O
    // normal agora e primeiro texto perto de 1,5 s.
    final resposta = await cliente
        .send(pedido)
        .timeout(const Duration(seconds: 25), onTimeout: () {
      throw const ChatJuridicoException(
          'A resposta demorou demais para começar. Toque em tentar de novo.');
    });
    if (resposta.statusCode == 403) throw const ChatJuridicoException('O Chat Jurídico é um recurso Premium.');
    if (resposta.statusCode == 429) throw const ChatJuridicoException('Você atingiu o limite de uso de hoje. Tente de novo amanhã.');
    if (resposta.statusCode >= 400) throw const ChatJuridicoException('Não consegui responder agora. Tente de novo em instantes.');
    var texto = '';
    var resto = '';
    await for (final pedaco in resposta.stream
        .timeout(const Duration(seconds: 25), onTimeout: (sink) {
          sink.addError(const ChatJuridicoException(
              'A resposta parou no meio. Toque em tentar de novo.'));
          sink.close();
        })
        .transform(utf8.decoder)) {
      resto += pedaco;
      if (!resto.contains('data:')) continue;
      final linhas = resto.split('\n');
      resto = linhas.removeLast();
      for (final linha in linhas) {
        final limpa = linha.trim();
        if (!limpa.startsWith('data:')) continue;
        final dado = limpa.substring(5).trim();
        if (dado == '[DONE]' || dado.isEmpty) continue;
        try {
          final json = jsonDecode(dado);
          if (json is Map) {
            final escolhas = json['choices'];
            if (escolhas is List && escolhas.isNotEmpty && escolhas.first is Map) {
              final delta = (escolhas.first as Map)['delta'] ?? (escolhas.first as Map)['message'];
              if (delta is Map) {
                final parte = '${delta['content'] ?? ''}';
                if (parte.isNotEmpty) { texto += parte; aoReceber(repararAcentuacaoChatJuridico(texto)); }
              }
            }
          }
        } catch (_) {}
      }
    }
    if (texto.trim().isEmpty && resto.trim().isNotEmpty) {
      try {
        final json = jsonDecode(resto);
        if (json is Map) {
          final escolhas = json['choices'];
          if (escolhas is List && escolhas.isNotEmpty && escolhas.first is Map) {
            final mensagem = (escolhas.first as Map)['message'];
            if (mensagem is Map) texto = '${mensagem['content'] ?? ''}';
          }
          if (texto.isEmpty) texto = '${json['reply'] ?? json['answer'] ?? json['text'] ?? ''}';
        }
      } catch (_) { texto = resto; }
      if (texto.trim().isNotEmpty) aoReceber(repararAcentuacaoChatJuridico(texto.trim()));
    }
    if (texto.trim().isEmpty) throw const ChatJuridicoException('Não consegui gerar uma resposta agora. Tente reformular.');
    return RespostaChatJuridico(repararAcentuacaoChatJuridico(texto.trim()));
  } finally {
    cliente.close();
  }
}

/// Previa do anexo, igual ao attachmentPreview do real.
class PreviaAnexoChatJuridico {
  const PreviaAnexoChatJuridico(
      {required this.carregando,
      required this.descricao,
      this.sugestoes = const []});
  final bool carregando;
  final String descricao;
  final List<String> sugestoes;
}

const sugestoesPadraoAnexoChat = <String>[
  'Fazer resumo',
  'Análise jurídica',
  'Pontos de atenção',
  'Explicar em linguagem simples',
];

/// Mime pelo nome, para camera e seletor de arquivo.
String mimeAnexoChatJuridico(String nome) {
  final ext = nome.toLowerCase().split('.').last;
  return switch (ext) {
    'jpg' || 'jpeg' => 'image/jpeg',
    'png' => 'image/png',
    'webp' => 'image/webp',
    'gif' => 'image/gif',
    'pdf' => 'application/pdf',
    'mp3' => 'audio/mpeg',
    'm4a' => 'audio/mp4',
    'wav' => 'audio/wav',
    'ogg' || 'opus' => 'audio/ogg',
    'aac' => 'audio/aac',
    'flac' => 'audio/flac',
    _ => 'application/octet-stream',
  };
}

/// Parte multimodal da mensagem, formato compativel com o
/// OmniRoute do real: imagem, PDF e audio vao junto do texto.
Map<String, dynamic> parteAnexoChatJuridico(AnexoChatJuridico anexo) {
  if (anexo.ehImagem) {
    return {
      'type': 'image_url',
      'image_url': {'url': 'data:${anexo.mime};base64,${anexo.dadosBase64}'},
    };
  }
  if (anexo.ehAudio) {
    final formato = anexo.mime.split('/').last.replaceAll('mpeg', 'mp3');
    return {
      'type': 'input_audio',
      'input_audio': {'data': anexo.dadosBase64, 'format': formato},
    };
  }
  return {
    'type': 'file',
    'file': {
      'filename': anexo.nome,
      'file_data': 'data:${anexo.mime};base64,${anexo.dadosBase64}',
    },
  };
}

/// Le a descricao e as sugestoes da previa, mesmo formato do real.
PreviaAnexoChatJuridico previaDeRespostaAnexo(
    String texto, AnexoChatJuridico anexo) {
  final desc = RegExp(r'DESCRICAO:\s*([\s\S]*?)(?:\|\||SUGESTOES:|$)',
          caseSensitive: false)
      .firstMatch(texto);
  final sug = RegExp(r'SUGESTOES:\s*([\s\S]*)$', caseSensitive: false)
      .firstMatch(texto);
  final descricao = (desc?.group(1) ?? texto.split('\n').first).trim();
  final sugestoes = sug == null
      ? sugestoesPadraoAnexoChat
      : sug
          .group(1)!
          .split('|')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .take(4)
          .toList();
  return PreviaAnexoChatJuridico(
    carregando: false,
    descricao: descricao.isEmpty
        ? (anexo.ehImagem
            ? 'Foto anexada e pronta para análise jurídica.'
            : 'Documento "${anexo.nome}" anexado e pronto para análise.')
        : repararAcentuacaoChatJuridico(descricao),
    sugestoes: sugestoes.isEmpty ? sugestoesPadraoAnexoChat : sugestoes.map(repararAcentuacaoChatJuridico).toList(),
  );
}

class MensagemChatJuridico {
  const MensagemChatJuridico({
    required this.id,
    required this.papel,
    required this.texto,
    required this.criadaEm,
    this.fontes = const [],
    this.textoRetry,
    this.anexo,
    this.anexoNome,
  });

  final String id;

  /// user ou assistant, igual ao real.
  final String papel;
  final String texto;
  final int criadaEm;
  final List<FonteChatJuridico> fontes;

  /// Pergunta original quando a resposta falhou, para tentar de novo.
  final String? textoRetry;

  /// Anexo da mensagem. O base64 nao entra no historico persistido,
  /// so o nome, para nao estourar o armazenamento do aparelho.
  final AnexoChatJuridico? anexo;
  final String? anexoNome;

  bool get minha => papel == 'user';

  Map<String, dynamic> toJson() => {
        'id': id,
        'role': papel,
        'content': texto,
        'createdAt': criadaEm,
        if (fontes.isNotEmpty)
          'sources': fontes.map((f) => f.toJson()).toList(),
        if ((anexoNome ?? anexo?.nome) != null)
          'attachmentName': anexoNome ?? anexo!.nome,
      };

  static MensagemChatJuridico? deJson(Object? v) {
    if (v is! Map) return null;
    final texto = '${v['content'] ?? ''}';
    if (texto.isEmpty) return null;
    final fontes = <FonteChatJuridico>[];
    final bruto = v['sources'];
    if (bruto is List) {
      for (final f in bruto) {
        final fonte = FonteChatJuridico.deJson(f);
        if (fonte != null) fontes.add(fonte);
      }
    }
    final papelEhAssistente = v['role'] != 'user';
    return MensagemChatJuridico(
      id: '${v['id'] ?? ''}',
      papel: v['role'] == 'user' ? 'user' : 'assistant',
      texto: papelEhAssistente ? repararAcentuacaoChatJuridico(texto) : texto,
      criadaEm: (v['createdAt'] as num?)?.toInt() ?? 0,
      fontes: fontes,
      anexoNome: v['attachmentName']?.toString(),
    );
  }
}

class ConversaChatJuridico {
  const ConversaChatJuridico({
    required this.id,
    required this.titulo,
    required this.mensagens,
    required this.atualizadaEm,
  });

  final String id;
  final String titulo;
  final List<MensagemChatJuridico> mensagens;
  final int atualizadaEm;

  String get dataIso => DateTime.fromMillisecondsSinceEpoch(atualizadaEm)
      .toIso8601String()
      .substring(0, 10);

  Map<String, dynamic> toJson() => {
        'id': id,
        'date': dataIso,
        'title': titulo,
        'messages': mensagens.map((m) => m.toJson()).toList(),
        'updatedAt': atualizadaEm,
      };

  static ConversaChatJuridico? deJson(Object? v) {
    if (v is! Map) return null;
    final mensagens = <MensagemChatJuridico>[];
    final bruto = v['messages'];
    if (bruto is List) {
      for (final m in bruto) {
        final msg = MensagemChatJuridico.deJson(m);
        if (msg != null) mensagens.add(msg);
      }
    }
    if (mensagens.isEmpty) return null;
    return ConversaChatJuridico(
      id: '${v['id'] ?? ''}',
      titulo: '${v['title'] ?? 'Conversa'}',
      mensagens: mensagens,
      atualizadaEm: (v['updatedAt'] as num?)?.toInt() ?? 0,
    );
  }
}

class RespostaChatJuridico {
  const RespostaChatJuridico(this.texto, {this.fontes = const []});
  final String texto;
  final List<FonteChatJuridico> fontes;
}

/// Acesso conferido na base: logado e Premium. Premium nulo quer dizer
/// não deu para conferir, aí quem decide é o servidor, sem travar à toa.
class AcessoChatJuridico {
  const AcessoChatJuridico({required this.logado, this.premium});
  final bool logado;
  final bool? premium;
}

class ChatJuridicoException implements Exception {
  const ChatJuridicoException(this.mensagem);
  final String mensagem;
  @override
  String toString() => mensagem;
}

typedef EnviarMensagemChatJuridico = Future<RespostaChatJuridico> Function(
  List<MensagemChatJuridico> historico,
  bool analiseTempoReal,
);
typedef VerificarAcessoChatJuridico = Future<AcessoChatJuridico> Function();

String _novoId() =>
    '${DateTime.now().microsecondsSinceEpoch}-${math.Random().nextInt(1 << 30)}';

/// Envio padrão: função assistente-juridica, recurso chat. O
/// servidor escolhe destino e modelo, confere Premium e cota diaria
/// e faz a reserva quando a cota do principal esgota. O cliente nao
/// manda endereco interno nem nome de modelo.

/// Prompt enxuto do Chat rapido: resposta direta primeiro, alvo de
/// 250 a 350 palavras, tabela so em comparacao, exemplo so quando
/// ajudar. Antes o prompt pedia ate 7 blocos e a resposta vinha com
/// 522 a 856 palavras, demorando para gerar e para ler.
String _instrucaoSistemaChatJuridico(bool analiseTempoReal) =>
    'Você é um assistente jurídico especializado em Direito Brasileiro. Responda direto, sem preâmbulo, em português do Brasil com acentuação completa e correta em todas as palavras, por exemplo subtração, violência, ameaça, código, número, disponível e é. Nunca responda sem acentos, mesmo se a pergunta ou o histórico vierem sem acentos.\n'
    '- Comece por ## Resposta direta, com 1 a 3 frases que já resolvam a pergunta.\n'
    '- Alvo de 250 a 350 palavras no total. Pergunta simples pode ser menor. Só passe disso se a pergunta pedir detalhe ou houver vários requisitos indispensáveis.\n'
    '- Depois, ## Fundamento legal, citando artigo e lei com exatidão, sem inventar julgado, súmula ou fonte.\n'
    '- Tabela só em comparação ou lista de requisitos que fique mais clara em tabela. Exemplo prático só quando ajudar a entender ou aplicar. Pegadinha só confusão real comum. Não use todos os blocos por padrão.\n'
    '- Defeito em produto essencial do CDC, como geladeira, fogão ou celular de trabalho: diga logo na resposta direta que, sendo produto essencial, o consumidor pode pedir de imediato a troca ou a devolução do dinheiro, sem esperar o prazo de 30 dias, art. 18, parágrafo 3º, do CDC. O prazo de 30 dias do art. 18, parágrafo 1º, é a regra geral, e reclamar de vício aparente em bem durável tem prazo de 90 dias, art. 26, II, do CDC.\n'
    '- Nunca use negrito, nem com ** nem com __. Corpo e títulos em peso normal.\n'
    '- Termine com ## Base legal e fontes em uma linha curta, só com artigos e leis realmente usados.';

Future<RespostaChatJuridico> enviarMensagemChatJuridicoSupabase(
  List<MensagemChatJuridico> historico,
  bool analiseTempoReal,
) async {
  if (supabaseAnonKeyVacatio.isEmpty) {
    throw const ChatJuridicoException(
        'A chave pública do Supabase não entrou nesta build, então o chat não consegue falar com o servidor.');
  }
  final cliente = Supabase.instance.client;
  final sessao = cliente.auth.currentSession;
  if (sessao == null) {
    throw const ChatJuridicoException(
        'Entre na sua conta para usar o Chat Jurídico.');
  }
  final mensagens = mensagensEnvioChatJuridico(historico,
      analiseTempoReal: analiseTempoReal);

  Object? dados;
  try {
    final res = await cliente.functions.invoke(
      'assistente-juridica',
      headers: {'Authorization': 'Bearer ${sessao.accessToken}'},
      body: corpoIaServidorVacatio(recurso: 'chat', mensagens: mensagens),
    ).timeout(const Duration(seconds: 90));
    dados = res.data;
  } on FunctionException catch (e) {
    if (e.status == 403) {
      throw const ChatJuridicoException(
          'O Chat Jurídico é um recurso Premium.');
    }
    if (e.status == 429) {
      throw const ChatJuridicoException(
          'Você atingiu o limite de uso de hoje. Tente de novo amanhã.');
    }
    rethrow;
  }
  if (dados is String) {
    try {
      dados = jsonDecode(dados);
    } catch (_) {
      // Texto puro já é a resposta.
    }
  }
  if (dados is Map && dados['error'] != null) {
    throw const ChatJuridicoException(
        'Não consegui responder agora. Tente de novo em instantes.');
  }
  var texto = '';
  if (dados is Map) {
    final escolhas = dados['choices'];
    if (escolhas is List && escolhas.isNotEmpty && escolhas.first is Map) {
      final mensagem = (escolhas.first as Map)['message'];
      if (mensagem is Map) texto = '${mensagem['content'] ?? ''}'.trim();
    }
    if (texto.isEmpty) {
      texto =
          '${dados['reply'] ?? dados['answer'] ?? dados['text'] ?? ''}'.trim();
    }
  } else {
    texto = '${dados ?? ''}'.trim();
  }
  if (texto.isEmpty) {
    throw const ChatJuridicoException(
        'Não consegui gerar uma resposta agora. Tente reformular.');
  }
  final fontes = <FonteChatJuridico>[];
  if (dados is Map) {
    final bruto = dados['sources'] ?? dados['fontes'];
    if (bruto is List) {
      for (final f in bruto) {
        final fonte = FonteChatJuridico.deJson(f);
        if (fonte != null) fontes.add(fonte);
      }
    }
  }
  return RespostaChatJuridico(repararAcentuacaoChatJuridico(texto), fontes: fontes);
}

/// Previa do anexo igual ao handleFile do real: descricao curta e
/// 4 sugestoes. Recurso chat_anexo no servidor, com Premium e cota.
/// Se falhar, previa honesta do real.
Future<PreviaAnexoChatJuridico> analisarAnexoChatJuridicoSupabase(
    AnexoChatJuridico anexo) async {
  PreviaAnexoChatJuridico reserva() => PreviaAnexoChatJuridico(
        carregando: false,
        descricao: anexo.ehImagem
            ? 'Foto anexada e pronta para análise jurídica.'
            : 'Documento "${anexo.nome}" anexado e pronto para análise.',
        sugestoes: sugestoesPadraoAnexoChat,
      );
  if (supabaseAnonKeyVacatio.isEmpty) return reserva();
  final cliente = Supabase.instance.client;
  final sessao = cliente.auth.currentSession;
  if (sessao == null) return reserva();
  final prompt = anexo.ehImagem
      ? 'Identifique em 1 frase curta o que aparece nesta foto/documento e liste exatamente 4 ações jurídicas curtas que o usuário pode pedir (separadas por |), no formato: DESCRICAO: ... || SUGESTOES: ação 1 | ação 2 | ação 3 | ação 4'
      : 'Analise brevemente este documento (${anexo.nome}) em 1 frase curta e liste exatamente 4 ações jurídicas curtas que o usuário pode pedir (separadas por |), no formato: DESCRICAO: ... || SUGESTOES: Fazer resumo | Análise jurídica | Pontos de atenção | Explicar em linguagem simples';
  try {
    final res = await cliente.functions.invoke(
      'assistente-juridica',
      headers: {'Authorization': 'Bearer ${sessao.accessToken}'},
      body: corpoIaServidorVacatio(recurso: 'chat_anexo', mensagens: [
        {
          'role': 'user',
          'content': [
            {'type': 'text', 'text': prompt},
            parteAnexoChatJuridico(anexo),
          ],
        },
      ]),
    ).timeout(const Duration(seconds: 60));
    var dados = res.data;
    if (dados is String) {
      try {
        dados = jsonDecode(dados);
      } catch (erro, stack) { registrarErroEstudos(erro, stack, 'chat_juridico'); }
    }
    var texto = '';
    if (dados is Map) {
      final escolhas = dados['choices'];
      if (escolhas is List && escolhas.isNotEmpty && escolhas.first is Map) {
        final mensagem = (escolhas.first as Map)['message'];
        if (mensagem is Map) texto = '${mensagem['content'] ?? ''}'.trim();
      }
      if (texto.isEmpty) {
        texto = '${dados['reply'] ?? dados['answer'] ?? dados['text'] ?? ''}'
            .trim();
      }
    }
    if (texto.isEmpty) return reserva();
    return previaDeRespostaAnexo(texto, anexo);
  } catch (_) {
    return reserva();
  }
}

/// Premium do chat igual ao real: admin pela lista de e-mails, vitalício
/// pelo plano do perfil ou is_premium marcado. Sem isso o dono do
/// aplicativo caía na trava Premium da própria tela.
bool ehPremiumPerfilChatJuridico({
  String? email,
  bool? isPremium,
  String? plano,
}) =>
    ehEmailAdminVacatio(email) ||
    isPremium == true ||
    planoPerfilPremiumVacatio(plano);

/// Trava Premium igual ao real: no AssistenteOverlay só Premium ou admin
/// manda mensagem, anexo e análise em tempo real. Aqui confere perfil e
/// assinaturas ativas nas mesmas tabelas da tela de conta.
/// Cache curto do acesso por usuario: reabrir o Chat nao
/// refaz perfil e tres fontes de assinatura do zero.
String? _acessoChatUsuarioCache;
AcessoChatJuridico? _acessoChatCache;
DateTime? _acessoChatCacheEm;
Future<AcessoChatJuridico>? _acessoChatEmVoo;

Future<AcessoChatJuridico> verificarAcessoChatJuridicoSupabase() {
  if (supabaseAnonKeyVacatio.isEmpty) {
    return Future.value(const AcessoChatJuridico(logado: false));
  }
  final usuario = Supabase.instance.client.auth.currentUser;
  if (usuario == null) {
    return Future.value(const AcessoChatJuridico(logado: false));
  }
  if (_acessoChatUsuarioCache == usuario.id &&
      _acessoChatCache != null &&
      _acessoChatCacheEm != null &&
      DateTime.now().difference(_acessoChatCacheEm!) <
          const Duration(minutes: 5)) {
    return Future.value(_acessoChatCache);
  }
  if (_acessoChatEmVoo != null &&
      _acessoChatUsuarioCache == usuario.id) {
    return _acessoChatEmVoo!;
  }
  _acessoChatUsuarioCache = usuario.id;
  final futuro = _verificarAcessoChatJuridicoRede().then((acesso) {
    // Falha de rede, premium nulo, nao entra no cache.
    if (acesso.premium != null) {
      _acessoChatCache = acesso;
      _acessoChatCacheEm = DateTime.now();
    }
    return acesso;
  }).whenComplete(() => _acessoChatEmVoo = null);
  return _acessoChatEmVoo = futuro;
}

Future<AcessoChatJuridico> _verificarAcessoChatJuridicoRede() async {
  final cliente = Supabase.instance.client;
  final usuario = cliente.auth.currentUser;
  if (usuario == null) return const AcessoChatJuridico(logado: false);
  // Admin igual ao real, podeUsarPremium = isPremium || isAdmin.
  if (ehEmailAdminVacatio(usuario.email)) {
    return const AcessoChatJuridico(logado: true, premium: true);
  }
  try {
    Map<String, dynamic>? perfil;
    try {
      perfil = await cliente
          .from('profiles')
          .select('is_premium, plano, trial_expira_em')
          .eq('id', usuario.id)
          .maybeSingle()
          .timeout(const Duration(seconds: 12));
    } catch (_) {
      perfil = await cliente
          .from('profiles')
          .select('is_premium')
          .eq('id', usuario.id)
          .maybeSingle()
          .timeout(const Duration(seconds: 12));
    }
    // Teste de 3 dias da triagem tambem e Premium no Chat,
    // regra 684. Antes so planos e portao reconheciam.
    final trialExpira =
        DateTime.tryParse(perfil?['trial_expira_em']?.toString() ?? '');
    if (ehPremiumPerfilChatJuridico(
          email: usuario.email,
          isPremium: valorPremiumVacatio(perfil?['is_premium']),
          plano: perfil?['plano']?.toString(),
        ) ||
        (trialExpira != null && trialExpira.isAfter(DateTime.now()))) {
      return const AcessoChatJuridico(logado: true, premium: true);
    }
    final agora = DateTime.now().toUtc().toIso8601String();
    var algumaConsultaFalhou = false;
    Future<bool> ativa(String tabela, List<String> status) async {
      try {
        final linhas = await cliente
            .from(tabela)
            .select('status, expires_at')
            .eq('user_id', usuario.id)
            .inFilter('status', status)
            .or('expires_at.is.null,expires_at.gt.$agora')
            .limit(1)
            .timeout(const Duration(seconds: 12));
        return linhas.isNotEmpty;
      } catch (_) {
        algumaConsultaFalhou = true;
        return false;
      }
    }

    // Tres fontes em paralelo, nao em fila somando rede.
    final fontes = await Future.wait([
      ativa('play_subscriptions', const [
        'SUBSCRIPTION_STATE_ACTIVE',
        'SUBSCRIPTION_STATE_IN_GRACE_PERIOD',
      ]),
      ativa('apple_subscriptions', const ['active', 'in_grace']),
      ativa('assinaturas', const [
        'ACTIVE',
        'active',
        'Active',
        'CONFIRMED',
        'confirmed',
        'RECEIVED',
        'received',
        'PAID',
        'paid',
        'TRIALING',
        'trialing',
      ]),
    ]);
    final premium = fontes.any((f) => f);
    if (premium) return const AcessoChatJuridico(logado: true, premium: true);
    // Consulta que falhou não prova falta de Premium: premium nulo deixa
    // o servidor decidir no envio, sem travar quem já pagou.
    return AcessoChatJuridico(
        logado: true, premium: algumaConsultaFalhou ? null : false);
  } catch (_) {
    return const AcessoChatJuridico(logado: true);
  }
}

/// Markdown simples sem pacote novo: títulos, negrito, itálico, código,
/// listas, citação, tabela e links clicáveis. O real usa react-markdown
/// com GFM, aqui cobre o que a resposta do chat usa no dia a dia.
class MarkdownSimplesVacatio extends StatefulWidget {
  const MarkdownSimplesVacatio(this.texto,
      {super.key,
      this.estilo = const TextStyle(
          fontSize: tamanhoFonteCorpoRespostaChatJuridico,
          height: 1.5,
          fontWeight: FontWeight.w400)});

  final String texto;
  final TextStyle estilo;

  @override
  State<MarkdownSimplesVacatio> createState() => _MarkdownState();
}

class _MarkdownState extends State<MarkdownSimplesVacatio> {
  final _reconhecedores = <TapGestureRecognizer>[];

  @override
  void dispose() {
    for (final r in _reconhecedores) {
      r.dispose();
    }
    super.dispose();
  }

  Future<void> _abrir(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      // Link que não abre não derruba a conversa.
    }
  }

  static final _padraoInline = RegExp(
    r'\[([^\]]*)\]\((https?://[^)\s]+)\)'
    r'|\*\*([^*]+)\*\*'
    r'|__([^_]+)__'
    r'|~~([^~\n]+)~~'
    r'|\*([^*\n]+)\*'
    r'|_([^_\n]+)_'
    r'|`([^`\n]+)`'
    r'|(https?://[^\s)]+)',
  );

  List<InlineSpan> _inline(String texto, TextStyle base) {
    final spans = <InlineSpan>[];
    var resto = texto;
    while (resto.isNotEmpty) {
      final m = _padraoInline.firstMatch(resto);
      if (m == null) {
        spans.add(TextSpan(text: resto, style: base));
        break;
      }
      if (m.start > 0) {
        spans.add(TextSpan(text: resto.substring(0, m.start), style: base));
      }
      if (m.group(1) != null) {
        final url = m.group(2)!;
        final r = TapGestureRecognizer()..onTap = () => _abrir(url);
        _reconhecedores.add(r);
        spans.add(TextSpan(
          text: m.group(1)!.trim().isEmpty ? 'Abrir link' : m.group(1),
          style: base.copyWith(
              color: const Color(0xFF7DD3FC),
              decoration: TextDecoration.underline),
          recognizer: r,
        ));
      } else if (m.group(3) != null || m.group(4) != null) {
        spans.add(TextSpan(
            text: m.group(3) ?? m.group(4),
            style: base.copyWith(fontWeight: FontWeight.w400)));
      } else if (m.group(5) != null) {
        spans.add(TextSpan(
            text: m.group(5),
            style: base.copyWith(decoration: TextDecoration.lineThrough)));
      } else if (m.group(6) != null || m.group(7) != null) {
        spans.add(TextSpan(
            text: m.group(6) ?? m.group(7),
            style: base.copyWith(fontStyle: FontStyle.italic)));
      } else if (m.group(8) != null) {
        spans.add(TextSpan(
            text: m.group(8),
            style: base.copyWith(
                fontFamily: 'monospace',
                fontSize:
                    (base.fontSize ?? tamanhoFonteCorpoRespostaChatJuridico) -
                        2,
                fontWeight: FontWeight.w400,
                backgroundColor: _secundario,
                color: _ambar)));
      } else if (m.group(9) != null) {
        final url = m.group(9)!;
        final r = TapGestureRecognizer()..onTap = () => _abrir(url);
        _reconhecedores.add(r);
        spans.add(TextSpan(
          text: url,
          style: base.copyWith(
              color: const Color(0xFF7DD3FC),
              decoration: TextDecoration.underline),
          recognizer: r,
        ));
      }
      resto = resto.substring(m.end);
    }
    return spans;
  }

  Widget _rico(String texto, TextStyle base) => SelectableText.rich(
        TextSpan(children: _inline(texto, base)),
        style: base,
      );

  bool _linhaTabela(String l) =>
      l.trim().startsWith('|') && l.trim().endsWith('|') && l.contains('|', 1);

  bool _separadorTabela(String l) =>
      RegExp(r'^\|[\s:\-|]+\|$').hasMatch(l.trim());

  List<String> _celulas(String l) => l
      .trim()
      .substring(1, l.trim().length - 1)
      .split('|')
      .map((c) => c.trim())
      .toList();

  @override
  Widget build(BuildContext context) {
    final base = widget.estilo.copyWith(color: Colors.white);
    final tamanhoCorpo = base.fontSize ?? tamanhoFonteCorpoRespostaChatJuridico;
    final escalaTexto = MediaQuery.textScalerOf(context).scale(1);
    final larguraMarcador = (24 * escalaTexto).clamp(24.0, 40.0);
    // Igual ao real: tabela emendada com || vira linhas individuais.
    final normalizado = widget.texto
        .replaceAll('\r\n', '\n')
        .replaceAllMapped(RegExp(r'\|\s*\|\s*(?=[^:\s\n-])'), (_) => '|\n|');
    final linhas = normalizado.split('\n');
    final blocos = <Widget>[];
    var i = 0;
    while (i < linhas.length) {
      final linha = linhas[i];
      final limpa = linha.trim();
      if (limpa.isEmpty) {
        i++;
        continue;
      }
      // Tabela GFM simples, com rolagem lateral como no real.
      if (_linhaTabela(linha) &&
          i + 1 < linhas.length &&
          _separadorTabela(linhas[i + 1])) {
        final cabecalho = _celulas(linha);
        i += 2;
        final corpo = <List<String>>[];
        while (i < linhas.length && _linhaTabela(linhas[i])) {
          corpo.add(_celulas(linhas[i]));
          i++;
        }
        blocos.add(Container(
          margin: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            border: Border.all(color: _borda),
            borderRadius: BorderRadius.circular(12),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: LayoutBuilder(builder: (context, constraints) {
              final colunas = cabecalho.isEmpty ? 1 : cabecalho.length;
              final larguraMinimaColuna =
                  (112 * escalaTexto).clamp(112.0, 180.0);
              final larguraColuna = math.max(
                  constraints.maxWidth / colunas, larguraMinimaColuna);
              return SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: SizedBox(
                  width: larguraColuna * colunas,
                  child: Table(
                    columnWidths: {
                      for (var c = 0; c < colunas; c++)
                        c: FixedColumnWidth(larguraColuna),
                    },
                    border: const TableBorder(
                        horizontalInside: BorderSide(color: _borda)),
                    children: [
                      TableRow(
                        decoration: const BoxDecoration(color: _secundario),
                        children: [
                          for (final c in cabecalho)
                            Padding(
                              padding: const EdgeInsets.all(8),
                              child: _rico(
                                  c,
                                  base.copyWith(
                                      fontSize: tamanhoCorpo - 2,
                                      fontWeight: FontWeight.w400)),
                            ),
                        ],
                      ),
                      for (final linhaCorpo in corpo)
                        TableRow(children: [
                          for (var c = 0; c < cabecalho.length; c++)
                            Padding(
                              padding: const EdgeInsets.all(8),
                              child: _rico(
                                  c < linhaCorpo.length ? linhaCorpo[c] : '',
                                  base.copyWith(
                                      fontSize: tamanhoCorpo - 2,
                                      fontWeight: FontWeight.w400)),
                            ),
                        ]),
                    ],
                  ),
                ),
              );
            }),
          ),
        ));
        continue;
      }
      if (limpa.startsWith('```')) {
        final codigo = <String>[];
        i++;
        while (i < linhas.length && !linhas[i].trim().startsWith('```')) {
          codigo.add(linhas[i]);
          i++;
        }
        i++;
        blocos.add(Container(
          width: double.infinity,
          margin: const EdgeInsets.symmetric(vertical: 8),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: _secundario,
            border: Border.all(color: _borda),
            borderRadius: BorderRadius.circular(12),
          ),
          child: SelectableText(codigo.join('\n'),
              style: base.copyWith(
                  fontFamily: 'monospace',
                  fontSize: tamanhoCorpo - 2,
                  fontWeight: FontWeight.w400,
                  color: _ambar)),
        ));
        continue;
      }
      final titulo = RegExp(r'^(#{1,6})\s+(.*)$').firstMatch(limpa);
      if (titulo != null) {
        final nivel = titulo.group(1)!.length;
        final nomeBloco = titulo.group(2)!.replaceAll(RegExp(r'^[0-9]+[.)]\s*'), '');
        final iconeBloco = switch (nomeBloco.toLowerCase()) {
          String t when t.contains('resposta direta') => Icons.bolt_outlined,
          String t when t.contains('fundamento') || t.contains('base legal') => Icons.menu_book_outlined,
          String t when t.contains('tabela') => Icons.table_chart_outlined,
          String t when t.contains('exemplo') => Icons.lightbulb_outline,
          String t when t.contains('pegadinha') => Icons.warning_amber_outlined,
          String t when t.contains('resumo') => Icons.bookmark_outline,
          _ => Icons.article_outlined,
        };
        blocos.add(Padding(
          padding: const EdgeInsets.only(top: 12, bottom: 4),
          child: Row(children: [
            Icon(iconeBloco, size: 19, color: _principal),
            const SizedBox(width: 8),
            Expanded(
                child: _rico(
                    nomeBloco,
                    base.copyWith(
                        fontSize: nivel == 1 ? tamanhoCorpo + 3 : tamanhoCorpo + 1,
                        // Titulo e destaque real: negrito so aqui e
                        // no destaque, corpo segue peso normal.
                        fontWeight: FontWeight.w800))),
          ]),
        ));
        i++;
        continue;
      }
      final item = RegExp(r'^[-*•]\s+(.*)$').firstMatch(limpa);
      final numerado = RegExp(r'^(\d+)[.)]\s+(.*)$').firstMatch(limpa);
      if (item != null || numerado != null) {
        final marcador = item != null ? '•' : '${numerado!.group(1)}.';
        final conteudo = item?.group(1) ?? numerado!.group(2)!;
        blocos.add(Padding(
          padding: const EdgeInsets.only(left: 4, top: 2, bottom: 2),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(
                width: larguraMarcador,
                child: Text(marcador,
                    style: base.copyWith(
                        fontSize: tamanhoCorpo,
                        color: _principal,
                        fontWeight: FontWeight.w400))),
            Expanded(child: _rico(conteudo, base)),
          ]),
        ));
        i++;
        continue;
      }
      if (limpa.startsWith('> ')) {
        blocos.add(Container(
          margin: const EdgeInsets.symmetric(vertical: 6),
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
          decoration: const BoxDecoration(
            border: Border(left: BorderSide(color: _principal, width: 3)),
            color: _secundario,
          ),
          child: _rico(
              limpa.substring(2), base.copyWith(fontStyle: FontStyle.italic)),
        ));
        i++;
        continue;
      }
      if (limpa == '---' || limpa == '***') {
        blocos.add(const Divider(color: _borda, height: 20));
        i++;
        continue;
      }
      blocos.add(Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: _rico(limpa, base),
      ));
      i++;
    }
    // Corpo da resposta em peso normal mesmo com Texto em negrito da
    // acessibilidade ligado, regra 478. Titulo, cabecalho de tabela,
    // marcador e negrito do markdown continuam destaque porque o peso
    // deles esta escrito no proprio estilo.
    return PesoNormalSemNegritoForcadoEstudos(
      child: Column(
          crossAxisAlignment: CrossAxisAlignment.start, children: blocos),
    );
  }
}

/// Rota dedicada do Chat Jurídico, ordem de Mason em 2026-12-18.
///
/// O Chat não mora no rodapé e não abre embutido na área de
/// conteúdo. Toda entrada empurra esta rota opaca no navegador
/// raiz, cobrindo rodapé no celular e menu lateral no desktop.
/// A tela entra inteira da direita para a esquerda, com sombra na
/// borda de ataque, e volta pelo mesmo caminho. Com redução de
/// movimento do sistema, a troca é seca.
class RotaChatJuridico extends PageRouteBuilder<void> {
  RotaChatJuridico({
    required WidgetBuilder builder,
    bool reduzirMovimento = false,
    super.settings,
  }) : super(
          opaque: true,
          fullscreenDialog: true,
          transitionDuration: reduzirMovimento
              ? Duration.zero
              : const Duration(milliseconds: 460),
          reverseTransitionDuration: reduzirMovimento
              ? Duration.zero
              : const Duration(milliseconds: 360),
          pageBuilder: (context, animation, secondaryAnimation) =>
              builder(context),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            if (reduzirMovimento ||
                MediaQuery.disableAnimationsOf(context)) {
              return child;
            }
            final entrada = CurvedAnimation(
              parent: animation,
              curve: const Cubic(.22, 1, .36, 1),
              reverseCurve: const Cubic(.55, 0, .85, .36),
            );
            // Sem véu nem fade sobre a tela anterior, ordem de
            // Mason em 2026-12-19: o Chat entra sólido da direita
            // para a esquerda, igual a toda página nova.
            return SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(1, 0),
                end: Offset.zero,
              ).animate(entrada),
              // Fronteira de pintura para a sombra grande nao
              // repintar a cada quadro do deslize, e ticker
              // segurado ate assentar: o buraco negro comeca
              // depois da entrada, nao disputando com ela.
              child: RepaintBoundary(
                child: DecoratedBox(
                decoration: const BoxDecoration(
                  color: _fundo,
                  boxShadow: [
                    BoxShadow(
                      color: Color(0xB3000000),
                      blurRadius: 36,
                      offset: Offset(-14, 0),
                    ),
                    BoxShadow(
                      color: Color(0x33E61942),
                      blurRadius: 22,
                      offset: Offset(-4, 0),
                    ),
                  ],
                ),
                child: TickerMode(
                  enabled:
                      animation.status == AnimationStatus.completed &&
                          secondaryAnimation.status ==
                              AnimationStatus.dismissed,
                  child: child,
                ),
                ),
              ),
            );
          },
        );
}

/// Abre o Chat Jurídico em tela toda dedicada, da direita para a
/// esquerda e sem rodapé. É a única forma de abrir o Chat por
/// toque: Ferramentas, busca, artigo, menu e Todas as funções
/// passam por aqui, sempre no navegador raiz.
Future<void> abrirChatJuridico(
  BuildContext context, {
  String perguntaInicial = '',
  VoidCallback? onAbrirPremium,
}) {
  return Navigator.of(context, rootNavigator: true).push<void>(
    RotaChatJuridico(
      settings: const RouteSettings(name: '/chat-juridico'),
      reduzirMovimento: MediaQuery.disableAnimationsOf(context),
      builder: (_) => TelaChatJuridico(
        perguntaInicial: perguntaInicial,
        onAbrirPremium: onAbrirPremium,
      ),
    ),
  );
}

/// Tela do Chat Jurídico, rota /chat-juridico do real. Separada do Horus:
/// aqui é conversa dentro do aplicativo, identidade Estudos Jurídicos
/// vinho e vermelho, sem verde WhatsApp.
class TelaChatJuridico extends StatefulWidget {
  const TelaChatJuridico({
    super.key,
    this.perguntaInicial = '',
    this.onVoltar,
    this.onAbrirPremium,
    this.enviarMensagem,
    this.verificarAcesso,
    this.ditado,
    this.analisarAnexo,
    this.escolherAnexo,
    this.gerarPratica,
  });

  /// Igual ao parâmetro pergunta da rota real, só preenche o campo.
  final String perguntaInicial;
  final VoidCallback? onVoltar;
  final VoidCallback? onAbrirPremium;

  /// Injetáveis para teste. Sem eles, usa Supabase de verdade.
  final EnviarMensagemChatJuridico? enviarMensagem;
  final VerificarAcessoChatJuridico? verificarAcesso;
  final DitadoVozVacatio? ditado;
  final Future<PreviaAnexoChatJuridico> Function(AnexoChatJuridico)?
      analisarAnexo;

  /// Tipo pedido: camera, pdf ou audio. Sem ele, camera e seletor reais.
  final Future<AnexoChatJuridico?> Function(String tipo)? escolherAnexo;

  /// Prática do tema, injetável para teste.
  final GerarPraticaChat? gerarPratica;

  @override
  State<TelaChatJuridico> createState() => _TelaChatJuridicoState();
}

class _TelaChatJuridicoState extends State<TelaChatJuridico> {
  final _campo = TextEditingController();
  final _rolagem = ScrollController();
  String _conversaId = _novoId();
  final _mensagens = <MensagemChatJuridico>[];
  var _conversas = <ConversaChatJuridico>[];
  late final List<String> _sugestoes;
  bool _revelando = false;
  bool _pararRevelacao = false;
  bool _enviando = false;
  // Regra 662: id da resposta em andamento, chave estavel do
  // indicador unico de etapas por mensagem.
  String? _idRespostaAtual;
  AcessoChatJuridico? _acesso;
  AnexoChatJuridico? _anexo;
  PreviaAnexoChatJuridico? _previaAnexo;
  late final DitadoVozVacatio _ditado = widget.ditado ?? DitadoVozAparelho();
  bool _ouvindo = false;
  String _baseDitado = '';

  EnviarMensagemChatJuridico get _enviar =>
      widget.enviarMensagem ?? enviarMensagemChatJuridicoSupabase;

  bool get _semPremium => _acesso != null && _acesso!.premium == false;
  bool get _deslogado => _acesso != null && !_acesso!.logado;

  @override
  void initState() {
    super.initState();
    final pool = [...sugestoesChatJuridico]..shuffle();
    _sugestoes = pool.take(4).toList();
    _campo.text = widget.perguntaInicial;
    _carregarHistorico();
    _conferirAcesso();
  }

  @override
  void didUpdateWidget(covariant TelaChatJuridico oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.perguntaInicial != oldWidget.perguntaInicial &&
        widget.perguntaInicial.isNotEmpty) {
      _campo.text = widget.perguntaInicial;
      _campo.selection = TextSelection.collapsed(offset: _campo.text.length);
    }
  }

  @override
  void dispose() {
    _ditado.parar();
    _campo.dispose();
    _rolagem.dispose();
    super.dispose();
  }

  Future<void> _conferirAcesso() async {
    try {
      final acesso = await (widget.verificarAcesso ??
          verificarAcessoChatJuridicoSupabase)();
      if (mounted) setState(() => _acesso = acesso);
    } catch (_) {
      // Sem conferir, o servidor decide no envio.
    }
  }

  Future<void> _carregarHistorico() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final bruto = prefs.getString(chaveHistoricoChatJuridico);
      if (bruto == null || bruto.isEmpty) return;
      final lista = jsonDecode(bruto);
      if (lista is! List) return;
      final conversas = <ConversaChatJuridico>[];
      for (final item in lista) {
        final conversa = ConversaChatJuridico.deJson(item);
        if (conversa != null) conversas.add(conversa);
      }
      conversas.sort((a, b) => b.atualizadaEm.compareTo(a.atualizadaEm));
      if (mounted) setState(() => _conversas = conversas);
    } catch (_) {
      // Histórico corrompido não impede conversar.
    }
  }

  Future<void> _persistir() async {
    if (_mensagens.isEmpty) return;
    final primeira = _mensagens.first.texto;
    final conversa = ConversaChatJuridico(
      id: _conversaId,
      titulo: primeira.length > 60 ? primeira.substring(0, 60) : primeira,
      mensagens: List.of(_mensagens),
      atualizadaEm: DateTime.now().millisecondsSinceEpoch,
    );
    _conversas = [
      conversa,
      ..._conversas.where((c) => c.id != _conversaId),
    ].take(100).toList();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(chaveHistoricoChatJuridico,
          jsonEncode(_conversas.map((c) => c.toJson()).toList()));
    } catch (_) {
      // Sem persistir, a conversa segue na tela.
    }
  }

  void _descer() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_rolagem.hasClients) {
        _rolagem.animateTo(_rolagem.position.maxScrollExtent,
            duration: const Duration(milliseconds: 320), curve: Curves.easeOut);
      }
    });
  }

  void _aviso(String texto) {
    // Flutuante, escuro e acima do campo: o SnackBar padrão branco
    // cobria o campo de mensagem e duplicava a faixa Premium do topo.
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(texto, style: const TextStyle(color: Colors.white)),
        backgroundColor: _card,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 96),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: const BorderSide(color: _borda)),
      ));
  }

  void _travaPremium() {
    // Sem aviso aqui: a faixa Premium já está fixa no topo da tela e o
    // aviso repetido cobria o campo, como no print do Mason.
    widget.onAbrirPremium?.call();
  }

  void _novaConversa() {
    setState(() {
      _conversaId = _novoId();
      _mensagens.clear();
      _campo.clear();
      _anexo = null;
      _previaAnexo = null;
    });
  }

  void _abrirConversa(ConversaChatJuridico conversa) {
    setState(() {
      _conversaId = conversa.id;
      _mensagens
        ..clear()
        ..addAll(conversa.mensagens);
    });
    _descer();
  }

  Future<void> _excluirConversa(ConversaChatJuridico conversa) async {
    setState(() =>
        _conversas = _conversas.where((c) => c.id != conversa.id).toList());
    if (conversa.id == _conversaId) _novaConversa();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(chaveHistoricoChatJuridico,
          jsonEncode(_conversas.map((c) => c.toJson()).toList()));
    } catch (erro, stack) { registrarErroEstudos(erro, stack, 'chat_juridico'); }
  }

  Future<void> _mandar([String? textoRetry]) async {
    final texto = (textoRetry ?? _campo.text).trim();
    if ((texto.isEmpty && _anexo == null) || _enviando) return;
    if (_deslogado) {
      _aviso('Entre na sua conta para usar o Chat Jurídico.');
      return;
    }
    if (_semPremium) {
      _travaPremium();
      return;
    }
    final anexo = textoRetry == null ? _anexo : null;
    setState(() {
      _mensagens.add(MensagemChatJuridico(
        id: _novoId(),
        papel: 'user',
        texto: texto,
        criadaEm: DateTime.now().millisecondsSinceEpoch,
        anexo: anexo,
        anexoNome: anexo?.nome,
      ));
      _campo.clear();
      _anexo = null;
      _previaAnexo = null;
      _enviando = true;
    });
    _descer();
    unawaited(_persistir());
    final idResposta = _novoId();
    _idRespostaAtual = idResposta;
    // Regra 662: chunk de streaming nao reconstrói a tela a cada
    // pedaco. Junta os pedacos e mostra no maximo a cada 90 ms,
    // e a rolagem acompanha no maximo a cada 350 ms, sem reiniciar
    // animacao de rolagem a cada chunk, que era o travamento.
    var parcialPendente = '';
    Timer? timerParcial;
    var ultimaRolagem = DateTime.fromMillisecondsSinceEpoch(0);
    void aplicarParcial() {
      timerParcial = null;
      if (!mounted || parcialPendente.isEmpty) return;
      final parcial = parcialPendente;
      setState(() {
        _revelando = true;
        final indice = _mensagens.indexWhere((m) => m.id == idResposta);
        final parcialMsg = MensagemChatJuridico(id: idResposta, papel: 'assistant', texto: parcial, criadaEm: DateTime.now().millisecondsSinceEpoch);
        if (indice < 0) { _mensagens.add(parcialMsg); } else { _mensagens[indice] = parcialMsg; }
      });
      final agora = DateTime.now();
      if (_rolagem.hasClients &&
          _rolagem.position.pixels > _rolagem.position.maxScrollExtent - 240 &&
          agora.difference(ultimaRolagem).inMilliseconds >= 350) {
        ultimaRolagem = agora;
        _descer();
      }
    }
    var primeiroParcialAplicado = false;
    void mostrarParcial(String parcial) {
      if (!mounted || parcial.isEmpty || parcial == parcialPendente) return;
      parcialPendente = parcial;
      // Chat rapido: o primeiro texto aparece na hora, sem esperar
      // o freio. O freio de 90 ms da regra 662 vale so dos pedacos
      // seguintes em diante, para a tela nao reconstruir sem parar.
      if (!primeiroParcialAplicado) {
        primeiroParcialAplicado = true;
        aplicarParcial();
        return;
      }
      timerParcial ??=
          Timer(const Duration(milliseconds: 90), aplicarParcial);
    }
    try {
      final historico =
          _mensagens.where((m) => m.textoRetry == null).toList(growable: false);
      final RespostaChatJuridico resposta;
      if (widget.enviarMensagem == null) {
        resposta = await enviarMensagemChatJuridicoStreaming(historico, mostrarParcial);
      } else {
        resposta = await _enviar(historico, true);
        final palavras = resposta.texto.split(RegExp(r'(?<=\s)'));
        var acumulado = '';
        for (var i = 0; i < palavras.length; i++) {
          if (_pararRevelacao) break;
          acumulado += palavras[i];
          if (i % 3 == 2 || i == palavras.length - 1) {
            mostrarParcial(acumulado);
            await Future<void>.delayed(const Duration(milliseconds: 24));
          }
        }
      }
      if (!mounted) return;
      setState(() {
        _revelando = false;
        _pararRevelacao = false;
        final indice = _mensagens.indexWhere((m) => m.id == idResposta);
        final finalMsg = MensagemChatJuridico(id: idResposta, papel: 'assistant', texto: resposta.texto, criadaEm: DateTime.now().millisecondsSinceEpoch, fontes: resposta.fontes);
        if (indice < 0) { _mensagens.add(finalMsg); } else { _mensagens[indice] = finalMsg; }
      });
    } catch (e) {
      if (!mounted) return;
      final mensagem = e is ChatJuridicoException
          ? e.mensagem
          : 'Não consegui responder agora. Tente de novo em instantes.';
      setState(() {
        _mensagens.add(MensagemChatJuridico(
          id: _novoId(),
          papel: 'assistant',
          texto: mensagem,
          criadaEm: DateTime.now().millisecondsSinceEpoch,
          textoRetry: texto,
        ));
      });
    } finally {
      timerParcial?.cancel();
      if (mounted) {
        setState(() {
          _enviando = false;
          _revelando = false;
          _idRespostaAtual = null;
        });
      }
      unawaited(_persistir());
      _descer();
    }
  }

  // Menu do +: Camera e PDF, sem audio desde a build 155. Trava Premium
  // igual ao abrirAnexos do AssistenteOverlay.
  void _anexar() {
    if (_semPremium) {
      _travaPremium();
      return;
    }
    if (_deslogado) {
      _aviso('Entre na sua conta para usar o Chat Jurídico.');
      return;
    }
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: _card,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (contextoFolha) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 16),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            for (final (tipo, icone, rotulo, dica)
                in <(String, IconData, String, String)>[
              ('camera', Icons.camera_alt_outlined, 'Câmera', 'Tirar foto'),
              ('pdf', Icons.description_outlined, 'PDF', 'Anexar documento'),
            ])
              ListTile(
                key: Key('chat-anexo-$tipo'),
                leading: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: _principal.withValues(alpha: .2),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icone, size: 18, color: _principal),
                ),
                title: Text(rotulo,
                    style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w400,
                        color: Colors.white)),
                subtitle: Text(dica,
                    style: const TextStyle(fontSize: 11, color: _muted)),
                onTap: () {
                  Navigator.pop(contextoFolha);
                  _escolherAnexo(tipo);
                },
              ),
          ]),
        ),
      ),
    );
  }

  Future<void> _escolherAnexo(String tipo) async {
    AnexoChatJuridico? anexo;
    try {
      anexo = widget.escolherAnexo != null
          ? await widget.escolherAnexo!(tipo)
          : tipo == 'camera'
              ? await _fotografar()
              : await _selecionarArquivo(tipo);
    } catch (_) {
      if (mounted) _aviso('Não consegui abrir o arquivo agora.');
      return;
    }
    if (anexo == null || !mounted) return;
    if (anexo.dadosBase64.length > 8 * 1024 * 1024 * 4 ~/ 3) {
      _aviso('Arquivo maior que 8MB');
      return;
    }
    setState(() {
      _anexo = anexo;
      _previaAnexo = PreviaAnexoChatJuridico(
        carregando: true,
        descricao: anexo!.ehImagem
            ? 'Analisando imagem com a IA...'
            : 'Lendo e analisando documento...',
      );
    });
    final previa = await (widget.analisarAnexo ??
        analisarAnexoChatJuridicoSupabase)(anexo);
    if (mounted && _anexo == anexo) {
      setState(() => _previaAnexo = previa);
    }
  }

  Future<AnexoChatJuridico?> _selecionarArquivo(String tipo) async {
    final arquivo = await FilePicker.pickFile(
      type: tipo == 'pdf' ? FileType.custom : FileType.audio,
      allowedExtensions: tipo == 'pdf' ? const ['pdf'] : null,
    );
    if (arquivo == null) return null;
    final bytes = await arquivo.readAsBytes();
    if (bytes.length > 8 * 1024 * 1024) {
      if (mounted) _aviso('Arquivo maior que 8MB');
      return null;
    }
    return AnexoChatJuridico(
      mime: mimeAnexoChatJuridico(arquivo.name),
      dadosBase64: base64Encode(bytes),
      nome: arquivo.name,
    );
  }

  Future<AnexoChatJuridico?> _fotografar() async {
    List<CameraDescription> cameras;
    try {
      cameras = await availableCameras();
    } catch (_) {
      cameras = const [];
    }
    if (cameras.isEmpty) {
      // Sem camera no aparelho, foto da galeria pelo seletor.
      final arquivo = await FilePicker.pickFile(type: FileType.image);
      if (arquivo == null) return null;
      final bytes = await arquivo.readAsBytes();
      if (bytes.length > 8 * 1024 * 1024) {
        if (mounted) _aviso('Arquivo maior que 8MB');
        return null;
      }
      return AnexoChatJuridico(
        mime: mimeAnexoChatJuridico(arquivo.name),
        dadosBase64: base64Encode(bytes),
        nome: arquivo.name,
      );
    }
    if (!mounted) return null;
    return Navigator.push<AnexoChatJuridico>(
      context,
      MaterialPageRoute(builder: (_) => _TelaCameraAnexoChat(cameras: cameras)),
    );
  }

  // Ditado igual ao toggleMic do real: parcial dentro do campo,
  // toque de novo para, texto final fica no campo.
  Future<void> _microfone() async {
    if (!_ouvindo) _baseDitado = _campo.text.trim();
    void aplicar(String texto, bool fim) {
      if (!mounted) return;
      final junto = _baseDitado.isEmpty ? texto : '$_baseDitado $texto';
      setState(() {
        _ouvindo = !fim;
        _campo.text = junto;
        _campo.selection = TextSelection.collapsed(offset: junto.length);
      });
    }

    try {
      await _ditado.alternar(
        aoParcial: (parcial) => aplicar(parcial, false),
        aoFinal: (texto) => aplicar(texto, true),
        aoErro: (mensagem) {
          if (!mounted) return;
          setState(() => _ouvindo = false);
          _aviso(mensagem);
        },
      );
      if (mounted) setState(() => _ouvindo = _ditado.ouvindo);
    } on VozVacatioException catch (e) {
      if (!mounted) return;
      setState(() => _ouvindo = false);
      _aviso(e.mensagem);
    }
  }

  Widget _painelConversas({VoidCallback? aoFechar}) {
    return Container(
      key: const Key('chat-menu-conversas'),
      width: 300,
      height: double.infinity,
      decoration: const BoxDecoration(color: _card, border: Border(right: BorderSide(color: _borda))),
      child: SafeArea(child: Column(children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: _borda))),
          child: Row(children: [
            const Expanded(child: Text('Chat Jurídico', style: TextStyle(fontFamily: 'PlusJakartaSans', fontSize: 16, fontWeight: FontWeight.w400, color: Colors.white))),
            if (aoFechar != null)
              IconButton(tooltip: 'Fechar', onPressed: aoFechar, icon: const Icon(Icons.close, size: 16, color: _muted), style: IconButton.styleFrom(backgroundColor: _secundario, minimumSize: const Size(32, 32))),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: FilledButton.icon(
            key: const Key('chat-nova-conversa'),
            onPressed: () { aoFechar?.call(); _novaConversa(); },
            icon: const Icon(Icons.add_comment_outlined, size: 16),
            label: const Text('Nova conversa'),
            style: FilledButton.styleFrom(backgroundColor: _principal, minimumSize: const Size.fromHeight(44), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
          ),
        ),
        const Align(alignment: Alignment.centerLeft, child: Padding(padding: EdgeInsets.fromLTRB(16, 10, 16, 6), child: Text('Conversas passadas', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w400, color: _muted)))),
        Expanded(child: _conversas.isEmpty
            ? const Padding(padding: EdgeInsets.symmetric(vertical: 24, horizontal: 16), child: Text('Sem conversas ainda.', style: TextStyle(color: _muted)))
            : ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                itemCount: _conversas.length,
                itemBuilder: (_, i) {
                  final conversa = _conversas[i];
                  final atual = conversa.id == _conversaId;
                  return ListTile(
                    dense: true,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    tileColor: atual ? _principal.withValues(alpha: .15) : Colors.transparent,
                    title: Text(conversa.titulo, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: tamanhoFonteCorpoRespostaChatJuridico, color: atual ? Colors.white : Colors.white70, fontWeight: atual ? FontWeight.w400 : FontWeight.w400)),
                    subtitle: Text(_dataCurta(conversa.atualizadaEm), style: const TextStyle(color: _muted, fontSize: 12)),
                    trailing: IconButton(tooltip: 'Excluir conversa', icon: const Icon(Icons.close, size: 18, color: _muted), onPressed: () => _excluirConversa(conversa)),
                    onTap: () { aoFechar?.call(); _abrirConversa(conversa); },
                  );
                },
              )),
      ])),
    );
  }

  void _abrirHistorico() {
    // Menu esquerdo estilo ChatGPT, ordem de Mason em 2026-12-21.
    showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Fechar conversas',
      barrierColor: Colors.black.withValues(alpha: .5),
      transitionDuration: const Duration(milliseconds: 300),
      transitionBuilder: (context, animacao, _, filho) => SlideTransition(
        position: Tween<Offset>(begin: const Offset(-1, 0), end: Offset.zero).animate(CurvedAnimation(parent: animacao, curve: Curves.easeOutCubic)),
        child: filho,
      ),
      pageBuilder: (contextoFolha, _, __) => Align(
        alignment: Alignment.centerLeft,
        child: Material(color: Colors.transparent, child: _painelConversas(aoFechar: () => Navigator.of(contextoFolha).pop())),
      ),
    );
  }

  String _dataCurta(int millis) {
    final d = DateTime.fromMillisecondsSinceEpoch(millis);
    String dois(int v) => v.toString().padLeft(2, '0');
    return '${dois(d.day)}/${dois(d.month)}/${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    final desktop = MediaQuery.sizeOf(context).width >= 1024;
    final conteudo = Column(children: [
        _cabecalho(context),
        if (_deslogado)
          _faixaAviso(Icons.login,
              'Entre na sua conta para usar o Chat Jurídico. A conversa fica salva neste aparelho.'),
        if (_semPremium)
          _faixaAviso(Icons.workspace_premium,
              'O Chat Jurídico faz parte de Estudos Jurídicos Premium.',
              acao: 'Ver Premium', onAcao: _travaPremium),
        Expanded(
          child: _mensagens.isEmpty && !_enviando
              ? _estadoVazio()
              : ListView.builder(
                  controller: _rolagem,
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.fromLTRB(_margem, 16, _margem, 16),
                  // Regra 662: um indicador so por mensagem em
                  // andamento, com chave estavel pelo id da
                  // resposta, e ele sai de cena quando o texto
                  // parcial comeca a chegar, sem empilhar animacao
                  // em cima da resposta.
                  itemCount:
                      _mensagens.length + (_enviando && !_revelando ? 1 : 0),
                  itemBuilder: (_, i) {
                    if (i == _mensagens.length) {
                      return RepaintBoundary(
                        child: _IndicadorDigitando(
                          key: ValueKey(
                              'chat-digitando-${_idRespostaAtual ?? 'atual'}'),
                        ),
                      );
                    }
                    final mensagem = _mensagens[i];
                    return RepaintBoundary(
                      key: ValueKey('chat-msg-${mensagem.id}'),
                      child: _balao(mensagem),
                    );
                  },
                ),
        ),
        _campoMensagem(context),
      ]);
    return Scaffold(
      key: const Key('chat-juridico-tela-dedicada'),
      backgroundColor: _fundo,
      body: desktop ? Row(children: [_painelConversas(), Expanded(child: conteudo)]) : conteudo,
    );
  }

  Widget _cabecalho(BuildContext context) {
    final inset = MediaQuery.paddingOf(context).top;
    final estreito = MediaQuery.sizeOf(context).width < 1024;
    return Container(
      constraints: BoxConstraints(minHeight: 64 + inset),
      padding: EdgeInsets.fromLTRB(16, inset + 9.6, 16, 8),
      decoration: BoxDecoration(
        color: _fundo.withValues(alpha: .95),
        border: Border(bottom: BorderSide(color: _borda.withValues(alpha: .7))),
      ),
      child: Row(children: [
        BotaoVoltarEstudos(
          key: const Key('chat-juridico-voltar'),
          onPressed: () => voltarEstudos(context, onVoltar: widget.onVoltar),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Center(
            child: Container(
              key: const Key('chat-analise-tempo-real-selo'),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              decoration: BoxDecoration(
                color: _principal.withValues(alpha: .15),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: _principal),
              ),
              child: const Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.public, size: 14, color: _principal),
                SizedBox(width: 8),
                Flexible(child: Text('Análise em tempo real', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w400, color: _principal))),
              ]),
            ),
          ),
        ),
        if (estreito) ...[
          const SizedBox(width: 8),
          _botaoCirculo(icone: Icons.menu, dica: 'Conversas do Chat Jurídico', onTap: _abrirHistorico),
          const SizedBox(width: 8),
          _botaoCirculo(icone: Icons.edit_square, dica: 'Nova conversa', onTap: _novaConversa),
        ],
      ]),
    );
  }

  Widget _botaoCirculo(
      {Key? chave,
      required IconData icone,
      required String dica,
      required VoidCallback onTap}) {
    return Tooltip(
      message: dica,
      child: Material(
        color: _mutedFundo.withValues(alpha: .8),
        shape: const CircleBorder(),
        child: InkWell(
          key: chave,
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 44,
            height: 44,
            child: Icon(icone, color: Colors.white, size: 20),
          ),
        ),
      ),
    );
  }

  Widget _faixaAviso(IconData icone, String texto,
      {String? acao, VoidCallback? onAcao}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(_margem, 10, _margem, 10),
      color: _principal.withValues(alpha: .12),
      child: Row(children: [
        Icon(icone, size: 18, color: _principal),
        const SizedBox(width: 8),
        Expanded(
            child: Text(texto,
                style: const TextStyle(color: Colors.white, fontSize: 13))),
        if (acao != null) TextButton(onPressed: onAcao, child: Text(acao)),
      ]),
    );
  }

  Widget _estadoVazio() {
    // Estado vazio com buraco negro, ordem de Mason em 2026-12-18:
    // o mesmo disco de acrecao da busca, sugando termos e icones
    // juridicos em espiral para o horizonte de eventos. Sem cerebro.
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(_margem, 16, _margem, 32),
      child: Column(children: [
        const _BuracoNegroChatJuridico(),
        const SizedBox(height: 4),
        const SizedBox(height: 8),
        const Text('Como posso ajudar hoje?',
            textAlign: TextAlign.center,
            style: TextStyle(
                fontFamily: 'PlusJakartaSans',
                fontSize: 23,
                fontWeight: FontWeight.w700,
                letterSpacing: -.4,
                color: Colors.white)),
        const SizedBox(height: 8),
        ConstrainedBox(
          constraints: BoxConstraints(maxWidth: 340),
          child: Text(
            'Faça perguntas sobre leis, artigos, súmulas ou envie um documento para análise.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 15.5, color: _muted, height: 1.25),
          ),
        ),
        const SizedBox(height: 32),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final sugestao in _sugestoes)
              ActionChip(
                key: Key('chat-sugestao-$sugestao'),
                label: Text(sugestao),
                labelStyle: const TextStyle(color: Colors.white, fontSize: 13),
                backgroundColor: _secundario.withValues(alpha: .5),
                side: BorderSide(color: _borda.withValues(alpha: .7)),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999)),
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                onPressed: () {
                  setState(() {
                    _campo.text = sugestao;
                    _campo.selection =
                        TextSelection.collapsed(offset: sugestao.length);
                  });
                },
              ),
          ],
        ),
      ]),
    );
  }

  Widget _balao(MensagemChatJuridico m) {
    if (m.minha) {
      return Align(
        alignment: Alignment.centerRight,
        child: Container(
          constraints:
              BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * .85),
          margin: const EdgeInsets.only(top: 8, bottom: 4),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: _principal.withValues(alpha: .15),
            border: Border.all(color: _principal.withValues(alpha: .4)),
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(16),
              topRight: Radius.circular(16),
              bottomLeft: Radius.circular(16),
              bottomRight: Radius.circular(6),
            ),
          ),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if ((m.anexoNome ?? m.anexo?.nome) != null) ...[
              Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.attach_file, size: 14, color: _muted),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(m.anexoNome ?? m.anexo!.nome,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12, color: _muted)),
                ),
              ]),
              if (m.texto.isNotEmpty) const SizedBox(height: 6),
            ],
            if (m.texto.isNotEmpty)
              PesoNormalSemNegritoForcadoEstudos(
                child: SelectableText(m.texto,
                    style: const TextStyle(
                        fontSize: tamanhoFonteCorpoRespostaChatJuridico,
                        height: 1.45,
                        fontWeight: FontWeight.w400,
                        color: Colors.white)),
              ),
            const Align(
              alignment: Alignment.centerRight,
              child: TiquesEntregaMotion(
                estado: EstadoEntregaEstudos.entregue,
                tamanho: 16,
                cor: _muted,
                corLida: _principal,
              ),
            ),
          ]),
        ),
      );
    }
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 10, bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: _card,
        border: Border.all(color: _borda),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        MarkdownSimplesVacatio(m.texto),
        if (m.textoRetry == null) ...[
          const SizedBox(height: 12),
          const Divider(color: _borda, height: 1),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(
              child: OutlinedButton.icon(
                key: Key('chat-fontes-${m.id}'),
                onPressed: () => _abrirFontes(m),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: _borda),
                  minimumSize: const Size(0, 46),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(999)),
                  textStyle: const TextStyle(fontWeight: FontWeight.w400),
                ),
                icon: const Icon(Icons.menu_book_outlined, size: 18),
                label: Text('Fontes usadas (${_fontesDaMensagem(m).length})',
                    maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: BotaoPraticarChatJuridico(
                onPressed: () => _abrirPraticar(m),
              ),
            ),
          ]),
          if (_revelando && m.id == _mensagens.last.id)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () => setState(() => _pararRevelacao = true),
                icon: const Icon(Icons.stop_circle_outlined, size: 18),
                label: const Text('Parar'),
              ),
            ),
        ],
        if (m.textoRetry != null) ...[
          const SizedBox(height: 12),
          const Divider(color: _borda, height: 1),
          const SizedBox(height: 10),
          FilledButton(
            onPressed: _enviando ? null : () => _mandar(m.textoRetry),
            style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFDC2626),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999))),
            child: const Text('Tentar de novo'),
          ),
        ],
      ]),
    );
  }


  List<FonteChatJuridico> _fontesDaMensagem(MensagemChatJuridico m) {
    final fontes = [...m.fontes];
    final vistos = fontes.map((f) => f.rotulo.toLowerCase()).toSet();
    for (final trecho in RegExp(r'art\.\s*[0-9]+[ºo°]?(?:-[A-Z])?(?:\s*,?\s*§\s*[0-9]+[ºo°]?)?\s+d[aoe]\s+[^,.;\n)]+', caseSensitive: false).allMatches(m.texto)) {
      final rotulo = trecho.group(0)!.trim();
      if (vistos.add(rotulo.toLowerCase())) fontes.add(FonteChatJuridico(rotulo));
    }
    return fontes;
  }

  void _abrirPraticar(MensagemChatJuridico m) {
    final indice = _mensagens.indexWhere((e) => e.id == m.id);
    var pergunta = '';
    for (var i = indice - 1; i >= 0; i--) {
      if (_mensagens[i].minha) {
        pergunta = _mensagens[i].texto;
        break;
      }
    }
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: _card,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => FolhaPraticarChatJuridico(
        temaInicial: temaPraticaChatJuridico(pergunta, m.texto),
        premium: !_semPremium,
        gerarPratica: widget.gerarPratica,
      ),
    );
  }

  void _abrirFontes(MensagemChatJuridico m) {
    final fontes = _fontesDaMensagem(m);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: _card,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (contexto) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(contexto).height * .72),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 12, 8),
              child: Row(children: [
                const Icon(Icons.menu_book_outlined, color: _principal),
                const SizedBox(width: 10),
                const Expanded(child: Text('Fontes usadas', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w400, color: Colors.white))),
                IconButton(tooltip: 'Fechar', onPressed: () => Navigator.pop(contexto), icon: const Icon(Icons.close, color: Colors.white)),
              ]),
            ),
            Flexible(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                children: [
                  if (m.fontes.isEmpty)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 12),
                      child: Text('Esta resposta não trouxe fonte externa consultada. Abaixo está só a base legal citada no texto.', style: TextStyle(color: _muted, height: 1.4, fontWeight: FontWeight.w400)),
                    ),
                  if (fontes.isEmpty)
                    const Text('Nenhuma base legal foi citada nesta resposta.', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w400)),
                  for (final fonte in fontes)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.article_outlined, color: _principal),
                      title: Text(fonte.rotulo, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w400)),
                      subtitle: fonte.url == null ? null : Text(fonte.url!, style: const TextStyle(color: _muted, fontWeight: FontWeight.w400)),
                      trailing: fonte.url == null ? null : const Icon(Icons.open_in_new, size: 18, color: _muted),
                      onTap: fonte.url == null ? null : () async {
                        final uri = Uri.tryParse(fonte.url!);
                        if (uri != null) {
                          try { await launchUrl(uri, mode: LaunchMode.externalApplication); } catch (_) {}
                        }
                      },
                    ),
                ],
              ),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _campoMensagem(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
          12, 8, 12, 12 + MediaQuery.paddingOf(context).bottom),
      decoration: const BoxDecoration(
        color: _fundo,
        border: Border(top: BorderSide(color: _borda)),
      ),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        if (_anexo != null && _previaAnexo != null) ...[
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFF2E3036),
              border: Border.all(color: Colors.white.withValues(alpha: .1)),
              borderRadius: BorderRadius.circular(16),
            ),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(
                  child: Text.rich(TextSpan(children: [
                    TextSpan(
                      text: _previaAnexo!.carregando
                          ? 'Analisando: '
                          : 'Identificado: ',
                      style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w400,
                          color: _principal),
                    ),
                    TextSpan(
                      text: _previaAnexo!.descricao,
                      style: TextStyle(
                          fontSize: 12,
                          height: 1.35,
                          color: Colors.white.withValues(alpha: .85)),
                    ),
                  ])),
                ),
                IconButton(
                  tooltip: 'Remover anexo',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => setState(() {
                    _anexo = null;
                    _previaAnexo = null;
                  }),
                  icon: const Icon(Icons.close, size: 14, color: _muted),
                ),
              ]),
              if (!_previaAnexo!.carregando &&
                  _previaAnexo!.sugestoes.isNotEmpty) ...[
                const SizedBox(height: 8),
                Wrap(spacing: 6, runSpacing: 6, children: [
                  for (final sugestao in _previaAnexo!.sugestoes)
                    ActionChip(
                      label: Text(sugestao,
                          style:
                              const TextStyle(fontSize: 11, color: _principal)),
                      backgroundColor: _principal.withValues(alpha: .15),
                      side:
                          BorderSide(color: _principal.withValues(alpha: .35)),
                      onPressed: () => setState(() {
                        _campo.text = sugestao;
                        _campo.selection =
                            TextSelection.collapsed(offset: sugestao.length);
                      }),
                    ),
                  ActionChip(
                    label: const Text('Personalizar...',
                        style: TextStyle(fontSize: 11, color: Colors.white)),
                    backgroundColor: Colors.white.withValues(alpha: .05),
                    side:
                        BorderSide(color: Colors.white.withValues(alpha: .15)),
                    onPressed: () => setState(() => _campo.clear()),
                  ),
                ]),
              ],
            ]),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: _secundario,
                border: Border.all(color: _borda),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.attach_file, size: 14, color: _principal),
                const SizedBox(width: 6),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 240),
                  child: Text(_anexo!.nome,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style:
                          const TextStyle(fontSize: 12, color: Colors.white)),
                ),
                const SizedBox(width: 4),
                InkWell(
                  onTap: () => setState(() {
                    _anexo = null;
                    _previaAnexo = null;
                  }),
                  child: const Icon(Icons.close, size: 12, color: _muted),
                ),
              ]),
            ),
          ),
        ],
        if (_ouvindo)
          const Padding(
            padding: EdgeInsets.only(bottom: 6),
            child: MedidorNivelVoz(rotulo: 'Ouvindo no Chat Jurídico'),
          ),
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: _secundario.withValues(alpha: .85),
            border: Border.all(color: _borda),
            borderRadius: BorderRadius.circular(28),
          ),
          child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            IconButton(
              tooltip: 'Anexar arquivo',
              onPressed: _anexar,
              icon: const Icon(Icons.add, color: _muted, size: 26),
            ),
            Expanded(
              child: TextField(
                key: const Key('chat-juridico-campo'),
                controller: _campo,
                minLines: 1,
                maxLines: 5,
                textInputAction: TextInputAction.send,
                style: const TextStyle(fontSize: 15.5, color: Colors.white),
                decoration: InputDecoration(
                  hintText: _ouvindo
                      ? 'Ouvindo… fale agora'
                      : 'Pergunte sobre leis, artigos...',
                  hintStyle: const TextStyle(color: _muted),
                  border: InputBorder.none,
                  isDense: true,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 4, vertical: 12),
                ),
                // Regra 662: digitar nao reconstrói a tela
                // inteira, so o botao mic ou enviar troca pelo
                // ValueListenableBuilder do campo.
                onChanged: (_) {},
                onSubmitted: (_) => _mandar(),
              ),
            ),
            const SizedBox(width: 4),
            // Regra 662: so este botao ouve o campo, a lista de
            // mensagens nao reconstrói a cada tecla.
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: _campo,
              builder: (_, valorCampo, __) {
                if (!_ouvindo &&
                    valorCampo.text.trim().isEmpty &&
                    _anexo == null &&
                    !_enviando) {
                  return IconButton.filled(
                    key: const Key('chat-juridico-microfone'),
                    tooltip: 'Gravar áudio para transcrever em texto',
                    onPressed: _microfone,
                    icon: const Icon(Icons.mic),
                    style: IconButton.styleFrom(
                        backgroundColor: _principal,
                        minimumSize: const Size(44, 44)),
                  );
                }
                if (_ouvindo) {
                  return IconButton.filled(
                    key: const Key('chat-juridico-microfone'),
                    tooltip: 'Parar gravação',
                    onPressed: _microfone,
                    icon: const Icon(Icons.mic),
                    style: IconButton.styleFrom(
                        backgroundColor: const Color(0xFFEF4444),
                        minimumSize: const Size(44, 44)),
                  );
                }
                return IconButton.filled(
                  key: const Key('chat-juridico-enviar'),
                  tooltip: 'Enviar mensagem',
                  onPressed: _enviando ? null : () => _mandar(),
                  icon: const Icon(Icons.send),
                  style: IconButton.styleFrom(
                      backgroundColor: _principal,
                      minimumSize: const Size(44, 44)),
                );
              },
            ),
          ]),
        ),
      ]),
    );
  }
}

/// Camera do anexo, igual ao capture environment do real: foto
/// tirada na hora vira anexo de imagem do chat.
class _TelaCameraAnexoChat extends StatefulWidget {
  const _TelaCameraAnexoChat({required this.cameras});
  final List<CameraDescription> cameras;
  @override
  State<_TelaCameraAnexoChat> createState() => _TelaCameraAnexoChatState();
}

class _TelaCameraAnexoChatState extends State<_TelaCameraAnexoChat> {
  CameraController? _controlador;
  bool _fotografando = false;
  String? _erro;

  @override
  void initState() {
    super.initState();
    _abrir();
  }

  Future<void> _abrir() async {
    final traseira = widget.cameras.firstWhere(
      (c) => c.lensDirection == CameraLensDirection.back,
      orElse: () => widget.cameras.first,
    );
    final controlador =
        CameraController(traseira, ResolutionPreset.high, enableAudio: false);
    try {
      await controlador.initialize();
      if (!mounted) {
        await controlador.dispose();
        return;
      }
      setState(() => _controlador = controlador);
    } catch (_) {
      if (mounted) {
        setState(
            () => _erro = 'Não consegui abrir a câmera. Confira a permissão.');
      }
    }
  }

  @override
  void dispose() {
    _controlador?.dispose();
    super.dispose();
  }

  Future<void> _tirarFoto() async {
    final controlador = _controlador;
    if (controlador == null || _fotografando) return;
    setState(() => _fotografando = true);
    try {
      final foto = await controlador.takePicture();
      final bytes = await foto.readAsBytes();
      if (!mounted) return;
      if (bytes.length > 8 * 1024 * 1024) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Arquivo maior que 8MB')));
        setState(() => _fotografando = false);
        return;
      }
      Navigator.pop(
        context,
        AnexoChatJuridico(
          mime: 'image/jpeg',
          dadosBase64: base64Encode(bytes),
          nome: foto.name.isEmpty ? 'foto.jpg' : foto.name,
        ),
      );
    } catch (_) {
      if (mounted) {
        setState(() => _fotografando = false);
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Não consegui tirar a foto agora.')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final controlador = _controlador;
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        leadingWidth: Navigator.canPop(context) ? larguraLeadingBotaoVoltarEstudos : null,
        leading: Navigator.canPop(context)
            ? leadingBotaoVoltarEstudos(
                onPressed: () => Navigator.maybePop(context))
            : null,
        backgroundColor: Colors.black,
        title: const Text('Câmera'),
      ),
      body: _erro != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(_erro!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white)),
              ),
            )
          : controlador == null || !controlador.value.isInitialized
              ? const Center(child: CircularProgressIndicator())
              : Stack(children: [
                  Positioned.fill(child: CameraPreview(controlador)),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 32,
                    child: Center(
                      child: IconButton.filled(
                        key: const Key('chat-anexo-disparar'),
                        tooltip: 'Tirar foto',
                        onPressed: _fotografando ? null : _tirarFoto,
                        icon: _fotografando
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2))
                            : const Icon(Icons.camera_alt, size: 28),
                        style: IconButton.styleFrom(
                          backgroundColor: _principal,
                          minimumSize: const Size(72, 72),
                        ),
                      ),
                    ),
                  ),
                ]),
    );
  }
}

/// Buraco negro do Chat Jurídico, no mesmo desenho da busca de leis:
/// disco de acreção inclinado girando, halo de lente gravitacional,
/// anel de fótons, jatos polares, estrelas e partículas, com termos
/// e ícones jurídicos sugados em espiral até o horizonte de eventos.
/// Um controlador só, RepaintBoundary e redução de movimento seca.
class _BuracoNegroChatJuridico extends StatefulWidget {
  const _BuracoNegroChatJuridico();
  @override
  State<_BuracoNegroChatJuridico> createState() =>
      _BuracoNegroChatJuridicoState();
}

class _BuracoNegroChatJuridicoState
    extends State<_BuracoNegroChatJuridico>
    with SingleTickerProviderStateMixin {
  static const _termos = <(String, double, double, double, Color)>[
    ('STF', 0, 0, 4.6, Color(0xFF38BDF8)),
    ('Jurisprudência', 45, .7, 5.2, Color(0xFFEC4899)),
    ('STJ', 90, 1.4, 4.8, Color(0xFFFACC15)),
    ('Leis', 135, 2.1, 4.4, Color(0xFF34D399)),
    ('Súmulas', 180, 2.8, 5.0, Color(0xFFA78BFA)),
    ('Constituição', 225, 3.5, 5.4, Color(0xFFF43F5E)),
    ('Doutrina', 270, 4.2, 4.7, Color(0xFFFB923C)),
    ('Precedentes', 315, 4.9, 5.1, Color(0xFF60A5FA)),
  ];
  static const _icones = <(IconData, double, double, double, Color)>[
    (Icons.balance, 22, .35, 4.1, Color(0xFFFFF1D0)),
    (Icons.gavel, 67, 1.05, 4.7, Color(0xFFFF9E44)),
    (Icons.account_balance, 112, 1.75, 5.0, Color(0xFF38BDF8)),
    (Icons.description_outlined, 157, 2.45, 4.4, Color(0xFFFDE68A)),
    (Icons.menu_book_outlined, 202, 3.15, 4.9, Color(0xFF34D399)),
    (Icons.shield_outlined, 247, 3.85, 4.6, Color(0xFFA78BFA)),
    (Icons.how_to_vote_outlined, 292, 4.55, 5.2, Color(0xFFEC4899)),
    (Icons.article_outlined, 337, 5.25, 4.8, Color(0xFF60A5FA)),
  ];
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(seconds: 60));
  // Nasce parado: so liga com o aviso do SomenteVisivel,
  // nunca repetindo abaixo da dobra antes da conferencia.
  bool _naTela = false;
  bool _tickerAtivo = true;
  bool _reduzirMovimento = false;

  void _sincronizar([bool? visivel]) {
    if (visivel != null) _naTela = visivel;
    if (!_naTela ||
        _reduzirMovimento || !_tickerAtivo) {
      _c.stop();
      if (_c.value == 0) _c.value = .18;
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _tickerAtivo = TickerMode.valuesOf(context).enabled;
    _reduzirMovimento = MediaQuery.disableAnimationsOf(context);
    _sincronizar();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  double _fase(double delay, double dur) {
    final t = _c.value * 60;
    if (t < delay) return 0;
    return ((t - delay) % dur) / dur;
  }

  @override
  Widget build(BuildContext context) {
    final larguraTela = MediaQuery.sizeOf(context).width;
    final lado = larguraTela >= 640
        ? 340.0
        : math.min(320.0, math.max(264.0, larguraTela - 48));
    return SomenteVisivelEstudos(
      aoMudar: _sincronizar,
      child: RepaintBoundary(
      child: SizedBox(
        key: const Key('chat-juridico-buraco-negro'),
        width: lado,
        height: lado * .94,
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) {
            final centro = lado / 2;
            final centroY = lado * .47;
            final pulso =
                .5 + .5 * math.sin(_c.value * 60 / 3.2 * 2 * math.pi);
            return Stack(clipBehavior: Clip.none, children: [
              // Disco de acreção, lente, jatos, estrelas e partículas.
              Positioned.fill(
                child: CustomPaint(
                  painter: _DiscoAcrecaoChat(_c.value * 60, pulso),
                ),
              ),
            // Brilho cosmico de fundo
            Positioned(
              left: 32,
              right: 32,
              top: 32,
              bottom: 32,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(colors: [
                    _principal.withValues(alpha: .22 + .10 * pulso),
                    Colors.transparent,
                  ]),
                ),
              ),
            ),
            // Aneis sugados para dentro, 4.2s com atrasos de 1.4s
            for (final atraso in [0.0, 1.4, 2.8])
              Center(
                child: Transform.rotate(
                  angle: _fase(atraso, 4.2) * 140 * math.pi / 180,
                  child: Transform.scale(
                    scale: 1.5 -
                        1.2 * Curves.easeInOut.transform(_fase(atraso, 4.2)),
                    child: Opacity(
                      opacity: .45 *
                          math
                              .sin(_fase(atraso, 4.2) * math.pi)
                              .clamp(0.0, 1.0),
                      child: Container(
                        width: 176,
                        height: 176,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                              color: _principal.withValues(alpha: .35)),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            // Anel de orbita girando em 24s. Pintado em arcos: borda de
            // circulo com cores diferentes por lado quebra no Flutter
            // (assert em debug e teste, pintura errada em release).
            Center(
              child: Transform.rotate(
                angle: _c.value * 60 / 24 * 2 * math.pi,
                child: const CustomPaint(
                  size: Size(224, 224),
                  painter: _AnelOrbitaChat(),
                ),
              ),
            ),
            // Termos jurídicos sugados em espiral até o horizonte:
            // quanto mais perto, mais rápido gira, menor e mais
            // transparente fica, esticando na direção da queda.
            for (final termo in _termos)
              Builder(builder: (context) {
                final f = _fase(termo.$3, termo.$4);
                final e = Curves.easeIn.transform(f);
                final rad = termo.$2 * math.pi / 180;
                final raio = lado * .43 * math.pow(1 - e, .82);
                final angulo = rad + 2.35 * e;
                final opacidade = f < .15
                    ? .95 * f / .15
                    : f > .8
                        ? .8 * (1 - f) / .2
                        : .9;
                return Positioned(
                  left: centro + raio * math.cos(angulo),
                  top: centroY + raio * .82 * math.sin(angulo),
                  child: FractionalTranslation(
                    translation: const Offset(-.5, -.5),
                    child: Opacity(
                      opacity: opacidade.clamp(0.0, 1.0),
                      child: Transform.rotate(
                        angle: .38 * e * math.sin(angulo),
                        child: Transform.scale(
                          scale: .98 - .90 * e,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xE10A0A0E),
                            border: Border.all(
                                color: termo.$5.withValues(alpha: .31)),
                            borderRadius: BorderRadius.circular(999),
                            boxShadow: [
                              BoxShadow(
                                  color: termo.$5.withValues(alpha: .21),
                                  blurRadius: 14)
                            ],
                          ),
                          child: Text(termo.$1.toUpperCase(),
                              style: TextStyle(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: .7,
                                  color: termo.$5)),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }),
              // Ícones jurídicos também caem em espiral, girando e
              // encolhendo até sumirem no horizonte de eventos.
              for (final item in _icones)
                Builder(builder: (context) {
                  final f = _fase(item.$3, item.$4);
                  final e = Curves.easeIn.transform(f);
                  final rad = item.$2 * math.pi / 180;
                  final raio = lado * .46 * math.pow(1 - e, .86);
                  final angulo = rad + 2.7 * e;
                  final opacidade = f < .14
                      ? .95 * f / .14
                      : f > .82
                          ? .9 * (1 - f) / .18
                          : .92;
                  return Positioned(
                    left: centro + raio * math.cos(angulo),
                    top: centroY + raio * .80 * math.sin(angulo),
                    child: FractionalTranslation(
                      translation: const Offset(-.5, -.5),
                      child: Opacity(
                        opacity: opacidade.clamp(0.0, 1.0),
                        child: Transform.rotate(
                          angle: ((item.$2 ~/ 45).isEven ? 2.1 : -2.1) * e,
                          child: Transform.scale(
                            scale: 1.05 - .96 * e,
                            child: Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: const Color(0xD90A0A0E),
                                border: Border.all(
                                  color: item.$5.withValues(alpha: .42),
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: item.$5.withValues(alpha: .28),
                                    blurRadius: 16,
                                  ),
                                ],
                              ),
                              child: Icon(item.$1, size: 18, color: item.$5),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              // Horizonte de eventos: núcleo preto absoluto, anel de
              // fótons quente e brilho interno pulsando. Sem cérebro.
              Positioned(
                left: centro - lado * .155,
                top: centroY - lado * .155,
                child: Transform.scale(
                  scale: 1 + .025 * pulso,
                  child: Container(
                    key: const Key('chat-juridico-horizonte-eventos'),
                    width: lado * .31,
                    height: lado * .31,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const RadialGradient(
                        colors: [
                          Color(0xFF000000),
                          Color(0xFF030204),
                          Color(0xFF18040A),
                        ],
                        stops: [0, .72, 1],
                      ),
                      border: Border.all(
                        color: const Color(0xFFFFF1D0)
                            .withValues(alpha: .72 + .2 * pulso),
                        width: 1.6,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFFFF9E44)
                              .withValues(alpha: .38 + .22 * pulso),
                          blurRadius: 26 + 16 * pulso,
                          spreadRadius: 2,
                        ),
                        BoxShadow(
                          color: _principal.withValues(alpha: .42),
                          blurRadius: 48,
                          spreadRadius: 5,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ]);
          },
        ),
      ),
      ),
    );
  }
}

/// Indicador de espera honesto do Chat rapido. Antes as etapas
/// avancavam por relogio a cada 2,2 s, ciclavam aos 6,6 s, voltavam
/// atras e marcavam check sem evento real nenhum. Agora so a etapa
/// real fica marcada, pergunta enviada, a do meio roda enquanto o
/// servidor prepara e a ultima espera o texto surgir, com os
/// segundos decorridos aparecendo na espera.
class _IndicadorDigitando extends StatefulWidget {
  const _IndicadorDigitando({super.key});

  @override
  State<_IndicadorDigitando> createState() => _IndicadorDigitandoState();
}

class _IndicadorDigitandoState extends State<_IndicadorDigitando>
    with SingleTickerProviderStateMixin {
  static const _fases = [
    ('Pergunta enviada', 'Sua pergunta já saiu do aparelho'),
    (
      'Preparando a resposta…',
      'Servidor fundamentando nos artigos aplicáveis'
    ),
    (
      'Texto surgindo na tela',
      'A resposta aparece em partes, sem esperar o fim'
    ),
  ];

  late final AnimationController _pulso = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1100));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _pulso.stop();
      _pulso.value = 0;
    } else if (!_pulso.isAnimating) {
      _pulso.repeat();
    }
  }
  Timer? _timer;
  int _segundosEsperando = 0;

  @override
  void initState() {
    super.initState();
    // So o relogio da espera anda. Etapa nenhuma avanca, cicla ou
    // volta atras por tempo, porque nao ha evento real do servidor
    // para marcar progresso antes do primeiro texto.
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _segundosEsperando++);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pulso.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // ChatThinkingIndicator do real: sem cartao, largura maxima de 340,
    // icone girando, fases em 12px, tres pontos e linhas com brilho
    // varrendo em onda.
    final fase = _fases[1];
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        constraints: const BoxConstraints(minWidth: 240, maxWidth: 340),
        margin: const EdgeInsets.only(top: 10, bottom: 6),
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: _principal.withValues(alpha: .10),
                border: Border.all(color: _principal.withValues(alpha: .25)),
                borderRadius: BorderRadius.circular(12),
              ),
              child: AnimatedBuilder(
                animation: _pulso,
                builder: (context, filho) => Transform.rotate(
                  angle: _pulso.value * 2 * math.pi,
                  child: filho,
                ),
                child:
                    const Icon(Icons.auto_awesome, size: 16, color: _principal),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(fase.$1,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w400,
                            color: Colors.white)),
                    const SizedBox(height: 2),
                    Text(fase.$2,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 10, color: _muted)),
                  ]),
            ),
            AnimatedBuilder(
              animation: _pulso,
              builder: (contexto, filho) => Row(children: [
                for (var i = 0; i < 3; i++) ...[
                  if (i > 0) const SizedBox(width: 4),
                  Transform.scale(
                    scale: .7 +
                        .55 *
                            (0.5 +
                                0.5 *
                                    math.sin((_pulso.value * 2 * math.pi) -
                                        i * 1.05)),
                    child: Container(
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(
                          color: _principal, shape: BoxShape.circle),
                    ),
                  ),
                ],
              ]),
            ),
          ]),
          const SizedBox(height: 12),
          for (final (fracao, alfa, atraso) in [
            (1.0, .45, 0.0),
            (.82, .35, .1),
            (.55, .25, .2),
          ]) ...[
            FractionallySizedBox(
              widthFactor: fracao,
              alignment: Alignment.centerLeft,
              child: Container(
                height: 8,
                decoration: BoxDecoration(
                  color: _principal.withValues(alpha: .10),
                  borderRadius: BorderRadius.circular(999),
                ),
                clipBehavior: Clip.antiAlias,
                child: AnimatedBuilder(
                  animation: _pulso,
                  builder: (context, _) {
                    final f = ((_pulso.value + atraso) % 1.0);
                    return FractionallySizedBox(
                      widthFactor: .5,
                      alignment: Alignment(-1 + 3.5 * f, 0),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(colors: [
                            Colors.transparent,
                            _principal.withValues(alpha: alfa),
                            Colors.transparent,
                          ]),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            const SizedBox(height: 8),
          ],
          // Regra 662: etapas e balao digitando ficam fora do
          // laco das 3 barrinhas de esqueleto. Dentro do laco
          // nasciam 3 copias empilhadas, a duplicidade do print
          // de Wesley em 2026-12-29, e 3 animacoes pesando juntas.
          EtapasAssistenteMotion(
              cor: _principal,
              etapas: [
                for (var i = 0; i < _fases.length; i++)
                  EtapaAssistenteEstudos(
                    _fases[i].$1,
                    i == 0
                        ? EstadoEtapaEstudos.feita
                        : i == 1
                            ? EstadoEtapaEstudos.rodando
                            : EstadoEtapaEstudos.esperando,
                    detalhe: _fases[i].$2,
                  ),
              ],
            ),
            if (_segundosEsperando >= 2) ...[
              const SizedBox(height: 8),
              Text('Esperando há $_segundosEsperando s',
                  style: const TextStyle(fontSize: 11, color: _muted)),
            ],
            const SizedBox(height: 8),
            const Align(
              alignment: Alignment.centerLeft,
            child: BalaoDigitandoMotion(
              corPonto: _principal,
              rotuloDigitando: 'Professor digitando',
            ),
          ),
        ]),
      ),
    );
  }
}

/// Arcos do anel de órbita: topo e base mais fortes, lados mais fracos,
/// igual ao desenho anterior sem borda circular de cores mistas.
class _AnelOrbitaChat extends CustomPainter {
  const _AnelOrbitaChat();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    Paint tinta(double alfa) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = _principal.withValues(alpha: alfa);
    // Arcos em radianos, 0 no eixo x positivo, sentido horário.
    canvas.drawArc(rect, -2.35, 1.57, false, tinta(.40)); // topo
    canvas.drawArc(rect, 0.79, 1.57, false, tinta(.40)); // base
    canvas.drawArc(rect, 2.36, 1.57, false, tinta(.15)); // esquerda
    canvas.drawArc(rect, -0.79, 1.57, false, tinta(.15)); // direita
  }

  @override
  bool shouldRepaint(_AnelOrbitaChat oldDelegate) => false;
}

/// Pintor do buraco negro do Chat, mesma receita visual da busca:
/// estrelas, brilho gravitacional, trilhas em espiral, partículas
/// caindo, disco de acreção inclinado em camadas, halo de lente e
/// jatos polares. Só pintura, sem widget por partícula.
class _DiscoAcrecaoChat extends CustomPainter {
  const _DiscoAcrecaoChat(this.segundos, this.pulso);

  final double segundos;
  final double pulso;

  static const _quente = Color(0xFFFF9E44);
  static const _brilho = Color(0xFFFFF1D0);

  double _fracao(double duracao, double atraso) =>
      ((segundos + atraso) % duracao) / duracao;

  @override
  void paint(Canvas canvas, Size size) {
    final centro = Offset(size.width / 2, size.height / 2);
    final raio = size.width / 2;

    // Estrelas piscando ao fundo.
    for (var i = 0; i < 34; i++) {
      final x = ((i * 53 + 11) % 97) / 100 * size.width;
      final y = ((i * 37 + 7) % 93) / 100 * size.height;
      final f = _fracao(2.6 + (i % 4) * .7, (i % 7) * .41);
      final alfa = .14 + .58 * (0.5 - 0.5 * math.cos(f * 2 * math.pi));
      canvas.drawCircle(
        Offset(x, y),
        .7 + (i % 3) * .45,
        Paint()..color = Colors.white.withValues(alpha: alfa),
      );
    }

    // Brilho gravitacional ambiente.
    final ambiente = Rect.fromCenter(
      center: centro,
      width: size.width * 1.12,
      height: size.height * 1.02,
    );
    canvas.drawOval(
      ambiente,
      Paint()
        ..shader = RadialGradient(
          colors: [
            _quente.withValues(alpha: .20 + .08 * pulso),
            _principal.withValues(alpha: .24),
            const Color(0xFF570A18).withValues(alpha: .15),
            Colors.transparent,
          ],
          stops: const [0, .34, .60, .82],
        ).createShader(ambiente),
    );

    // Trilhas em espiral sendo puxadas para o centro.
    for (var braco = 0; braco < 5; braco++) {
      final caminho = Path();
      final giro = segundos / 11 * 2 * math.pi + braco * 2 * math.pi / 5;
      for (var passo = 0; passo <= 42; passo++) {
        final t = passo / 42;
        final r = raio * (.98 - .72 * t);
        final angulo = giro + 2.5 * t;
        final ponto = centro +
            Offset(math.cos(angulo) * r, math.sin(angulo) * r * .80);
        if (passo == 0) {
          caminho.moveTo(ponto.dx, ponto.dy);
        } else {
          caminho.lineTo(ponto.dx, ponto.dy);
        }
      }
      canvas.drawPath(
        caminho,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.1
          ..strokeCap = StrokeCap.round
          ..color = (braco.isEven ? _quente : _principal)
              .withValues(alpha: .16 + .10 * pulso),
      );
    }

    // Partículas luminosas caindo em espiral.
    for (var i = 0; i < 42; i++) {
      final duracao = 2.7 + (i % 6) * .48;
      final f = _fracao(duracao, (i * .29) % 3.4);
      final queda = Curves.easeIn.transform(f);
      final angulo = i * 2.399963 + 2.9 * queda;
      final r = raio * .98 * math.pow(1 - queda, .86);
      final posicao = centro +
          Offset(math.cos(angulo) * r, math.sin(angulo) * r * .80);
      final alfa = f < .16
          ? .95 * f / .16
          : f > .84
              ? .9 * (1 - f) / .16
              : .9;
      canvas.drawCircle(
        posicao,
        math.max(.45, (1.5 + (i % 3) * .65) * (1 - .82 * queda)),
        Paint()
          ..color = (i % 3 == 0 ? _brilho : _quente)
              .withValues(alpha: alfa.clamp(0, 1)),
      );
    }

    // Jatos polares saindo do centro, discretos e elegantes.
    for (final sinal in [-1.0, 1.0]) {
      final fim = centro + Offset(0, sinal * raio * .78);
      final retangulo = Rect.fromPoints(
        Offset(centro.dx - raio * .10, centro.dy),
        Offset(centro.dx + raio * .10, fim.dy),
      );
      canvas.drawOval(
        retangulo,
        Paint()
          ..shader = LinearGradient(
            begin: sinal < 0 ? Alignment.bottomCenter : Alignment.topCenter,
            end: sinal < 0 ? Alignment.topCenter : Alignment.bottomCenter,
            colors: [
              _brilho.withValues(alpha: .20 + .10 * pulso),
              _principal.withValues(alpha: .10),
              Colors.transparent,
            ],
          ).createShader(retangulo)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
      );
    }

    // Halo de lente gravitacional, girando contra o disco.
    canvas.save();
    canvas.translate(centro.dx, centro.dy);
    canvas.rotate(-segundos / 22 * 2 * math.pi);
    final halo = Rect.fromCenter(
      center: Offset.zero,
      width: raio * 1.28,
      height: raio * 1.28,
    );
    for (final (inicio, varredura, alfa, largura) in [
      (-2.55, 1.45, .52, 2.2),
      (.55, 1.45, .52, 2.2),
      (-.75, .72, .20, 1.4),
      (2.35, .72, .20, 1.4),
    ]) {
      canvas.drawArc(
        halo,
        inicio,
        varredura,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = largura
          ..strokeCap = StrokeCap.round
          ..color = _brilho.withValues(alpha: alfa),
      );
    }
    canvas.restore();

    // Disco de acreção inclinado em camadas, frente mais quente.
    final giroDisco = segundos / 11 * 2 * math.pi;
    for (var camada = 0; camada < 7; camada++) {
      final fracao = camada / 6;
      final largura = raio * (1.96 - .78 * fracao);
      final altura = largura * .30;
      final retangulo = Rect.fromCenter(
        center: centro + Offset(0, raio * .035 * fracao),
        width: largura,
        height: altura,
      );
      final cor = Color.lerp(_principal, _brilho, fracao)!;
      canvas.save();
      canvas.translate(centro.dx, centro.dy);
      canvas.rotate(-.055 + .018 * math.sin(segundos / 6 * 2 * math.pi));
      canvas.translate(-centro.dx, -centro.dy);
      canvas.drawArc(
        retangulo,
        math.pi * .04 + giroDisco * .035,
        math.pi * .92,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 7.5 - 4.6 * fracao
          ..strokeCap = StrokeCap.round
          ..color = cor.withValues(alpha: .16 + .48 * fracao),
      );
      canvas.drawArc(
        retangulo,
        math.pi * 1.08 - giroDisco * .025,
        math.pi * .84,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5.8 - 3.4 * fracao
          ..strokeCap = StrokeCap.round
          ..color = cor.withValues(alpha: .10 + .34 * fracao),
      );
      canvas.restore();
    }

    // Anel de fótons fino ao redor do horizonte.
    canvas.drawCircle(
      centro,
      raio * .335,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3
        ..color = _brilho.withValues(alpha: .58 + .24 * pulso),
    );
    canvas.drawCircle(
      centro,
      raio * .365,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..color = _quente.withValues(alpha: .16 + .10 * pulso)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );
  }

  @override
  bool shouldRepaint(_DiscoAcrecaoChat oldDelegate) =>
      oldDelegate.segundos != segundos || oldDelegate.pulso != pulso;
}
