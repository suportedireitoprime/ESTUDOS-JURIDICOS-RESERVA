// Parte de questoes_prime_pagina.dart, regra 598: atalhos de
// Historico, Cadernos, Revisao e Desempenho separados da tela
// principal para o teto da auditoria so cair, mesma biblioteca,
// sem mudar comportamento. Nao importar direto, importar
// questoes_prime_pagina.dart.

part of 'questoes_prime_pagina.dart';

extension _AtalhosPaginaQuestoes on _PaginaState {
  void _historicoPagina() => _paginaAtalho(
    'HISTÓRICO',
    'Buscar no histórico',
    'questoes-historico-busca',
    (busca, atualizar) => _historicoPage(busca, atualizar),
  );

  void _cadernosPagina() => _paginaAtalho(
    'CADERNOS',
    'Buscar caderno ou modelo',
    'questoes-cadernos-busca',
    (busca, atualizar) => _cadernosPage(busca, atualizar),
  );

  void _revisaoPagina() => _paginaAtalho(
    'REVISÃO',
    'Buscar área para revisar',
    'questoes-revisao-busca',
    (busca, atualizar) => _revisaoPage(busca, atualizar),
  );

  void _desempenhoPagina() => _paginaAtalho(
    'DESEMPENHO',
    'Buscar área',
    'questoes-desempenho-busca',
    (busca, atualizar) => _desempenhoPage(busca),
  );
}
