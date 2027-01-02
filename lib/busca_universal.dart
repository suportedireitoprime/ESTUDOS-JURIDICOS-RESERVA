import 'busca_buraco_negro.dart' show BuracoNegroBuscaVacatio;
import 'motion_navegacao_estudos.dart';
import 'velocidade_percebida_estudos.dart';
import 'tela_lei_aberta.dart' show TelaLeiAberta;
import 'dart:async';

import 'package:estudos_juridicos_flutter/rotas_deferred.dart'
    show catalogoAudioaulasBuscaDeferred;
import 'package:estudos_juridicos_flutter/design_vacatio.dart';
import 'package:estudos_juridicos_flutter/main.dart';
import 'package:estudos_juridicos_flutter/player_audio.dart';
import 'package:estudos_juridicos_flutter/registro_erros.dart';
import 'package:estudos_juridicos_flutter/resumos_catalogo_prime.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'conteudo_remoto.dart'
    show slugBancoLeiEstudos;

enum CategoriaBuscaUniversal {
  tudo,
  videoaulas,
  resumos,
  flashcards,
  questoes,
  licoes,
  leis,
  artigos,
  sumulas,
  audioaulas,
  mapas,
  biblioteca,
  dicionario,
  blog,
  filmes,
  tutoriais,
}

const rotulosCategoriaBuscaUniversal = <CategoriaBuscaUniversal, String>{
  CategoriaBuscaUniversal.tudo: 'Tudo',
  CategoriaBuscaUniversal.videoaulas: 'Videoaulas',
  CategoriaBuscaUniversal.resumos: 'Resumos',
  CategoriaBuscaUniversal.flashcards: 'Flashcards',
  CategoriaBuscaUniversal.questoes: 'Questões',
  CategoriaBuscaUniversal.licoes: 'Lições',
  CategoriaBuscaUniversal.leis: 'Leis',
  CategoriaBuscaUniversal.artigos: 'Artigos',
  CategoriaBuscaUniversal.sumulas: 'Súmulas',
  CategoriaBuscaUniversal.audioaulas: 'Audioaulas',
  CategoriaBuscaUniversal.mapas: 'Mapas Mentais',
  CategoriaBuscaUniversal.biblioteca: 'Biblioteca',
  CategoriaBuscaUniversal.dicionario: 'Dicionário',
  CategoriaBuscaUniversal.blog: 'Blog',
  CategoriaBuscaUniversal.filmes: 'Filmes',
  CategoriaBuscaUniversal.tutoriais: 'Tutoriais',
};

CategoriaBuscaUniversal? categoriaBuscaUniversalPorNome(String nome) {
  for (final categoria in CategoriaBuscaUniversal.values) {
    if (categoria.name == nome) return categoria;
  }
  return null;
}

/// Indice local da busca do Inicio, ordem de Mason em 2026-12-20:
/// cada item tem slug por tipo, tipo, onde esta e destino, para a
/// pessoa pesquisar qualquer coisa, ver onde esta e tocar direto
/// para a tela certa, sem esperar rede. Slug nunca e inventado:
/// funcao/id, lei/id-da-lei, artigo/id-da-lei/numero,
/// tema/area/tema, audioaula/id, livro/id, termo/slug.
class ItemIndiceBuscaUniversal {
  const ItemIndiceBuscaUniversal({
    required this.slug,
    required this.tipo,
    required this.titulo,
    required this.subtitulo,
    required this.destino,
    required this.palavrasChave,
  });

  final String slug;
  final String tipo;
  final String titulo;
  final String subtitulo;
  final String destino;
  final String palavrasChave;

  String get alvoNormalizado =>
      normalizarBuscaLei('$titulo $subtitulo $palavrasChave $slug');
}

String slugBuscaUniversal(String texto) => normalizarBuscaLei(texto)
    .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
    .replaceAll(RegExp(r'^-+|-+$'), '');

/// Casa por palavras, sem acento e em qualquer ordem: principios
/// penais acha o tema mesmo se o titulo guardar as palavras
/// separadas. Frase exata nao e exigida.
bool casaBuscaUniversal(String alvo, String consulta) {
  final palavras = normalizarBuscaLei(consulta)
      .split(RegExp(r'\s+'))
      .where((p) => p.isNotEmpty)
      .toList();
  if (palavras.isEmpty) return true;
  final alvoNormalizado = normalizarBuscaLei(alvo);
  return palavras.every(alvoNormalizado.contains);
}

/// Parte sincrona do indice, pronta na abertura da busca: as 51
/// funcoes e as leis do catalogo, sem rede e sem asset. A RPC
/// confirma total e traz leis do banco fora do catalogo local.
List<ItemIndiceBuscaUniversal> indiceFuncoesLeisBuscaUniversal() => [
      for (final f in _funcoesBusca)
        ItemIndiceBuscaUniversal(
          slug: 'funcao/${f.id}',
          tipo: 'Função',
          titulo: f.titulo,
          subtitulo: f.descricao,
          destino: f.destino,
          palavrasChave: f.palavrasChave,
        ),
      for (final lei in catalogoInicial)
        ItemIndiceBuscaUniversal(
          slug: 'lei/${slugBancoLeiEstudos(lei.id, tabela: lei.tabela)}',
          tipo: 'Lei',
          titulo: lei.nome,
          subtitulo: '${lei.sigla} · ${categoriaCatalogoLei(lei)}',
          destino: 'Vade Mecum, ${lei.sigla}',
          palavrasChave: '${lei.sigla} ${lei.descricao} ${lei.tags.join(' ')}',
        ),
    ];

class _FuncaoBusca {
  const _FuncaoBusca({
    required this.id,
    required this.titulo,
    required this.descricao,
    required this.palavrasChave,
    required this.icone,
    required this.cor,
    required this.destino,
    this.rota,
  });

  final String id;
  final String titulo;
  final String descricao;
  final String palavrasChave;
  final IconData icone;
  final Color cor;
  final String destino;
  final String? rota;
  String get slug => 'funcao/$id';
}

const _funcoesBusca = <_FuncaoBusca>[
  _FuncaoBusca(
    id: 'vade-mecum',
    titulo: 'Vade Mecum',
    descricao: 'Constituição, Códigos, Estatutos e Leis',
    palavrasChave: 'leis codigos artigos constituicao cf cp cc cpc cpp clt',
    icone: Icons.balance_rounded,
    cor: Color(0xFF10B981),
    destino: 'Aba Vade Mecum',
  ),
  _FuncaoBusca(
    id: 'biblioteca',
    titulo: 'Biblioteca Jurídica',
    descricao: 'Livros, clássicos, concursos e audiobooks',
    palavrasChave: 'livros pdf biblioteca audiobooks classicos concursos',
    icone: Icons.menu_book_rounded,
    cor: Color(0xFFE61942),
    destino: 'Aba Biblioteca',
  ),
  _FuncaoBusca(
    id: 'resumos',
    titulo: 'Resumos Jurídicos',
    descricao: 'Sínteses diretas por matéria e tópico',
    palavrasChave: 'resumo resumos revisao',
    icone: Icons.article_outlined,
    cor: Color(0xFF0EA5E9),
    destino: 'Resumos Jurídicos',
  ),
  _FuncaoBusca(
    id: 'mapas-mentais',
    titulo: 'Mapas Mentais',
    descricao: 'Esquemas visuais para revisão rápida',
    palavrasChave: 'mapa mapas mentais esquema visual revisao',
    icone: Icons.hub_outlined,
    cor: Color(0xFF8B5CF6),
    destino: 'Mapas Mentais',
  ),
  _FuncaoBusca(
    id: 'audioaulas',
    titulo: 'Audioaulas',
    descricao: 'Matérias e Lei Seca em áudio',
    palavrasChave: 'audio audioaula podcast ouvir materias lei seca',
    icone: Icons.headphones_outlined,
    cor: Color(0xFFF59E0B),
    destino: 'Audioaulas',
  ),
  _FuncaoBusca(
    id: 'videoaulas',
    titulo: 'Videoaulas',
    descricao: 'Aulas em vídeo organizadas por área',
    palavrasChave: 'video videoaula aula curso',
    icone: Icons.play_circle_outline_rounded,
    cor: Color(0xFFEF4444),
    destino: 'Videoaulas',
  ),
  _FuncaoBusca(
    id: 'aulas-interativas',
    titulo: 'Aulas Interativas',
    descricao: 'Trilhas passo a passo com narração',
    palavrasChave: 'aulas interativas trilha curso etapas',
    icone: Icons.school_outlined,
    cor: Color(0xFF6366F1),
    destino: 'Aba Aulas',
  ),
  _FuncaoBusca(
    id: 'praticar',
    titulo: 'Praticar',
    descricao: 'Questões, simulados e flashcards',
    palavrasChave: 'praticar questoes simulados oab concursos treino',
    icone: Icons.quiz_outlined,
    cor: Color(0xFFEC4899),
    destino: 'Praticar',
  ),
  _FuncaoBusca(
    id: 'dicionario',
    titulo: 'Dicionário Jurídico',
    descricao: 'Termos e expressões em latim e português',
    palavrasChave: 'dicionario termo significado latim conceito',
    icone: Icons.spellcheck_rounded,
    cor: Color(0xFF3B82F6),
    destino: 'Dicionário Jurídico',
  ),
  _FuncaoBusca(
    id: 'documentos',
    titulo: 'Documentos Prontos',
    descricao: 'Petições, Contratos e modelos jurídicos',
    palavrasChave:
        'documentos peticao peticoes contrato contratos modelo modelos peca pecas procuracao recurso',
    icone: Icons.folder_open_outlined,
    cor: Color(0xFFF59E0B),
    destino: 'Documentos Prontos',
  ),
  _FuncaoBusca(
    id: 'horus',
    titulo: 'Horus',
    descricao: 'Assistente jurídico inteligente',
    palavrasChave: 'horus ia assistente duvida pergunta',
    icone: Icons.auto_awesome_outlined,
    cor: Color(0xFF14B8A6),
    destino: 'Horus',
  ),
  _FuncaoBusca(
    id: 'chat-juridico',
    titulo: 'Chat Jurídico',
    descricao: 'Tire dúvidas jurídicas em conversa',
    palavrasChave: 'chat conversa ia duvida juridico',
    icone: Icons.chat_bubble_outline_rounded,
    cor: Color(0xFF22C55E),
    destino: 'Chat Jurídico',
  ),
  _FuncaoBusca(
    id: 'noticias',
    titulo: 'Notícias Jurídicas',
    descricao: 'Atualizações dos tribunais e legislação',
    palavrasChave: 'noticias stf stj atualidades',
    icone: Icons.newspaper_outlined,
    cor: Color(0xFFF97316),
    destino: 'Notícias Jurídicas',
  ),
  _FuncaoBusca(
    id: 'boletins',
    titulo: 'Boletins de Leis',
    descricao: 'Leis novas do dia, explicadas',
    palavrasChave:
        'boletim boletins leis novas lei nova diario oficial normas video',
    icone: Icons.balance_outlined,
    cor: Color(0xFFB45309),
    destino: 'Boletins de Leis',
  ),
  _FuncaoBusca(
    id: 'boletins-noticias',
    titulo: 'Boletins de Notícias',
    descricao: 'Manchetes jurídicas do dia',
    palavrasChave:
        'boletim boletins noticias manchetes jornal stf stj video',
    icone: Icons.newspaper_outlined,
    cor: Color(0xFFC2410C),
    destino: 'Boletins de Notícias',
  ),
  _FuncaoBusca(
    id: 'boletins-concursos',
    titulo: 'Boletins de Concursos',
    descricao: 'Editais e vagas de concurso do dia',
    palavrasChave:
        'boletim boletins concursos concurso edital editais vagas video',
    icone: Icons.school_outlined,
    cor: Color(0xFF2563EB),
    destino: 'Boletins de Concursos',
  ),
  _FuncaoBusca(
    id: 'radar-juridico',
    titulo: 'Radar Jurídico',
    descricao: 'Leis novas publicadas no Diário Oficial',
    palavrasChave: 'radar juridico leis novas diario oficial dou resenha decreto lei nova',
    icone: Icons.radar_outlined,
    cor: Color(0xFFFF9100),
    destino: 'Radar Jurídico',
  ),
  _FuncaoBusca(
    id: 'blog',
    titulo: 'Blog',
    descricao: 'Artigos, dicas de estudo e análises',
    palavrasChave: 'blog artigo dicas estudo',
    icone: Icons.rss_feed_rounded,
    cor: Color(0xFFA855F7),
    destino: 'Blog',
  ),
  _FuncaoBusca(
    id: 'offline',
    titulo: 'Offline',
    descricao: 'No menu lateral, conteúdos salvos no aparelho',
    palavrasChave: 'offline downloads salvos sem internet menu lateral',
    icone: Icons.cloud_done_outlined,
    cor: Color(0xFF64748B),
    destino: 'Offline',
  ),
  _FuncaoBusca(
    id: 'locais-juridicos',
    titulo: 'Locais Jurídicos',
    descricao: 'Fóruns, tribunais e órgãos próximos',
    palavrasChave: 'locais forum tribunal mapa endereco',
    icone: Icons.location_on_outlined,
    cor: Color(0xFFFB7185),
    destino: 'Locais Jurídicos',
  ),
  _FuncaoBusca(
    id: 'inicio',
    titulo: 'Início',
    descricao: 'Painel principal do aplicativo',
    palavrasChave: 'inicio painel principal home',
    icone: Icons.home_outlined,
    cor: Color(0xFFE61942),
    destino: 'Início',
    rota: '/',
  ),
  _FuncaoBusca(
    id: 'questoes',
    titulo: 'Questões',
    descricao: 'Questões por segmento, área, matéria e assunto',
    palavrasChave: 'questoes exercicios concurso oab filtro assunto',
    icone: Icons.quiz_outlined,
    cor: Color(0xFFEF4444),
    destino: 'Questões',
    rota: '/estudos/questoes',
  ),
  _FuncaoBusca(
    id: 'flashcards',
    titulo: 'Flashcards',
    descricao: 'Cards de revisão por matéria e assunto',
    palavrasChave: 'flashcards cards revisao memoria assunto',
    icone: Icons.style_outlined,
    cor: Color(0xFF3B82F6),
    destino: 'Flashcards',
    rota: '/estudos/flashcards',
  ),
  _FuncaoBusca(
    id: 'simulados',
    titulo: 'Simulados',
    descricao: 'Provas reais no tempo da prova',
    palavrasChave: 'simulados provas exame oab concurso tempo',
    icone: Icons.timer_outlined,
    cor: Color(0xFF8B5CF6),
    destino: 'Simulados',
    rota: '/estudos/simulado',
  ),
  _FuncaoBusca(
    id: 'licoes',
    titulo: 'Lições',
    descricao: 'Trilhas de artigos e capítulos',
    palavrasChave: 'licoes trilha artigos capitulos',
    icone: Icons.route_outlined,
    cor: Color(0xFF22C55E),
    destino: 'Lições',
    rota: '/estudos/licoes',
  ),
  _FuncaoBusca(
    id: 'professor',
    titulo: 'Professor',
    descricao: 'Professor jurídico por voz em tempo real',
    palavrasChave: 'professor voz aula duvida explicar',
    icone: Icons.record_voice_over_outlined,
    cor: Color(0xFFE61942),
    destino: 'Professor',
    rota: '/me-explique',
  ),
  _FuncaoBusca(
    id: 'pilulas',
    titulo: 'Pílulas em áudio',
    descricao: 'Um artigo por vez em áudio curto',
    palavrasChave: 'pilulas audio artigo curto ouvir',
    icone: Icons.graphic_eq_rounded,
    cor: Color(0xFFF59E0B),
    destino: 'Pílulas',
    rota: '/pilulas',
  ),
  _FuncaoBusca(
    id: 'lei-seca',
    titulo: 'Lei Seca em áudio',
    descricao: 'Artigos narrados na ordem da lei',
    palavrasChave: 'lei seca audio artigos narrados ouvir',
    icone: Icons.headphones_outlined,
    cor: Color(0xFF10B981),
    destino: 'Lei Seca',
    rota: '/lei-seca-audio',
  ),
  _FuncaoBusca(
    id: 'sumulas',
    titulo: 'Súmulas em áudio',
    descricao: 'Súmulas e vinculantes narradas',
    palavrasChave: 'sumulas vinculantes audio stf stj tst',
    icone: Icons.gavel_outlined,
    cor: Color(0xFF6366F1),
    destino: 'Súmulas',
    rota: '/sumulas-audio',
  ),
  _FuncaoBusca(
    id: 'questoes-comentadas',
    titulo: 'Questões Comentadas em áudio',
    descricao: 'Questões explicadas em áudio',
    palavrasChave: 'questoes comentadas audio gabarito explicacao',
    icone: Icons.record_voice_over_outlined,
    cor: Color(0xFFEC4899),
    destino: 'Questões Comentadas',
    rota: '/questoes-comentadas-audio',
  ),
  _FuncaoBusca(
    id: 'filmes-juridicos',
    titulo: 'Filmes Jurídicos',
    descricao: 'Filmes e séries com temas jurídicos',
    palavrasChave: 'filmes series tematica cinema assistir',
    icone: Icons.movie_outlined,
    cor: Color(0xFFF97316),
    destino: 'Filmes Jurídicos',
    rota: '/filmes-juridicos',
  ),
  _FuncaoBusca(
    id: 'tutoriais',
    titulo: 'Tutoriais',
    descricao: 'Passo a passo das funções do aplicativo',
    palavrasChave: 'tutoriais tutorial ajuda como usar introducao vade',
    icone: Icons.play_lesson_outlined,
    cor: Color(0xFF14B8A6),
    destino: 'Tutoriais',
    rota: '/tutoriais',
  ),
  // Regra 665: Ferramentas fora da busca universal.
  _FuncaoBusca(
    id: 'jurisprudencia',
    titulo: 'Jurisprudência',
    descricao: 'Decisões, teses e pesquisas prontas',
    palavrasChave: 'jurisprudencia decisoes teses stf stj julgados',
    icone: Icons.account_balance_outlined,
    cor: Color(0xFF0EA5E9),
    destino: 'Jurisprudência',
    rota: '/jurisprudencia',
  ),
  _FuncaoBusca(
    id: 'grafo-artigos',
    titulo: 'Grafo de Artigos',
    descricao: 'Ligações entre artigos e temas',
    palavrasChave: 'grafo artigos ligacoes relacoes mapa',
    icone: Icons.hub_outlined,
    cor: Color(0xFF8B5CF6),
    destino: 'Grafo de Artigos',
    rota: '/grafo-artigos',
  ),
  _FuncaoBusca(
    id: 'explicacao-lei',
    titulo: 'Explicação da Lei',
    descricao: 'Lei explicada em linguagem simples',
    palavrasChave: 'explicacao lei simples entender artigo',
    icone: Icons.lightbulb_outline_rounded,
    cor: Color(0xFFF59E0B),
    destino: 'Explicação da Lei',
    rota: '/explicacao-lei',
  ),
  _FuncaoBusca(
    id: 'feed',
    titulo: 'Feed Jurídico',
    descricao: 'Publicações e posts resumidos',
    palavrasChave: 'feed publicacoes posts resumidos',
    icone: Icons.dynamic_feed_outlined,
    cor: Color(0xFF22C55E),
    destino: 'Feed',
    rota: '/feed',
  ),
  _FuncaoBusca(
    id: 'novidades',
    titulo: 'Novidades',
    descricao: 'Novidades do aplicativo e do Direito',
    palavrasChave: 'novidades atualizacoes lancamentos',
    icone: Icons.new_releases_outlined,
    cor: Color(0xFFF97316),
    destino: 'Novidades',
    rota: '/novidades',
  ),
  _FuncaoBusca(
    id: 'anotacoes',
    titulo: 'Anotações',
    descricao: 'Suas anotações de estudo',
    palavrasChave: 'anotacoes notas caderno apontamentos',
    icone: Icons.note_alt_outlined,
    cor: Color(0xFF3B82F6),
    destino: 'Anotações',
    rota: '/anotacoes',
  ),
  _FuncaoBusca(
    id: 'lembretes',
    titulo: 'Lembretes',
    descricao: 'Lembretes e preferências de estudo',
    palavrasChave: 'lembretes avisos estudo rotina',
    icone: Icons.notifications_outlined,
    cor: Color(0xFFF59E0B),
    destino: 'Lembretes',
    rota: '/ajustes/lembretes',
  ),
  _FuncaoBusca(
    id: 'meu-espaco',
    titulo: 'Meu Espaço',
    descricao: 'Favoritos, grifos e itens salvos',
    palavrasChave: 'meu espaco favoritos grifos salvos conta',
    icone: Icons.bookmark_border_rounded,
    cor: Color(0xFFEC4899),
    destino: 'Meu Espaço',
    rota: '/meu-espaco',
  ),
  _FuncaoBusca(
    id: 'perfil',
    titulo: 'Perfil',
    descricao: 'Dados e foto da sua conta',
    palavrasChave: 'perfil conta dados foto usuario',
    icone: Icons.person_outline_rounded,
    cor: Color(0xFF64748B),
    destino: 'Perfil',
    rota: '/perfil',
  ),
  _FuncaoBusca(
    id: 'configuracoes',
    titulo: 'Configurações',
    descricao: 'Preferências do aplicativo',
    palavrasChave: 'configuracoes preferencias ajustes conta',
    icone: Icons.settings_outlined,
    cor: Color(0xFF94A3B8),
    destino: 'Configurações',
    rota: '/configuracoes',
  ),
  _FuncaoBusca(
    id: 'planos',
    titulo: 'Planos e assinatura',
    descricao: 'Premium, preços e assinatura',
    palavrasChave: 'planos premium assinatura preco pagamento',
    icone: Icons.workspace_premium_outlined,
    cor: Color(0xFFF59E0B),
    destino: 'Planos',
    rota: '/planos',
  ),
  _FuncaoBusca(
    id: 'suporte',
    titulo: 'Suporte',
    descricao: 'Chamados e ajuda da equipe',
    palavrasChave: 'suporte ajuda chamado atendimento problema',
    icone: Icons.support_agent_outlined,
    cor: Color(0xFF22C55E),
    destino: 'Suporte',
    rota: '/suporte',
  ),
  _FuncaoBusca(
    id: 'notificacoes',
    titulo: 'Notificações',
    descricao: 'Avisos e notificações da conta',
    palavrasChave: 'notificacoes avisos alertas',
    icone: Icons.notifications_outlined,
    cor: Color(0xFFEF4444),
    destino: 'Notificações',
    rota: '/notificacoes',
  ),
  _FuncaoBusca(
    id: 'favoritos',
    titulo: 'Favoritos',
    descricao: 'Itens favoritados na conta',
    palavrasChave: 'favoritos salvos marcados',
    icone: Icons.favorite_border_rounded,
    cor: Color(0xFFEC4899),
    destino: 'Favoritos',
    rota: '/favoritos',
  ),
  _FuncaoBusca(
    id: 'grifos',
    titulo: 'Grifos',
    descricao: 'Trechos grifados nos artigos',
    palavrasChave: 'grifos marcacoes destaques artigos',
    icone: Icons.highlight_outlined,
    cor: Color(0xFFF59E0B),
    destino: 'Grifos',
    rota: '/pessoal/grifos',
  ),
  _FuncaoBusca(
    id: 'meus-artigos',
    titulo: 'Meus Artigos',
    descricao: 'Artigos salvos na sua conta',
    palavrasChave: 'meus artigos salvos favoritos',
    icone: Icons.article_outlined,
    cor: Color(0xFF10B981),
    destino: 'Meus Artigos',
    rota: '/pessoal/artigos',
  ),
  _FuncaoBusca(
    id: 'minhas-leis',
    titulo: 'Minhas Leis',
    descricao: 'Leis salvas na sua conta',
    palavrasChave: 'minhas leis salvas favoritas',
    icone: Icons.balance_outlined,
    cor: Color(0xFF10B981),
    destino: 'Minhas Leis',
    rota: '/pessoal/leis',
  ),
  _FuncaoBusca(
    id: 'meus-livros',
    titulo: 'Meus Livros',
    descricao: 'Livros salvos na sua conta',
    palavrasChave: 'meus livros salvos biblioteca',
    icone: Icons.menu_book_outlined,
    cor: Color(0xFFE61942),
    destino: 'Meus Livros',
    rota: '/pessoal/livros',
  ),
  _FuncaoBusca(
    id: 'meus-filmes',
    titulo: 'Meus Filmes',
    descricao: 'Filmes salvos na sua conta',
    palavrasChave: 'meus filmes salvos favoritos assistir',
    icone: Icons.movie_outlined,
    cor: Color(0xFFF97316),
    destino: 'Meus Filmes',
    rota: '/pessoal/filmes',
  ),
];

/// Abre a Busca Universal do Início (funções, leis e artigos).
Future<void> abrirBuscaUniversalEstudos(
  BuildContext context, {
  void Function(String idFuncao)? onAbrirFuncao,
}) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Fechar busca universal',
    barrierColor: Colors.black.withValues(alpha: 0.86),
    transitionDuration: const Duration(milliseconds: 220),
    pageBuilder: (context, _, __) => TelaBuscaUniversal(
      onAbrirFuncao: onAbrirFuncao,
    ),
    transitionBuilder: (context, animacao, _, filho) {
      final curva =
          CurvedAnimation(parent: animacao, curve: Curves.easeOutCubic);
      final reduzir = MediaQuery.disableAnimationsOf(context);
      return FadeTransition(
        opacity: curva,
        child: reduzir
            ? filho
            : ScaleTransition(
                scale: Tween<double>(begin: 0.985, end: 1).animate(curva),
                alignment: Alignment.topCenter,
                child: filho,
              ),
      );
    },
  );
}

class _ConteudoBusca {
  _ConteudoBusca({
    required this.slug,
    required this.tipo,
    required this.titulo,
    required this.subtitulo,
    required this.icone,
    required this.cor,
    required this.alvo,
    required this.abrir,
    required this.categoria,
    this.motivo = '',
  });

  final String slug;
  final String tipo;
  final String titulo;
  final String subtitulo;
  final IconData icone;
  final Color cor;
  final String alvo;
  final void Function(BuildContext context) abrir;
  final CategoriaBuscaUniversal categoria;
  final String motivo;

  /// Alvo sem acento guardado uma vez no indice. Antes cada
  /// tecla normalizava titulo, subtitulo e texto de novo.
  late final String alvoNormalizado = normalizarBuscaLei(alvo);
}

class _ResultadoRpcBusca {
  const _ResultadoRpcBusca({
    required this.categoria,
    required this.slug,
    required this.tipo,
    required this.titulo,
    required this.subtitulo,
    required this.destino,
    required this.trecho,
    required this.motivo,
    required this.relevancia,
    required this.leiSlug,
    required this.artigoNumero,
    required this.total,
  });

  factory _ResultadoRpcBusca.deMapa(Map<String, dynamic> mapa) =>
      _ResultadoRpcBusca(
        categoria: '${mapa['categoria'] ?? ''}',
        slug: '${mapa['slug'] ?? ''}',
        tipo: '${mapa['tipo'] ?? ''}',
        titulo: '${mapa['titulo'] ?? ''}',
        subtitulo: '${mapa['subtitulo'] ?? ''}',
        destino: '${mapa['destino'] ?? ''}',
        trecho: '${mapa['trecho'] ?? ''}',
        motivo: '${mapa['motivo'] ?? ''}',
        relevancia: (mapa['relevancia'] as num?)?.toDouble() ?? 0,
        leiSlug: '${mapa['lei_slug'] ?? ''}',
        artigoNumero: '${mapa['artigo_numero'] ?? ''}',
        total: (mapa['total_categoria'] as num?)?.toInt() ?? 0,
      );

  final String categoria;
  final String slug;
  final String tipo;
  final String titulo;
  final String subtitulo;
  final String destino;
  final String trecho;
  final String motivo;
  final double relevancia;
  final String leiSlug;
  final String artigoNumero;
  final int total;
}

/// Artigo achado pela busca no servidor, sem baixar lei nenhuma.
/// A busca do Vade Mecum e a busca geral usavam carregarTodas e
/// baixavam o texto integral de todas as leis para achar artigo,
/// o mesmo erro das Pilulas da regra 673. Agora quem procura e o
/// indice do servidor, busca_universal_estudos, e so a lei do
/// resultado tocado abre.
class ResultadoArtigoBuscaEstudos {
  const ResultadoArtigoBuscaEstudos({
    required this.leiSlug,
    required this.numero,
    required this.titulo,
    required this.trecho,
    required this.total,
  });

  final String leiSlug;

  /// Numero puro do artigo, como vem do banco, por exemplo 121.
  final String numero;

  /// Epigrafe do artigo, sem o numero na frente.
  final String titulo;

  /// Trecho do texto citando o termo, sem marcador de destaque.
  final String trecho;
  final int total;
}

final _cacheArtigosBuscaEstudos =
    <String, (DateTime, Future<List<ResultadoArtigoBuscaEstudos>>)>{
};

/// Busca artigos no servidor com cache curto de 5 minutos e teto
/// de 80 termos guardados. Erro sobe para quem chamou decidir a
/// reserva local, sem ficar preso no cache.
Future<List<ResultadoArtigoBuscaEstudos>> buscarArtigosBuscaEstudos(
  String termo, {
  int limite = 80,
}) {
  final chave = '${normalizarBuscaLei(termo)}|$limite';
  final agora = DateTime.now();
  final guardado = _cacheArtigosBuscaEstudos.remove(chave);
  if (guardado != null &&
      agora.difference(guardado.$1) < const Duration(minutes: 5)) {
    _cacheArtigosBuscaEstudos[chave] = guardado;
    return guardado.$2;
  }
  final futuro = () async {
    // Timeout honesto, regra 693: 7s no cliente, antes dos 8s do
    // papel autenticado no servidor, erro sobe e a tela mostra.
    final bruto = await Supabase.instance.client
        .rpc('busca_universal_estudos', params: {
          'p_termo': termo,
          'p_categoria': 'artigos',
          'p_limite': limite,
          'p_deslocamento': 0,
        })
        .timeout(const Duration(seconds: 7));
    return [
      for (final linha in bruto as List)
        () {
          final item = _ResultadoRpcBusca.deMapa(
              Map<String, dynamic>.from(linha as Map));
          var titulo = item.titulo.trim();
          if (titulo.startsWith(item.artigoNumero)) {
            titulo = titulo.substring(item.artigoNumero.length).trim();
          }
          return ResultadoArtigoBuscaEstudos(
            leiSlug: item.leiSlug,
            numero: item.artigoNumero,
            titulo: titulo,
            trecho: item.trecho.replaceAll('<<', '').replaceAll('>>', ''),
            total: item.total,
          );
        }(),
    ];
  }();
  _cacheArtigosBuscaEstudos[chave] = (agora, futuro);
  while (_cacheArtigosBuscaEstudos.length > 80) {
    _cacheArtigosBuscaEstudos.remove(_cacheArtigosBuscaEstudos.keys.first);
  }
  unawaited(futuro.then<void>((_) {}, onError: (Object _, StackTrace __) {
    _cacheArtigosBuscaEstudos.remove(chave);
  }));
  return futuro;
}

/// Estado inicial limpo da busca universal, ordem de Wesley em
/// 2026-12-23: abrir sem menu de alternancia, sem lista de leis
/// nem de funcoes. Menu e resultados so depois de pesquisar.
class _EstadoInicialBusca extends StatelessWidget {
  const _EstadoInicialBusca();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      key: const Key('busca-universal-inicial'),
      padding: const EdgeInsets.fromLTRB(32, 48, 32, 32),
      child: Column(
        children: [
          Icon(Icons.travel_explore_rounded,
              size: 40,
              color: const Color(0xFFFFC98A).withValues(alpha: 0.85)),
          const SizedBox(height: 16),
          const Text(
            'Digite para pesquisar',
            textAlign: TextAlign.center,
            style: TextStyle(
                color: Colors.white,
                fontSize: 17,
                fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Text(
            'Videoaulas, resumos, leis, artigos e temas aparecem '
            'depois que você pesquisar.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.58),
              fontSize: 13.5,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

class TelaBuscaUniversal extends StatefulWidget {
  const TelaBuscaUniversal({super.key, this.onAbrirFuncao});
  final void Function(String idFuncao)? onAbrirFuncao;

  @override
  State<TelaBuscaUniversal> createState() => _TelaBuscaUniversalState();
}

class _TelaBuscaUniversalState extends State<TelaBuscaUniversal> {
  static const _tamanhoPagina = 24;
  // Regra 705: teto de achados locais guardados por categoria,
  // igual ao limite inicial de exibicao da categoria aberta.
  static const _tetoLocaisPorCategoria = 60;
  static const _ordemCategorias = <CategoriaBuscaUniversal>[
    CategoriaBuscaUniversal.videoaulas,
    CategoriaBuscaUniversal.resumos,
    CategoriaBuscaUniversal.flashcards,
    CategoriaBuscaUniversal.questoes,
    CategoriaBuscaUniversal.licoes,
    CategoriaBuscaUniversal.leis,
    CategoriaBuscaUniversal.artigos,
    CategoriaBuscaUniversal.sumulas,
    CategoriaBuscaUniversal.audioaulas,
    CategoriaBuscaUniversal.mapas,
    CategoriaBuscaUniversal.biblioteca,
    CategoriaBuscaUniversal.dicionario,
    CategoriaBuscaUniversal.blog,
    CategoriaBuscaUniversal.filmes,
    CategoriaBuscaUniversal.tutoriais,
  ];

  final _controle = TextEditingController();
  Timer? _debounce;
  String _busca = '';
  CategoriaBuscaUniversal _categoria = CategoriaBuscaUniversal.tudo;
  Map<CategoriaBuscaUniversal, List<_ResultadoRpcBusca>> _rpc = {};
  Map<CategoriaBuscaUniversal, int> _totaisRpc = {};
  List<_ConteudoBusca> _locais = const [];
  bool _buscandoRpc = false;
  bool _buscandoLocais = false;
  bool _carregandoMais = false;
  bool _erroRpc = false;
  int _token = 0;
  int _deslocamentoTudo = 0;
  // Teto de exibicao por categoria: sem ele, categoria aberta
  // montava ate 10000 filhos de uma vez na lista. Mostrar mais
  // libera de 60 em 60, sem pedir nada novo ao servidor.
  int _limiteExibicaoCategoria = 60;

  bool get _pesquisando => _busca.trim().isNotEmpty;
  bool get _buscando => _buscandoRpc || _buscandoLocais || _carregandoMais;

  // Cache da busca com prazo de 5 minutos e teto de 80 paginas:
  // antes cada termo digitado ficava guardado a sessao inteira e
  // resultado velho nunca revalidava.
  static final _cacheRpc =
      <String, (DateTime, Future<List<_ResultadoRpcBusca>>)>{
  };
  static Future<List<_ConteudoBusca>>? _indiceResumos;
  static Future<List<_ConteudoBusca>>? _indiceAudioaulas;

  @override
  void dispose() {
    _debounce?.cancel();
    _controle.dispose();
    super.dispose();
  }

  /// Funcao so aparece pelo nome exato, dentro da categoria real
  /// dela. Nada de lista generica de Funcoes para tema de estudo:
  /// principios nao traz Resumos nem Videoaulas como funcao.
  String? _buscaFuncoesExatasCache;
  List<_FuncaoBusca> _funcoesExatasCache = const [];
  List<_FuncaoBusca> get _funcoesExatas {
    if (!_pesquisando) return const [];
    if (_buscaFuncoesExatasCache == _busca) return _funcoesExatasCache;
    final termo = normalizarBuscaLei(_busca);
    final lista = _funcoesBusca.where((f) {
      return termo == normalizarBuscaLei(f.titulo) ||
          termo == normalizarBuscaLei(f.id.replaceAll('-', ' ')) ||
          termo == f.id;
    }).toList();
    _buscaFuncoesExatasCache = _busca;
    _funcoesExatasCache = lista;
    return lista;
  }

  CategoriaBuscaUniversal _categoriaDaFuncao(_FuncaoBusca f) =>
      switch (f.id) {
        'videoaulas' => CategoriaBuscaUniversal.videoaulas,
        'resumos' => CategoriaBuscaUniversal.resumos,
        'flashcards' => CategoriaBuscaUniversal.flashcards,
        'questoes' => CategoriaBuscaUniversal.questoes,
        'licoes' => CategoriaBuscaUniversal.licoes,
        'vade-mecum' => CategoriaBuscaUniversal.leis,
        'sumulas' => CategoriaBuscaUniversal.sumulas,
        'audioaulas' => CategoriaBuscaUniversal.audioaulas,
        'mapas-mentais' => CategoriaBuscaUniversal.mapas,
        'biblioteca' => CategoriaBuscaUniversal.biblioteca,
        'dicionario' => CategoriaBuscaUniversal.dicionario,
        'blog' => CategoriaBuscaUniversal.blog,
        'filmes-juridicos' => CategoriaBuscaUniversal.filmes,
        _ => CategoriaBuscaUniversal.tutoriais,
      };

  Lei _leiDeResultado(_ResultadoRpcBusca item) {
    for (final lei in catalogoInicial) {
      if (slugBancoLeiEstudos(lei.id, tabela: lei.tabela) == item.leiSlug) {
        return lei;
      }
    }
    final partes = item.subtitulo.split(' · ');
    return Lei(
      id: item.leiSlug,
      nome: item.titulo,
      sigla: partes.isEmpty ? item.leiSlug.toUpperCase() : partes.first,
      descricao: item.trecho,
      tipo: partes.length > 1 ? partes.last : 'lei',
      tabela: item.leiSlug,
      artigos: const [],
    );
  }

  /// Totais das 15 categorias em uma passagem so: servidor,
  /// locais e funcoes exatas somados sem varrer a lista de
  /// locais nem recalcular funcoes por categoria no build.
  Map<CategoriaBuscaUniversal, int> _totaisCategorias() {
    final totais = <CategoriaBuscaUniversal, int>{
      for (final categoria in _ordemCategorias)
        categoria: _totaisRpc[categoria] ?? 0,
    };
    for (final item in _locais) {
      totais[item.categoria] = (totais[item.categoria] ?? 0) + 1;
    }
    for (final funcao in _funcoesExatas) {
      final categoria = _categoriaDaFuncao(funcao);
      totais[categoria] = (totais[categoria] ?? 0) + 1;
    }
    return totais;
  }

  bool get _temMais {
    if (_categoria == CategoriaBuscaUniversal.tudo) {
      return _totaisRpc.entries.any(
          (e) => (_rpc[e.key]?.length ?? 0) < e.value);
    }
    final total = _totaisRpc[_categoria];
    return total != null && (_rpc[_categoria]?.length ?? 0) < total;
  }

  void _resetarResultados() {
    _rpc = {};
    _totaisRpc = {};
    _locais = const [];
    _buscandoRpc = false;
    _buscandoLocais = false;
    _carregandoMais = false;
    _erroRpc = false;
    _deslocamentoTudo = 0;
    _limiteExibicaoCategoria = 60;
  }

  void _trocarCategoria(CategoriaBuscaUniversal categoria) {
    if (_categoria == categoria) return;
    setState(() {
      _categoria = categoria;
      _limiteExibicaoCategoria = 60;
    });
  }

  void _aoMudarTexto(String valor) {
    _debounce?.cancel();
    _token++;
    final termo = normalizarBuscaLei(valor);
    if (valor.trim().isEmpty) {
      setState(() {
        _busca = valor;
        _categoria = CategoriaBuscaUniversal.tudo;
        _resetarResultados();
      });
      return;
    }
    setState(() {
      _busca = valor;
      _categoria = CategoriaBuscaUniversal.tudo;
      _resetarResultados();
      if (termo.length >= 3) {
        _buscandoRpc = true;
        _buscandoLocais = true;
      }
    });
    if (termo.length >= 3) {
      _debounce = Timer(const Duration(milliseconds: 300), _buscar);
    }
  }

  Future<List<_ResultadoRpcBusca>> _paginaRpc(
    String categoria,
    String termo,
    int deslocamento,
  ) {
    final chave = '$categoria|${normalizarBuscaLei(termo)}|$deslocamento';
    final guardada = _cacheRpc.remove(chave);
    if (guardada != null &&
        DateTime.now().difference(guardada.$1) <
            const Duration(minutes: 5)) {
      _cacheRpc[chave] = guardada;
      return guardada.$2;
    }
    final futuro = () async {
      final bruto = await Supabase.instance.client
          .rpc('busca_universal_estudos', params: {
            'p_termo': termo,
            'p_categoria': categoria,
            'p_limite': _tamanhoPagina,
            'p_deslocamento': deslocamento,
          })
          .timeout(const Duration(seconds: 7));
      return [
        for (final linha in bruto as List)
          _ResultadoRpcBusca.deMapa(
              Map<String, dynamic>.from(linha as Map)),
      ];
    }();
    _cacheRpc[chave] = (DateTime.now(), futuro);
    while (_cacheRpc.length > 80) {
      _cacheRpc.remove(_cacheRpc.keys.first);
    }
    futuro.catchError((Object erro, StackTrace stack) {
      _cacheRpc.remove(chave);
      registrarErroEstudos(erro, stack, 'busca_universal-rpc-$categoria');
      return <_ResultadoRpcBusca>[];
    });
    return futuro;
  }

  void _buscar() {
    final termo = _busca.trim();
    if (normalizarBuscaLei(termo).length < 3) return;
    final token = ++_token;
    unawaited(_buscarRpc('tudo', termo, token));
    unawaited(_buscarLocais(termo, token));
  }

  Future<void> _buscarRpc(
    String categoria,
    String termo,
    int token, {
    int deslocamento = 0,
    bool anexar = false,
  }) async {
    try {
      final pagina = await _paginaRpc(categoria, termo, deslocamento);
      if (!mounted || token != _token) return;
      setState(() {
        for (final item in pagina) {
          final cat = categoriaBuscaUniversalPorNome(item.categoria);
          if (cat == null) continue;
          _totaisRpc[cat] = item.total;
          final atuais = _rpc[cat] ?? const <_ResultadoRpcBusca>[];
          if (!anexar && deslocamento == 0) {
            _rpc[cat] = [
              for (final existente in atuais)
                if (existente.slug == item.slug) existente,
            ];
          }
          final lista = [...(_rpc[cat] ?? const <_ResultadoRpcBusca>[])];
          if (!lista.any((existente) => existente.slug == item.slug)) {
            lista.add(item);
          }
          _rpc[cat] = lista;
        }
        if (!anexar && deslocamento == 0 && pagina.isEmpty) {
          _totaisRpc = {};
          _rpc = {};
        }
        _buscandoRpc = false;
        _erroRpc = false;
      });
    } catch (_) {
      if (!mounted || token != _token) return;
      setState(() {
        _buscandoRpc = false;
        _erroRpc = true;
      });
    }
  }

  Future<void> _mostrarMais() async {
    if (_carregandoMais || !_temMais) return;
    final token = _token;
    final termo = _busca.trim();
    setState(() => _carregandoMais = true);
    if (_categoria == CategoriaBuscaUniversal.tudo) {
      _deslocamentoTudo += _tamanhoPagina;
      await _buscarRpc('tudo', termo, token,
          deslocamento: _deslocamentoTudo, anexar: true);
    } else {
      await _buscarRpc(_categoria.name, termo, token,
          deslocamento: _rpc[_categoria]?.length ?? 0, anexar: true);
    }
    if (mounted && token == _token) {
      setState(() => _carregandoMais = false);
    }
  }

  /// Resumos e audioaulas vivem em catalogo local. So titulo e
  /// tema nomeados entram, descricao generica nao traz resultado.
  Future<void> _buscarLocais(String termo, int token) async {
    final fontes = <Future<List<_ConteudoBusca>>>[
      _indiceResumos ??= _montarResumos(),
      _indiceAudioaulas ??= _montarAudioaulas(),
    ];
    var restantes = fontes.length;
    for (final fonte in fontes) {
      unawaited(() async {
        try {
          final itens = await fonte;
          if (!mounted || token != _token) return;
          final palavras = normalizarBuscaLei(termo)
              .split(RegExp(r'\s+'))
              .where((palavra) => palavra.isNotEmpty)
              .toList();
          final achados = <_ConteudoBusca>[];
          final porCategoria = <CategoriaBuscaUniversal, int>{};
          for (final item in itens) {
            if (!palavras.every(item.alvoNormalizado.contains)) continue;
            final guardados = porCategoria[item.categoria] ?? 0;
            if (guardados >= _tetoLocaisPorCategoria) continue;
            porCategoria[item.categoria] = guardados + 1;
            achados.add(item);
          }
          setState(() {
            final vistos = {for (final item in _locais) item.slug};
            final contagens = <CategoriaBuscaUniversal, int>{};
            for (final item in _locais) {
              contagens[item.categoria] =
                  (contagens[item.categoria] ?? 0) + 1;
            }
            final novos = <_ConteudoBusca>[];
            for (final item in achados) {
              if ((contagens[item.categoria] ?? 0) >=
                  _tetoLocaisPorCategoria) {
                continue;
              }
              if (!vistos.add(item.slug)) continue;
              contagens[item.categoria] =
                  (contagens[item.categoria] ?? 0) + 1;
              novos.add(item);
            }
            _locais = [..._locais, ...novos];
          });
        } catch (erro, stack) {
          // Falha de catalogo local nao fica presa no cache.
          if (identical(fonte, _indiceResumos)) _indiceResumos = null;
          if (identical(fonte, _indiceAudioaulas)) {
            _indiceAudioaulas = null;
          }
          registrarErroEstudos(erro, stack, 'busca_universal-local');
        } finally {
          restantes--;
          if (restantes == 0 && mounted && token == _token) {
            setState(() => _buscandoLocais = false);
          }
        }
      }());
    }
  }

  static Future<List<_ConteudoBusca>> _montarResumos() async {
    final saida = <_ConteudoBusca>[];
    final catalogo = await carregarCatalogoResumosPrime();
    for (final area in catalogo) {
      for (final tema in area.temas) {
        saida.add(_ConteudoBusca(
          slug: 'tema-resumos/${slugBuscaUniversal(area.area)}/'
              '${slugBuscaUniversal(tema.tema)}',
          tipo: 'Tema de Resumos',
          titulo: tema.tema,
          subtitulo: '${area.area} · Resumos',
          icone: Icons.article_outlined,
          cor: const Color(0xFF0EA5E9),
          alvo: '${tema.tema} ${area.area}',
          categoria: CategoriaBuscaUniversal.resumos,
          motivo: 'Cita na materia dos resumos',
          abrir: (context) => Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => TelaResumosJuridicos(
                    contagensLegislacao: contagensCatalogoVade,
                    onAbrirLegislacao: (categoria) =>
                        abrirCategoriaLegislacaoEstudos(context, categoria),
                    onVerTodaLegislacao: () =>
                        abrirCatalogoLegislacaoEstudos(context),
                  ))),
        ));
        for (final sub in tema.subtemas) {
          saida.add(_ConteudoBusca(
            slug: 'tema-resumos/${slugBuscaUniversal(area.area)}/'
                '${slugBuscaUniversal(tema.tema)}/'
                '${slugBuscaUniversal(sub.subtema)}',
            tipo: 'Tema de Resumos',
            titulo: sub.subtema,
            subtitulo: '${area.area} · ${tema.tema}',
            icone: Icons.article_outlined,
            cor: const Color(0xFF0EA5E9),
            alvo: '${sub.subtema} ${tema.tema} ${area.area}',
            categoria: CategoriaBuscaUniversal.resumos,
            motivo: 'Cita no assunto dos resumos',
            abrir: (context) => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => TelaResumosJuridicos(
                      contagensLegislacao: contagensCatalogoVade,
                      onAbrirLegislacao: (categoria) =>
                          abrirCategoriaLegislacaoEstudos(context, categoria),
                      onVerTodaLegislacao: () =>
                          abrirCatalogoLegislacaoEstudos(context),
                    ))),
          ));
        }
      }
    }
    return saida;
  }

  static Future<List<_ConteudoBusca>> _montarAudioaulas() async {
    final aulas = await catalogoAudioaulasBuscaDeferred();
    return [
      for (final aula in aulas)
        _ConteudoBusca(
          slug: 'audioaula/${aula.id}',
          tipo: 'Audioaula',
          titulo: aula.titulo,
          subtitulo:
              '${aula.area}${aula.tema.isEmpty ? '' : ' · ${aula.tema}'}',
          icone: Icons.headphones_outlined,
          cor: const Color(0xFFF59E0B),
          alvo: '${aula.titulo} ${aula.area} ${aula.tema}',
          categoria: CategoriaBuscaUniversal.audioaulas,
          motivo: 'Cita no titulo ou tema da audioaula',
          abrir: (context) => abrirPlayerAudioVacatio(context, aula.faixa),
        ),
    ];
  }

  void _fechar() {
    FocusScope.of(context).unfocus();
    voltarEstudos(context);
  }

  void _abrirFuncao(_FuncaoBusca f) {
    FocusScope.of(context).unfocus();
    final cb = widget.onAbrirFuncao;
    final navegador = Navigator.of(context);
    navegador.pop();
    final rota = f.rota;
    if (rota != null && rota != '/') {
      navegador.pushNamed(rota);
    } else if (rota == null && cb != null) {
      cb(f.id);
    }
  }

  void _abrirLei(Lei lei) {
    FocusScope.of(context).unfocus();
    final nav = Navigator.of(context);
    nav.pop();
    nav.push(MaterialPageRoute(builder: (_) => TelaLeiAberta(lei: lei)));
  }

  Widget build(BuildContext context) {
    final tamanho = MediaQuery.sizeOf(context);
    final desktop = tamanho.width >= 900;
    final teclado = MediaQuery.viewInsetsOf(context).bottom;
    final topo = MediaQuery.paddingOf(context).top;

    final totais = _totaisCategorias();
    final categorias = [
      for (final categoria in _ordemCategorias)
        if ((totais[categoria] ?? 0) > 0) categoria,
    ];
    final categoriasVisiveis = _categoria == CategoriaBuscaUniversal.tudo
        ? categorias
        : [if (categorias.contains(_categoria)) _categoria];
    final temResultadoVisivel = categoriasVisiveis.isNotEmpty;

    // Tela toda, encostada no topo e nas laterais: sem cartao
    // flutuante, sem margem do fundo e sem sugestoes rapidas.
    // No desktop o fundo continua tela toda e o conteudo fica
    // numa coluna central legivel.
    return DecoratedBox(
      key: const Key('busca-universal-tela-toda'),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF141419), Color(0xFF08080B)],
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: Padding(
          padding: EdgeInsets.only(bottom: teclado),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _cabecalhoBuracoNegro(
                desktop: desktop,
                compacto: tamanho.height < 680 || teclado > 0,
                topo: topo,
              ),
              Expanded(
                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: desktop ? 980 : double.infinity,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (!_pesquisando)
                          const Expanded(child: _EstadoInicialBusca())
                        else ...[
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                          child: SizedBox(
                            height: 42,
                            child: ListView(
                              key: const Key('busca-universal-abas'),
                              scrollDirection: Axis.horizontal,
                              children: [
                                _chip(CategoriaBuscaUniversal.tudo, 'Tudo',
                                    quantidade: categorias.fold<int>(
                                        0,
                                        (soma, categoria) =>
                                            soma + (totais[categoria] ?? 0)),
                                    carregando: _buscando),
                                for (final categoria in categorias) ...[
                                  const SizedBox(width: 8),
                                  _chip(
                                    categoria,
                                    rotulosCategoriaBuscaUniversal[categoria]!,
                                    quantidade: totais[categoria] ?? 0,
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                        if (_buscando)
                          Padding(
                            padding:
                                const EdgeInsets.fromLTRB(16, 8, 16, 4),
                            // Regra 660: etapas com contagem no
                            // lugar da barrinha sem prazo.
                            child: ProgressoEtapasEstudos(
                              etapas: const [
                                'Procurando no aplicativo',
                                'Procurando no servidor',
                                'Organizando por categoria',
                              ],
                              etapaAtual:
                                  !_buscandoLocais && _buscandoRpc
                                      ? 1
                                      : 0,
                              detalhe:
                                  '${categorias.fold<int>(0, (soma, c) => soma + (totais[c] ?? 0))} resultados já achados.',
                              prazoTexto:
                                  'Costuma levar poucos segundos.',
                            ),
                          ),
                        Expanded(
                          child: ListView(
                            cacheExtent: 240,
                            padding:
                                const EdgeInsets.fromLTRB(16, 10, 16, 22),
                            children: [
                              if (_buscando && !temResultadoVisivel) ...[
                                const EsqueletoListaEstudos(linhas: 4),
                                const SizedBox(height: 14),
                              ],
                              for (final categoria in categoriasVisiveis) ...[
                                _tituloSecao(
                                  rotulosCategoriaBuscaUniversal[categoria]!
                                      .toUpperCase(),
                                  quantidade: totais[categoria] ?? 0,
                                ),
                                ..._itensCategoria(categoria),
                                if (_categoria !=
                                        CategoriaBuscaUniversal.tudo &&
                                    (totais[categoria] ?? 0) >
                                        _limiteExibicaoCategoria)
                                  Padding(
                                    padding:
                                        const EdgeInsets.only(bottom: 10),
                                    child: OutlinedButton(
                                      key: const Key(
                                          'busca-universal-mostrar-mais-categoria'),
                                      onPressed: () => setState(() =>
                                          _limiteExibicaoCategoria += 60),
                                      child: Text(
                                          'Mostrar mais nesta categoria (${_limiteExibicaoCategoria} de ${totais[categoria]})'),
                                    ),
                                  ),
                                const SizedBox(height: 14),
                              ],
                              if (_temMais) ...[
                                const SizedBox(height: 12),
                                OutlinedButton(
                                  key: const Key(
                                      'busca-universal-mostrar-mais'),
                                  onPressed:
                                      _carregandoMais ? null : _mostrarMais,
                                  child: Text(_carregandoMais
                                      ? 'Carregando mais...'
                                      : 'Mostrar mais resultados'),
                                ),
                              ],
                              if (_erroRpc &&
                                  !_buscando)
                                Padding(
                                  padding: const EdgeInsets.only(top: 12),
                                  child: OutlinedButton(
                                    key: const Key(
                                        'busca-universal-tentar-de-novo'),
                                    onPressed: _buscar,
                                    child: const Text(
                                        'Não carregou tudo. Tentar de novo'),
                                  ),
                                ),
                              if (!temResultadoVisivel && !_buscando)
                                _estadoVazio(),
                            ],
                          ),
                        ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _cabecalhoBuracoNegro({
    required bool desktop,
    required bool compacto,
    required double topo,
  }) {
    final altura = (compacto ? 146.0 : (desktop ? 190.0 : 176.0)) + topo;
    return SizedBox(
      key: const Key('busca-universal-buraco-negro'),
      height: altura,
      child: Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          Positioned(
            top: -54,
            right: desktop ? -18 : -92,
            width: desktop ? 430 : 360,
            height: altura + 108,
            child: const Opacity(
              opacity: 0.82,
              child: BuracoNegroBuscaVacatio(compacto: true),
            ),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [
                    const Color(0xFF0B0B0F).withValues(alpha: 0.96),
                    const Color(0xFF0B0B0F).withValues(alpha: 0.72),
                    Colors.transparent,
                  ],
                  stops: const [0, 0.52, 1],
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    const Color(0xFF0B0B0F).withValues(alpha: 0.88),
                  ],
                  stops: const [0.42, 1],
                ),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(16, topo + 10, 16, 14),
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: desktop ? 948 : double.infinity,
                ),
                child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    BotaoVoltarEstudos(
                        onPressed: _fechar, tooltip: 'Fechar busca'),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 3),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'BUSCA UNIVERSAL',
                              style: TextStyle(
                                color: const Color(0xFFFFC98A)
                                    .withValues(alpha: 0.92),
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 1.7,
                              ),
                            ),
                            const SizedBox(height: 3),
                            const Text(
                              'Encontre sem perder o rumo',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 21,
                                height: 1.05,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            if (!compacto) ...[
                              const SizedBox(height: 4),
                              Text(
                                'Videoaulas, resumos, leis e artigos num só lugar.',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color:
                                      Colors.white.withValues(alpha: 0.62),
                                  fontSize: 12.5,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const Spacer(),
                TextField(
                  key: const Key('busca-universal-campo'),
                      controller: _controle,
                      textInputAction: TextInputAction.search,
                      style: const TextStyle(
                          color: Colors.white, fontSize: 15),
                      decoration: InputDecoration(
                        hintText: 'Buscar tema, lei, aula ou função...',
                        hintStyle: TextStyle(
                            color: Colors.white.withValues(alpha: 0.52)),
                        filled: true,
                        fillColor:
                            const Color(0xFF101014).withValues(alpha: 0.88),
                        prefixIcon: const Icon(Icons.search_rounded,
                            color: Color(0xFFFFC98A), size: 22),
                        suffixIcon: _busca.isEmpty
                            ? null
                            : IconButton(
                                tooltip: 'Limpar busca',
                                icon: const Icon(Icons.close_rounded,
                                    size: 18),
                                color: Colors.white.withValues(alpha: 0.72),
                                onPressed: () {
                                  _controle.clear();
                                  _aoMudarTexto('');
                                },
                              ),
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 14),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(999),
                          borderSide: BorderSide(
                              color: Colors.white.withValues(alpha: 0.16)),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(999),
                          borderSide: const BorderSide(
                              color: Color(0xFFFF9E44), width: 1.2),
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(999),
                          borderSide: BorderSide.none,
                        ),
                      ),
                  onChanged: _aoMudarTexto,
                ),
              ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }


  Widget _estadoVazio() {
    final inicial = _busca.trim().isEmpty;
    final rotulo = rotulosCategoriaBuscaUniversal[_categoria]!;
    final titulo = inicial
        ? 'Busque no aplicativo'
        : _categoria == CategoriaBuscaUniversal.tudo
            ? 'Nada entrou nesta órbita'
            : 'Nada em $rotulo';
    final texto = inicial
        ? 'Digite um tema, lei, artigo ou aula.'
        : 'Nenhum resultado para "$_busca" em $rotulo. Confira o termo digitado.';
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 42, 24, 24),
      child: Column(
        children: [
          const Stack(alignment: Alignment.center, children: [
            FormaMorfanteMotion(
              forma: FormaGeometricaMotion.flor,
              tamanho: 72,
              cores: [Color(0xFF3A2A12), Color(0xFF6B4A16)],
            ),
            Icon(Icons.travel_explore_rounded,
                size: 38, color: Color(0xFFFFC98A)),
          ]),
          const SizedBox(height: 14),
          Text(
            titulo,
            textAlign: TextAlign.center,
            style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w400),
          ),
          const SizedBox(height: 6),
          Text(
            texto,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.58),
              fontSize: 13.5,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }

  Widget _chip(CategoriaBuscaUniversal cat, String rotulo,
      {int? quantidade, bool carregando = false}) {
    final ativo = _categoria == cat;
    return Semantics(
      button: true,
      selected: ativo,
      label: carregando
          ? '$rotulo, carregando'
          : quantidade == null
              ? rotulo
              : '$rotulo, $quantidade resultados',
      child: Material(
        color: ativo ? corPrincipal : Colors.white.withValues(alpha: 0.035),
        shape: StadiumBorder(
          side: BorderSide(
              color:
                  ativo ? corPrincipal : Colors.white.withValues(alpha: 0.12)),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => _trocarCategoria(cat),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  rotulo,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w400,
                    color: ativo
                        ? Colors.white
                        : Colors.white.withValues(alpha: 0.78),
                  ),
                ),
                if (carregando || quantidade != null) ...[
                  const SizedBox(width: 6),
                  ValoresAnimadosMotion(
                    valores: [(quantidade ?? 0).toDouble()],
                    construir: (context, valores) => Text(
                    carregando ? '…' : '${valores.first.round()}',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w400,
                      color: ativo
                          ? Colors.white.withValues(alpha: 0.82)
                          : const Color(0xFFFFC98A).withValues(alpha: 0.9),
                    ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _tituloSecao(String texto, {int? quantidade, IconData? icone}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 10, top: 2),
        child: Row(
          children: [
            if (icone != null) ...[
              Icon(icone, size: 15, color: const Color(0xFFFFC98A)),
              const SizedBox(width: 7),
            ] else ...[
              Container(
                width: 18,
                height: 2,
                decoration: BoxDecoration(
                  color: corPrincipal,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              const SizedBox(width: 8),
            ],
            Expanded(
              child: Text(
                texto,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.15,
                  color: Colors.white.withValues(alpha: 0.58),
                ),
              ),
            ),
            if (quantidade != null)
              Text(
                '$quantidade',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w400,
                  color: Colors.white.withValues(alpha: 0.42),
                ),
              ),
          ],
        ),
      );


  List<Widget> _itensCategoria(CategoriaBuscaUniversal categoria) {
    final limite = _categoria == CategoriaBuscaUniversal.tudo
        ? 6
        : _limiteExibicaoCategoria;
    final itens = <Widget>[];
    for (final f in _funcoesExatas) {
      if (_categoriaDaFuncao(f) == categoria && itens.length < limite) {
        itens.add(_itemFuncao(f));
      }
    }
    for (final item in _locais) {
      if (itens.length >= limite) break;
      if (item.categoria == categoria) {
        itens.add(_itemConteudo(item));
      }
    }
    for (final item in _rpc[categoria] ?? const <_ResultadoRpcBusca>[]) {
      if (itens.length >= limite) break;
      itens.add(_itemResultado(item));
    }
    return itens;
  }

  /// Destaca o termo digitado e os marcadores << >> do trecho
  /// da RPC, sem acento atrapalhar a comparacao.
  TextSpan _textoDestacado(String texto, TextStyle estilo) {
    final limpo = texto.replaceAll('<<', '\u0001').replaceAll('>>', '\u0002');
    final palavras = normalizarBuscaLei(_busca)
        .split(RegExp(r'\s+'))
        .where((palavra) => palavra.length >= 2)
        .toSet();
    final spans = <TextSpan>[];
    var destaqueMarcador = false;
    for (final parte in limpo.split(RegExp(r'([\u0001\u0002])'))) {
      if (parte == '\u0001') {
        destaqueMarcador = true;
        continue;
      }
      if (parte == '\u0002') {
        destaqueMarcador = false;
        continue;
      }
      if (parte.isEmpty) continue;
      if (destaqueMarcador) {
        spans.add(TextSpan(
          text: parte,
          style: estilo.copyWith(
              color: const Color(0xFFFFC98A), fontWeight: FontWeight.w400),
        ));
        continue;
      }
      final tokens = RegExp(r'\S+|\s+')
          .allMatches(parte)
          .map((m) => m.group(0)!);
      for (final token in tokens) {
        final normalizado = normalizarBuscaLei(token)
            .replaceAll(RegExp(r'[^a-z0-9]'), '');
        final casa = palavras.any((palavra) =>
            normalizado == palavra || normalizado.startsWith(palavra));
        spans.add(TextSpan(
          text: token,
          style: casa
              ? estilo.copyWith(
                  color: const Color(0xFFFFC98A),
                  fontWeight: FontWeight.w400)
              : estilo,
        ));
      }
    }
    return TextSpan(children: spans);
  }

  Widget _linhaResultado({
    required IconData icone,
    required Color cor,
    required String titulo,
    required String subtitulo,
    required VoidCallback onTap,
    String motivo = '',
    String trecho = '',
    Key? chave,
    String? rotuloSemantico,
  }) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Material(
          color: Colors.white.withValues(alpha: 0.038),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(color: Colors.white.withValues(alpha: 0.075)),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            key: chave,
            onTap: onTap,
            child: Semantics(
              button: true,
              label: rotuloSemantico ?? '$titulo. $subtitulo',
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                child: Row(
                  children: [
                    // Ícone solto, sem fundo quadrado atrás, ordem
                    // de Wesley pelo print da busca universal.
                    SizedBox(
                      width: 34,
                      child: Icon(
                        icone,
                        key: const Key('busca-universal-icone-sem-fundo'),
                        color: cor,
                        size: 25,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text.rich(
                              _textoDestacado(
                                  titulo,
                                  const TextStyle(
                                      color: Colors.white,
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w400)),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis),
                          const SizedBox(height: 2),
                          Text.rich(
                              _textoDestacado(
                                  subtitulo,
                                  TextStyle(
                                      color: Colors.white
                                          .withValues(alpha: 0.56),
                                      fontSize: 12)),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis),
                          if (trecho.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text.rich(
                                _textoDestacado(
                                    trecho.replaceAll(RegExp(r'\s+'), ' '),
                                    TextStyle(
                                        color: Colors.white
                                            .withValues(alpha: 0.62),
                                        fontSize: 12,
                                        height: 1.3)),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis),
                          ],
                          if (motivo.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(motivo,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                    color: const Color(0xFFFFC98A)
                                        .withValues(alpha: 0.82),
                                    fontSize: 11)),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Icon(Icons.arrow_forward_rounded,
                        color: Colors.white.withValues(alpha: 0.38), size: 17),
                  ],
                ),
              ),
            ),
          ),
        ),
      );

  Widget _itemFuncao(_FuncaoBusca f) => _linhaResultado(
        icone: f.icone,
        cor: f.cor,
        titulo: f.titulo,
        subtitulo: '${f.descricao} · ${f.destino}',
        motivo: 'Nome exato',
        onTap: () => _abrirFuncao(f),
      );


  Widget _itemResultado(_ResultadoRpcBusca item) {
    if (item.categoria == 'artigos') return _itemArtigo(item);
    if (item.categoria == 'leis') {
      final lei = _leiDeResultado(item);
      return _linhaResultado(
        icone: iconeLeiBusca(lei),
        cor: lei.cor,
        titulo: item.titulo,
        subtitulo: item.subtitulo,
        motivo: item.motivo,
        onTap: () => _abrirLei(lei),
      );
    }
    final (icone, cor) = switch (item.categoria) {
      'videoaulas' => (Icons.play_circle_outline_rounded, const Color(0xFFEF4444)),
      'resumos' => (Icons.article_outlined, const Color(0xFF0EA5E9)),
      'flashcards' => (Icons.style_outlined, const Color(0xFF3B82F6)),
      'questoes' => (Icons.quiz_outlined, const Color(0xFFEF4444)),
      'licoes' => (Icons.route_outlined, const Color(0xFF22C55E)),
      'sumulas' => (Icons.gavel_outlined, const Color(0xFF6366F1)),
      'mapas' => (Icons.hub_outlined, const Color(0xFF8B5CF6)),
      'biblioteca' => (Icons.menu_book_rounded, const Color(0xFFE61942)),
      'dicionario' => (Icons.spellcheck_rounded, const Color(0xFF3B82F6)),
      'blog' => (Icons.rss_feed_rounded, const Color(0xFFA855F7)),
      'filmes' => (Icons.movie_outlined, const Color(0xFFF97316)),
      _ => (Icons.article_outlined, const Color(0xFF0EA5E9)),
    };
    return _linhaResultado(
      chave: Key('busca-conteudo-${item.slug}'),
      icone: icone,
      cor: cor,
      titulo: item.titulo,
      subtitulo: '${item.tipo} · ${item.subtitulo}',
      motivo: item.motivo,
      trecho: item.trecho,
      onTap: () {
        FocusScope.of(context).unfocus();
        final navegador = Navigator.of(context);
        navegador.pop();
        if (item.categoria == 'dicionario') {
          navegador.push(MaterialPageRoute(
              builder: (_) => TelaDicionario(buscaInicial: item.titulo)));
        } else if (item.destino.startsWith('/')) {
          navegador.pushNamed(item.destino);
        }
      },
    );
  }

  Widget _itemArtigo(_ResultadoRpcBusca item) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Material(
          color: Colors.white.withValues(alpha: 0.038),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(color: Colors.white.withValues(alpha: 0.075)),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () {
              final navegador = Navigator.of(context);
              navegador.pop();
              navegador.push(MaterialPageRoute(
                  builder: (_) => TelaLeiAberta(
                        lei: _leiDeResultado(item),
                        artigoInicial: item.artigoNumero,
                      )));
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(
                    width: 34,
                    child: Icon(Icons.gavel_rounded,
                        key: Key('busca-universal-icone-sem-fundo'),
                        color: Color(0xFFFFC98A),
                        size: 23),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          Text('Art. ${item.artigoNumero}',
                              style: const TextStyle(
                                  color: Color(0xFFFFC98A),
                                  fontSize: 12,
                                  fontWeight: FontWeight.w400)),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(item.titulo,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w400)),
                          ),
                        ]),
                        const SizedBox(height: 4),
                        Text.rich(
                            _textoDestacado(
                                (item.trecho.isEmpty
                                        ? item.subtitulo
                                        : item.trecho)
                                    .replaceAll(RegExp(r'\s+'), ' '),
                                TextStyle(
                                    color: Colors.white
                                        .withValues(alpha: 0.62),
                                    fontSize: 12,
                                    height: 1.3)),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis),
                        if (item.motivo.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text('${item.subtitulo} · ${item.motivo}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                  color: const Color(0xFFFFC98A)
                                      .withValues(alpha: 0.82),
                                  fontSize: 11)),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Icon(Icons.arrow_forward_rounded,
                        color: Colors.white.withValues(alpha: 0.38), size: 17),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

  Widget _itemConteudo(_ConteudoBusca item) => _linhaResultado(
        chave: Key('busca-conteudo-${item.slug}'),
        icone: item.icone,
        cor: item.cor,
        titulo: item.titulo,
        subtitulo: '${item.tipo} · ${item.subtitulo}',
        motivo: item.motivo,
        onTap: () {
          FocusScope.of(context).unfocus();
          Navigator.of(context).pop();
          item.abrir(context);
        },
      );
}
