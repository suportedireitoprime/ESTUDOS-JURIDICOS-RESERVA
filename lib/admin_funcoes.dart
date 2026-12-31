import 'package:material_ui/material_ui.dart';

import 'admin_cadastros.dart' show VisaoGeralAdminEstudos;
import 'google_servicos.dart' hide TelaAdminGoogleEstudos;
import 'rotas_deferred.dart';
import 'rolagem_fluida.dart' show MarcaBarraFlutuanteEstudos;
import 'rotas_canonicas.dart';

import 'tema_estudos.dart' show BotaoVoltarEstudos, alturaCabecalhoFixoEstudos;
import 'main.dart'
    show
        TelaTodasFuncoes,
        corBorda,
        corFundo,
        corMuted,
        corMutedTexto,
        corPrincipal,
        corTexto;

/// Funções Admin igual ao AdminFuncoes real do Vacatio
/// (pages/AdminFuncoes.tsx): mesmas categorias, ordem, cores,
/// descrições e rotas. Cadastro e visão geral já abrem de verdade
/// no Estudos Jurídicos. Tela ainda não migrada avisa isso sem
/// fingir pronta.
class _ItemAdmin {
  const _ItemAdmin(this.rotulo, this.descricao, this.rota);
  final String rotulo;
  final String descricao;
  final String rota;
}

class _CategoriaAdmin {
  const _CategoriaAdmin(
      this.titulo, this.descricao, this.icone, this.cor, this.itens);
  final String titulo;
  final String descricao;
  final IconData icone;
  final Color cor;
  final List<_ItemAdmin> itens;
}

// Regra 578: categoria Configuracoes fora das Funcoes Admin por
// ordem de Wesley. A funcao segue acessivel em Todas as funcoes,
// Configuracoes, rota /configuracoes, sem apagar a tela.
const _categoriasAdmin = <_CategoriaAdmin>[
  _CategoriaAdmin('Clientes',
      'Quem já assinou um plano, contato, renovação e estatísticas',
      Icons.workspace_premium_outlined, Color(0xFFF59E0B), [
    _ItemAdmin('Clientes',
        'Assinantes com nome, e-mail, telefone, plano e renovação',
        '/admin-clientes'),
  ]),
  _CategoriaAdmin('Cadastros',
      'Todas as pessoas cadastradas, gráficos e respostas da triagem',
      Icons.people_outline, Color(0xFFE61942), [
    _ItemAdmin('Cadastros',
        'Todas as pessoas, busca, idade, celular, métricas, banir e excluir',
        '/admin-cadastros'),
  ]),
  _CategoriaAdmin('Horus',
      'Configurações, estatísticas, usuários e funções do Horus',
      Icons.smart_toy_outlined, Color(0xFF25D366), [
    _ItemAdmin('Horus',
        'Mexer nas configurações, ver quem manda mensagem e as funções',
        '/admin-horus'),
  ]),
  _CategoriaAdmin('Google e Firebase',
      'Analytics, Crashlytics, Remote Config, push e atualização',
      Icons.analytics_outlined, Color(0xFF22C55E), [
    _ItemAdmin('Admin Google e Firebase',
        'Estado, testes e funções ligadas ou desligadas', '/admin-google'),
  ]),
  _CategoriaAdmin('Laboratório', 'Prévias em teste, só admin vê',
      Icons.auto_awesome_outlined, Color(0xFFE61942), [
    _ItemAdmin('Triagem de cadastro',
        'Professor e Luna, perguntas e planos, sem cadastrar nada',
        '/admin-laboratorio/triagem-cadastro'),
  ]),
  _CategoriaAdmin('Atlas Jurídico',
      'Globo 3D do artigo com todas as funções ao redor, só admin vê',
      Icons.public_outlined, Color(0xFF38BDF8), [
    _ItemAdmin('Atlas Jurídico',
        'Pesquisar artigo e abrir lei, flashcards, questões, lição e resumo',
        '/admin-atlas-juridico'),
  ]),
  _CategoriaAdmin('Direito Desenhado',
      'Aulas desenhadas na lousa, por área e matéria, só admin vê',
      Icons.draw_outlined, Color(0xFFFACC15), [
    _ItemAdmin('Direito Desenhado',
        'Painel igual às Aulas Interativas, áreas, matérias e aulas',
        '/admin-direito-desenhado'),
  ]),
  _CategoriaAdmin('Tutorial', 'Prévias dos tutoriais do aplicativo, só admin vê',
      Icons.play_circle_outline, Color(0xFFE61942), [
    _ItemAdmin('Tutorial', 'Playlist dos 33 tutoriais e prévia jogável em código',
        '/admin-tutorial'),
  ]),
  _CategoriaAdmin('Animações',
      'Questões do Motor 1829 e definições explicadas em cena, em Flutter',
      Icons.animation_outlined, Color(0xFFE61942), [
    _ItemAdmin('Animações',
        'Duas opções: Questões para responder e Definições de um termo',
        '/admin-animacoes'),
    _ItemAdmin('Animação João',
        'Prévia literal da animação do João, só admin vê',
        '/admin-animacoes-joao'),
  ]),
  _CategoriaAdmin('Rotas',
      'Todas as rotas para conferir uma a uma, desktop e mobile',
      Icons.route_outlined, Color(0xFFE61942), [
    _ItemAdmin('Rotas',
        'Antigas, duplicadas, internas e quebradas, marcar Sai, Fica ou Depois',
        '/admin-rotas'),
  ]),
  _CategoriaAdmin('Notificações (Push & Locais)',
      'Campanhas, agendamento, locais e prévia visual',
      Icons.send_outlined, Color(0xFF8B5CF6), [
    _ItemAdmin('Painel de Push', 'Compor, agendar, campanhas e métricas',
        '/admin-push'),
    _ItemAdmin('Notificações Locais & Prévia',
        'Simples, expandida, botões e barra de progresso',
        '/admin-notificacoes-locais'),
  ]),
  _CategoriaAdmin('OmniRoute Gateway',
      'Configurar roteador LLM unificado local/remoto',
      Icons.dns_outlined, Color(0xFF10B981), [
    _ItemAdmin(
        'OmniRoute Gateway', 'Configurar roteador LLM', '/admin-omniroute'),
  ]),
  _CategoriaAdmin('Legislação Editar',
      'Extrair leis do Planalto, verificar novidades e gerenciar Vade Mecum',
      Icons.menu_book_outlined, Color(0xFF3B82F6), [
    _ItemAdmin('Legislação Editar',
        'Extrair leis e ver atualizações em ordem cronológica',
        '/admin-legislacao-editar'),
  ]),
  _CategoriaAdmin('Lembretes', 'Funções do app que oferecem lembretes ao usuário',
      Icons.notifications_active_outlined, Color(0xFFF59E0B), [
    _ItemAdmin('Biblioteca', 'Lembretes de leitura: métricas, canais e disparos',
        '/admin-lembretes/biblioteca'),
  ]),
  _CategoriaAdmin('Jurisprudência',
      'Mapear leis do Vade Mecum ao Corpus927 (Enfam/STJ)',
      Icons.balance_outlined, Color(0xFF6366F1), [
    _ItemAdmin('Mapeamento de leis',
        'Cadastra o ID Corpus927 de cada lei; acompanha cache de artigos',
        '/admin-jurisprudencia'),
  ]),
  _CategoriaAdmin('Triagem', 'Intro do app e triagem de cadastro',
      Icons.auto_awesome_outlined, Color(0xFFD946EF), [
    _ItemAdmin('Triagem de Entrada',
        'Intro Vade Mecum · Estudos Jurídicos ao abrir o app (MP4 Remotion)',
        '/admin-triagem-entrada'),
    _ItemAdmin('Triagem de Cadastro',
        'Apresentação Remotion no primeiro cadastro do usuário',
        '/admin-triagem'),
  ]),
  _CategoriaAdmin('Suporte', 'Chamados abertos e conversa com usuários',
      Icons.support_agent_outlined, Color(0xFFF97316), [
    _ItemAdmin('Suporte',
        'Chamados abertos, conversa em tempo real, status e respostas',
        '/admin-suporte'),
  ]),
  _CategoriaAdmin('Radares', 'Radar de Leis, cron e histórico',
      Icons.rss_feed_outlined, Color(0xFFEAB308), [
    _ItemAdmin('Radar de Leis (Editar)',
        'Cron 10h e 20h, histórico das raspagens, reenvio de push',
        '/admin-radares-leis'),
    _ItemAdmin('Legislação Editar',
        'Gestão detalhada, Raspagem, Histórico de Atualização',
        '/admin-legislacao-editar'),
  ]),
  _CategoriaAdmin('Boletins Jurídicos', 'Geração diária de boletins em áudio e vídeo',
      Icons.mic_none_outlined, Color(0xFFF97316), [
    _ItemAdmin('Boletins (Admin)', 'Gerar, renderizar MP4 e configurar cron 9h',
        '/admin-boletins'),
    _ItemAdmin('Player de Boletins', 'Visualizar boletins publicados no app',
        '/boletins'),
  ]),
  _CategoriaAdmin('Monetização & Paywall', 'Limites free por função (editável)',
      Icons.workspace_premium_outlined, Color(0xFFF59E0B), [
    _ItemAdmin('Funções Assinantes',
        'Limite de uso free por função (blog, narração, biblioteca, IA…)',
        '/admin-funcoes-assinantes'),
    _ItemAdmin('Assinantes Play', 'Métricas do Google Play + lista de quem assinou',
        '/admin-assinantes'),
  ]),
];

class TelaAdminFuncoesVacatio extends StatelessWidget {
  const TelaAdminFuncoesVacatio({super.key});


  /// Clientes e Cadastros abrem a tela nova direto no toque da
  /// categoria, sem folha intermediária e sem aviso de não migrado.
  /// As demais categorias continuam abrindo a folha de funções.
  void _abrirItemAdmin(BuildContext context, _ItemAdmin item) {
    if (item.rota == '/admin-atlas-juridico') {
      // Regra 581: a rota ja estava registrada no main e no
      // deferred, mas faltava este ramo do clique. Sem ele o
      // Atlas caia no aviso de nao migrado mesmo existindo.
      Navigator.push(
        context,
        MaterialPageRoute(
          settings: const RouteSettings(name: '/admin-atlas-juridico'),
          builder: (_) => const TelaAtlasJuridicoAdminDeferred(),
        ),
      );
      return;
    }
    if (item.rota == '/admin-direito-desenhado') {
      Navigator.push(
        context,
        MaterialPageRoute(
          settings: const RouteSettings(name: '/admin-direito-desenhado'),
          builder: (_) => const TelaDireitoDesenhadoAdminDeferred(),
        ),
      );
      return;
    }
    if (item.rota == '/admin-animacoes') {
      Navigator.push(
        context,
        MaterialPageRoute(
          settings: const RouteSettings(name: '/admin-animacoes'),
          builder: (_) => const TelaAdminAnimacoesMotor1829Deferred(),
        ),
      );
      return;
    }
    if (item.rota == '/admin-animacoes-joao') {
      Navigator.push(
        context,
        MaterialPageRoute(
          settings: const RouteSettings(name: '/admin-animacoes-joao'),
          builder: (_) => const TelaAnimacaoJoaoLiteralDeferred(),
        ),
      );
      return;
    }
    if (item.rota == '/admin-google') {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => const TelaAdminGoogleEstudos(),
        ),
      );
      return;
    }
    if (item.rota == '/admin-clientes') {
      Navigator.push(
        context,
        MaterialPageRoute(
          settings: const RouteSettings(name: '/admin-clientes'),
          builder: (_) => const TelaAdminClientesEstudosDeferred(),
        ),
      );
      return;
    }
    if (item.rota == '/admin-cadastros') {
      Navigator.push(
        context,
        MaterialPageRoute(
          settings: const RouteSettings(name: '/admin-cadastros'),
          builder: (_) => const TelaAdminCadastrosEstudosDeferred(),
        ),
      );
      return;
    }
    if (item.rota == '/admin-suporte') {
      Navigator.push(
        context,
        MaterialPageRoute(
          settings: const RouteSettings(name: '/admin-suporte'),
          builder: (_) => const TelaAdminSuporteEstudosDeferred(),
        ),
      );
      return;
    }
    if (item.rota == '/admin-horus') {
      Navigator.push(
        context,
        MaterialPageRoute(
          settings: const RouteSettings(name: '/admin-horus'),
          builder: (_) => const TelaAdminHorusEstudosDeferred(),
        ),
      );
      return;
    }
    if (item.rota == '/admin-rotas') {
      // A tela de todas as funções já existia e estava órfã,
      // sem rota nenhuma abrindo ela, enquanto Rotas caía no
      // aviso de não migrado. Auditoria de rotas de 2026-12-19
      // ligou as duas pontas.
      Navigator.push(
        context,
        MaterialPageRoute(
          settings: const RouteSettings(name: '/admin-rotas'),
          builder: (_) => const TelaTodasFuncoes(),
        ),
      );
      return;
    }
    // Regra 597: referencia Admin sem painel proprio abre a
    // tela real mais proxima, nunca aviso morto. A migracao do
    // painel segue nomeada no relatorio da auditoria.
    final destino = referenciaAdminRotasEstudos[item.rota];
    if (destino != null) {
      Navigator.of(context).pushNamed(destino);
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '${item.rotulo} ainda não migrou para Estudos Jurídicos. '
          'Rota de referência: ${item.rota}.',
        ),
      ),
    );
  }

  void _abrirCategoria(BuildContext context, _CategoriaAdmin categoria) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: corFundo,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Row(children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                    color: corMuted, borderRadius: BorderRadius.circular(12)),
                child: Icon(categoria.icone, size: 20, color: corPrincipal),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(categoria.titulo,
                          style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w400,
                              color: corTexto)),
                      Text(categoria.descricao,
                          style: const TextStyle(
                              fontSize: 11.5, color: corMutedTexto)),
                    ]),
              ),
            ]),
            const SizedBox(height: 16),
            Container(
              decoration: BoxDecoration(
                color: corMuted.withValues(alpha: .3),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: corBorda.withValues(alpha: .6)),
              ),
              child: Column(children: [
                for (var i = 0; i < categoria.itens.length; i++) ...[
                  ListTile(
                    leading: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                          color: corFundo,
                          borderRadius: BorderRadius.circular(12)),
                      child: Icon(categoria.icone,
                          size: 20, color: corPrincipal),
                    ),
                    title: Text(categoria.itens[i].rotulo,
                        style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w400,
                            color: corTexto)),
                    subtitle: Text(categoria.itens[i].descricao,
                        style: const TextStyle(
                            fontSize: 11, color: corMutedTexto)),
                    trailing: const Icon(Icons.chevron_right,
                        size: 16, color: corMutedTexto),
                    onTap: () {
                      Navigator.pop(sheetContext);
                      _abrirItemAdmin(context, categoria.itens[i]);
                    },
                  ),
                  if (i < categoria.itens.length - 1)
                    Divider(
                        height: 1, color: corBorda.withValues(alpha: .5)),
                ],
              ]),
            ),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: corFundo,
      body: SafeArea(
        bottom: false,
        child: Column(children: [
          // Cabecalho fixo com voltar proprio e sem busca: sem
          // barra flutuante duplicando, regra de Mason.
          const MarcaBarraFlutuanteEstudos.cabecalhoFixo(),
          Container(
            decoration: const BoxDecoration(
              color: corFundo,
              border: Border(bottom: BorderSide(color: corBorda)),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                  minHeight: alturaCabecalhoFixoEstudos),
              child: Row(children: [
                Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: BotaoVoltarEstudos(onPressed: () => Navigator.pop(context)),
                  ),
                ),
                const Text('Funções Admin',
                    style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.4,
                        color: corTexto)),
                const Expanded(child: SizedBox()),
              ]),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const VisaoGeralAdminEstudos(),
                const SizedBox(height: 22),
                const Padding(
                  padding: EdgeInsets.fromLTRB(4, 0, 4, 12),
                  child: Text(
                      'Toque em uma categoria para ver as funções disponíveis.',
                      style: TextStyle(fontSize: 12, color: corMutedTexto)),
                ),
                Container(
                  decoration: BoxDecoration(
                    color: corMuted.withValues(alpha: .3),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: corBorda.withValues(alpha: .6)),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Column(children: [
                      for (var i = 0; i < _categoriasAdmin.length; i++) ...[
                        Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap: () {
                              final categoria = _categoriasAdmin[i];
                              if (categoria.titulo == 'Clientes' ||
                                  categoria.titulo == 'Cadastros' ||
                                  categoria.titulo == 'Horus' ||
                                  categoria.titulo == 'Animações') {
                                _abrirItemAdmin(
                                  context,
                                  categoria.itens.first,
                                );
                                return;
                              }
                              _abrirCategoria(context, categoria);
                            },
                            child: Container(
                              constraints: const BoxConstraints(minHeight: 84),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 20),
                              child: Row(children: [
                                SizedBox(
                                  width: 48,
                                  child: Icon(_categoriasAdmin[i].icone,
                                      size: 24, color: _categoriasAdmin[i].cor),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(_categoriasAdmin[i].titulo,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                                fontSize: 16,
                                                fontWeight: FontWeight.w400,
                                                color: corTexto)),
                                        const SizedBox(height: 2),
                                        Text(
                                            '${_categoriasAdmin[i].descricao} · ${_categoriasAdmin[i].itens.length} ${_categoriasAdmin[i].itens.length == 1 ? 'função' : 'funções'}',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                                fontSize: 12,
                                                color: corMutedTexto)),
                                      ]),
                                ),
                                const Icon(Icons.chevron_right,
                                    size: 20, color: corMutedTexto),
                              ]),
                            ),
                          ),
                        ),
                        if (i < _categoriasAdmin.length - 1)
                          Divider(
                              height: 1,
                              color: corBorda.withValues(alpha: .5)),
                      ],
                    ]),
                  ),
                ),
              ],
            ),
          ),
        ]),
      ),
    );
  }
}
