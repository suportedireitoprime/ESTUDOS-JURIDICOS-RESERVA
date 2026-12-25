import 'meu_espaco_modelos.dart';
import 'professor_modelos.dart';
import 'registro_erros.dart';
import 'dart:async';
import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'fase2_conta_local.dart';
import 'inicializacao.dart';
import 'tema_estudos.dart';
import 'biblioteca_modelo.dart';
import 'modelos_lei.dart';
import 'splash.dart';
import 'transicoes_pagina.dart';
import 'rolagem_fluida.dart';
import 'artigo_texto_vacatio.dart';
import 'formula_artefato.dart';
import 'formula_cp1a5.dart';
import 'offline_downloads.dart'
    show ServicoDownloadsOfflineVacatio;
import 'constituicoes_antigas.dart';
import 'artigo_lista_animacao_vacatio.dart';
import 'artigo_micro_animacao.dart';
import 'catalogo_rotas.dart';
import 'rotas_canonicas.dart';
import 'google_servicos.dart' hide TelaGoogleEstudos, TelaAdminGoogleEstudos;
import 'google_leitura.dart' hide TelaLerFotoEstudos;
import 'google_lugares.dart' hide TelaLugaresPertoEstudos;
import 'videoaula_artigo.dart';
import 'busca_buraco_negro.dart';
import 'busca_universal.dart' hide TelaBuscaUniversal;
import 'conteudo_remoto.dart';
import 'deep_links.dart';
import 'compartilhado.dart' hide TelaCompartilhadoVacatio;
import 'explorar.dart';
import 'inicio.dart';
import 'pdf_abertura_progressiva.dart';
import 'player_global.dart';
import 'player_notificacao.dart';
import 'numero_artigo_helper.dart';
import 'conta_servicos.dart';
import 'desktop_promo.dart' hide TelaDesktopPromoVacatio;
import 'desktop_vacatio.dart';
import 'ferramentas_carrossel.dart';
import 'design_vacatio.dart';
import 'login.dart';
import 'onboarding.dart';
import 'player_audio.dart';
import 'notificacoes_central.dart' hide TelaCentralNotificacoes;
import 'r2_compartilhado.dart';
import 'url_estrategia.dart';
import 'rotas_deferred.dart';
import 'filmes_capas.dart';
import 'icones_lei_pilulas.dart';
import 'versao_app.dart';
import 'captura_audio.dart';
import 'voz_vacatio.dart';
import 'main.dart';
import 'rotas_deferred.dart';



class TelaTodasFuncoes extends StatelessWidget {
  const TelaTodasFuncoes({super.key});

  @override
  Widget build(BuildContext context) {
    RotaCatalogoEstudos r(
      IconData icone,
      String nome,
      String rota,
      String grupo, {
      bool oculta = false,
      bool dinamica = false,
      bool seguro = true,
      String? obs,
      Widget Function(BuildContext context)? abrir,
    }) =>
        RotaCatalogoEstudos(
          icone: icone,
          nome: nome,
          rota: rota,
          grupo: grupo,
          oculta: oculta,
          dinamica: dinamica,
          previewSeguro: seguro,
          observacao: obs,
          abrir: abrir,
        );

    Widget biblioteca(BuildContext c) => TelaBiblioteca(
          onVoltar: () => Navigator.of(c).maybePop(),
          abrirPdf: (titulo, url) => Navigator.push(
              c,
              MaterialPageRoute(
                  builder: (_) => TelaPdf(titulo: titulo, url: url))),
          abrirPdfLivro: abrirPdfLivroBiblioteca(c),
        );
    Widget professor(BuildContext c) => TelaProfessor(
          onVoltar: () => Navigator.of(c).maybePop(),
          onAbrirPremium: () => Navigator.of(c).push(
              MaterialPageRoute(builder: (_) => const TelaPlanosVacatio())),
          leisCatalogo: [
            for (final lei in catalogoCompleto)
              LeiProfessor(
                  lei.id, lei.nome, lei.sigla, lei.descricao, lei.tabela, lei.tags),
          ],
        );
    Widget explicacaoLei(BuildContext c) => TelaExplicacaoLeiDeferred(leis: [
          for (final lei in catalogoInicial)
            (
              id: lei.id,
              nome: lei.nome,
              sigla: lei.sigla,
              tipo: lei.tipo,
              tabela: lei.tabela,
              cor: lei.cor
            ),
        ]);

    // Catalogo auditado no codigo em 2026-12-21: roteador por URL,
    // deep links e aliases, mapa generico, rotasAlunoVacatio,
    // admin_funcoes e telas empurradas sem URL propria. Rota de
    // API externa e caminho de asset nao sao tela e ficam fora.
    final rotas = <RotaCatalogoEstudos>[
      r(Icons.home_outlined, 'Início', '/', 'Início',
          abrir: (_) => const TelaLeis(inicio: true)),
      r(Icons.explore_outlined, 'Explorar', '/explorar', 'Início',
          oculta: true,
          abrir: (c) => TelaExplorarVacatio(
                onVoltar: () => Navigator.of(c).maybePop(),
                abrirBiblioteca: (_) => VacatioNav.trocarAba?.call(3),
                abrirAulas: (_) => VacatioNav.trocarAba?.call(2),
              )),
      r(Icons.search, 'Buscar', '/buscar', 'Início',
          abrir: (_) => const TelaBuscaLeis()),
      r(Icons.auto_awesome_outlined, 'Busca universal', '/busca-universal',
          'Início',
          oculta: true, abrir: (_) => const TelaBuscaUniversal()),
      r(Icons.web_outlined, 'Landing', '/landing', 'Início',
          oculta: true,
          abrir: (c) => TelaLandingPageEstudos(
                onIniciarJornada: () => Navigator.of(c).maybePop(),
                onEntrar: () => Navigator.of(c).push(MaterialPageRoute(
                    builder: (_) => const TelaLogin())),
              )),
      r(Icons.desktop_windows_outlined, 'Desktop', '/desktop', 'Início',
          oculta: true, abrir: (_) => const TelaDesktopPromoVacatio()),
      r(Icons.link_outlined, 'Smart link', '/ir/:destino', 'Início',
          oculta: true, dinamica: true),
      r(Icons.bolt_outlined, 'Atalho', '/shortcut/:destino', 'Início',
          oculta: true, dinamica: true),
      r(Icons.desktop_windows_outlined, 'Link desktop', '/desktop-link/:token',
          'Início',
          oculta: true, dinamica: true, seguro: false),
      r(Icons.login_outlined, 'Entrar', '/auth', 'Conta e acesso',
          seguro: false, abrir: (_) => const TelaLogin()),
      r(Icons.lock_reset_outlined, 'Redefinir senha', '/reset-password',
          'Conta e acesso',
          oculta: true,
          seguro: false,
          obs: 'abre pelo link do e-mail, com token'),
      r(Icons.person_add_outlined, 'Triagem de cadastro', '/onboarding',
          'Conta e acesso',
          oculta: true,
          seguro: false,
          abrir: (c) =>
              TelaOnboardingVacatio(onFinished: (_) => Navigator.of(c).maybePop())),
      r(Icons.newspaper_outlined, 'Feed', '/feed', 'Feed e notícias',
          abrir: (_) => const TelaFeed()),
      r(Icons.desktop_windows_outlined, 'Feed desktop', '/feed-desktop',
          'Feed e notícias',
          oculta: true, abrir: (_) => const TelaFeedDesktop()),
      r(Icons.article_outlined, 'Posts resumidos', '/feed/posts',
          'Feed e notícias',
          abrir: (_) => const TelaPostsResumidosVacatio()),
      r(Icons.article_outlined, 'Post resumido', '/feed/post/:id',
          'Feed e notícias',
          dinamica: true),
      r(Icons.newspaper_outlined, 'Notícias', '/noticias', 'Feed e notícias',
          abrir: (_) => const TelaFeed()),
      r(Icons.newspaper_outlined, 'Notícia', '/noticias/:id',
          'Feed e notícias',
          dinamica: true),
      r(Icons.notifications_none, 'Novidades', '/novidades', 'Feed e notícias',
          abrir: (_) => const TelaNovidades()),
      r(Icons.balance_outlined, 'Vade Mecum', '/vade-mecum', 'Leis',
          abrir: (_) => const TelaVadeMecum()),
      r(Icons.gavel_outlined, 'Legislação', '/legislacao', 'Leis',
          oculta: true, abrir: (_) => const TelaVadeMecum()),
      r(Icons.menu_book_outlined, 'Códigos', '/legislacao/codigos', 'Leis',
          abrir: (_) => const TelaVadeMecum()),
      r(Icons.menu_book_outlined, 'Estatutos', '/legislacao/estatutos', 'Leis',
          abrir: (_) => const TelaVadeMecum()),
      r(Icons.menu_book_outlined, 'Lei aberta', '/legislacao/:tipo/:leiSlug',
          'Leis',
          dinamica: true),
      r(Icons.article_outlined, 'Artigo da lei',
          '/legislacao/:tipo/:leiSlug/:artigoNumero', 'Leis',
          dinamica: true),
      r(Icons.menu_book_outlined, 'Lei por slug', '/lei/:slug', 'Leis',
          oculta: true, dinamica: true),
      r(Icons.article_outlined, 'Artigo por slug', '/lei/:slug/art-:numero',
          'Leis',
          oculta: true, dinamica: true),
      r(Icons.description_outlined, 'Normas', '/normas/:slug', 'Leis',
          dinamica: true),
      r(Icons.description_outlined, 'Leis Ordinárias', '/normas/leis', 'Leis',
          abrir: (_) => const TelaOutrasNormas(slug: 'leis')),
      r(Icons.description_outlined, 'Leis Complementares',
          '/normas/leis-complementares', 'Leis',
          abrir: (_) => const TelaOutrasNormas(slug: 'leis-complementares')),
      r(Icons.description_outlined, 'Decretos', '/normas/decretos', 'Leis',
          abrir: (_) => const TelaOutrasNormas(slug: 'decretos')),
      r(Icons.description_outlined, 'Medidas Provisórias',
          '/normas/medidas-provisorias', 'Leis',
          abrir: (_) => const TelaOutrasNormas(slug: 'medidas-provisorias')),
      r(Icons.gavel_outlined, 'Jurisprudência', '/jurisprudencia', 'Leis',
          abrir: (_) => const TelaJurisprudenciaDeferred()),
      r(Icons.gavel_outlined, 'Jurisprudência do artigo',
          '/jurisprudencia/:slugLei/:numeroArtigo', 'Leis',
          dinamica: true),
      r(Icons.search_outlined, 'Pesquisas prontas',
          '/jurisprudencia/prontas/:tribunal', 'Leis',
          dinamica: true),
      r(Icons.search_outlined, 'Tema de pesquisa pronta',
          '/jurisprudencia/prontas/:tribunal/:slug', 'Leis',
          dinamica: true),
      r(Icons.gavel_outlined, 'Teses STJ', '/jurisprudencia/teses-stj', 'Leis',
          abrir: (_) => const TelaTesesTribunalDeferred(tribunal: 'STJ')),
      r(Icons.gavel_outlined, 'Teses STF', '/jurisprudencia/teses-stf', 'Leis',
          abrir: (_) => const TelaTesesTribunalDeferred(tribunal: 'STF')),
      r(Icons.hub_outlined, 'Grafo de Artigos', '/grafo-artigos', 'Leis',
          abrir: (_) => const TelaGrafoArtigosDeferred()),
      r(Icons.auto_awesome_outlined, 'Explicação da Lei', '/explicacao-lei',
          'Leis',
          abrir: explicacaoLei),
      r(Icons.menu_book_outlined, 'Biblioteca', '/biblioteca', 'Biblioteca',
          abrir: biblioteca),
      r(Icons.collections_bookmark_outlined, 'Coleção da Biblioteca',
          '/biblioteca/:colecaoId', 'Biblioteca',
          dinamica: true),
      r(Icons.book_outlined, 'Livro', '/livro/:id', 'Biblioteca',
          oculta: true, dinamica: true),
      r(Icons.format_quote_outlined, 'Frase de livro', '/frase/:id',
          'Biblioteca',
          oculta: true, dinamica: true),
      r(Icons.slideshow_outlined, 'Apresentação de livro', '/apresentacao/:id',
          'Biblioteca',
          oculta: true, dinamica: true),
      r(Icons.auto_stories_outlined, 'Continuar leitura', '/leitura',
          'Biblioteca',
          oculta: true, abrir: biblioteca),
      r(Icons.cloud_download_outlined, 'Biblioteca offline',
          '/biblioteca-offline', 'Biblioteca',
          abrir: (_) => const TelaBibliotecaOfflineVacatioDeferred()),
      r(Icons.school_outlined, 'Estudar', '/estudos', 'Estudar',
          abrir: (_) => const TelaEstudarVacatio()),
      r(Icons.school_outlined, 'Estudos, catálogo', '/estudos-catalogo',
          'Estudar',
          oculta: true, abrir: (_) => const TelaEstudosVacatio()),
      r(Icons.help_outline, 'Questões', '/estudos/questoes', 'Estudar',
          abrir: (_) => const TelaQuestoes()),
      r(Icons.layers_outlined, 'Flashcards', '/estudos/flashcards', 'Estudar',
          abrir: (_) => const TelaFlashcards()),
      r(Icons.timer_outlined, 'Simulados', '/estudos/simulado', 'Estudar',
          abrir: (_) => const TelaSimuladosPrimePagina()),
      r(Icons.route_outlined, 'Lições', '/estudos/licoes', 'Estudar',
          abrir: (_) => const TelaLicoes()),
      r(Icons.gps_fixed_outlined, 'Praticar', '/praticar', 'Estudar',
          abrir: (_) => const TelaPraticarOpcoesVacatio()),
      r(Icons.gps_fixed_outlined, 'Praticar por área', '/praticar/area/:areaSlug',
          'Estudar',
          dinamica: true),
      r(Icons.gps_fixed_outlined, 'Praticar por lei', '/praticar/:leiSlug',
          'Estudar',
          dinamica: true),
      r(Icons.play_lesson_outlined, 'Sessão do Praticar',
          '/praticar/:leiSlug/sessao', 'Estudar',
          dinamica: true),
      r(Icons.summarize_outlined, 'Resumos', '/resumos-juridicos', 'Estudar',
          abrir: (c) => TelaResumosJuridicos(
                contagensLegislacao: contagensCatalogoVade,
                onAbrirLegislacao: (categoria) =>
                    abrirCategoriaLegislacaoEstudos(c, categoria),
                onVerTodaLegislacao: () =>
                    abrirCatalogoLegislacaoEstudos(c),
              )),
      r(Icons.summarize_outlined, 'Resumo', '/resumo/:id', 'Estudar',
          oculta: true, dinamica: true),
      r(Icons.hub_outlined, 'Mapas Mentais', '/mapas-mentais', 'Estudar',
          abrir: (_) => const TelaMapasMentaisPrimeDeferred()),
      r(Icons.school_outlined, 'Aulas', '/aulas', 'Aulas e áudio',
          abrir: (c) => TelaAulasInterativasDeferred(
              onVoltar: () => Navigator.of(c).maybePop())),
      r(Icons.school_outlined, 'Aulas Interativas', '/aulas-interativas',
          'Aulas e áudio',
          abrir: (c) => TelaAulasInterativasDeferred(
              onVoltar: () => Navigator.of(c).maybePop())),
      r(Icons.ondemand_video_outlined, 'Videoaulas', '/videoaulas',
          'Aulas e áudio',
          seguro: false, abrir: (_) => const TelaVideoaulasDeferred()),
      r(Icons.headphones_outlined, 'Audioaulas', '/audioaulas',
          'Aulas e áudio',
          seguro: false, abrir: (_) => const TelaAudioaulasAcervoDeferred()),
      r(Icons.headphones_outlined, 'Audioaulas, alias', '/audio-aulas',
          'Aulas e áudio',
          oculta: true,
          seguro: false,
          abrir: (_) => const TelaAudioaulasAcervoDeferred()),
      r(Icons.gavel_outlined, 'Súmulas em áudio', '/sumulas-audio',
          'Aulas e áudio',
          seguro: false,
          abrir: (_) => const TelaSumulasAudioDeferred()),
      r(Icons.menu_book_outlined, 'Lei Seca em áudio', '/lei-seca-audio',
          'Aulas e áudio',
          seguro: false,
          abrir: (_) => const TelaLeiSecaAudioDeferred()),
      r(Icons.draw_outlined, 'Direito Desenhado, artigo 5 do CP',
          '/direito-desenhado/artigo-5-cp', 'Aulas e áudio',
          seguro: false,
          abrir: (_) => const TelaDireitoDesenhadoArtigo5CpDeferred()),
      r(Icons.draw_outlined, 'Direito Desenhado, artigo 1 do CP',
          '/direito-desenhado/artigo-1-cp', 'Aulas e áudio',
          seguro: false,
          abrir: (_) => const TelaDireitoDesenhadoArtigo1CpDeferred()),
      r(Icons.draw_outlined, 'Direito Desenhado, artigo 2 do CP',
          '/direito-desenhado/artigo-2-cp', 'Aulas e áudio',
          seguro: false,
          abrir: (_) => const TelaDireitoDesenhadoArtigo2CpDeferred()),
      r(Icons.draw_outlined, 'Direito Desenhado, admin',
          '/admin-direito-desenhado', 'Aulas e áudio',
          oculta: true,
          seguro: false,
          abrir: (_) => const TelaDireitoDesenhadoAdminDeferred()),
      r(Icons.fact_check_outlined, 'Questões Comentadas em áudio',
          '/questoes-comentadas-audio', 'Aulas e áudio',
          seguro: false,
          abrir: (_) => const TelaQuestoesComentadasAudioDeferred()),
      r(Icons.medication_outlined, 'Pílulas', '/pilulas', 'Aulas e áudio',
          seguro: false, abrir: (_) => const TelaPilulasVacatioDeferred()),
      r(Icons.play_circle_outline, 'Tutoriais', '/tutoriais', 'Aulas e áudio',
          seguro: false,
          abrir: (_) =>
              TelaTutoriaisDeferred(
              telasTutorial: telasTutorialIntroducao(),
              telasTutorialVade: telasTutorialVadeMecum())),
      r(Icons.play_circle_outline, 'Tutorial, alias', '/tutorial',
          'Aulas e áudio',
          oculta: true,
          seguro: false,
          abrir: (_) =>
              TelaTutoriaisDeferred(
              telasTutorial: telasTutorialIntroducao(),
              telasTutorialVade: telasTutorialVadeMecum())),
      r(Icons.build_outlined, 'Ferramentas', '/ferramentas', 'Ferramentas',
          abrir: (c) => TelaFerramentasVacatio(
                onVoltar: () => Navigator.of(c).maybePop(),
                abrirBiblioteca: biblioteca,
              )),
      r(Icons.menu_book_outlined, 'Dicionário', '/dicionario', 'Ferramentas',
          abrir: (_) => const TelaDicionario()),
      r(Icons.menu_book_outlined, 'Termo do dicionário', '/dicionario/:termo',
          'Ferramentas',
          dinamica: true),
      r(Icons.menu_book_outlined, 'Dicionário em Ferramentas',
          '/ferramentas/dicionario', 'Ferramentas',
          oculta: true, abrir: (_) => const TelaDicionario()),
      r(Icons.chat_bubble_outline, 'Chat Jurídico', '/chat-juridico',
          'Ferramentas',
          seguro: false,
          abrir: (c) => TelaChatJuridicoDeferred(
                onAbrirPremium: () => Navigator.of(c).push(MaterialPageRoute(
                    builder: (_) => const TelaPlanosVacatio())),
              )),
      r(Icons.school_outlined, 'Professor', '/me-explique', 'Ferramentas',
          seguro: false, abrir: professor),
      r(Icons.auto_awesome_outlined, 'Horus', '/horus', 'Assistente',
          seguro: false, abrir: (_) => const TelaHorus()),
      r(Icons.auto_awesome_outlined, 'Assistente Horus', '/assistente-horus',
          'Assistente',
          oculta: true, seguro: false, abrir: (_) => const TelaHorus()),
      r(Icons.tune_outlined, 'Ajustes do Horus', '/ajustes/horus',
          'Assistente',
          oculta: true, seguro: false, abrir: (_) => const TelaHorus()),
      r(Icons.place_outlined, 'Locais Jurídicos', '/locais-juridicos',
          'Ferramentas',
          abrir: (_) => const TelaLugaresPertoEstudos()),
      r(Icons.document_scanner_outlined, 'Ler foto', '/ler-foto',
          'Ferramentas',
          oculta: true, abrir: (_) => const TelaLerFotoEstudos()),
      r(Icons.cloud_outlined, 'Serviços Google', '/google', 'Ferramentas',
          oculta: true, abrir: (_) => const TelaGoogleEstudos()),
      r(Icons.bar_chart_outlined, 'Estatísticas', '/estatisticas',
          'Ferramentas',
          oculta: true, abrir: (_) => const TelaEstatisticasPessoaDeferred()),
      r(Icons.movie_outlined, 'Filmes Jurídicos', '/filmes-juridicos',
          'Conteúdo',
          abrir: (_) => const TelaFilmesJuridicosDeferred()),
      r(Icons.movie_outlined, 'Filme', '/filme/:id', 'Conteúdo',
          oculta: true, dinamica: true),
      r(Icons.movie_outlined, 'Temática Jurídica', '/tematica-juridica',
          'Conteúdo',
          abrir: (_) => const TelaFilmesJuridicosDeferred()),
      r(Icons.article_outlined, 'Blog', '/blog', 'Conteúdo',
          abrir: (_) => const TelaBlogDeferred()),
      r(Icons.balance_outlined, 'Boletins de Leis', '/boletins', 'Conteúdo',
          seguro: false, abrir: (_) => const TelaBoletins()),
      r(Icons.balance_outlined, 'Boletim de Leis', '/boletins/:id', 'Conteúdo',
          dinamica: true, seguro: false),
      r(Icons.newspaper_outlined, 'Boletins de Notícias',
          '/boletins-noticias', 'Conteúdo',
          seguro: false,
          abrir: (_) => const TelaBoletins(tipoInicial: 'noticias')),
      r(Icons.newspaper_outlined, 'Boletim de Notícias',
          '/boletins-noticias/:id', 'Conteúdo',
          dinamica: true, seguro: false),
      r(Icons.school_outlined, 'Boletins de Concursos', '/boletins-concursos',
          'Conteúdo',
          seguro: false,
          abrir: (_) => const TelaBoletins(tipoInicial: 'concursos')),
      r(Icons.school_outlined, 'Boletim de Concursos',
          '/boletins-concursos/:id', 'Conteúdo',
          dinamica: true, seguro: false),
      r(Icons.send_outlined, 'Newsletter', '/newsletter', 'Conteúdo',
          abrir: (_) => const TelaNewsletterVacatio()),
      r(Icons.share_outlined, 'Compartilhado', '/compartilhado', 'Conteúdo',
          abrir: (_) => const TelaCompartilhadoVacatio()),
      r(Icons.radar_outlined, 'Radar Jurídico', '/radar-juridico',
          'Ferramentas',
          abrir: (_) => const TelaRadar360()),
      r(Icons.radar_outlined, 'Radar', '/radar', 'Radar',
          abrir: (_) => const TelaRadarLegislativo()),
      r(Icons.radar_outlined, 'Radar Legislativo', '/radar-legislativo',
          'Radar',
          abrir: (_) => const TelaRadarLegislativo()),
      r(Icons.radar_outlined, 'Radar 360', '/radar-360', 'Radar',
          abrir: (_) => const TelaRadar360()),
      r(Icons.radar_outlined, 'Radares', '/radares', 'Radar',
          abrir: (_) => const TelaRadares()),
      r(Icons.people_outline, 'Deputados Federais', '/radar/deputados',
          'Radar',
          abrir: (_) => const TelaRadarDeputados()),
      r(Icons.person_outline, 'Deputado', '/radar/deputado/:id', 'Radar',
          dinamica: true),
      r(Icons.how_to_vote_outlined, 'Votações', '/radar/votacoes', 'Radar',
          abrir: (_) => const TelaRadarVotacoes()),
      r(Icons.emoji_events_outlined, 'Rankings', '/radar/rankings', 'Radar',
          abrir: (_) => const TelaRadarRankings()),
      r(Icons.description_outlined, 'Projetos de Lei', '/radar/proposicoes',
          'Radar',
          abrir: (_) => const TelaRadarProposicoes()),
      r(Icons.description_outlined, 'Projeto de Lei', '/radar/pl/:id', 'Radar',
          dinamica: true),
      r(Icons.person_outline, 'Perfil', '/perfil', 'Minha conta',
          abrir: (_) => const TelaPerfilVacatio()),
      r(Icons.manage_accounts_outlined, 'Conta', '/conta', 'Minha conta',
          oculta: true, abrir: (_) => const TelaConta()),
      r(Icons.workspace_premium_outlined, 'Planos', '/assinatura',
          'Minha conta',
          abrir: (_) => const TelaPlanosVacatio()),
      r(Icons.workspace_premium_outlined, 'Plano ativo', '/planos/ativos',
          'Minha conta',
          abrir: (_) => const TelaPlanosVacatio()),
      r(Icons.payment_outlined, 'Checkout', '/checkout', 'Minha conta',
          oculta: true,
          seguro: false,
          obs: 'abre pelo plano escolhido',
          abrir: (_) => const TelaPlanosVacatio()),
      r(Icons.settings_outlined, 'Configurações', '/configuracoes',
          'Minha conta',
          abrir: (_) => const TelaConfiguracoesVacatio()),
      r(Icons.support_agent_outlined, 'Suporte', '/suporte', 'Minha conta',
          abrir: (_) => const TelaSuporteVacatio()),
      r(Icons.info_outline, 'Sobre o App', '/sobre', 'Minha conta',
          abrir: (_) => const TelaSobreVacatio()),
      r(Icons.dashboard_outlined, 'Meu Espaço', '/meu-espaco', 'Minha conta',
          abrir: (_) => const TelaMeuEspacoVacatio()),
      r(Icons.favorite_border, 'Favoritos', '/favoritos', 'Minha conta',
          abrir: (_) =>
              const TelaItensContaVacatio(tipo: TipoItemMeuEspaco.favorito)),
      r(Icons.sticky_note_2_outlined, 'Anotações', '/anotacoes', 'Minha conta',
          abrir: (_) => const TelaAnotacoesVacatio()),
      r(Icons.mic_none_outlined, 'Anotação em áudio', '/anotacoes/audio',
          'Minha conta',
          oculta: true, seguro: false, abrir: (_) => const TelaAnotacoesVacatio()),
      r(Icons.notifications_outlined, 'Meus avisos', '/pessoal/avisos',
          'Minha conta',
          abrir: (_) => const TelaMeusAvisosVacatio()),
      r(Icons.format_paint_outlined, 'Meus grifos', '/pessoal/grifos',
          'Minha conta',
          abrir: (_) =>
              const TelaItensContaVacatio(tipo: TipoItemMeuEspaco.grifo)),
      r(Icons.article_outlined, 'Meus artigos', '/pessoal/artigos',
          'Minha conta',
          abrir: (_) => const TelaMeusArtigosVacatio()),
      r(Icons.favorite_border, 'Favoritos pessoais', '/pessoal/favoritos',
          'Minha conta',
          abrir: (_) =>
              const TelaItensContaVacatio(tipo: TipoItemMeuEspaco.favorito)),
      r(Icons.menu_book_outlined, 'Minhas leis', '/pessoal/leis',
          'Minha conta',
          abrir: (_) => const TelaMinhasLeisVacatio()),
      r(Icons.sticky_note_2_outlined, 'Anotações pessoais',
          '/pessoal/anotacoes', 'Minha conta',
          abrir: (_) => const TelaAnotacoesVacatio()),
      r(Icons.book_outlined, 'Meus livros', '/pessoal/livros', 'Minha conta',
          abrir: (_) => const TelaMeusLivrosVacatio()),
      r(Icons.movie_outlined, 'Meus filmes', '/pessoal/filmes', 'Minha conta',
          abrir: (_) => const TelaMeusFilmesVacatio()),
      r(Icons.gavel_outlined, 'Minhas jurisprudências',
          '/pessoal/jurisprudencias', 'Minha conta',
          abrir: (_) => const TelaMinhasJurisprudenciasVacatio()),
      r(Icons.movie_outlined, 'Minhas temáticas', '/pessoal/tematicas',
          'Minha conta',
          abrir: (_) => const TelaFilmesJuridicosDeferred(abaInicial: 'favoritos')),
      r(Icons.alarm_outlined, 'Lembretes', '/ajustes/lembretes', 'Minha conta',
          abrir: (_) => const TelaLembretesEstudoVacatio()),
      r(Icons.alarm_outlined, 'Meus lembretes', '/meus-lembretes',
          'Minha conta',
          abrir: (_) => const TelaLembretesEstudoVacatio()),
      r(Icons.tune_outlined, 'Preferências de lembretes',
          '/lembretes/preferencias', 'Minha conta',
          abrir: (_) => const TelaPreferenciasLembretesVacatio()),
      r(Icons.notifications_outlined, 'Notificações', '/notificacoes',
          'Minha conta',
          oculta: true, abrir: (_) => const TelaCentralNotificacoes()),
      r(Icons.cloud_download_outlined, 'Offline', '/modo-offline',
          'Menu lateral',
          abrir: (_) => const TelaOfflineVacatioDeferred()),
      r(Icons.cloud_download_outlined, 'Leis offline', '/modo-offline/leis',
          'Minha conta',
          abrir: (_) => const TelaOfflineLeisVacatioDeferred()),
      r(Icons.cloud_download_outlined, 'Livros offline', '/modo-offline/livros',
          'Minha conta',
          abrir: (_) => const TelaOfflineLivrosVacatioDeferred()),
      r(Icons.description_outlined, 'Termos de uso', '/termos', 'Minha conta',
          oculta: true,
          abrir: (_) =>
              const TelaDocumentoLegalDeferred(tipo: 'termos')),
      r(Icons.shield_outlined, 'Privacidade', '/privacidade',
          'Minha conta',
          oculta: true,
          abrir: (_) =>
              const TelaDocumentoLegalDeferred(tipo: 'privacidade')),
      r(Icons.settings_outlined, 'Admin', '/admin', 'Admin',
          oculta: true, abrir: (_) => const TelaAdminFuncoesVacatioDeferred()),
      r(Icons.settings_outlined, 'Funções admin', '/admin-funcoes',
          'Admin',
          oculta: true, abrir: (_) => const TelaAdminFuncoesVacatioDeferred()),
      r(Icons.route_outlined, 'Todas as rotas', '/admin-rotas', 'Admin',
          oculta: true, abrir: (_) => const TelaTodasFuncoes()),
      r(Icons.people_outline, 'Clientes admin', '/admin-clientes', 'Admin',
          oculta: true, abrir: (_) => const TelaAdminClientesEstudosDeferred()),
      r(Icons.person_outline, 'Cliente admin', '/admin-clientes/usuario',
          'Admin',
          oculta: true, dinamica: true),
      r(Icons.how_to_reg_outlined, 'Cadastros admin', '/admin-cadastros',
          'Admin',
          oculta: true, abrir: (_) => const TelaAdminCadastrosEstudosDeferred()),
      r(Icons.person_outline, 'Cadastro admin', '/admin-cadastros/usuario',
          'Admin',
          oculta: true, dinamica: true),
      r(Icons.auto_awesome_outlined, 'Horus admin', '/admin-horus', 'Admin',
          oculta: true, seguro: false, abrir: (_) => const TelaAdminHorusEstudosDeferred()),
      r(Icons.cloud_outlined, 'Google admin', '/admin-google', 'Admin',
          oculta: true, abrir: (_) => const TelaAdminGoogleEstudos()),
      r(Icons.animation_outlined, 'Animações admin', '/admin-animacoes',
          'Admin',
          oculta: true, seguro: false, abrir: (_) => const TelaAnimacaoJoaoLiteralDeferred()),
      r(Icons.science_outlined, 'Triagem de cadastro',
          '/admin-laboratorio/triagem-cadastro', 'Admin',
          oculta: true, obs: 'referência, ainda não migrada'),
      r(Icons.play_circle_outline, 'Tutorial admin', '/admin-tutorial',
          'Admin',
          oculta: true, obs: 'referência, ainda não migrada'),
      r(Icons.notifications_outlined, 'Push admin', '/admin-push', 'Admin',
          oculta: true, obs: 'referência, ainda não migrada'),
      r(Icons.notifications_outlined, 'Notificações locais admin',
          '/admin-notificacoes-locais', 'Admin',
          oculta: true, obs: 'referência, ainda não migrada'),
      r(Icons.hub_outlined, 'OmniRoute admin', '/admin-omniroute', 'Admin',
          oculta: true, obs: 'referência, ainda não migrada'),
      r(Icons.edit_outlined, 'Editar legislação admin',
          '/admin-legislacao-editar', 'Admin',
          oculta: true, obs: 'referência, ainda não migrada'),
      r(Icons.alarm_outlined, 'Lembretes da Biblioteca admin',
          '/admin-lembretes/biblioteca', 'Admin',
          oculta: true, obs: 'referência, ainda não migrada'),
      r(Icons.gavel_outlined, 'Jurisprudência admin', '/admin-jurisprudencia',
          'Admin',
          oculta: true, obs: 'referência, ainda não migrada'),
      r(Icons.how_to_reg_outlined, 'Entrada da triagem admin',
          '/admin-triagem-entrada', 'Admin',
          oculta: true, obs: 'referência, ainda não migrada'),
      r(Icons.how_to_reg_outlined, 'Triagem admin', '/admin-triagem', 'Admin',
          oculta: true, obs: 'referência, ainda não migrada'),
      r(Icons.feedback_outlined, 'Feedbacks admin', '/admin-feedbacks',
          'Admin',
          oculta: true, obs: 'referência, ainda não migrada'),
      r(Icons.radar_outlined, 'Radares e leis admin', '/admin-radares-leis',
          'Admin',
          oculta: true, obs: 'referência, ainda não migrada'),
      r(Icons.campaign_outlined, 'Boletins admin', '/admin-boletins', 'Admin',
          oculta: true, obs: 'referência, ainda não migrada'),
      r(Icons.workspace_premium_outlined, 'Funções de assinantes admin',
          '/admin-funcoes-assinantes', 'Admin',
          oculta: true, obs: 'referência, ainda não migrada'),
      r(Icons.workspace_premium_outlined, 'Assinantes admin',
          '/admin-assinantes', 'Admin',
          oculta: true, obs: 'referência, ainda não migrada'),
    ];

    return TelaCatalogoRotasEstudos(
      rotas: rotas,
      onAbrir: (contexto, rota) {
        if (rota.rota == '/chat-juridico' ||
            rota.rota == '/chat' ||
            rota.rota == '/assistente') {
          abrirChatJuridicoDeferred(
            contexto,
            onAbrirPremium: () => Navigator.of(contexto).push(
                MaterialPageRoute(builder: (_) => const TelaPlanosVacatio())),
          );
          return;
        }
        final abrir = rota.abrir;
        if (abrir != null) {
          Navigator.push(
            contexto,
            MaterialPageRoute(
              settings:
                  RouteSettings(name: canonicalizarRotaEstudos(rota.rota)),
              builder: abrir,
            ),
          );
          return;
        }
        if (rota.canonica != null) {
          Navigator.of(contexto).pushNamed(rota.canonica!);
          return;
        }
        ScaffoldMessenger.of(contexto).showSnackBar(
          SnackBar(
            content: Text(
              rota.dinamica
                  ? '${rota.nome} abre pelo item escolhido na função. '
                      'Rota: ${rota.rota}.'
                  : '${rota.nome} ainda não tem tela direta neste '
                      'aplicativo. Rota de referência: ${rota.rota}.',
            ),
          ),
        );
      },
    );
  }
}

/// Aba Formula do Vade Mecum CP 1 a 5, no lugar de
/// Pegadinhas, ordem de Mason em 2026-12-23.
class FormulaVadeMecumCp extends StatelessWidget {
  const FormulaVadeMecumCp({required this.formula, required this.fonte});
  final FormulaArtigoCpEstudos formula;
  final double fonte;
  @override
  Widget build(BuildContext context) {
    return FormulaArtefatoEstudos(
      key: const Key('formula-vade-mecum-cp1a5'),
      frase: formula.frase,
      explicacao: formula.explicacao,
      passos: formula.passos,
      titulo: 'Equação do Artigo',
    );
  }
}
