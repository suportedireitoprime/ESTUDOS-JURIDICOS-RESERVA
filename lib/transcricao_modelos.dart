// Modelos leves de transcricao usados na abertura, separados
// de transcricao_sincronizada.dart na leva deferred de 2026-12-23.

enum FormatoFraseTranscricao { paragrafo, titulo, topico, citacao, destaque }

class FraseTranscricaoEstudos {
  const FraseTranscricaoEstudos({
    required this.paragrafo,
    required this.inicio,
    required this.fim,
    required this.texto,
    this.formato = FormatoFraseTranscricao.paragrafo,
    this.foco,
  });
  final int paragrafo;
  final double inicio;
  final double fim;
  final String texto;
  final FormatoFraseTranscricao formato;

  /// Parte da questao destacada nesta cena, quando houver.
  final String? foco;

  bool contem(double segundos) => segundos >= inicio && segundos < fim;
}

/// Questao visivel ao lado da narracao comentada: enunciado
/// em segmentos destacaveis e alternativas descartadas uma a
/// uma, certa por ultimo, metodo Mason 2026-12-23.
class SegmentoQuestaoVisualEstudos {
  const SegmentoQuestaoVisualEstudos(
    this.id,
    this.texto, {
    this.grifoCorArgb,
    this.chaveId,
    this.rotuloGrifo,
  });
  final String id;
  final String texto;

  /// Grifo pronto da palavra chave, regra 389: cada destaque
  /// com a cor propria dele, ja grifado antes da narracao,
  /// negrito padrao. Null e trecho comum do enunciado.
  final int? grifoCorArgb;

  /// Foco da cena que acende este grifo, ex. chave-proteger.
  final String? chaveId;

  /// Rotulo curto do chip do grifo abaixo do enunciado.
  final String? rotuloGrifo;

  bool get temGrifo => grifoCorArgb != null;
}

class AlternativaQuestaoVisualEstudos {
  const AlternativaQuestaoVisualEstudos(
    this.letra,
    this.texto, {
    this.baseLegal,
  });
  final String letra;
  final String texto;

  /// Base legal citada no card flutuante e na narracao,
  /// ordem de Mason em 2026-12-23.
  final String? baseLegal;
}

class QuestaoVisualTranscricaoEstudos {
  const QuestaoVisualTranscricaoEstudos({
    required this.titulo,
    required this.segmentos,
    required this.alternativas,
    required this.gabarito,
    this.area,
    this.tema,
  });
  final String titulo;

  /// Area e tema em destaque no topo da questao, ordem de
  /// Mason em 2026-12-23.
  final String? area;
  final String? tema;
  final List<SegmentoQuestaoVisualEstudos> segmentos;
  final List<AlternativaQuestaoVisualEstudos> alternativas;
  final String gabarito;
}

/// Tabela de comparacao exibida num paragrafo da transcricao.
class TabelaTranscricaoEstudos {
  const TabelaTranscricaoEstudos({
    required this.titulo,
    required this.cabecalho,
    required this.linhas,
  });
  final String titulo;
  final List<String> cabecalho;
  final List<List<String>> linhas;
}

/// Indice da frase falada no instante, ou -1 fora do texto.
int fraseAtualTranscricao(
  List<FraseTranscricaoEstudos> frases,
  double segundos,
) {
  // Na pausa real entre frases a cena continua na ultima
  // frase falada, sem apagar o destaque, ate a proxima
  // comecar. Antes da primeira, nenhuma. Frases vem em
  // ordem de inicio, entao busca binaria: varrer a lista
  // inteira a cada instante da posicao pesava transcricao
  // longa de audiobook com a folha aberta.
  var baixo = 0;
  var alto = frases.length - 1;
  var atual = -1;
  while (baixo <= alto) {
    final meio = (baixo + alto) ~/ 2;
    if (segundos >= frases[meio].inicio) {
      atual = meio;
      baixo = meio + 1;
    } else {
      alto = meio - 1;
    }
  }
  return atual;
}

/// Uma cena do palco: uma frase, ou a tabela do paragrafo.
