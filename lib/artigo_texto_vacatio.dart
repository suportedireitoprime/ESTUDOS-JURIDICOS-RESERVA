import 'dart:async';

import 'package:material_ui/material_ui.dart';

/// Formatacao do texto do artigo igual ao ArtigoBottomSheet real:
/// cada unidade logica em sua linha, marcador em negrito na cor
/// primaria clara, notas editoriais fora, vetado e revogado inteiros.
enum TipoLinhaArtigoVacatio { caput, inciso, alinea, paragrafo, texto }

class LinhaArtigoVacatio {
  const LinhaArtigoVacatio(this.texto, this.tipo,
      {this.vetadaOuRevogada = false});
  final String texto;
  final TipoLinhaArtigoVacatio tipo;
  final bool vetadaOuRevogada;
}

final _notaEditorial = RegExp(
    r'\s*[([]\s*(?:Reda[çc][ãa]o(?:\s+dada)?|Inclu[íi]d[oa]|Acrescid[oa]|Alterad[oa]|Revogad[oa]|Vide|Vig[êe]ncia|Vigente|Regulamento|Vetado|Veto\s+rejeitado|Promulga[çc][ãa]o|Nova\s+reda[çc][ãa]o|Renumerad[oa]|Transformad[oa]|Restabelecid[oa]|Ressalvad[oa]|Suprimid[oa]|Produ[çc][ãa]o\s+de\s+efeitos?|Execu[çc][ãa]o\s+suspensa)\b[^)\]]*[)\]]',
    caseSensitive: false);
final _vetadoRevogado = RegExp(
    r'[([]\s*(?:Vetad[oa]|Revogad[oa]|Suprimid[oa])[^)\]]*[)\]]',
    caseSensitive: false);
final _prefixoArtigo = RegExp(
    r'^Art(?:igo)?\s*\.?\s*\d+(?:\.\d+)*\s*[º°o]?(?:\s*\.?\s*[-–—][A-Za-z]{1,2}\b)?(?:\s*[.:–—-]+)*\s*(?:º\s+)?',
    caseSensitive: false);
// Ordinal repetido depois do marcador, como no CC arts. 1 a 9
// gravado "Art. 2o. o A personalidade", com o segundo ordinal
// solto antes do texto. O prefixo acima consome o do caput e
// este limpa o de paragrafo numerado, para o simbolo aparecer
// uma vez so, no marcador, nunca solto no corpo.
final _ordinalRepetidoParagrafo = RegExp(
    r'^((?:§|Parágrafo)\s*\d+º)\.\s*º\s+',
    caseSensitive: false);
final _linhaSoOrdinal = RegExp(r'^º(?:\s+º)*$');
final _inicioLegal = RegExp(
    r'^(?:Art(?:igo)?\s*\.|§|Parágrafo\b|[IVXLCDM]+\s*[-–—.)]|[a-z]\s*(?:\)|\s*[-–—.]\s+)|\d+\s*(?:\)|\s*[-–—.]\s+)|LIVRO\b|PARTE\b|TÍTULO\b|CAPÍTULO\b|SEÇÃO\b|SUBSEÇÃO\b)',
    caseSensitive: false);
final _notaSozinha = RegExp(
    r'^[([]\s*(?:Reda[çc][ãa]o|Inclu[íi]d[oa]|Acrescid[oa]|Alterad[oa]|Vide|Vig[êe]ncia|Vigente|Regulamento|Revogad[oa]|Vetado|Promulga[çc][ãa]o|Produ[çc][ãa]o\s+de\s+efeitos?)\b',
    caseSensitive: false);

bool _sobraTexto(String linha) => linha
    .replaceAll(_notaEditorial, '')
    .replaceFirst(_prefixoArtigo, '')
    .replaceFirst(RegExp(r'^[.:–—-]+'), '')
    .trim()
    .isNotEmpty;

/// Quebra marcadores colados no meio do texto, so depois de dois
/// pontos, ponto e virgula ou ponto final, para nao partir citacao
/// como arts. 86, 89, § 2º, e 100 nem numero de lei.
String _quebrarInline(String texto) {
  var t = texto;
  t = t.replaceAllMapped(
      RegExp(r'([;:])\s+(§\s*\d|Parágrafo\s+único)', caseSensitive: false),
      (m) => '${m.group(1)}\n${m.group(2)}');
  t = t.replaceAllMapped(
      RegExp(r'([;:.])\s+([IVXLCDM]{1,6}\s+[-–—]\s+)'), (m) {
    // Romano de citacao nao vem depois de dois pontos ou ponto e
    // virgula com travessao; esse e o inciso da lista.
    return '${m.group(1)}\n${m.group(2)}';
  });
  t = t.replaceAllMapped(RegExp(r'([;:])\s+([a-z]\s*\)\s+)'),
      (m) => '${m.group(1)}\n${m.group(2)}');
  return t;
}

TipoLinhaArtigoVacatio _classificar(String linha) {
  if (RegExp(r'^[IVXLCDM]+\s*[-–—.]\s*', caseSensitive: false)
      .hasMatch(linha)) {
    return TipoLinhaArtigoVacatio.inciso;
  }
  if (RegExp(r'^[a-z]\s*(?:\)|\s*[-–—.]\s+)', caseSensitive: false)
      .hasMatch(linha)) {
    return TipoLinhaArtigoVacatio.alinea;
  }
  if (RegExp(r'^(§\s*\d+[º°]?|Parágrafo\s+único)', caseSensitive: false)
      .hasMatch(linha)) {
    return TipoLinhaArtigoVacatio.paragrafo;
  }
  return TipoLinhaArtigoVacatio.texto;
}

// Ultimo artigo parseado guardado: a folha, a busca interna e o
// karaoke da narracao chamam as linhas a cada build e a cada tick
// do player, e o parse com regex rodava inteiro de novo.
String? _linhasMemoTexto;
bool _linhasMemoRedacao = false;
List<LinhaArtigoVacatio>? _linhasMemo;

List<LinhaArtigoVacatio> linhasArtigoVacatio(String texto,
    {bool mostrarRedacao = false}) {
  final memo = _linhasMemo;
  if (memo != null &&
      _linhasMemoRedacao == mostrarRedacao &&
      (identical(_linhasMemoTexto, texto) || _linhasMemoTexto == texto)) {
    return memo;
  }
  final linhas = _linhasArtigoSemMemo(texto, mostrarRedacao: mostrarRedacao);
  _linhasMemoTexto = texto;
  _linhasMemoRedacao = mostrarRedacao;
  _linhasMemo = linhas;
  return linhas;
}

List<LinhaArtigoVacatio> _linhasArtigoSemMemo(String texto,
    {bool mostrarRedacao = false}) {
  if (texto.trim().isEmpty) return const [];
  final bruto = _quebrarInline(texto.replaceAll('\r', ''));
  final mescladas = <String>[];
  for (final parte in bruto.split('\n')) {
    final linha = parte.trim();
    if (linha.isEmpty) continue;
    // Linha so de ordinal solto nao cola na anterior nem vira texto.
    if (_linhaSoOrdinal.hasMatch(linha)) continue;
    if (mescladas.isEmpty ||
        _inicioLegal.hasMatch(linha) ||
        _notaSozinha.hasMatch(linha)) {
      mescladas.add(linha);
    } else {
      final anterior = mescladas.last;
      mescladas[mescladas.length - 1] =
          RegExp(r'[a-zA-ZÀ-ÿ][-–]$').hasMatch(anterior)
              ? anterior.replaceFirst(RegExp(r'[-–]$'), '') + linha
              : '$anterior $linha';
    }
  }
  final semVigente =
      mescladas.isNotEmpty && mescladas.every((l) => !_sobraTexto(l));
  final linhas = <LinhaArtigoVacatio>[];
  for (var i = 0; i < mescladas.length; i++) {
    var linha = mescladas[i];
    final vetada = _vetadoRevogado.hasMatch(linha);
    if (!vetada && !mostrarRedacao) {
      final limpa = linha.replaceAll(_notaEditorial, '').trim();
      // Linha que so tinha nota e marcador fica, igual ao real,
      // para o artigo nao abrir vazio.
      if (limpa.isNotEmpty || !_sobraTexto(linha)) linha = limpa;
      if (linha.isEmpty) continue;
    }
    if (i == 0 && !semVigente) {
      linha = linha
          .replaceFirst(_prefixoArtigo, '')
          .replaceFirst(RegExp(r'^[.:–—-]+'), '')
          .trim();
    }
    linha = linha.replaceFirstMapped(
        _ordinalRepetidoParagrafo, (m) => '${m.group(1)}. ');
    // Linha que sobrou so com ordinal solto, como o "o o" do
    // Estatuto da Metropole art. 12, nao e texto de lei.
    if (_linhaSoOrdinal.hasMatch(linha.trim())) continue;
    if (linha.isEmpty) continue;
    linhas.add(LinhaArtigoVacatio(
        linha,
        linhas.isEmpty
            ? TipoLinhaArtigoVacatio.caput
            : _classificar(linha),
        vetadaOuRevogada: vetada));
  }
  return linhas;
}

/// Partes navegaveis do artigo para a alternancia menor igual a do
/// Vacatio: Caput, Inciso I, Alínea a, Parágrafo 2º, sempre com o
/// nome inteiro, nunca abreviado como I, a. Tocar numa parte rola
/// ate a linha dela e destaca, sem sair da aba Artigo. A alinea
/// leva o contexto tambem por extenso, Inciso I, Alínea a ou
/// Parágrafo 2º, Alínea a, porque o mesmo a) se repete em inciso
/// e paragrafo, como no art. 7o do Codigo Penal, e rotulo
/// repetido nao navega.
List<({String rotulo, int linha})> partesArtigoVacatio(String texto,
    {bool mostrarRedacao = false}) {
  final linhas = linhasArtigoVacatio(texto, mostrarRedacao: mostrarRedacao);
  if (linhas.length < 2) return const [];
  final partes = <({String rotulo, int linha})>[];
  var contexto = '';
  for (var i = 0; i < linhas.length; i++) {
    final t = linhas[i].texto.trim();
    if (i == 0) {
      partes.add((rotulo: 'Caput', linha: i));
      continue;
    }
    switch (linhas[i].tipo) {
      case TipoLinhaArtigoVacatio.inciso:
        final m = RegExp(r'^([IVXLCDM]+)').firstMatch(t);
        if (m != null) {
          contexto = 'Inciso ${m.group(1)!.toUpperCase()}';
          partes.add((rotulo: contexto, linha: i));
        }
      case TipoLinhaArtigoVacatio.paragrafo:
        final unico =
            RegExp(r'^Parágrafo\s+único', caseSensitive: false).hasMatch(t);
        final m = RegExp(r'^§\s*(\d+)').firstMatch(t);
        contexto =
            unico ? 'Parágrafo único' : 'Parágrafo ${m?.group(1) ?? ''}º';
        partes.add((
          rotulo: unico ? 'Parágrafo único' : 'Parágrafo ${m?.group(1)}º',
          linha: i
        ));
      case TipoLinhaArtigoVacatio.alinea:
        final m = RegExp(r'^([a-z])').firstMatch(t);
        if (m != null) {
          final letra = m.group(1)!.toLowerCase();
          partes.add((
            rotulo:
                contexto.isEmpty ? 'Alínea $letra' : '$contexto, Alínea $letra',
            linha: i
          ));
        }
      case TipoLinhaArtigoVacatio.caput:
      case TipoLinhaArtigoVacatio.texto:
        break;
    }
  }
  return partes.length > 1 ? partes : const [];
}

bool artigoSemTextoVigenteVacatio(String texto) {
  final linhas =
      texto.split('\n').map((l) => l.trim()).where((l) => l.isNotEmpty);
  return linhas.isNotEmpty && linhas.every((l) => !_sobraTexto(l));
}

bool artigoVetadoVacatio(String texto) =>
    artigoSemTextoVigenteVacatio(texto) &&
    RegExp(r'[([]\s*Vetad[oa]', caseSensitive: false).hasMatch(texto);

/// Spans de uma linha com o marcador em negrito, igual ao real:
/// inciso romano e separador, § numerado, Paragrafo unico, alinea.
List<TextSpan> spansLinhaArtigoVacatio(String texto, Color corMarcador) {
  final negrito = TextStyle(fontWeight: FontWeight.w700, color: corMarcador);
  final seminegrito =
      TextStyle(fontWeight: FontWeight.w400, color: corMarcador);
  // Corpo sempre em peso normal explicito. Sem isto, o trecho sem
  // estilo herdava o peso do entorno e o artigo abria em negrito
  // no mobile. So o marcador fica em negrito, igual ao Vacatio.
  const normal = TextStyle(fontWeight: FontWeight.w400);
  var m = RegExp(r'^([IVXLCDM]+)\s*[-–—.]\s*(.*)$', caseSensitive: false)
      .firstMatch(texto);
  if (m != null) {
    return [
      TextSpan(text: m.group(1)!.toUpperCase(), style: negrito),
      TextSpan(text: ' - ', style: seminegrito),
      if (m.group(2)!.isNotEmpty)
        TextSpan(text: m.group(2), style: normal),
    ];
  }
  m = RegExp(r'^(§\s*\d+[º°]?(?:-[A-Za-z0-9]+)?)\s*[.–—-]?(.*)$',
          caseSensitive: false)
      .firstMatch(texto);
  if (m != null) {
    return [
      TextSpan(
          text: '${m.group(1)!.replaceAll(RegExp(r'\s+'), ' ')} ',
          style: negrito),
      if (m.group(2)!.isNotEmpty)
        TextSpan(text: m.group(2), style: normal),
    ];
  }
  m = RegExp(r'^(Parágrafo\s+único)\.?\s*[-–—]?(.*)$', caseSensitive: false)
      .firstMatch(texto);
  if (m != null) {
    return [
      TextSpan(text: 'Parágrafo único. ', style: negrito),
      if (m.group(2)!.isNotEmpty)
        TextSpan(text: m.group(2), style: normal),
    ];
  }
  m = RegExp(r'^([a-z])\s*(?:\)|\s*[-–—.]\s+)(.*)$', caseSensitive: false)
      .firstMatch(texto);
  if (m != null) {
    return [
      TextSpan(text: '${m.group(1)!.toLowerCase()}) ', style: negrito),
      if (m.group(2)!.isNotEmpty)
        TextSpan(text: m.group(2), style: normal),
    ];
  }
  return [TextSpan(text: texto, style: normal)];
}

/// Grifo manual de trecho: linha, inicio, fim, cor, anotacao e
/// tags. O fundo e pastel e translucido, perto de 30 por cento,
/// para a letra branca continuar legivel no tema escuro.
class GrifoTrechoVacatio {
  const GrifoTrechoVacatio(
      {required this.linha,
      required this.inicio,
      required this.fim,
      required this.cor,
      this.texto = '',
      this.origem = 'manual',
      this.anotacao = '',
      this.tags = const []});
  final int linha;
  final int inicio;
  final int fim;
  final String cor;
  final String texto;
  final String origem;
  final String anotacao;
  final List<String> tags;

  static const cores = <String, Color>{
    'amarelo': Color(0x4DFDE68A),
    'verde': Color(0x4D86EFAC),
    'azul': Color(0x4D93C5FD),
    'rosa': Color(0x4DF9A8D4),
    'laranja': Color(0x4DFDBA74),
    // Destaque temporario da busca dentro do artigo. Nao e grifo
    // da pessoa, nao salva e some ao fechar a lupa.
    'busca': Color(0x6638BDF8),
    'busca-atual': Color(0xCCF59E0B),
  };
  static const rgba = <String, String>{
    'amarelo': 'rgba(253, 230, 138, 0.30)',
    'verde': 'rgba(134, 239, 172, 0.30)',
    'azul': 'rgba(147, 197, 253, 0.30)',
    'rosa': 'rgba(249, 168, 212, 0.30)',
    'laranja': 'rgba(253, 186, 116, 0.30)',
  };

  GrifoTrechoVacatio copiarCom(
          {String? cor,
          String? texto,
          String? origem,
          String? anotacao,
          List<String>? tags}) =>
      GrifoTrechoVacatio(
        linha: linha,
        inicio: inicio,
        fim: fim,
        cor: cor ?? this.cor,
        texto: texto ?? this.texto,
        origem: origem ?? this.origem,
        anotacao: anotacao ?? this.anotacao,
        tags: tags ?? this.tags,
      );

  Map<String, dynamic> paraJson() => {
        'lineIndex': linha,
        'startOffset': inicio,
        'endOffset': fim,
        'text': texto,
        'color': rgba[cor] ?? rgba['amarelo'],
        'corNome': cor,
        'origem': origem,
        'anotacao': anotacao,
        'annotation': anotacao,
        'tags': tags,
      };

  factory GrifoTrechoVacatio.deJson(Map<String, dynamic> m) {
    final corBruta = '${m['corNome'] ?? ''}';
    const rgbaAntigo = <String, String>{
      'rgba(234, 179, 8, 0.55)': 'amarelo',
      'rgba(34, 197, 94, 0.55)': 'verde',
      'rgba(59, 130, 246, 0.55)': 'azul',
      'rgba(236, 72, 153, 0.55)': 'rosa',
      'rgba(249, 115, 22, 0.55)': 'laranja',
    };
    final cor = cores.containsKey(corBruta)
        ? corBruta
        : rgba.entries
            .firstWhere((e) => e.value == '${m['color'] ?? m['cor'] ?? ''}',
                orElse: () => MapEntry(
                    rgbaAntigo['${m['color'] ?? m['cor'] ?? ''}'] ?? 'amarelo',
                    ''))
            .key;
    final tagsBrutas = m['tags'];
    final tags = <String>[];
    void juntarTag(Object? valor) {
      for (final parte in '$valor'.split(',')) {
        final tag = parte.trim();
        if (tag.isNotEmpty && !tags.contains(tag)) tags.add(tag);
      }
    }

    if (tagsBrutas is List) {
      for (final tag in tagsBrutas) {
        juntarTag(tag);
      }
    } else if (tagsBrutas != null) {
      juntarTag(tagsBrutas);
    }
    return GrifoTrechoVacatio(
      linha: (m['lineIndex'] as num?)?.toInt() ?? 0,
      inicio: (m['startOffset'] as num?)?.toInt() ?? 0,
      fim: (m['endOffset'] as num?)?.toInt() ?? 0,
      cor: cor,
      texto: '${m['text'] ?? ''}',
      origem: '${m['origem'] ?? 'manual'}',
      anotacao: '${m['anotacao'] ?? m['annotation'] ?? m['note'] ?? ''}',
      tags: tags,
    );
  }
}


enum AcaoGavetaGrifoVacatio { salvar, remover }

class ResultadoGavetaGrifoVacatio {
  const ResultadoGavetaGrifoVacatio(this.acao, this.grifo);
  final AcaoGavetaGrifoVacatio acao;
  final GrifoTrechoVacatio grifo;
}

/// Gaveta que entra da direita para a esquerda ao soltar o grifo.
/// A pessoa anota, coloca tags, troca a cor, salva ou remove sem
/// perder o trecho que acabou de destacar.
Future<ResultadoGavetaGrifoVacatio?> abrirGavetaAnotacaoGrifoVacatio(
    BuildContext context, GrifoTrechoVacatio grifo) {
  return showGeneralDialog<ResultadoGavetaGrifoVacatio>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Fechar anotação do grifo',
    barrierColor: Colors.black.withValues(alpha: .58),
    transitionDuration: const Duration(milliseconds: 280),
    pageBuilder: (context, _, __) => GavetaAnotacaoGrifoVacatio(grifo),
    transitionBuilder: (context, animacao, _, filho) {
      final curva = CurvedAnimation(
          parent: animacao, curve: Curves.easeOutCubic);
      return SlideTransition(
        position: Tween<Offset>(
                begin: const Offset(1, 0), end: Offset.zero)
            .animate(curva),
        child: filho,
      );
    },
  );
}

class GavetaAnotacaoGrifoVacatio extends StatefulWidget {
  const GavetaAnotacaoGrifoVacatio(this.grifo, {super.key});
  final GrifoTrechoVacatio grifo;

  @override
  State<GavetaAnotacaoGrifoVacatio> createState() =>
      _GavetaAnotacaoGrifoVacatioState();
}

class _GavetaAnotacaoGrifoVacatioState
    extends State<GavetaAnotacaoGrifoVacatio> {
  late final _anotacao =
      TextEditingController(text: widget.grifo.anotacao);
  final _tag = TextEditingController();
  late String _cor = widget.grifo.cor;
  late List<String> _tags = [...widget.grifo.tags];

  static const _sugestoes = ['Importante', 'Revisar', 'Prova', 'Dúvida'];

  @override
  void dispose() {
    _anotacao.dispose();
    _tag.dispose();
    super.dispose();
  }

  void _juntarTags(String bruto) {
    final novas = [..._tags];
    for (final parte in bruto.split(',')) {
      final tag = parte.trim();
      if (tag.isNotEmpty &&
          !novas.any((t) => t.toLowerCase() == tag.toLowerCase())) {
        novas.add(tag);
      }
    }
    setState(() => _tags = novas);
    _tag.clear();
  }

  GrifoTrechoVacatio get _editado => widget.grifo.copiarCom(
      cor: _cor, anotacao: _anotacao.text.trim(), tags: _tags);

  @override
  Widget build(BuildContext context) {
    final larguraTela = MediaQuery.sizeOf(context).width;
    final largura = larguraTela < 430 ? larguraTela * .94 : 430.0;
    final corFundo =
        GrifoTrechoVacatio.cores[_cor] ?? GrifoTrechoVacatio.cores['amarelo']!;
    return Align(
      alignment: Alignment.centerRight,
      child: Material(
        key: const Key('gaveta-anotacao-grifo'),
        color: const Color(0xFF181819),
        elevation: 24,
        borderRadius: const BorderRadius.horizontal(left: Radius.circular(26)),
        clipBehavior: Clip.antiAlias,
        child: SizedBox(
          width: largura,
          height: double.infinity,
          child: SafeArea(
            child: Column(children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 10, 8),
                child: Row(children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                        color: corFundo.withValues(alpha: .9),
                        borderRadius: BorderRadius.circular(13)),
                    child: const Icon(Icons.sticky_note_2_outlined,
                        color: Color(0xFF1C1917)),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Anotação do grifo',
                              style: TextStyle(
                                  fontSize: 19, fontWeight: FontWeight.w700)),
                          Text('Salva junto do trecho, na sua conta.',
                              style: TextStyle(
                                  fontSize: 12.5,
                                  color: Color(0xFFB8B8C0))),
                        ]),
                  ),
                  IconButton(
                    tooltip: 'Fechar',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ]),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                  children: [
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                          color: corFundo,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                              color: Colors.white.withValues(alpha: .14))),
                      child: Text(
                        widget.grifo.texto.trim().isEmpty
                            ? 'Trecho grifado'
                            : widget.grifo.texto.trim(),
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            height: 1.45,
                            fontWeight: FontWeight.w400),
                      ),
                    ),
                    const SizedBox(height: 20),
                    const Text('Cor do grifo',
                        style: TextStyle(fontWeight: FontWeight.w400)),
                    const SizedBox(height: 10),
                    Row(children: [
                      for (final e in GrifoTrechoVacatio.cores.entries)
                        Padding(
                          padding: const EdgeInsets.only(right: 10),
                          child: InkWell(
                            key: Key('gaveta-grifo-cor-${e.key}'),
                            customBorder: const CircleBorder(),
                            onTap: () => setState(() => _cor = e.key),
                            child: Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                  color: e.value.withValues(alpha: .95),
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                      color: _cor == e.key
                                          ? Colors.white
                                          : Colors.white
                                              .withValues(alpha: .28),
                                      width: _cor == e.key ? 3 : 1)),
                              child: _cor == e.key
                                  ? const Icon(Icons.check,
                                      color: Color(0xFF1C1917), size: 20)
                                  : null,
                            ),
                          ),
                        ),
                    ]),
                    const SizedBox(height: 22),
                    const Text('Sua anotação',
                        style: TextStyle(fontWeight: FontWeight.w400)),
                    const SizedBox(height: 10),
                    TextField(
                      key: const Key('campo-anotacao-grifo'),
                      controller: _anotacao,
                      autofocus: true,
                      minLines: 5,
                      maxLines: 9,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: InputDecoration(
                        hintText: 'Escreva o que você quer lembrar...',
                        filled: true,
                        fillColor: const Color(0xFF2E3036),
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide(
                                color: Colors.white.withValues(alpha: .14))),
                        enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide(
                                color: Colors.white.withValues(alpha: .14))),
                      ),
                    ),
                    const SizedBox(height: 22),
                    const Text('Tags',
                        style: TextStyle(fontWeight: FontWeight.w400)),
                    const SizedBox(height: 10),
                    if (_tags.isNotEmpty) ...[
                      Wrap(spacing: 8, runSpacing: 8, children: [
                        for (final tag in _tags)
                          InputChip(
                            label: Text(tag),
                            onDeleted: () => setState(
                                () => _tags = _tags.where((t) => t != tag).toList()),
                          ),
                      ]),
                      const SizedBox(height: 12),
                    ],
                    Row(children: [
                      Expanded(
                        child: TextField(
                          key: const Key('campo-tag-grifo'),
                          controller: _tag,
                          textInputAction: TextInputAction.done,
                          onSubmitted: _juntarTags,
                          decoration: InputDecoration(
                            hintText: 'Nova tag',
                            prefixIcon: const Icon(Icons.sell_outlined),
                            filled: true,
                            fillColor: const Color(0xFF2E3036),
                            border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16),
                                borderSide: BorderSide(
                                    color: Colors.white
                                        .withValues(alpha: .14))),
                            enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16),
                                borderSide: BorderSide(
                                    color: Colors.white
                                        .withValues(alpha: .14))),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      IconButton.filledTonal(
                        key: const Key('adicionar-tag-grifo'),
                        tooltip: 'Adicionar tag',
                        onPressed: () => _juntarTags(_tag.text),
                        icon: const Icon(Icons.add),
                      ),
                    ]),
                    const SizedBox(height: 12),
                    Wrap(spacing: 8, runSpacing: 8, children: [
                      for (final sugestao in _sugestoes)
                        if (!_tags.any(
                            (t) => t.toLowerCase() == sugestao.toLowerCase()))
                          ActionChip(
                            label: Text(sugestao),
                            onPressed: () => _juntarTags(sugestao),
                          ),
                    ]),
                  ],
                ),
              ),
              Container(
                padding: EdgeInsets.fromLTRB(
                    16, 12, 16, 14 + MediaQuery.viewInsetsOf(context).bottom),
                decoration: BoxDecoration(
                    border: Border(
                        top: BorderSide(
                            color: Colors.white.withValues(alpha: .1)))),
                child: Row(children: [
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        key: const Key('remover-grifo-gaveta'),
                        onPressed: () => Navigator.pop(
                            context,
                            ResultadoGavetaGrifoVacatio(
                                AcaoGavetaGrifoVacatio.remover, _editado)),
                        icon: const Icon(Icons.delete_outline),
                        label: const Text('Remover'),
                        style: TextButton.styleFrom(
                            foregroundColor: const Color(0xFFF87171),
                            padding: const EdgeInsets.symmetric(horizontal: 8)),
                      ),
                    ),
                  ),
                  const Spacer(),
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: TextButton(
                          style: TextButton.styleFrom(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 8)),
                          onPressed: () => Navigator.pop(context),
                          child: const Text('Agora não')),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: FilledButton.icon(
                        key: const Key('salvar-grifo-gaveta'),
                        onPressed: () {
                          if (_tag.text.trim().isNotEmpty) {
                            _juntarTags(_tag.text);
                          }
                          Navigator.pop(
                              context,
                              ResultadoGavetaGrifoVacatio(
                                  AcaoGavetaGrifoVacatio.salvar, _editado));
                        },
                        icon: const Icon(Icons.check),
                        label: const Text('Salvar'),
                      ),
                    ),
                  ),
                ]),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

/// Resultado do grifo por voz: trechos localizados no artigo e a
/// cor falada, quando a pessoa disse uma. Sem cor falada, a tela
/// pergunta a cor antes de aplicar, igual ao Vacatio real.
class ResultadoGrifoVozVacatio {
  const ResultadoGrifoVozVacatio({required this.trechos, this.cor});
  final List<GrifoTrechoVacatio> trechos;
  final String? cor;
}

const _acentosGrifoVoz = <String, String>{
  'á': 'a', 'à': 'a', 'â': 'a', 'ã': 'a', 'ä': 'a',
  'é': 'e', 'è': 'e', 'ê': 'e', 'ë': 'e',
  'í': 'i', 'ì': 'i', 'î': 'i', 'ï': 'i',
  'ó': 'o', 'ò': 'o', 'ô': 'o', 'õ': 'o', 'ö': 'o',
  'ú': 'u', 'ù': 'u', 'û': 'u', 'ü': 'u',
  'ç': 'c', 'ñ': 'n', 'º': '', '°': '',
};

/// Normaliza para comparar a fala com o artigo sem perder o mapa
/// de posicoes: cada caractere normalizado aponta para o indice
/// original, entao o grifo cai no trecho exato da linha.
({String texto, List<int> mapa}) _normalizarGrifoVoz(String texto) {
  final saida = StringBuffer();
  final mapa = <int>[];
  var ultimoEspaco = true;
  for (var i = 0; i < texto.length; i++) {
    var c = texto[i].toLowerCase();
    c = _acentosGrifoVoz[c] ?? c;
    if (c.isEmpty) continue;
    if (!RegExp(r'[a-z0-9]').hasMatch(c)) {
      if (!ultimoEspaco) {
        saida.write(' ');
        mapa.add(i);
        ultimoEspaco = true;
      }
      continue;
    }
    saida.write(c);
    mapa.add(i);
    ultimoEspaco = false;
  }
  var normalizado = saida.toString();
  if (normalizado.endsWith(' ')) {
    normalizado = normalizado.substring(0, normalizado.length - 1);
    mapa.removeLast();
  }
  return (texto: normalizado, mapa: mapa);
}

List<({String palavra, int inicio, int fim})> _palavrasGrifoVoz(
    String normalizado, List<int> mapa) {
  final palavras = <({String palavra, int inicio, int fim})>[];
  for (final m in RegExp(r'[a-z0-9]+').allMatches(normalizado)) {
    palavras.add((
      palavra: m.group(0)!,
      inicio: mapa[m.start],
      fim: mapa[m.end - 1] + 1,
    ));
  }
  return palavras;
}

/// Localiza no artigo o trecho que a pessoa falou. Aceita a fala
/// direta do trecho, comando com cor ("grifa de amarelo ..."),
/// intervalo ("de X ate Y", "do inicio ate Y") e aproximacao por
/// maior sequencia de palavras iguais, para tolerar erro do
/// reconhecedor sem grifar trecho inventado.
ResultadoGrifoVozVacatio localizarGrifoPorVozVacatio(
    String textoArtigo, String fala,
    {bool mostrarRedacao = false}) {
  final linhas = linhasArtigoVacatio(textoArtigo,
      mostrarRedacao: mostrarRedacao);
  if (linhas.isEmpty || fala.trim().isEmpty) {
    return const ResultadoGrifoVozVacatio(trechos: []);
  }
  final planos = [
    for (final l in linhas) textoPlanoLinhaArtigoVacatio(l.texto)
  ];
  var comando = _normalizarGrifoVoz(fala).texto;
  String? cor;
  for (final nome in GrifoTrechoVacatio.cores.keys) {
    if (RegExp('\\b$nome\\b').hasMatch(comando)) {
      cor = nome;
      comando = comando.replaceAll(RegExp('\\b(?:de|em|na cor|com a cor)?\\s*$nome\\b'), ' ');
      break;
    }
  }
  comando = comando
      .replaceFirst(
          RegExp(
              r'^(por favor )?(grifa|grifar|grife|marca|marcar|marque|destaca|destacar|destaque|sublinha|sublinhar) (o |a |esse |essa |este |esta )?(trecho |texto |parte )?(que diz |que fala )?'),
          '')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  if (comando.isEmpty) {
    return ResultadoGrifoVozVacatio(trechos: const [], cor: cor);
  }

  List<GrifoTrechoVacatio> montar(
      int linhaInicio, int inicio, int linhaFim, int fim) {
    final trechos = <GrifoTrechoVacatio>[];
    for (var l = linhaInicio; l <= linhaFim; l++) {
      final i = l == linhaInicio ? inicio : 0;
      final f = l == linhaFim ? fim : planos[l].length;
      if (f > i) {
        trechos.add(GrifoTrechoVacatio(
            linha: l,
            inicio: i,
            fim: f,
            cor: cor ?? 'amarelo',
            texto: planos[l].substring(i, f),
            origem: 'voz'));
      }
    }
    return trechos;
  }

  // Busca exata normalizada, inclusive atravessando linhas logicas.
  ({int linha, int inicio, int linhaFim, int fim})? buscar(String alvo) {
    if (alvo.isEmpty) return null;
    for (var l = 0; l < planos.length; l++) {
      final norm = _normalizarGrifoVoz(planos[l]);
      final pos = norm.texto.indexOf(alvo);
      if (pos >= 0) {
        return (
          linha: l,
          inicio: norm.mapa[pos],
          linhaFim: l,
          fim: norm.mapa[pos + alvo.length - 1] + 1,
        );
      }
    }
    // Frase falada atravessando linhas logicas.
    final junto = planos.join(' ');
    final normJunto = _normalizarGrifoVoz(junto);
    final posJunto = normJunto.texto.indexOf(alvo);
    if (posJunto < 0) return null;
    final iniJunto = normJunto.mapa[posJunto];
    final fimJunto = normJunto.mapa[posJunto + alvo.length - 1] + 1;
    var acumulado = 0;
    int? linhaIni;
    var inicio = 0;
    for (var l = 0; l < planos.length; l++) {
      final fimLinha = acumulado + planos[l].length;
      if (linhaIni == null && iniJunto <= fimLinha) {
        linhaIni = l;
        inicio = (iniJunto - acumulado).clamp(0, planos[l].length);
      }
      if (fimJunto <= fimLinha) {
        return (
          linha: linhaIni!,
          inicio: inicio,
          linhaFim: l,
          fim: (fimJunto - acumulado).clamp(0, planos[l].length),
        );
      }
      acumulado = fimLinha + 1;
    }
    return null;
  }

  final ateInicio = RegExp(r'^(?:do|desde o|desde a) (?:inicio|comeco) ate (.+)$')
      .firstMatch(comando);
  if (ateInicio != null) {
    final fim = buscar(ateInicio.group(1)!.trim());
    if (fim != null) {
      return ResultadoGrifoVozVacatio(
          trechos: montar(0, 0, fim.linhaFim, fim.fim), cor: cor);
    }
  }
  final intervalo = RegExp(r'^de (.+?) ate (.+)$').firstMatch(comando);
  if (intervalo != null) {
    final ini = buscar(intervalo.group(1)!.trim());
    final fim = buscar(intervalo.group(2)!.trim());
    if (ini != null &&
        fim != null &&
        (fim.linhaFim > ini.linha ||
            (fim.linhaFim == ini.linha && fim.fim > ini.inicio))) {
      return ResultadoGrifoVozVacatio(
          trechos: montar(ini.linha, ini.inicio, fim.linhaFim, fim.fim),
          cor: cor);
    }
  }
  final exato = buscar(comando);
  if (exato != null) {
    return ResultadoGrifoVozVacatio(
        trechos: montar(exato.linha, exato.inicio, exato.linhaFim, exato.fim),
        cor: cor);
  }

  // Aproximacao: maior sequencia continua de palavras da fala que
  // existe em uma linha do artigo. Exige cobertura real da fala.
  final faladas = comando.split(' ').where((p) => p.isNotEmpty).toList();
  var melhorLinha = -1;
  var melhorInicio = 0;
  var melhorFim = 0;
  var melhorTamanho = 0;
  for (var l = 0; l < planos.length; l++) {
    final norm = _normalizarGrifoVoz(planos[l]);
    final palavras = _palavrasGrifoVoz(norm.texto, norm.mapa);
    for (var i = 0; i < palavras.length; i++) {
      for (var j = 0; j < faladas.length; j++) {
        var k = 0;
        while (i + k < palavras.length &&
            j + k < faladas.length &&
            palavras[i + k].palavra == faladas[j + k]) {
          k++;
        }
        if (k > melhorTamanho) {
          melhorTamanho = k;
          melhorLinha = l;
          melhorInicio = palavras[i].inicio;
          melhorFim = palavras[i + k - 1].fim;
        }
      }
    }
  }
  final cobertura = faladas.isEmpty ? 0 : melhorTamanho / faladas.length;
  if (melhorLinha >= 0 &&
      (melhorTamanho >= 3 || (melhorTamanho >= 2 && cobertura >= .5) ||
          (melhorTamanho == 1 && faladas.length == 1 && faladas.first.length >= 5))) {
    return ResultadoGrifoVozVacatio(
        trechos: montar(melhorLinha, melhorInicio, melhorLinha, melhorFim),
        cor: cor);
  }
  return ResultadoGrifoVozVacatio(trechos: const [], cor: cor);
}

String textoPlanoLinhaArtigoVacatio(String texto) =>
    spansLinhaArtigoVacatio(texto, const Color(0xFFEB4768))
        .map((s) => s.text ?? '')
        .join();

/// Ocorrencia da busca dentro do artigo aberto, na linha e no
/// deslocamento do texto plano que a folha desenha.
class OcorrenciaBuscaArtigoVacatio {
  const OcorrenciaBuscaArtigoVacatio({
    required this.linha,
    required this.inicio,
    required this.fim,
  });
  final int linha;
  final int inicio;
  final int fim;
}

String _dobrarBuscaArtigo(String texto) {
  const mapa = <String, String>{
    'á': 'a', 'à': 'a', 'â': 'a', 'ã': 'a', 'ä': 'a',
    'é': 'e', 'è': 'e', 'ê': 'e', 'ë': 'e',
    'í': 'i', 'ì': 'i', 'î': 'i', 'ï': 'i',
    'ó': 'o', 'ò': 'o', 'ô': 'o', 'õ': 'o', 'ö': 'o',
    'ú': 'u', 'ù': 'u', 'û': 'u', 'ü': 'u',
    'ç': 'c', 'ñ': 'n', 'º': 'o', 'ª': 'a',
  };
  final saida = StringBuffer();
  for (final runa in texto.toLowerCase().runes) {
    // Acento decomposto some na dobra, a letra base fica.
    if (runa >= 0x300 && runa <= 0x36f) continue;
    final letra = String.fromCharCode(runa);
    saida.write(mapa[letra] ?? letra);
  }
  return saida.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
}

/// Todas as ocorrencias do termo no artigo, sem diferenciar caixa
/// nem acento. A busca le as mesmas linhas desenhadas na folha,
/// entao o destaque cai exatamente sobre a palavra visivel.
List<OcorrenciaBuscaArtigoVacatio> ocorrenciasBuscaArtigoVacatio(
  String texto,
  String termo, {
  bool mostrarRedacao = false,
}) {
  final busca = _dobrarBuscaArtigo(termo);
  if (busca.isEmpty) return const [];
  final ocorrencias = <OcorrenciaBuscaArtigoVacatio>[];
  final linhas = linhasArtigoVacatio(texto, mostrarRedacao: mostrarRedacao);
  for (var i = 0; i < linhas.length; i++) {
    final plano = textoPlanoLinhaArtigoVacatio(linhas[i].texto);
    final dobrado = StringBuffer();
    final inicios = <int>[];
    final fins = <int>[];
    var deslocamento = 0;
    for (final runa in plano.runes) {
      final original = String.fromCharCode(runa);
      final fimOriginal = deslocamento + original.length;
      final dobrada =
          original.trim().isEmpty ? ' ' : _dobrarBuscaArtigo(original);
      if (dobrada.isNotEmpty) {
        if (!(dobrada == ' ' &&
            dobrado.isNotEmpty &&
            dobrado.toString().endsWith(' '))) {
          dobrado.write(dobrada);
          for (var k = 0; k < dobrada.length; k++) {
            inicios.add(deslocamento);
            fins.add(fimOriginal);
          }
        }
      }
      deslocamento = fimOriginal;
    }
    final alvo = dobrado.toString();
    var cursor = 0;
    while (cursor <= alvo.length - busca.length) {
      final achou = alvo.indexOf(busca, cursor);
      if (achou < 0) break;
      ocorrencias.add(OcorrenciaBuscaArtigoVacatio(
        linha: i,
        inicio: inicios[achou],
        fim: fins[achou + busca.length - 1],
      ));
      cursor = achou + busca.length;
    }
  }
  return ocorrencias;
}

/// Spans da linha com os grifos aplicados por deslocamento, marcador
/// em negrito preservado fora e dentro do trecho grifado.
List<TextSpan> spansLinhaComGrifosVacatio(
    String texto, Color corMarcador, List<GrifoTrechoVacatio> grifos) {
  final base = spansLinhaArtigoVacatio(texto, corMarcador);
  final plano = base.map((s) => s.text ?? '').join();
  final validos = grifos
      .where((g) => g.fim > g.inicio && g.inicio < plano.length && g.fim > 0)
      .toList();
  if (validos.isEmpty) return base;
  // Cada pedaco herda o estilo do span base onde ele comeca:
  // marcador vermelho em negrito, separador de inciso em
  // seminegrito e corpo em peso normal sem cor propria. Antes o
  // estilo era decidido so pelo comeco do pedaco, e como os cortes
  // nao incluiam o fim do marcador, o primeiro pedaco juntava o
  // marcador com a primeira letra do corpo e pintava os dois de
  // vermelho em negrito: o E do paragrafo 1, o O do paragrafo 2 e
  // o A do paragrafo 3 do CPC art. 3, print de Mason em
  // 2026-12-20. O mesmo vazamento valia para inciso, alinea e
  // paragrafo unico, e para grifo manual e por voz, porque todos
  // passam por esta funcao unica.
  final fronteirasBase = <int>[];
  var acumuladoBase = 0;
  for (final span in base) {
    acumuladoBase += (span.text ?? '').length;
    fronteirasBase.add(acumuladoBase);
  }
  TextStyle estiloTrecho(int inicio, Color? fundo) {
    var comeco = 0;
    TextStyle? estiloBase;
    for (final span in base) {
      final fimSpan = comeco + (span.text ?? '').length;
      if (inicio >= comeco && inicio < fimSpan) {
        estiloBase = span.style;
        break;
      }
      comeco = fimSpan;
    }
    return TextStyle(
      fontWeight: estiloBase?.fontWeight ?? FontWeight.w400,
      // Dentro do grifo a letra fica branca e legivel. Fora dele,
      // so o marcador guarda a cor dele e o corpo fica na cor
      // normal herdada da folha, sem vermelho e sem negrito.
      color: fundo != null ? Colors.white : estiloBase?.color,
      backgroundColor: fundo,
    );
  }
  // Grifo pronto e grifo manual podem se sobrepor. A linha e
  // cortada em todos os começos e fins, e cada pedaco pinta com
  // um vencedor so: manual da pessoa primeiro, voz depois e
  // pronto por ultimo. Dentro da mesma origem, o trecho menor
  // vence, para o termo curto nao sumir dentro do trecho largo.
  // Antes, o cursor pulava o segundo grifo sobreposto inteiro.
  int prioridade(GrifoTrechoVacatio g) => switch (g.origem) {
        // Busca temporaria pinta por cima so enquanto a lupa esta
        // aberta. O grifo salvo da pessoa nao muda nem some.
        'busca-atual' => 5,
        'busca' => 4,
        'manual' => 3,
        'voz' => 2,
        'pronto' => 1,
        _ => 2,
      };
  // As fronteiras dos spans base entram nos cortes para nenhum
  // pedaco atravessar do marcador para o corpo, nem do corpo para
  // o marcador, carregando o estilo do vizinho.
  final cortes = <int>{0, plano.length, ...fronteirasBase};
  for (final g in validos) {
    cortes.add(g.inicio.clamp(0, plano.length));
    cortes.add(g.fim.clamp(0, plano.length));
  }
  final pontos = cortes.toList()..sort();
  final spans = <TextSpan>[];
  for (var i = 0; i + 1 < pontos.length; i++) {
    final inicio = pontos[i];
    final fim = pontos[i + 1];
    if (fim <= inicio) continue;
    GrifoTrechoVacatio? vencedor;
    for (final g in validos) {
      if (g.inicio > inicio || g.fim < fim) continue;
      if (vencedor == null ||
          prioridade(g) > prioridade(vencedor) ||
          (prioridade(g) == prioridade(vencedor) &&
              (g.fim - g.inicio) < (vencedor.fim - vencedor.inicio))) {
        vencedor = g;
      }
    }
    spans.add(TextSpan(
      text: plano.substring(inicio, fim),
      style: estiloTrecho(
        inicio,
        vencedor == null
            ? null
            : GrifoTrechoVacatio.cores[vencedor.cor] ??
                GrifoTrechoVacatio.cores['amarelo'],
      ),
    ));
  }
  return spans;
}

/// Linha sendo narrada agora, para o grifo acompanhar o audio
/// igual ao karaoke do Vacatio e do APP.PRIME. Com [timings] reais
/// de palavra (word_timings da tabela narracoes_artigos) a linha sai
/// da palavra ativa; sem timings, distribui pela fracao do audio
/// ponderada pelo tamanho de cada linha, nunca inventando tempo.
int linhaNarradaArtigoVacatio(
  String texto, {
  required double fracao,
  double posicaoSegundos = 0,
  List<({double inicio, double fim})> timings = const [],
  bool mostrarRedacao = false,
}) {
  final linhas = linhasArtigoVacatio(texto, mostrarRedacao: mostrarRedacao);
  if (linhas.isEmpty) return -1;
  if (linhas.length == 1) return 0;
  double alvo;
  if (timings.isNotEmpty) {
    var palavra = timings.length - 1;
    var baixo = 0;
    var alto = timings.length - 1;
    while (baixo <= alto) {
      final meio = (baixo + alto) ~/ 2;
      if (posicaoSegundos < timings[meio].fim) {
        palavra = meio;
        alto = meio - 1;
      } else {
        baixo = meio + 1;
      }
    }
    alvo = (palavra + .5) / timings.length;
  } else {
    alvo = fracao.clamp(0.0, 1.0);
  }
  final pesos = [
    for (final l in linhas)
      textoPlanoLinhaArtigoVacatio(l.texto).trim().length + 8
  ];
  final total = pesos.fold<int>(0, (a, b) => a + b);
  var acumulado = 0;
  for (var i = 0; i < linhas.length; i++) {
    acumulado += pesos[i];
    if (alvo <= acumulado / total) return i;
  }
  return linhas.length - 1;
}

/// Texto do artigo em linhas, respiros e recuos do real: inciso
/// mt-2.5 pl-4 com borda esquerda, alinea mt-1.5 pl-8, paragrafo
/// mt-3.5, altura de linha 1.8.
class TextoArtigoVacatio extends StatefulWidget {
  const TextoArtigoVacatio(
      {super.key,
      required this.texto,
      required this.rotulo,
      required this.fonte,
      this.mostrarRedacao = false,
      this.grifos = const [],
      this.modoGrifo = false,
      this.aoTocarPalavra,
      this.corGrifo = 'amarelo',
      this.aoPassarCaneta,
      this.linhaNarrada = -1,
      this.chaveLinhaNarrada,
      this.destaquesBusca = const [],
      this.linhaBuscaAtual = -1,
      this.chaveLinhaBusca});
  final String texto;
  final String rotulo;
  final double fonte;
  final bool mostrarRedacao;
  final List<GrifoTrechoVacatio> grifos;
  final bool modoGrifo;
  final void Function(int linha, int inicio, int fim, String trecho)?
      aoTocarPalavra;

  /// Cor da canetinha e trechos pintados ao passar o dedo no modo
  /// grifo, sem selecao nativa e sem menu de copiar ou compartilhar.
  final String corGrifo;
  final void Function(
          List<({int linha, int inicio, int fim, String trecho})> trechos)?
      aoPassarCaneta;

  /// Linha sendo narrada agora: grifada e com as outras esmaecidas,
  /// igual ao karaoke do Vacatio. -1 sem narracao tocando.
  final int linhaNarrada;
  final GlobalKey? chaveLinhaNarrada;

  /// Destaques temporarios da lupa do artigo, separados dos grifos
  /// salvos. Linha e chave da ocorrencia atual para rolar ate ela.
  final List<GrifoTrechoVacatio> destaquesBusca;
  final int linhaBuscaAtual;
  final GlobalKey? chaveLinhaBusca;

  @override
  State<TextoArtigoVacatio> createState() => _TextoArtigoVacatioState();
}

class _TextoArtigoVacatioState extends State<TextoArtigoVacatio> {
  final _chavesLinha = <GlobalKey>[];
  List<LinhaArtigoVacatio> _linhas = const [];
  List<TextStyle> _estilos = const [];
  ({int linha, int deslocamento})? _canetaInicio;
  ({int linha, int deslocamento})? _canetaAtual;
  int? _ponteiroCaneta;
  Offset? _posicaoInicialCaneta;
  bool _arrastouCaneta = false;
  Timer? _esperaFocoParte;
  int _linhaFocada = -1;
  int _parteAtiva = -1;

  bool get _canetaAtiva => widget.modoGrifo && widget.aoPassarCaneta != null;

  GlobalKey _chaveLinha(int i) {
    while (_chavesLinha.length <= i) {
      _chavesLinha.add(GlobalKey());
    }
    return _chavesLinha[i];
  }

  @override
  void didUpdateWidget(TextoArtigoVacatio oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.modoGrifo) {
      _canetaInicio = null;
      _canetaAtual = null;
      _ponteiroCaneta = null;
      _arrastouCaneta = false;
    }
  }

  @override
  void dispose() {
    _esperaFocoParte?.cancel();
    super.dispose();
  }

  ({int linha, int deslocamento})? _posicaoCaneta(Offset global) {
    if (_linhas.isEmpty) return null;
    var melhor = -1;
    var melhorDistancia = double.infinity;
    RenderBox? melhorCaixa;
    for (var i = 0; i < _linhas.length; i++) {
      final caixa =
          _chaveLinha(i).currentContext?.findRenderObject() as RenderBox?;
      if (caixa == null || !caixa.hasSize) continue;
      final retangulo = caixa.localToGlobal(Offset.zero) & caixa.size;
      final distancia = global.dy < retangulo.top
          ? retangulo.top - global.dy
          : global.dy > retangulo.bottom
              ? global.dy - retangulo.bottom
              : 0.0;
      if (distancia < melhorDistancia) {
        melhor = i;
        melhorDistancia = distancia;
        melhorCaixa = caixa;
      }
    }
    if (melhor < 0 || melhorCaixa == null) return null;
    final plano = textoPlanoLinhaArtigoVacatio(_linhas[melhor].texto);
    final prefixo = melhor == 0 ? widget.rotulo.length + 3 : 0;
    final pintor = TextPainter(
      text: TextSpan(style: _estilos[melhor], children: [
        if (melhor == 0) ...[
          TextSpan(
              text: widget.rotulo,
              style: const TextStyle(
                  fontFamily: 'Barlow',
                  fontWeight: FontWeight.w400,
                  color: Color(0xFFEB4768))),
          const TextSpan(text: ' — '),
        ],
        ...spansLinhaComGrifosVacatio(_linhas[melhor].texto,
            const Color(0xFFEB4768),
            widget.grifos.where((g) => g.linha == melhor).toList()),
      ]),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout(maxWidth: melhorCaixa.size.width);
    final deslocamento =
        (pintor.getPositionForOffset(melhorCaixa.globalToLocal(global)).offset -
                prefixo)
            .clamp(0, plano.length);
    return (linha: melhor, deslocamento: deslocamento);
  }

  List<({int linha, int inicio, int fim, String trecho})> _trechosCaneta() {
    final inicio = _canetaInicio;
    final atual = _canetaAtual;
    if (inicio == null || atual == null) return const [];
    var a = inicio;
    var b = atual;
    if (b.linha < a.linha ||
        (b.linha == a.linha && b.deslocamento < a.deslocamento)) {
      a = atual;
      b = inicio;
    }
    bool palavra(String c) => RegExp(r'[A-Za-zÀ-ÿ0-9§]').hasMatch(c);
    final trechos = <({int linha, int inicio, int fim, String trecho})>[];
    for (var l = a.linha; l <= b.linha && l < _linhas.length; l++) {
      final plano = textoPlanoLinhaArtigoVacatio(_linhas[l].texto);
      var ini = l == a.linha ? a.deslocamento : 0;
      var fim = l == b.linha ? b.deslocamento : plano.length;
      while (ini > 0 &&
          ini < plano.length &&
          palavra(plano[ini - 1]) &&
          palavra(plano[ini])) {
        ini--;
      }
      while (fim > 0 &&
          fim < plano.length &&
          palavra(plano[fim - 1]) &&
          palavra(plano[fim])) {
        fim++;
      }
      if (fim > ini && plano.substring(ini, fim).trim().isNotEmpty) {
        trechos.add((
          linha: l,
          inicio: ini,
          fim: fim,
          trecho: plano.substring(ini, fim)
        ));
      }
    }
    return trechos;
  }

  List<GrifoTrechoVacatio> _previaCaneta() => [
        for (final t in _trechosCaneta())
          GrifoTrechoVacatio(
              linha: t.linha,
              inicio: t.inicio,
              fim: t.fim,
              cor: widget.corGrifo,
              texto: t.trecho)
      ];

  void _limparCaneta() {
    _canetaInicio = null;
    _canetaAtual = null;
    _ponteiroCaneta = null;
    _posicaoInicialCaneta = null;
    _arrastouCaneta = false;
  }

  void _canetaDesceu(PointerDownEvent evento) {
    if (!_canetaAtiva || _ponteiroCaneta != null) return;
    final posicao = _posicaoCaneta(evento.position);
    if (posicao == null) return;
    setState(() {
      _ponteiroCaneta = evento.pointer;
      _posicaoInicialCaneta = evento.position;
      _arrastouCaneta = false;
      _canetaInicio = posicao;
      _canetaAtual = posicao;
    });
  }

  void _canetaMoveu(PointerMoveEvent evento) {
    if (evento.pointer != _ponteiroCaneta) return;
    final inicial = _posicaoInicialCaneta;
    final arrastou =
        inicial != null && (evento.position - inicial).distance > 10;
    final posicao = _posicaoCaneta(evento.position);
    if (posicao == null && !arrastou) return;
    setState(() {
      if (arrastou) _arrastouCaneta = true;
      if (posicao != null) _canetaAtual = posicao;
    });
  }

  void _canetaSubiu(PointerUpEvent evento) {
    if (evento.pointer != _ponteiroCaneta) return;
    final trechos = _trechosCaneta();
    final arrastou = _arrastouCaneta;
    setState(_limparCaneta);
    if (trechos.isEmpty) return;
    if (arrastou) {
      widget.aoPassarCaneta?.call(trechos);
    } else if (widget.aoTocarPalavra != null) {
      final t = trechos.first;
      widget.aoTocarPalavra!(t.linha, t.inicio, t.fim, t.trecho);
    }
  }

  void _canetaCancelou(PointerCancelEvent evento) {
    if (evento.pointer != _ponteiroCaneta) return;
    setState(_limparCaneta);
  }

  /// Alternancia menor do Vacatio: tocar em Caput, Inciso, alinea
  /// ou paragrafo rola ate a linha e destaca por um instante, igual
  /// ao scrollIntoView com anel do ArtigoBottomSheet real. No modo
  /// grifo a rolagem esta travada para a canetinha, entao a
  /// alternancia fica apagada e sem toque.
  Future<void> _irParaParte(int parte, int linha) async {
    final contextoLinha = _chaveLinha(linha).currentContext;
    if (contextoLinha == null) return;
    setState(() {
      _parteAtiva = parte;
      _linhaFocada = linha;
    });
    _esperaFocoParte?.cancel();
    _esperaFocoParte = Timer(const Duration(milliseconds: 1600), () {
      if (mounted) setState(() => _linhaFocada = -1);
    });
    final semAnimacao =
        context.getInheritedWidgetOfExactType<MediaQuery>()?.data.disableAnimations ?? false;
    await Scrollable.ensureVisible(
      contextoLinha,
      alignment: .18,
      duration:
          semAnimacao ? Duration.zero : const Duration(milliseconds: 450),
      curve: Curves.easeOutCubic,
    );
  }

  Widget _alternanciaPartes(List<({String rotulo, int linha})> partes) {
    // Durante a narracao, a parte ativa e a que contem a linha
    // narrada, igual ao chip ativo do Vacatio. Fora dela, vale a
    // ultima parte tocada.
    var ativa = _parteAtiva;
    if (widget.linhaNarrada >= 0) {
      ativa = 0;
      for (var i = 0; i < partes.length; i++) {
        if (widget.linhaNarrada >= partes[i].linha) ativa = i;
      }
    }
    return SizedBox(
      key: const Key('alternancia-partes-artigo'),
      height: 36,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: partes.length,
        separatorBuilder: (_, __) => const SizedBox(width: 6),
        itemBuilder: (context, i) {
          final selecionada = i == ativa;
          return InkWell(
            key: Key('parte-artigo-$i'),
            borderRadius: BorderRadius.circular(999),
            onTap: widget.modoGrifo
                ? null
                : () => _irParaParte(i, partes[i].linha),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOut,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selecionada
                    ? const Color(0xFFE61942)
                    : Colors.white.withValues(alpha: .07),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: selecionada
                      ? const Color(0xFFE61942)
                      : Colors.white.withValues(alpha: .10),
                ),
              ),
              child: Text(
                partes[i].rotulo,
                style: TextStyle(
                  fontSize: 12,
                  height: 1,
                  fontWeight: FontWeight.w400,
                  color: selecionada
                      ? Colors.white
                      : Colors.white.withValues(
                          alpha: widget.modoGrifo ? .35 : .68),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final texto = widget.texto;
    final rotulo = widget.rotulo;
    final fonte = widget.fonte;
    final mostrarRedacao = widget.mostrarRedacao;
    final grifos = widget.grifos;
    final linhaNarrada = widget.linhaNarrada;
    final chaveLinhaNarrada = widget.chaveLinhaNarrada;
    final linhas =
        linhasArtigoVacatio(texto, mostrarRedacao: mostrarRedacao);
    _linhas = linhas;
    const corMarcador = Color(0xFFEB4768);
    final estilo = TextStyle(
        fontFamily: 'Barlow',
        fontSize: fonte,
        height: 1.8,
        fontWeight: FontWeight.w400,
        color: Colors.white);
    TextStyle estiloLinha(int i) {
      if (linhas[i].vetadaOuRevogada) {
        return estilo.copyWith(
            fontSize: fonte - 1,
            fontStyle: FontStyle.italic,
            color: const Color(0xFFD8B4FE),
            backgroundColor: const Color(0xFFA855F7).withValues(alpha: .2));
      }
      if (linhaNarrada >= 0 && i != linhaNarrada) {
        return estilo.copyWith(color: Colors.white.withValues(alpha: .48));
      }
      return estilo;
    }
    _estilos = [for (var i = 0; i < linhas.length; i++) estiloLinha(i)];
    final previa = _previaCaneta();
    final coluna =
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (artigoSemTextoVigenteVacatio(texto)) ...[
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
              color: const Color(0xFFA855F7).withValues(alpha: .2),
              borderRadius: BorderRadius.circular(999)),
          child: Text(
              artigoVetadoVacatio(texto)
                  ? 'Dispositivo vetado'
                  : 'Dispositivo revogado',
              style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w400,
                  color: Color(0xFFD8B4FE))),
        ),
        const SizedBox(height: 12),
      ],
      for (var i = 0; i < linhas.length; i++)
        Padding(
          key: i == widget.linhaBuscaAtual ? widget.chaveLinhaBusca : null,
          padding: EdgeInsets.only(
              top: i == 0
                  ? 0
                  : switch (linhas[i].tipo) {
                      TipoLinhaArtigoVacatio.inciso => 10,
                      TipoLinhaArtigoVacatio.alinea => 6,
                      TipoLinhaArtigoVacatio.paragrafo => 14,
                      _ => 10,
                    },
              left: switch (linhas[i].tipo) {
                TipoLinhaArtigoVacatio.inciso => 16,
                TipoLinhaArtigoVacatio.alinea => 32,
                _ => 0,
              }),
          child: AnimatedContainer(
            key: i == linhaNarrada ? chaveLinhaNarrada : null,
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOut,
            decoration: BoxDecoration(
              color: i == linhaNarrada || i == _linhaFocada
                  ? const Color(0xFFE61942).withValues(alpha: .18)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
              border: Border(
                  left: BorderSide(
                      color: i == linhaNarrada || i == _linhaFocada
                          ? const Color(0xFFE61942)
                          : linhas[i].tipo == TipoLinhaArtigoVacatio.inciso
                              ? const Color(0xFFE61942).withValues(alpha: .3)
                              : Colors.transparent,
                      width: i == linhaNarrada || i == _linhaFocada ? 3 : 2)),
            ),
            padding: const EdgeInsets.fromLTRB(8, 4, 8, 4),
            child: KeyedSubtree(
              key: _chaveLinha(i),
              child: _linhaTocavel(
                context,
                i,
                linhas[i].texto,
                linhas[i].tipo,
                i == 0 ? rotulo : null,
                estiloLinha(i),
                Builder(builder: (context) {
                  // Raiz em peso normal: nenhum trecho do corpo herda
                  // negrito do entorno, no mobile e no desktop.
                  final span = TextSpan(style: estiloLinha(i), children: [
                    if (i == 0) ...[
                      TextSpan(
                          text: rotulo,
                          style: const TextStyle(
                              fontFamily: 'Barlow',
                              fontWeight: FontWeight.w400,
                              color: corMarcador)),
                      TextSpan(
                          text: ' — ',
                          style: TextStyle(
                              fontWeight: FontWeight.w400,
                              color: Colors.white.withValues(alpha: .6))),
                    ],
                    ...spansLinhaComGrifosVacatio(linhas[i].texto, corMarcador, [
                      ...grifos.where((g) => g.linha == i),
                      ...previa.where((g) => g.linha == i),
                      ...widget.destaquesBusca.where((g) => g.linha == i),
                    ]),
                  ]);
                  // Texto sempre comum, dentro e fora do modo grifo:
                  // sem selecao nativa, sem alcas e sem menu copiar,
                  // compartilhar ou dicionario. Toque na palavra e so
                  // o grifo, sem gesto de dois toques nem cartao
                  // flutuante explicativo duplicando o grifo magico.
                  return Text.rich(span,
                      key: i == 0 ? const Key('texto-artigo') : null,
                      style: estiloLinha(i));
                }),
              ),
            ),
          ),
        ),
    ]);
    final partes =
        partesArtigoVacatio(texto, mostrarRedacao: mostrarRedacao);
    final comAlternancia = partes.isEmpty
        ? coluna
        : Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _alternanciaPartes(partes),
              const SizedBox(height: 18),
              coluna,
            ],
          );
    if (!_canetaAtiva) return comAlternancia;
    final canetinha = Semantics(
      label: 'Canetinha de grifo ativa. Passe o dedo sobre o texto para grifar.',
      child: Listener(
        key: const Key('caneta-grifo-artigo'),
        behavior: HitTestBehavior.translucent,
        onPointerDown: _canetaDesceu,
        onPointerMove: _canetaMoveu,
        onPointerUp: _canetaSubiu,
        onPointerCancel: _canetaCancelou,
        child: coluna,
      ),
    );
    if (partes.isEmpty) return canetinha;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _alternanciaPartes(partes),
        const SizedBox(height: 18),
        canetinha,
      ],
    );
  }

  /// Fora do modo grifo, tocar numa palavra ou num grifo existente
  /// abre a gaveta de anotacao, tags e remocao. No modo grifo quem
  /// manda e a canetinha do texto inteiro, inclusive entre linhas.
  Widget _linhaTocavel(
      BuildContext context,
      int linha,
      String textoLinha,
      TipoLinhaArtigoVacatio tipo,
      String? rotuloLinha,
      TextStyle estilo,
      Widget filho) {
    if (widget.aoTocarPalavra == null || widget.modoGrifo) {
      return filho;
    }
    Offset? toqueInicial;
    DateTime? toqueQuando;
    return LayoutBuilder(builder: (context, restricoes) {
      return Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: (evento) {
          toqueInicial = evento.localPosition;
          toqueQuando = DateTime.now();
        },
        onPointerUp: (detalhes) {
          final inicial = toqueInicial;
          final quando = toqueQuando;
          toqueInicial = null;
          toqueQuando = null;
          if (inicial == null || quando == null) return;
          if ((detalhes.localPosition - inicial).distance > 14) return;
          if (DateTime.now().difference(quando).inMilliseconds > 450) {
            return;
          }
          final plano = textoPlanoLinhaArtigoVacatio(textoLinha);
          final prefixo = rotuloLinha == null ? 0 : rotuloLinha.length + 3;
          final pintor = TextPainter(
            text: TextSpan(style: estilo, children: [
              if (rotuloLinha != null) ...[
                TextSpan(
                    text: rotuloLinha,
                    style: const TextStyle(
                        fontFamily: 'Barlow',
                        fontWeight: FontWeight.w400,
                        color: Color(0xFFEB4768))),
                const TextSpan(text: ' — '),
              ],
              ...spansLinhaComGrifosVacatio(
                  textoLinha,
                  const Color(0xFFEB4768),
                  widget.grifos.where((g) => g.linha == linha).toList()),
            ]),
            textDirection: Directionality.of(context),
            textScaler: MediaQuery.textScalerOf(context),
          )..layout(maxWidth: restricoes.maxWidth);
          final posicao = pintor.getPositionForOffset(detalhes.localPosition);
          var toque = (posicao.offset - prefixo).clamp(0, plano.length);
          if (toque == plano.length && toque > 0) toque--;
          if (plano.isEmpty) return;
          var inicio = toque;
          var fim = toque;
          bool palavra(String c) => RegExp(r'[A-Za-zÀ-ÿ0-9§]').hasMatch(c);
          if (!palavra(plano[toque])) {
            // Toque no espaco ou pontuacao: procura a palavra vizinha.
            var achou = false;
            for (var d = 1; d <= 2 && !achou; d++) {
              if (toque + d < plano.length && palavra(plano[toque + d])) {
                toque += d;
                achou = true;
              } else if (toque - d >= 0 && palavra(plano[toque - d])) {
                toque -= d;
                achou = true;
              }
            }
            if (!achou) return;
            inicio = fim = toque;
          }
          while (inicio > 0 && palavra(plano[inicio - 1])) {
            inicio--;
          }
          while (fim < plano.length && palavra(plano[fim])) {
            fim++;
          }
          if (fim <= inicio) return;
          // Toque simples direto no grifo, sem espera por segundo
          // toque e sem cartao flutuante explicativo.
          widget.aoTocarPalavra?.call(
              linha, inicio, fim, plano.substring(inicio, fim));
        },
        child: filho,
      );
    });
  }
}

/// Icones do rodape do artigo no desenho Lucide do real, traco 2
/// em grade 24: LayoutGrid, Target, Volume2, StickyNote e Feather.
class IconeLucideArtigoVacatio extends StatelessWidget {
  const IconeLucideArtigoVacatio(this.nome,
      {super.key, this.tamanho = 28, this.cor = Colors.white});
  final String nome;
  final double tamanho;
  final Color cor;
  @override
  Widget build(BuildContext context) => SizedBox(
      width: tamanho,
      height: tamanho,
      child: CustomPaint(painter: _PintorLucideArtigo(nome, cor)));
}

class _PintorLucideArtigo extends CustomPainter {
  _PintorLucideArtigo(this.nome, this.cor);
  final String nome;
  final Color cor;
  @override
  void paint(Canvas canvas, Size size) {
    final e = size.width / 24;
    canvas.scale(e, e);
    final tinta = Paint()
      ..color = cor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    void ret(double x, double y, double w, double h) => canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, h),
            const Radius.circular(1)),
        tinta);
    switch (nome) {
      case 'grade':
        ret(3, 3, 7, 7);
        ret(14, 3, 7, 7);
        ret(14, 14, 7, 7);
        ret(3, 14, 7, 7);
      case 'alvo':
        for (final r in [10.0, 6.0, 2.0]) {
          canvas.drawCircle(const Offset(12, 12), r, tinta);
        }
      case 'volume':
        canvas.drawPath(
            Path()
              ..moveTo(11, 5)
              ..lineTo(6, 9)
              ..lineTo(2, 9)
              ..lineTo(2, 15)
              ..lineTo(6, 15)
              ..lineTo(11, 19)
              ..close(),
            tinta);
        canvas.drawArc(const Rect.fromLTWH(11, 9, 6, 6), -1.1, 2.2, false,
            tinta);
        canvas.drawArc(
            const Rect.fromLTWH(11, 5, 11, 14), -1.1, 2.2, false, tinta);
      case 'nota':
        canvas.drawPath(
            Path()
              ..moveTo(16, 3)
              ..lineTo(5, 3)
              ..quadraticBezierTo(3, 3, 3, 5)
              ..lineTo(3, 19)
              ..quadraticBezierTo(3, 21, 5, 21)
              ..lineTo(19, 21)
              ..lineTo(21, 19)
              ..lineTo(21, 8)
              ..close()
              ..moveTo(15, 3)
              ..lineTo(15, 8)
              ..lineTo(21, 8),
            tinta);
      case 'pena':
        canvas.drawPath(
            Path()
              ..moveTo(20.24, 12.24)
              ..arcToPoint(const Offset(11.75, 3.75),
                  radius: const Radius.circular(6), clockwise: false)
              ..lineTo(5, 10.5)
              ..lineTo(5, 19)
              ..lineTo(13.5, 19)
              ..close()
              ..moveTo(16, 8)
              ..lineTo(2, 22)
              ..moveTo(17.5, 15)
              ..lineTo(9, 15),
            tinta);
    }
  }

  @override
  bool shouldRepaint(_PintorLucideArtigo old) =>
      old.nome != nome || old.cor != cor;
}
