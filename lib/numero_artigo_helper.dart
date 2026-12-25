/// Extrai o numero real do artigo quando o cabecalho do texto
/// traz letra (ex.: Art. 2-A, Art. 7-B) repetida no campo numero.
/// Funcao pura e leve, sem dependencia de UI, para nao arrastar
/// mapas_mentais_prime.dart para o pacote inicial do Flutter Web.
String numeroArtigoEmbutidoMapaPrime(String numero, String texto) {
  final cabecalho = RegExp(
    r'^Art\.?\s*(\d+)\s*[º°o]?\s*(?:-([A-Za-z]))?\s*\.?\s*(?:-([A-Za-z]))?(?=[\s.:\-]|$)',
  ).firstMatch(texto.trim());
  final letras = [
    cabecalho?.group(2),
    cabecalho?.group(3),
  ].whereType<String>().toList();
  if (cabecalho != null && letras.isNotEmpty) {
    return '${cabecalho.group(1)}-${letras.map((l) => l.toUpperCase()).join('-')}';
  }
  return numero.trim();
}
