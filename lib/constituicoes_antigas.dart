/// Constituicoes historicas anteriores a de 1988.
///
/// Ordem de Mason em 2026-12-20: nelas a folha mostra somente o
/// artigo. Ideia, Entenda, Exemplo, Pegadinhas e as funcoes de
/// estudo nao fazem sentido nesses textos historicos.
const idsConstituicoesAntigas = <String>{
  'cf1824',
  'cf1891',
  'cf1934',
  'cf1937',
  'cf1946',
  'cf1967',
  'cf1969',
};

String _normalizarIdentificadorLei(String valor) =>
    valor.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');

bool ehConstituicaoAntiga({
  String id = '',
  String tabela = '',
  String sigla = '',
}) {
  final identificadores = {
    _normalizarIdentificadorLei(id),
    _normalizarIdentificadorLei(tabela),
    _normalizarIdentificadorLei(sigla),
  }..remove('');
  if (identificadores.intersection(idsConstituicoesAntigas).isNotEmpty) {
    return true;
  }
  const tabelas = {
    'constituicao1824',
    'constituicao1891',
    'constituicao1934',
    'constituicao1937',
    'constituicao1946',
    'constituicao1967',
    'constituicao1969',
  };
  if (identificadores.intersection(tabelas).isNotEmpty) return true;
  // A Constituicao de 1967 com a EC 01/1969 usa esta sigla no catalogo.
  return identificadores.contains('ec0169');
}
