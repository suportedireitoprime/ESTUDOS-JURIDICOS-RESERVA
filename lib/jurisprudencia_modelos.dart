// Modelos da jurisprudencia profunda, extraidos de
// jurisprudencia_profunda.dart na Fase 5 da refatoracao, sem
// mudar comportamento. O arquivo original reexporta este, entao
// nenhum import muda.
import 'dart:convert';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

String _txt(Object? v) => v?.toString().trim() ?? '';
int _int(Object? v) => v is num ? v.toInt() : int.tryParse(_txt(v)) ?? 0;

// ---------------------------------------------------------------- modelos

class JurisItemArtigo {
  const JurisItemArtigo({
    required this.id,
    this.titulo = '',
    this.numeroProcesso = '',
    this.conteudo = '',
    this.teses = const [],
    this.tese = '',
    this.ementa = '',
    this.descricao = '',
    this.situacao = '',
    this.dataPublicacao = '',
    this.urlOrigem = '',
  });
  final String id;
  final String titulo;
  final String numeroProcesso;
  final String conteudo;
  final List<String> teses;
  final String tese;
  final String ementa;
  final String descricao;
  final String situacao;
  final String dataPublicacao;
  final String urlOrigem;

  String get teseFinal =>
      tese.isNotEmpty ? tese : (teses.isEmpty ? '' : teses.first);
  String get ementaFinal => ementa.isNotEmpty ? ementa : conteudo;
  String get descricaoFinal =>
      descricao.isNotEmpty ? descricao : (teses.length > 1 ? teses[1] : '');

  factory JurisItemArtigo.deMapa(Map<String, dynamic> m) => JurisItemArtigo(
        id: _txt(m['id']),
        titulo: _txt(m['titulo']),
        numeroProcesso: _txt(m['numero_processo']),
        conteudo: _txt(m['conteudo']),
        teses: [for (final t in (m['teses'] as List? ?? const [])) _txt(t)]
            .where((t) => t.isNotEmpty)
            .toList(),
        tese: _txt(m['tese']),
        ementa: _txt(m['ementa']),
        descricao: _txt(m['descricao']),
        situacao: _txt(m['situacao']),
        dataPublicacao: _txt(m['data_publicacao']),
        urlOrigem: _txt(m['url_origem']),
      );
}

class JurisCategoriaArtigo {
  const JurisCategoriaArtigo({
    required this.codigo,
    required this.label,
    required this.tribunal,
    required this.itens,
  });
  final String codigo;
  final String label;
  final String tribunal;
  final List<JurisItemArtigo> itens;

  factory JurisCategoriaArtigo.deMapa(Map<String, dynamic> m) =>
      JurisCategoriaArtigo(
        codigo: _txt(m['codigo']),
        label: _txt(m['label']),
        tribunal: _txt(m['tribunal']),
        itens: [
          for (final i in (m['itens'] as List? ?? const []))
            if (i is Map) JurisItemArtigo.deMapa(i.cast<String, dynamic>()),
        ],
      );
}

/// Resultado da rota do artigo, igual ao estado de JurisprudenciaArtigo.tsx.
class JurisArtigoResultado {
  const JurisArtigoResultado({
    required this.nomeLei,
    required this.categorias,
    required this.totalItens,
    this.naoIndexada = false,
    this.favoritos = const {},
  });
  final String nomeLei;
  final List<JurisCategoriaArtigo> categorias;
  final int totalItens;

  /// corpus_lei_id -1 no real: lei fora do Corpus927, busca nos portais.
  final bool naoIndexada;
  final Set<String> favoritos;
}

class PesquisaProntaTema {
  const PesquisaProntaTema({
    required this.id,
    required this.tribunal,
    required this.ramo,
    required this.titulo,
    required this.slug,
    required this.queryUrl,
    this.assunto = '',
    this.ordem = 0,
  });
  final String id;
  final String tribunal;
  final String ramo;
  final String assunto;
  final String titulo;
  final String slug;
  final String queryUrl;
  final int ordem;

  factory PesquisaProntaTema.deMapa(Map<String, dynamic> m) =>
      PesquisaProntaTema(
        id: _txt(m['id']),
        tribunal: _txt(m['tribunal']),
        ramo: _txt(m['ramo']),
        assunto: _txt(m['assunto']),
        titulo: _txt(m['titulo']),
        slug: _txt(m['slug']),
        queryUrl: _txt(m['query_url']),
        ordem: _int(m['ordem']),
      );
}

class AcordaoPronto {
  const AcordaoPronto({
    this.id = '',
    this.ordem = 0,
    this.titulo = '',
    this.orgao = '',
    this.relator = '',
    this.dataJulgamento = '',
    this.dataPublicacao = '',
    this.ementa = '',
    this.urlInteiroTeor = '',
    this.observacao = '',
    this.urlPdf = '',
    this.ementaRefinada = '',
    this.observacaoRefinada = '',
  });
  final String id;
  final int ordem;
  final String titulo;
  final String orgao;
  final String relator;
  final String dataJulgamento;
  final String dataPublicacao;
  final String ementa;
  final String urlInteiroTeor;
  final String observacao;
  final String urlPdf;
  final String ementaRefinada;
  final String observacaoRefinada;

  String get pdfFinal => urlPdf.isNotEmpty ? urlPdf : urlInteiroTeor;

  AcordaoPronto comRefino(String ementaRefinada, String observacaoRefinada) =>
      AcordaoPronto(
        id: id,
        ordem: ordem,
        titulo: titulo,
        orgao: orgao,
        relator: relator,
        dataJulgamento: dataJulgamento,
        dataPublicacao: dataPublicacao,
        ementa: ementa,
        urlInteiroTeor: urlInteiroTeor,
        observacao: observacao,
        urlPdf: urlPdf,
        ementaRefinada:
            ementaRefinada.isNotEmpty ? ementaRefinada : this.ementaRefinada,
        observacaoRefinada: observacaoRefinada.isNotEmpty
            ? observacaoRefinada
            : this.observacaoRefinada,
      );

  factory AcordaoPronto.deMapa(Map<String, dynamic> m) => AcordaoPronto(
        id: _txt(m['id']),
        ordem: _int(m['ordem']),
        titulo: _txt(m['titulo']),
        orgao: _txt(m['orgao']),
        relator: _txt(m['relator']),
        dataJulgamento: _txt(m['data_julgamento']),
        dataPublicacao: _txt(m['data_publicacao']),
        ementa: _txt(m['ementa']),
        urlInteiroTeor: _txt(m['url_inteiro_teor']),
        observacao: _txt(m['observacao']),
        urlPdf: _txt(m['url_pdf']),
        ementaRefinada: _txt(m['ementa_refinada']),
        observacaoRefinada: _txt(m['observacao_refinada']),
      );
}

class TeseEdicao {
  const TeseEdicao({
    required this.id,
    required this.tribunal,
    required this.edicao,
    required this.titulo,
    this.ramo = '',
    this.dataPublicacao = '',
    this.totalTeses = 0,
  });
  final String id;
  final String tribunal;
  final int edicao;
  final String titulo;
  final String ramo;
  final String dataPublicacao;
  final int totalTeses;

  factory TeseEdicao.deMapa(Map<String, dynamic> m) => TeseEdicao(
        id: _txt(m['id']),
        tribunal: _txt(m['tribunal']),
        edicao: _int(m['edicao']),
        titulo: _txt(m['titulo']),
        ramo: _txt(m['ramo']),
        dataPublicacao: _txt(m['data_publicacao']),
        totalTeses: _int(m['total_teses']),
      );
}

class TeseItem {
  const TeseItem({
    required this.id,
    required this.edicao,
    required this.numero,
    required this.tese,
    this.julgados = '',
  });
  final String id;
  final int edicao;
  final int numero;
  final String tese;
  final String julgados;

  factory TeseItem.deMapa(Map<String, dynamic> m) => TeseItem(
        id: _txt(m['id']),
        edicao: _int(m['edicao']),
        numero: _int(m['numero']),
        tese: _txt(m['tese']),
        julgados: _txt(m['julgados']),
      );
}

// ------------------------------------------------------- helpers do real

/// prettyLeiName de JurisprudenciaArtigo.tsx.
String nomeLeiBonitoJuris(String raw) {
  if (raw.isEmpty) return '';
  if (!raw.contains('_') && RegExp(r'[a-zàáâãéêíóôõúç]').hasMatch(raw)) {
    return raw;
  }
  final tokens = raw.split('_').where((t) => t.isNotEmpty).toList();
  if (tokens.isEmpty) return raw;
  bool sigla(String t) => RegExp(r'^[A-Z0-9]{2,6}$').hasMatch(t);
  String titulo(String t) => t.toLowerCase().replaceAllMapped(
        RegExp(r'(^|\s|-)([a-zà-ÿ])'),
        (m) => '${m.group(1)}${m.group(2)!.toUpperCase()}',
      );
  const stop = {'de', 'da', 'do', 'das', 'dos', 'e'};
  final words = <String>[];
  for (var i = 0; i < tokens.length; i++) {
    final t = tokens[i];
    if (sigla(t) && i == 0) {
      words.add(t);
    } else if (stop.contains(t.toLowerCase())) {
      words.add(t.toLowerCase());
    } else {
      words.add(titulo(t));
    }
  }
  if (sigla(words.first) && words.length > 1) {
    return '${words.first}, ${words.skip(1).join(' ')}';
  }
  return words.join(' ');
}

/// Numero do artigo sem o prefixo, como o real recebe na rota.
String numeroArtigoJuris(String numero) =>
    Uri.decodeComponent(numero).replaceAll('Art.', '').trim();

/// buildBuscaExterna de JurisprudenciaArtigo.tsx.
String buscaExternaJuris(String base, String nomeLei, String numeroArtigo) {
  final q = '"art. $numeroArtigo" $nomeLei'.trim();
  final enc = Uri.encodeQueryComponent(q);
  switch (base) {
    case 'stf':
      return 'https://jurisprudencia.stf.jus.br/pages/search?base=acordaos&sinonimo=true&plural=true&page=1&pageSize=10&queryString=$enc&sort=_score&sortBy=desc';
    case 'stj':
      return 'https://scon.stj.jus.br/SCON/pesquisar.jsp?b=ACOR&livre=$enc';
    default:
      return 'https://www.jusbrasil.com.br/jurisprudencia/busca?q=$enc';
  }
}

/// agruparPorRamo de pesquisasProntasService.ts.
List<(String, List<PesquisaProntaTema>)> agruparProntasPorRamo(
  List<PesquisaProntaTema> itens,
) {
  final map = <String, List<PesquisaProntaTema>>{};
  for (final it in itens) {
    map.putIfAbsent(it.ramo, () => []).add(it);
  }
  final ramos = map.keys.toList()..sort();
  return [for (final r in ramos) (r, map[r]!)];
}

String semNegritoJuris(String t) =>
    t.replaceAllMapped(RegExp(r'\*\*([^*]+)\*\*'), (m) => m.group(1)!).trim();

/// extractSections de PesquisasProntasTema.tsx: Ementa, Tema e Tese.
Map<String, String> secoesAcordaoJuris(AcordaoPronto? a) {
  final src = (a == null
          ? ''
          : (a.ementaRefinada.isNotEmpty ? a.ementaRefinada : a.ementa))
      .trim();
  final result = {'ementa': '', 'tema': '', 'tese': ''};
  if (src.isEmpty) return result;
  final re = RegExp(
    r'\*\*(Ementa|Tema|Tese)\*\*\s*([\s\S]*?)(?=\n\s*\*\*(?:Ementa|Tema|Tese)\*\*|$)',
    caseSensitive: false,
  );
  var matched = false;
  for (final m in re.allMatches(src)) {
    matched = true;
    result[m.group(1)!.toLowerCase()] = semNegritoJuris(m.group(2)!);
  }
  if (!matched) result['ementa'] = semNegritoJuris(src);
  return result;
}

/// Texto com **negrito** em vermelho, RichText do real.
Widget textoRicoJuris(String text, {double tamanho = 12.5}) {
  final parts = text.split(RegExp(r'(\*\*[^*]+\*\*)'));
  final spans = <TextSpan>[];
  for (final p in parts) {
    if (p.startsWith('**') && p.endsWith('**') && p.length > 4) {
      spans.add(
        TextSpan(
          text: p.substring(2, p.length - 2),
          style: const TextStyle(
            fontWeight: FontWeight.w400,
            color: Color(0xFFEF4444),
          ),
        ),
      );
    } else if (p.isNotEmpty) {
      spans.add(TextSpan(text: p));
    }
  }
  return Text.rich(
    TextSpan(children: spans),
    style: TextStyle(
      fontSize: tamanho,
      height: 1.6,
      color: Colors.white.withValues(alpha: 0.90),
    ),
  );
}

/// PDF simples do item, como gerarJurisprudenciaPDF do real: titulo,
/// tese e ementa em paginas A4, entregue pela folha de compartilhar.
Uint8List pdfJurisprudenciaVacatio({
  required String titulo,
  required List<(String, String)> secoes,
}) {
  String esc(String s) =>
      s.replaceAll('\\', r'\\').replaceAll('(', r'\(').replaceAll(')', r'\)');
  List<String> quebrar(String texto, int largura) {
    final linhas = <String>[];
    for (final paragrafo in texto.split('\n')) {
      var atual = '';
      for (final palavra in paragrafo.split(RegExp(r'\s+'))) {
        if (palavra.isEmpty) continue;
        if (atual.isEmpty) {
          atual = palavra;
        } else if ('$atual $palavra'.length <= largura) {
          atual = '$atual $palavra';
        } else {
          linhas.add(atual);
          atual = palavra;
        }
      }
      linhas.add(atual);
    }
    return linhas;
  }

  final linhas = <(String, int)>[(titulo, 16), ('', 12)];
  for (final (rotulo, corpo) in secoes) {
    if (corpo.trim().isEmpty) continue;
    linhas.add((rotulo.toUpperCase(), 11));
    for (final l in quebrar(corpo.trim(), 92)) {
      linhas.add((l, 11));
    }
    linhas.add(('', 11));
  }
  const porPagina = 46;
  final paginas = <List<(String, int)>>[];
  for (var i = 0; i < linhas.length; i += porPagina) {
    paginas.add(
      linhas.sublist(
        i,
        i + porPagina > linhas.length ? linhas.length : i + porPagina,
      ),
    );
  }
  if (paginas.isEmpty) paginas.add(const []);

  final objetos = <String>[];
  objetos.add('<< /Type /Catalog /Pages 2 0 R >>');
  final kids = [for (var i = 0; i < paginas.length; i++) '${4 + i * 2} 0 R'];
  objetos.add(
    '<< /Type /Pages /Kids [${kids.join(' ')}] /Count ${paginas.length} >>',
  );
  objetos.add(
    '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica /Encoding /WinAnsiEncoding >>',
  );
  for (var i = 0; i < paginas.length; i++) {
    final conteudoId = 5 + i * 2;
    objetos.add(
      '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595 842] /Resources << /Font << /F1 3 0 R >> >> /Contents $conteudoId 0 R >>',
    );
    final sb = StringBuffer('BT /F1 11 Tf 48 794 Td 15 TL\n');
    for (final (linha, tamanho) in paginas[i]) {
      sb.write('/F1 $tamanho Tf (${esc(linha)}) Tj T*\n');
    }
    sb.write('ET');
    final stream = sb.toString();
    objetos.add(
      '<< /Length ${latin1.encode(stream).length} >>\nstream\n$stream\nendstream',
    );
  }
  final out = StringBuffer('%PDF-1.4\n');
  final offsets = <int>[];
  for (var i = 0; i < objetos.length; i++) {
    offsets.add(latin1.encode(out.toString()).length);
    out.write('${i + 1} 0 obj\n${objetos[i]}\nendobj\n');
  }
  final xref = latin1.encode(out.toString()).length;
  out.write('xref\n0 ${objetos.length + 1}\n0000000000 65535 f \n');
  for (final o in offsets) {
    out.write('${o.toString().padLeft(10, '0')} 00000 n \n');
  }
  out.write(
    'trailer\n<< /Size ${objetos.length + 1} /Root 1 0 R >>\nstartxref\n$xref\n%%EOF',
  );
  return Uint8List.fromList(latin1.encode(out.toString()));
}

