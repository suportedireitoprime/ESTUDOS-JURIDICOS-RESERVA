/// Fonte unica de alias de rota, regra 597, limpa da auditoria
/// de rotas de 2026-12-24. Alias e apelido antigo da mesma tela:
/// ele continua abrindo, mas o caminho que fica na URL, na
/// presenca admin e no catalogo e sempre o canonico, com o
/// parametro que diferencia a aba quando existe. Tela igual com
/// parametro diferente, como normas por slug, boletim por tipo
/// e item da conta por tipo, nao e alias e nao entra aqui.
const aliasRotasEstudos = <String, String>{
  '/legislacao': '/vade-mecum',
  '/legislacao/codigos': '/vade-mecum?categoria=codigos',
  '/legislacao/estatutos': '/vade-mecum?categoria=estatutos',
  '/leis': '/vade-mecum',
  '/noticias': '/feed',
  '/leitura': '/biblioteca?continuar=1',
  '/continuar': '/biblioteca?continuar=1',
  '/bibliotecas': '/biblioteca',
  '/aulas-interativas': '/aulas',
  '/audio-aulas': '/audioaulas',
  '/tutorial': '/tutoriais',
  '/ferramentas/dicionario': '/dicionario',
  '/assistente-horus': '/horus',
  '/ajustes/horus': '/horus?aba=ajustes',
  '/tematica-juridica': '/filmes-juridicos',
  '/filmes': '/filmes-juridicos',
  '/radar-juridico': '/radar-360',
  '/radar-legislativo': '/radar',
  '/planos': '/assinatura',
  '/planos/ativos': '/assinatura',
  '/anotacoes/audio': '/anotacoes?aba=audio',
  '/audio': '/anotacoes?aba=audio',
  '/pessoal/favoritos': '/favoritos',
  '/pessoal/anotacoes': '/anotacoes',
  '/pessoal/tematicas': '/filmes-juridicos?aba=favoritos',
  '/meus-lembretes': '/ajustes/lembretes',
  '/lembretes': '/ajustes/lembretes',
  '/admin-funcoes': '/admin',
  '/search': '/buscar',
  '/chat': '/chat-juridico',
  '/evelyn': '/chat-juridico',
  '/assistente': '/chat-juridico',
  '/questoes': '/estudos/questoes',
  '/flashcards': '/estudos/flashcards',
  '/simulado': '/estudos/simulado',
  '/licoes': '/estudos/licoes',
  '/lugares-perto': '/locais-juridicos',
};

/// Rota Admin de referencia ainda sem painel proprio migrado.
/// Clique nunca cai em aviso morto: abre a tela real mais
/// proxima que ja existe, e a migracao do painel continua
/// nomeada no relatorio da auditoria, etapa por etapa.
const referenciaAdminRotasEstudos = <String, String>{
  '/admin-laboratorio/triagem-cadastro': '/onboarding',
  '/admin-tutorial': '/tutoriais',
  '/admin-push': '/notificacoes',
  '/admin-notificacoes-locais': '/notificacoes',
  '/admin-omniroute': '/admin-google',
  '/admin-legislacao-editar': '/vade-mecum',
  '/admin-lembretes/biblioteca': '/ajustes/lembretes',
  '/admin-jurisprudencia': '/jurisprudencia',
  '/admin-triagem-entrada': '/onboarding',
  '/admin-triagem': '/onboarding',
  '/admin-feedbacks': '/admin-suporte',
  '/admin-radares-leis': '/radar',
  '/admin-boletins': '/boletins',
  '/admin-funcoes-assinantes': '/assinatura',
  '/admin-assinantes': '/admin-clientes',
};

/// Caminho canonico de [caminho], preservando a query original.
/// Parametro do alias entra primeiro e o da URL manda se repetir.
String canonicalizarRotaEstudos(String caminho) {
  final uri = Uri.tryParse(caminho);
  if (uri == null) return caminho;
  var base = uri.path;
  if (base.length > 1 && base.endsWith('/')) {
    base = base.substring(0, base.length - 1);
  }
  final destino = aliasRotasEstudos[base] ?? referenciaAdminRotasEstudos[base];
  if (destino == null) {
    return uri.query.isEmpty ? base : '$base?${uri.query}';
  }
  final destinoUri = Uri.parse(destino);
  final params = <String, String>{
    ...destinoUri.queryParameters,
    ...uri.queryParameters,
  };
  if (params.isEmpty) return destinoUri.path;
  final query = params.entries
      .map((e) =>
          '${Uri.encodeQueryComponent(e.key)}=${Uri.encodeQueryComponent(e.value)}')
      .join('&');
  return '${destinoUri.path}?$query';
}

bool ehAliasRotaEstudos(String rota) => aliasRotasEstudos.containsKey(rota);

bool ehReferenciaAdminRotaEstudos(String rota) =>
    referenciaAdminRotasEstudos.containsKey(rota);
