// Modelos leves de lei e artigo usados na abertura, separados
// do main gigante na leva deferred de 2026-12-23.
import 'package:material_ui/material_ui.dart';

import 'tema_estudos.dart' show corPrincipal;


class Artigo {
  const Artigo(this.numero, this.titulo, this.texto,
      {this.capitulo = '', this.narracaoUrl = ''});
  final String numero;
  final String titulo;
  final String texto;
  final String capitulo;
  final String narracaoUrl;
}

String rotuloArtigoVacatio(String numero) {
  final limpo = numero.replaceAll('Art.', '').trim();
  final m = RegExp(r'^(\d+)(.*)$').firstMatch(limpo);
  if (m == null) return numero;
  final n = int.tryParse(m.group(1)!) ?? 0;
  final resto = m.group(2)!.trim();
  final ordinal = n >= 1 && n <= 9 && !resto.startsWith('º') ? 'º' : '';
  final separador =
      resto.isEmpty || resto.startsWith('º') || resto.startsWith('-')
          ? ''
          : ' ';
  return 'Art. ${m.group(1)}$ordinal$separador$resto';
}

String seloArtigoVacatio(String numero) =>
    rotuloArtigoVacatio(numero).replaceAll('Art.', '').trim();

String textoArtigoLimpoVacatio(String texto) {
  var t = texto.replaceAll(RegExp(r'\s+'), ' ').trim();
  t = t.replaceFirst(
      RegExp(r'^Art(?:igo)?\.?\s*\d+(?:\.\d+)*\s*[º°o]?\s*\.?\s*[-–—]?\s*',
          caseSensitive: false),
      '');
  t = t.replaceAll(
      RegExp(
          r'\s*\((?:Redação dada|Incluíd[oa]|Acrescid[oa]|Revogad[oa]|Alterad[oa]|Vide|Regulamento|Nova redação|Renumerad[oa])[^)]*\)',
          caseSensitive: false),
      '');
  return t.trim();
}

/// Previa de lista: corta antes de limpar. A linha mostra 2
/// linhas e antes a limpeza rodava regex no texto integral do
/// artigo a cada build da lista.
String previaTextoArtigoVacatio(String texto, {int maximo = 280}) {
  final corte = texto.length > maximo * 2 ? texto.substring(0, maximo * 2) : texto;
  final limpo = textoArtigoLimpoVacatio(corte);
  return limpo.length > maximo ? limpo.substring(0, maximo) : limpo;
}

class Lei {
  const Lei(
      {required this.nome,
      required this.descricao,
      required this.artigos,
      this.id = '',
      this.sigla = '',
      this.tipo = 'codigo',
      this.tabela = '',
      this.cor = corPrincipal,
      this.urlPlanalto = '',
      this.tags = const []});
  final String nome;
  final String descricao;
  final List<Artigo> artigos;
  final String id, sigla, tipo, tabela, urlPlanalto;
  final List<String> tags;
  final Color cor;
  String get rota => '/legislacao/${tipo == 'codigo' ? 'codigos' : tipo}/$id';
}
