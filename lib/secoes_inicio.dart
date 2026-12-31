// Secoes do Inicio dos Estudos Juridicos, regra 628: a tela
// separada foi excluida por ordem de Wesley em 2026-12-25, as
// secoes vivem so dentro do Inicio, Pratique e fixe, Aprenda
// em audio, Resumos e Audiobooks.
import 'rotas_deferred.dart' show TelaLicoes;
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'audiobooks_secao_inicio.dart';
import 'biblioteca_modelo.dart' show LivroBiblioteca;
import 'design_vacatio.dart'
    show
        TituloSecaoVacatio,
        corFundoBrancoEstudos,
        shadeVacatio,
        sombrasContornoTituloCardEstudos,
        voltarEstudos;
import 'card_animacao_elegante.dart'; 
import 'ferramentas_carrossel.dart'
    show respiroCardFerramentasEstudos, tamanhoCardFerramentasEstudos;
import 'inicio.dart' show SecaoAprendaDoSeuJeitoVacatio;
import 'rotas_deferred.dart'
    show
        TelaAudioaulasAcervoDeferred,
        TelaMapasMentaisPrimeDeferred,
        TelaPilulasVacatioDeferred,
        TelaFlashcards,
        TelaQuestoes,
        TelaResumosJuridicos,
        TelaSimuladosPrimePagina,
        abrirChatJuridicoDeferred;
import 'inicio_personagens.dart' show PersonagemChatJuridico2D;
import 'professor_personagem.dart' show PersonagemProfessor2D;
import 'player_global.dart' show abrirUmaVezAudioEstudos;
import 'main.dart'
    show
        abrirCatalogoLegislacaoEstudos,
        abrirCategoriaLegislacaoEstudos,
        contagensCatalogoVade;
import 'rolagem_fluida.dart'
    show CarrosselAutomaticoInicioEstudos, CarrosselInicioEstudos;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'registro_erros.dart';

typedef AbrirDestinoInicio = void Function(BuildContext context);

/// Secoes do Inicio dentro do Inicio, sem banner nem tela separada.
/// Hierarquia de uso diario, ordem de Mason em 2026-12-21:
/// Pratique e fixe, Aprenda em audio,
/// Ferramentas pelo main e Para agora. Mergulhe no Direito e
/// Fique por dentro sairam do Inicio em 2026-12-21 porque Filmes,
/// Videoaulas, Dicionario, Blog e Noticias ja vivem em Ferramentas.
/// Vade Mecum e Biblioteca ficam no
/// rodape, sem duplicar no Inicio.
class SecoesInicioVacatio extends StatelessWidget {
  const SecoesInicioVacatio({
    super.key,
    required this.abrirBiblioteca,
    required this.abrirAulas,
    this.abrirLivro,
    this.carregarLivrosAudiobooks,
    this.parteInicio,
  });

  /// Parte das secoes do Inicio: 'topo' e Pratique e Aprenda em
  /// audio, 'restante' e Audiobooks. Nulo monta todas.
  /// Ferramentas mora entre as duas partes, montada pelo main.
  final String? parteInicio;
  final AbrirDestinoInicio abrirBiblioteca;
  final AbrirLivroAudiobooksInicio? abrirLivro;
  final Future<List<LivroBiblioteca>> Function()?
      carregarLivrosAudiobooks;
  final AbrirDestinoInicio abrirAulas;

  void _abrir(BuildContext context, Widget tela, {String? chaveAudio}) {
    if (chaveAudio == null) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => tela));
      return;
    }
    abrirUmaVezAudioEstudos(
      chaveAudio,
      () => Navigator.push<void>(
        context,
        MaterialPageRoute<void>(builder: (_) => tela),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => _conteudo(context);

  Widget _conteudo(BuildContext context) {
    final largura = MediaQuery.sizeOf(context).width;
    final margem = largura >= 1024 ? 40.0 : 16.0;

    // Audiobooks depois de Ferramentas, ordem de Mason em
    // 2026-12-23: carrossel de classicos do Direito para ouvir,
    // no bloco restante, depois do carrossel de Ferramentas que
    // o main monta entre as partes.
    Widget secaoAudiobooks() => SecaoAudiobooksInicio(
          margem: margem,
          abrirBiblioteca: abrirBiblioteca,
          abrirLivro: abrirLivro,
          carregarLivros: carregarLivrosAudiobooks,
        );

    Widget secaoAprenda() => SecaoAprendaDoSeuJeitoVacatio(
          // No Inicio o Ver todos continua so no desktop, pela
          // regra interna da secao. Na tela Inicio completa ele
          // nao se repete, porque ela ja e a tela de ver todos.
          margem: margem,
          onAudioaulas: (c) => _abrir(c, const TelaAudioaulasAcervoDeferred(), chaveAudio: 'audioaulas'),
          // Pilulas mora no Aprenda do seu jeito, ordem de Mason
          // em 2026-12-19, nao mais no Pratique e fixe.
          onPilulas: (c) => _abrir(c, const TelaPilulasVacatioDeferred(), chaveAudio: 'pilulas'),
          // Card Audiobooks abre a lista completa com busca. O
          // carrossel ja esta no Inicio, depois de Ferramentas,
          // ordem de Mason em 2026-12-23, sem empurrar outra
          // copia do mesmo carrossel.
          onAudiobooks: (c) => abrirTodosAudiobooksInicio(
            c,
            abrirBiblioteca: abrirBiblioteca,
            abrirLivro: abrirLivro,
            carregarLivros: carregarLivrosAudiobooks,
          ),
          onResumos: (c) => _abrir(
              c,
              TelaResumosJuridicos(
                contagensLegislacao: contagensCatalogoVade,
                onAbrirLegislacao: (categoria) =>
                    abrirCategoriaLegislacaoEstudos(c, categoria),
                onVerTodaLegislacao: () =>
                    abrirCatalogoLegislacaoEstudos(c),
              ),
              chaveAudio: 'resumos'),
          onBiblioteca: abrirBiblioteca,
          onAulasInterativas: abrirAulas,
        );

    // Regra 644, ordem de Wesley em 2026-12-25: Resumos vira
    // 1 card com os metodos alternando dentro da tela de
    // Resumos, Licoes ganha painel de praticar o dia todo no
    // lugar da grade de 6 metodos e Lei Seca entra em recortes
    // com conteudo pronto, Sancoes do Codigo Penal arts. 32 a
    // 95 e Direitos Fundamentais da Constituicao arts. 5 a 17,
    // folha ja filtrada na faixa.
    Widget secaoLicoesResumosLeiSeca() {
      final hoje = DateTime.now().weekday;
      const dias = ['SEG', 'TER', 'QUA', 'QUI', 'SEX', 'SÁB', 'DOM'];
      // Regra 680, ordem de Wesley em 2026-12-30: Resumos em
      // destaque organizado no Inicio, sem o card azul largo e
      // vazio. Titulo proprio com subtitulo curto, card
      // principal tocavel para o acervo completo e grade
      // compacta dos 8 metodos canonicos, cada atalho abrindo
      // a tela de Resumos ja no metodo tocado. Sem funcao nova
      // e sem repetir funcao do rodape.
      void abrirResumos([String? metodo]) => _abrir(
            context,
            TelaResumosJuridicos(
              metodoInicial: metodo,
              contagensLegislacao: contagensCatalogoVade,
              onAbrirLegislacao: (categoria) =>
                  abrirCategoriaLegislacaoEstudos(context, categoria),
              onVerTodaLegislacao: () =>
                  abrirCatalogoLegislacaoEstudos(context),
            ),
            chaveAudio: 'resumos',
          );
      const metodosResumosInicio =
          <(String, String, String, IconData, Color)>[
        (
          'conceituais',
          'inicio-resumos-metodo-conceituais',
          'Conceitual',
          Icons.menu_book_outlined,
          Color(0xFF10B981)
        ),
        (
          'cornell',
          'inicio-resumos-metodo-cornell',
          'Cornell',
          Icons.view_column_outlined,
          Color(0xFF2563EB)
        ),
        (
          'feynman',
          'inicio-resumos-metodo-feynman',
          'Feynman',
          Icons.record_voice_over_outlined,
          Color(0xFFF59E0B)
        ),
        (
          'sq3r',
          'inicio-resumos-metodo-sq3r',
          'SQ3R',
          Icons.travel_explore_outlined,
          Color(0xFF0891B2)
        ),
        (
          'comparativas',
          'inicio-resumos-metodo-comparativas',
          'Tabelas Comparativas',
          Icons.table_chart_outlined,
          Color(0xFFDB2777)
        ),
        (
          'fluxograma',
          'inicio-resumos-metodo-fluxograma',
          'Fluxograma',
          Icons.account_tree_outlined,
          Color(0xFF65A30D)
        ),
        (
          'mapas',
          'inicio-resumos-metodo-mapas',
          'Mapas Mentais',
          Icons.hub_outlined,
          Color(0xFF8A2BE2)
        ),
        (
          'palacio',
          'inicio-resumos-metodo-palacio',
          'Palácio da Memória',
          Icons.castle_outlined,
          Color(0xFF6D28D9)
        ),
      ];
      Widget cardResumosPrincipal({
        required String chave,
        required IconData icone,
        required VoidCallback onTap,
      }) {
        // Gradiente no padrao dos cards do Inicio, regra 634:
        // cor clara nunca fica crua atras do titulo branco.
        const cor = Color(0xFF2563EB);
        return Material(
            color: Colors.transparent,
            child: InkWell(
              key: Key(chave),
              borderRadius: BorderRadius.circular(20),
              onTap: onTap,
              child: Ink(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      corFundoBrancoEstudos(shadeVacatio(cor, .22)),
                      corFundoBrancoEstudos(cor),
                      shadeVacatio(corFundoBrancoEstudos(cor), -.22),
                    ],
                    stops: const [0, .55, 1],
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withValues(alpha: .18),
                        ),
                        alignment: Alignment.center,
                        child:
                            Icon(icone, color: Colors.white, size: 26),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Abrir todos os resumos',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                    fontFamily: 'Barlow',
                                    color: Colors.white,
                                    fontSize: 18,
                                    height: 1.05,
                                    fontWeight: FontWeight.w600,
                                    shadows:
                                        sombrasContornoTituloCardEstudos)),
                            SizedBox(height: 2),
                            Text(
                                'Veja o acervo completo ou toque em um método abaixo',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                    color: Color(0xE6FFFFFF),
                                    fontSize: 12.5,
                                    height: 1.2)),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Icon(Icons.chevron_right,
                          color: Color(0xB3FFFFFF), size: 22),
                    ],
                  ),
                ),
              ),
            ),
          );
      }

      Widget atalhoMetodoResumo(
          (String, String, String, IconData, Color) item) {
        final (metodo, chave, rotulo, icone, cor) = item;
        return Expanded(
          child: Semantics(
            button: true,
            label: 'Abrir resumos $rotulo',
            child: ExcludeSemantics(
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  key: Key(chave),
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => abrirResumos(metodo),
                  child: Ink(
                    height: 96,
                    decoration: BoxDecoration(
                      color: const Color(0xFF2E3036),
                      border:
                          Border.all(color: const Color(0xFF444852)),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 10),
                      // Fonte ampliada sem estourar: escala do
                      // texto travada em 1.3, rotulo curto em
                      // ate 2 linhas e altura com folga para
                      // icone, respiro e as 2 linhas.
                      child: MediaQuery.withClampedTextScaling(
                        minScaleFactor: 1,
                        maxScaleFactor: 1.3,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: cor.withValues(alpha: .18),
                              ),
                              alignment: Alignment.center,
                              child: Icon(icone, color: cor, size: 20),
                            ),
                            const SizedBox(height: 6),
                            Text(rotulo,
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    color: Color(0xFFFAFAFA),
                                    fontSize: 11.5,
                                    height: 1.1,
                                    fontWeight: FontWeight.w400)),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      }

      // Grade compacta sem barra de rolagem visivel: 4 por
      // linha no celular, 2 linhas, e os 8 numa linha so no
      // desktop largo, aproveitando a largura da pagina.
      Widget gradeMetodosResumos() {
        final porLinha =
            largura >= 1024 ? metodosResumosInicio.length : 4;
        return Column(
          children: [
            for (var linha = 0;
                linha < metodosResumosInicio.length;
                linha += porLinha) ...[
              if (linha > 0) const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var coluna = 0;
                      coluna < porLinha &&
                          linha + coluna < metodosResumosInicio.length;
                      coluna++) ...[
                    if (coluna > 0) const SizedBox(width: 8),
                    atalhoMetodoResumo(
                        metodosResumosInicio[linha + coluna]),
                  ],
                ],
              ),
            ],
          ],
        );
      }

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _TituloSecaoInicio(titulo: 'Lições do dia'),
          const SizedBox(height: 14),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: margem),
            child: Column(children: [
              Material(
                color: Colors.transparent,
                child: InkWell(
                  key: const Key('inicio-licoes-dia'),
                  borderRadius: BorderRadius.circular(20),
                  onTap: () => _abrir(context, const TelaLicoes()),
                  child: Ink(
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFF00C853), Color(0xFF007A4D)],
                      ),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Pratique o dia todo',
                              style: TextStyle(
                                  fontFamily: 'Barlow',
                                  color: Colors.white,
                                  fontSize: 22,
                                  fontWeight: FontWeight.w600)),
                          const SizedBox(height: 4),
                          // Triagem com uso nomeado, regra 684:
                          // rotina e dificuldade respondidas
                          // viram a linha do card. Sem resumo,
                          // fica o texto padrao, sem esperar rede.
                          FutureBuilder<ResumoTriagemInicio?>(
                            future: carregarResumoTriagemInicio(),
                            builder: (context, foto) => Text(
                                foto.data?.textoLicoesDia ??
                                    'Blocos curtos de lições, um pouco todo dia',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    color: Color(0xE6FFFFFF),
                                    fontSize: 13)),
                          ),
                          const SizedBox(height: 16),
                          // 7 dias em 320 com fonte ampliada: cada
                          // dia ocupa 1/7 da largura e o rotulo
                          // encolhe ate caber, sem estourar a linha.
                          Row(
                            children: [
                              for (var d = 1; d <= 7; d++)
                                Expanded(
                                    child: Column(children: [
                                  Container(
                                    width: 36,
                                    height: 36,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: d == hoje
                                          ? Colors.white
                                          : Colors.white
                                              .withValues(alpha: .22),
                                    ),
                                    alignment: Alignment.center,
                                    child: Icon(
                                        d < hoje
                                            ? Icons.check
                                            : Icons.play_arrow,
                                        size: 18,
                                        color: d == hoje
                                            ? const Color(0xFF007A4D)
                                            : Colors.white),
                                  ),
                                  const SizedBox(height: 4),
                                  FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(dias[d - 1],
                                        maxLines: 1,
                                        style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 10,
                                            fontWeight: FontWeight.w600)),
                                  ),
                                ])),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 18, vertical: 10),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: const Text('Continuar lições',
                                style: TextStyle(
                                    color: Color(0xFF007A4D),
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600)),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ]),
          ),
          const SizedBox(height: 24),
          FutureBuilder<ResumoTriagemInicio?>(
            future: carregarResumoTriagemInicio(),
            builder: (context, foto) => _TituloSecaoInicio(
              titulo: 'Resumos em destaque',
              texto: foto.data?.textoResumos ??
                  '8 métodos para fixar o artigo',
            ),
          ),
          const SizedBox(height: 14),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: margem),
            child: Column(children: [
              cardResumosPrincipal(
                chave: 'inicio-resumos',
                icone: Icons.menu_book_outlined,
                onTap: () => abrirResumos(),
              ),
              const SizedBox(height: 12),
              gradeMetodosResumos(),
            ]),
          ),
        ],
      );
    }

    Widget secaoPratique() {
      final construtores = <Widget Function(String)>[
        (sufixo) => _CardInicio(
          sufixoChave: sufixo,
          chave: 'inicio-questoes',
          titulo: 'Questões',
          texto: 'Responda, corrija e veja onde errou',
          textoCurto: 'Corrija e aprenda',
          // Paleta vibrante de Mason em 2026-12-20: cor viva
          // chamando o clique, sem o fundo quase preto que
          // apagava o card no print.
          // Questoes vermelho igual ao painel da tela de
          // Questoes, ordem de Wesley em 2026-12-23.
          cores: const [
            Color(0xFFF43F5E),
            Color(0xFFE11D48),
            Color(0xFF881337)
          ],
          cena: _CenaInicio.questoes,
          deitado: true,
          onTap: () => _abrir(context, const TelaQuestoes(praticar: true)),
        ),
        (sufixo) => _CardInicio(
          sufixoChave: sufixo,
          chave: 'inicio-flashcards',
          titulo: 'Flashcards',
          texto: 'Vire o cartão e fixe o conceito',
          textoCurto: 'Vire e memorize',
          // Flashcards azul igual a tela de Flashcards,
          // ordem de Wesley em 2026-12-23.
          cores: const [
            Color(0xFF38BDF8),
            Color(0xFF0EA5E9),
            Color(0xFF0369A1)
          ],
          cena: _CenaInicio.flashcards,
          deitado: true,
          onTap: () => _abrir(context, const TelaFlashcards()),
        ),
        // Simulados era a funcao que faltava no Pratique e fixe,
        // ordem de Mason em 2026-12-19: a tela real ja existia no
        // Praticar do rodape, faltava o card aqui. Pilulas saiu
        // daqui e foi para o Aprenda do seu jeito.
        (sufixo) => _CardInicio(
          sufixoChave: sufixo,
          chave: 'inicio-simulados',
          titulo: 'Simulados',
          texto: 'Prova completa, com tempo e gabarito',
          textoCurto: 'Prova com tempo',
          cores: const [
            Color(0xFF9D6BFF),
            Color(0xFF7C3AED),
            Color(0xFF4C1D95)
          ],
          cena: _CenaInicio.simulados,
          deitado: true,
          onTap: () => _abrir(context, const TelaSimuladosPrimePagina()),
        ),
        (sufixo) => _CardInicio(
          sufixoChave: sufixo,
          chave: 'inicio-licoes',
          titulo: 'Lições',
          texto: 'Blocos curtos para avançar todo dia',
          textoCurto: 'Avance todo dia',
          cores: const [
            Color(0xFF00E676),
            Color(0xFF00C853),
            Color(0xFF007A4D)
          ],
          cena: _CenaInicio.licoes,
          deitado: true,
          onTap: () => _abrir(context, const TelaLicoes()),
        ),
      ];
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _TituloSecaoInicio(titulo: 'Pratique e fixe'),
          const SizedBox(height: 14),
          // No Inicio, Pratique e fixe abre a tela, no lugar
          // onde Ferramentas estava, com card no formato e no
          // tamanho de Ferramentas. Na tela Inicio completa a
          // grade continua, porque ali nao ha Ferramentas acima.
          _CarrosselPratiqueInicio(construtores: construtores, margem: margem),
        ],
      );
    }

    // Inicio por probabilidade de uso no dia a dia, ordem de
    // Mason em 2026-12-23: Pratique e fixe
    // com zoom central, Aprenda em audio, Ferramentas entre as
    // partes pelo main, carrossel de Audiobooks depois de
    // Ferramentas, Para agora com Professor e Chat. Mergulhe e
    // Fique por dentro
    // fora do Inicio, ja estao em Ferramentas. Vade Mecum,
    // Aulas, Biblioteca e Tutoriais nao duplicam aqui porque ja
    // moram no rodape, sempre a um toque.
    // Regra 688, relato de Wesley em 2026-12-31 na build 187:
    // rolagem do Inicio lagava ao chegar em Resumos, subindo e
    // descendo. Causa: Pratique, Aprenda, Licoes e Resumos
    // moravam num bloco unico gigante da lista da home, um so
    // filho com dois carrosseis, card verde, card azul e grade
    // de 8 metodos, montando, pintando e descartando tudo
    // junto quando entrava e saia da area de cache da lista,
    // bem na altura de Resumos e do carrossel de Ferramentas
    // logo abaixo. Correcao sem mudar o visual: cada secao
    // com fronteira de pintura propria e parte nomeada para a
    // home montar cada uma como filho proprio da lista, em
    // vez do bloco unico. Topo e restante seguem valendo para
    // quem ja chama assim.
    Widget secaoIsolada(String nome, Widget secao) => RepaintBoundary(
          key: Key('inicio-secao-$nome'),
          child: secao,
        );
    final secoes = switch (parteInicio) {
      'pratique' => <Widget>[secaoIsolada('pratique', secaoPratique())],
      'aprenda' => <Widget>[secaoIsolada('aprenda', secaoAprenda())],
      'licoes-resumos' => <Widget>[
          secaoIsolada('licoes-resumos', secaoLicoesResumosLeiSeca())
        ],
      'topo' => <Widget>[
          secaoIsolada('pratique', secaoPratique()),
          secaoIsolada('aprenda', secaoAprenda()),
          secaoIsolada('licoes-resumos', secaoLicoesResumosLeiSeca()),
        ],
      'restante' => <Widget>[secaoIsolada('audiobooks', secaoAudiobooks())],
      _ => <Widget>[
          secaoIsolada('pratique', secaoPratique()),
          secaoIsolada('aprenda', secaoAprenda()),
          secaoIsolada('licoes-resumos', secaoLicoesResumosLeiSeca()),
          secaoIsolada('audiobooks', secaoAudiobooks()),
        ],
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < secoes.length; i++) ...[
          if (i > 0) const SizedBox(height: 34),
          secoes[i],
        ],
      ],
    );
  }
}

class _TituloSecaoInicio extends StatelessWidget {
  const _TituloSecaoInicio({required this.titulo, this.texto});
  final String titulo;
  // Descricao abaixo do titulo: fora das secoes do Inicio por
  // ordem de Mason em 2026-12-23, so aparece onde texto vier.
  final String? texto;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TituloSecaoVacatio(titulo),
          if (texto != null) ...[
            const SizedBox(height: 2),
            Padding(
              padding: const EdgeInsets.only(left: 16),
              child: Text(texto!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 12.5,
                      height: 1.25,
                      color: Color(0xFFA1A1AA))),
            ),
          ],
        ],
      );
}

/// Pratique e fixe do Inicio no formato e no tamanho dos cards
/// de Ferramentas, ordem de Mason em 2026-12-21 pelo print com
/// Questoes e Flashcards grandes: mesma largura, mesma altura
/// e mesmo respiro de Ferramentas, vindos da medida unica
/// tamanhoCardFerramentasEstudos para nunca divergirem. Aprenda
/// do seu jeito mantem o card grande proprio. No desktop os
/// quatro cards ficam lado a lado neste mesmo tamanho.
class _CarrosselPratiqueInicio extends StatelessWidget {
  const _CarrosselPratiqueInicio({
    required this.construtores,
    required this.margem,
  });

  final List<Widget Function(String sufixoChave)> construtores;
  final double margem;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, box) {
      final tamanhoCard =
          tamanhoCardFerramentasEstudos(MediaQuery.sizeOf(context).width);
      if (box.maxWidth >= 1024) {
        return Row(
          key: const Key('inicio-pratique-desktop-4'),
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < construtores.length; i++) ...[
              if (i > 0)
                const SizedBox(width: respiroCardFerramentasEstudos),
              // Espaco acima para a cena vazada do Pratique,
              // igual Ferramentas: elemento sai 16 acima do
              // card sem cortar, ordem de Mason em 2026-12-21.
              SizedBox(
                width: tamanhoCard.width,
                height: tamanhoCard.height + 16,
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: SizedBox(
                    width: tamanhoCard.width,
                    height: tamanhoCard.height,
                    child: construtores[i](''),
                  ),
                ),
              ),
            ],
          ],
        );
      }
      // Mesmo motor automatico de antes, correcao de Mason em
      // 2026-12-19: ao rolar, Ferramentas para sem ofuscar e
      // Pratique assume o movimento; descendo mais, Aprenda
      // assume. Um so avanca. So o tamanho mudou, para o de
      // Ferramentas, com o respiro de Ferramentas no passo.
      return CarrosselAutomaticoInicioEstudos(
        chaveLista: const Key('inicio-pratique-carrossel'),
        foco: CarrosselInicioEstudos.pratique,
        construtores: construtores,
        larguraCard: tamanhoCard.width,
        larguraTotal: box.maxWidth + margem * 2,
        alturaCard: tamanhoCard.height,
        respiro: respiroCardFerramentasEstudos,
        destaqueCentral: true,
        margemEsquerda: margem,
      );
    });
  }
}

enum _CenaInicio {
  professor,
  chatJuridico,
  questoes,
  flashcards,
  simulados,
  licoes,
  pilulas,
  filmes,
  audioaulas,
  videoaulas,
  resumos,
  dicionario,
  blog,
  feed,
}

class _CardInicio extends StatelessWidget {
  const _CardInicio({
    required this.chave,
    this.sufixoChave = '',
    required this.titulo,
    required this.texto,
    required this.cores,
    required this.cena,
    required this.onTap,
    this.textoCurto,
    this.deitado = false,
  });

  final String chave;
  // Copia do carrossel infinito fora da base: sufixo unico nas
  // chaves internas, igual Ferramentas e Audiobooks.
  final String sufixoChave;
  final String titulo;
  final String texto;
  final List<Color> cores;
  final _CenaInicio cena;
  final VoidCallback onTap;
  // Descricao curta do card compacto, igual a descCurta de
  // Ferramentas: a descricao longa continua na grade do
  // Inicio completo, onde o card e grande.
  final String? textoCurto;
  // Deitado e o formato de Ferramentas usado pelo Pratique e
  // fixe do Inicio: raio 16, cena vazada no topo a direita,
  // so o titulo embaixo e chevron pequeno. Descricao dentro
  // do card saiu por ordem de Wesley em 2026-12-23; a grade
  // do Inicio completo continua com descricao.
  final bool deitado;

  IconData get _icone => switch (cena) {
        _CenaInicio.professor => Icons.record_voice_over_outlined,
        _CenaInicio.chatJuridico => Icons.forum_outlined,
        _CenaInicio.questoes => Icons.assignment_outlined,
        _CenaInicio.flashcards => Icons.style_outlined,
        _CenaInicio.simulados => Icons.timer_outlined,
        _CenaInicio.licoes => Icons.school_outlined,
        _CenaInicio.pilulas => Icons.medication_outlined,
        _CenaInicio.filmes => Icons.movie_outlined,
        _CenaInicio.audioaulas => Icons.headphones_outlined,
        _CenaInicio.videoaulas => Icons.play_circle_outline,
        _CenaInicio.resumos => Icons.summarize_outlined,
        _CenaInicio.dicionario => Icons.menu_book_outlined,
        _CenaInicio.blog => Icons.article_outlined,
        _CenaInicio.feed => Icons.newspaper_outlined,
      };

  @override
  Widget build(BuildContext context) {
    // Padrao unico estilo Ferramentas, ordem de Mason em
    // 2026-12-21: Pratique e fixe, Para agora, Mergulhe e
    // Fique por dentro no mesmo desenho do carrossel de
    // Ferramentas. Raio 16, gradiente da cor propria do card,
    // sem contorno claro, so sombra, sem halo nem brilho,
    // ordem de Mason em 2026-12-23, marca
    // dagua do icone, cena no topo a direita, sem icone
    // branco no topo a esquerda, ordem de Wesley em
    // 2026-12-25 para nao poluir, titulo embaixo e chevron.
    // No Pratique do Inicio fica so o titulo, sem descricao
    // dentro do card, ordem de Wesley em 2026-12-23. Sem tag.
    // Cena do Pratique vazada 16 acima do card, igual ao
    // elemento de Ferramentas, fora do recorte do fundo
    // para nao cortar, ordem de Mason em 2026-12-21.
    const raio = 16.0;
    final cor = cores[1];
    const ordem = [
      'inicio-continue-recentes',
      'inicio-continue-favoritos',
      'inicio-questoes',
      'inicio-flashcards',
      'inicio-simulados',
      'inicio-licoes',
      'inicio-professor',
      'inicio-chat-juridico',
      'inicio-filmes-juridicos',
      'inicio-videoaulas',
      'inicio-dicionario',
      'inicio-blog',
      'inicio-feed',
    ];
    final indice = ordem.indexOf(chave);
    return CardAnimadoEleganteEstudos(
      chaveCard: '$chave$sufixoChave',
      indice: indice < 0 ? 0 : indice,
      raio: raio,
      child: LayoutBuilder(builder: (context, boxCard) {
        final larguraCena =
            deitado ? 76.0 : math.min(104.0, boxCard.maxWidth * .44);
        return Stack(clipBehavior: Clip.none, children: [
          Positioned.fill(
            child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: Key('$chave$sufixoChave'),
          borderRadius: BorderRadius.circular(raio),
          onTap: onTap,
          hoverColor: Colors.white.withValues(alpha: .08),
          focusColor: Colors.white.withValues(alpha: .12),
          child: Ink(
            width: double.infinity,
            height: double.infinity,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  corFundoBrancoEstudos(shadeVacatio(cor, .22)),
                  corFundoBrancoEstudos(cor),
                  shadeVacatio(corFundoBrancoEstudos(cor), -.22),
                ],
                stops: const [0, .55, 1],
              ),
              borderRadius: BorderRadius.circular(raio),
              boxShadow: const [AnimacaoCardEleganteEstudos.sombraCard],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(raio),
              child: Stack(children: [
                  Positioned(
                    right: -8,
                    bottom: -8,
                    child: IgnorePointer(
                      child: Icon(_icone,
                          size: deitado ? 64 : 80,
                          color: Colors.white.withValues(alpha: .15)),
                    ),
                  ),
                  Positioned.fill(
                    child: IgnorePointer(
                      child: MediaQuery.withClampedTextScaling(
                        minScaleFactor: 1,
                        maxScaleFactor: 1.3,
                        child: Padding(
                          // Titulo um pouco mais alto no card
                          // compacto, ordem de Wesley em
                          // 2026-12-23: respiro de baixo 14.
                          padding: EdgeInsets.fromLTRB(
                              10, 10, 10, deitado ? 14 : 10),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Sem icone branco no canto superior esquerdo, ordem de Wesley em 2026-12-25.
                              const Spacer(),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(titulo,
                                            maxLines: 1,
                                            softWrap: false,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                                fontFamily: 'PlusJakartaSans',
                                                color: Colors.white,
                                                fontSize: deitado
                                                    // Fonte responsiva um
                                                    // pouco maior, ordem
                                                    // de Wesley em
                                                    // 2026-12-23: cresce
                                                    // com a largura do
                                                    // card, teto 18.
                                                    ? (boxCard.maxWidth *
                                                            .129)
                                                        .clamp(16.0, 18.0)
                                                    : 18,
                                                letterSpacing: -.4,
                                                height: 1,
                                                fontWeight: FontWeight.w600,
                                                shadows:
                                                    sombrasContornoTituloCardEstudos)),
                                      ],
                                    ),
                                  ),
                                  const Padding(
                                    padding: EdgeInsets.only(bottom: 2),
                                    child: Icon(Icons.chevron_right,
                                        size: 14, color: Color(0xB3FFFFFF)),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ]),
            ),
          ),
        ),
          ),
          ),
          // Cena fora do recorte do fundo: no Pratique ela
          // vaza 16 acima do topo, igual Ferramentas, sem
          // tag, branco e cor propria do card, sombra do
          // card sem contorno claro.
          Positioned(
            right: 0,
            top: deitado ? -16 : 0,
            child: IgnorePointer(
              child: RepaintBoundary(
                key: Key('$chave-cena$sufixoChave'),
                child: _CenaAnimadaInicio(
                    cena: cena,
                    tamanho: larguraCena,
                    cor: cor,
                    sufixoChave: sufixoChave),
              ),
            ),
          ),
        ]);
      }),
    );
  }
}

/// Cena 2D parada de cada card, regra 587. Professor, Chat
/// Juridico e Biblioteca usam os personagens oficiais parados.
/// O resto e desenho em codigo no quadro final completo, sem
/// flutuacao, sem relogio e sem repaint de animacao.
class _CenaAnimadaInicio extends StatelessWidget {
  const _CenaAnimadaInicio(
      {required this.cena,
      required this.tamanho,
      required this.cor,
      this.sufixoChave = ''});
  final _CenaInicio cena;
  final double tamanho;
  final Color cor;
  final String sufixoChave;

  @override
  Widget build(BuildContext context) =>
      RepaintBoundary(child: _conteudo(context));

  Widget _conteudo(BuildContext context) {
    if (cena == _CenaInicio.professor) {
      return SizedBox(
        width: tamanho,
        height: tamanho,
        child: FittedBox(
          fit: BoxFit.contain,
          child: PersonagemProfessor2D(
              key: Key('inicio-professor-personagem$sufixoChave'),
              falando: false,
              ouvindo: true,
              tamanho: 190,
              animar: false),
        ),
      );
    }
    if (cena == _CenaInicio.chatJuridico) {
      return SizedBox(
        width: tamanho,
        height: tamanho,
        child: FittedBox(
          fit: BoxFit.contain,
          child: PersonagemChatJuridico2D(
              key: Key('inicio-chat-juridico-personagem$sufixoChave'),
              tamanho: 190),
        ),
      );
    }
    return SizedBox(
      width: tamanho,
      height: tamanho,
      child: CustomPaint(
        painter: _CenaInicioPainter(cena, 1, cor: cor),
      ),
    );
  }
}

class _CenaInicioPainter extends CustomPainter {
  _CenaInicioPainter(this.cena, this.t, {required this.cor});
  final _CenaInicio cena;
  final double t;
  final Color cor;

  double get onda => math.sin(t * math.pi * 2);
  double get onda2 => math.sin(t * math.pi * 4 + .7);

  // Padrao dos cards do Inicio, ordem de Mason em 2026-12-19:
  // relogio unico de 5,2s, um objeto central e um gesto tipico
  // com comeco, meio e fim, sem poluir com muitos elementos.
  // Questões o lapis responde, Flashcards embaralha e vira,
  // Simulados o tempo corre e Lições a trilha avanca.
  double _fase(double inicio, double fim) =>
      ((t - inicio) / (fim - inicio)).clamp(0.0, 1.0);
  double _suave(double v) => v * v * (3 - 2 * v);

  Paint _p(Color c, [double largura = 1]) => Paint()
    ..color = c
    ..strokeWidth = largura
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  void _icone(Canvas canvas, IconData icone, Offset centro, double tamanho,
      Color cor) {
    final tp = TextPainter(
      text: TextSpan(
        text: String.fromCharCode(icone.codePoint),
        style: TextStyle(
          fontFamily: icone.fontFamily,
          package: icone.fontPackage,
          fontSize: tamanho,
          color: cor,
          shadows: [
            Shadow(
                color: Colors.black.withValues(alpha: .34),
                blurRadius: tamanho * .14,
                offset: Offset(0, tamanho * .055)),
            Shadow(
                color: Colors.white.withValues(alpha: .22),
                blurRadius: tamanho * .08,
                offset: Offset(0, -tamanho * .025)),
          ],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, centro - Offset(tp.width / 2, tp.height / 2));
  }

  /// Elementos tematicos subindo pelas laterais, nunca bolhas no meio.
  /// Pilulas usa notas de musica e Filmes usa simbolos juridicos.
  void _elementosSubindo(
      Canvas canvas, Size size, List<IconData> icones, Color cor) {
    const pistas = [.13, .29, .71, .87];
    for (var i = 0; i < pistas.length; i++) {
      final fase = (t * .72 + i * .23) % 1;
      final balanco = math.sin((fase * 2 + i * .37) * math.pi) * 4;
      final x = size.width * pistas[i] + balanco;
      final y = size.height * (.92 - fase * .78);
      final alfa = math.sin(fase * math.pi).clamp(0.0, 1.0);
      final tamanho = 17.0 + (i % 2) * 5 + alfa * 3;
      _icone(canvas, icones[i % icones.length], Offset(x, y), tamanho,
          cor.withValues(alpha: .18 + alfa * .62));
    }
  }

  void _notasMusicaSubindo(Canvas canvas, Size size) => _elementosSubindo(
        canvas,
        size,
        const [
          Icons.music_note,
          Icons.library_music_outlined,
          Icons.music_note_outlined,
          Icons.queue_music,
        ],
        const Color(0xFFFDE68A),
      );

  void _elementosJuridicosSubindo(Canvas canvas, Size size) =>
      _elementosSubindo(
        canvas,
        size,
        const [
          Icons.balance_outlined,
          Icons.gavel_outlined,
          Icons.menu_book_outlined,
          Icons.account_balance_outlined,
        ],
        const Color(0xFFBAE6FD),
      );

  Paint _gradiente(Rect rect, List<Color> cores,
          {Alignment inicio = Alignment.topLeft,
          Alignment fim = Alignment.bottomRight}) =>
      Paint()
        ..shader = LinearGradient(begin: inicio, end: fim, colors: cores)
            .createShader(rect);

  void _sombra(Canvas canvas, Size size, double flutua) {
    // Sombra de contato suave em tres camadas, reagindo a altura do
    // objeto: subiu, sombra menor e mais clara; desceu, maior e escura.
    final alturaObjeto = (-flutua / (size.height * .02)).clamp(-1.0, 1.0);
    final escala = 1 - alturaObjeto * .10;
    final forca = 1 - alturaObjeto * .22;
    for (final (largura, altura, alfa, desfoque) in [
      (.74 * escala, .13 * escala, .13 * forca, 13.0),
      (.62 * escala, .10 * escala, .20 * forca, 8.0),
      (.42 * escala, .065 * escala, .24 * forca, 4.0),
    ]) {
      canvas.drawOval(
        Rect.fromCenter(
            center: Offset(size.width * .52, size.height * .90),
            width: size.width * largura,
            height: size.height * altura),
        Paint()
          ..color = Colors.black.withValues(alpha: alfa)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, desfoque),
      );
    }
  }

  void _fundoProfundidade(Canvas canvas, Size size) {
    // Colunas ao fundo, desfocadas pela transparencia, dao palco juridico.
    for (var i = 0; i < 3; i++) {
      final x = size.width * (.16 + i * .30);
      final coluna = Rect.fromLTWH(
          x, size.height * .16, size.width * .055, size.height * .68);
      canvas.drawRRect(
          RRect.fromRectAndRadius(coluna, const Radius.circular(5)),
          _gradiente(coluna, [
            Colors.white.withValues(alpha: .15),
            Colors.white.withValues(alpha: .025),
          ], inicio: Alignment.centerLeft, fim: Alignment.centerRight));
      canvas.drawRect(
          Rect.fromLTWH(x - 3, size.height * .13, coluna.width + 6, 5),
          _p(Colors.white.withValues(alpha: .13)));
    }
  }

  void _detalhesRealistas(Canvas canvas, Size size, double flutua) {
    switch (cena) {
      case _CenaInicio.filmes:
        final feixe = Path()
          ..moveTo(size.width * .20, size.height * .28 + flutua)
          ..lineTo(size.width * .84, size.height * .20 + flutua)
          ..lineTo(size.width * .84, size.height * .72 + flutua)
          ..lineTo(size.width * .20, size.height * .68 + flutua)
          ..close();
        canvas.drawPath(
            feixe,
            Paint()
              ..shader = LinearGradient(colors: [
                Colors.white.withValues(alpha: .02),
                const Color(0xFF67E8F9).withValues(alpha: .10),
              ]).createShader(Offset.zero & size));
        canvas.drawRRect(
            RRect.fromRectAndRadius(
                Rect.fromLTWH(size.width * .24, size.height * .76 + flutua,
                    size.width * .52, 5),
                const Radius.circular(99)),
            _p(Colors.white.withValues(alpha: .28)));
        canvas.drawRRect(
            RRect.fromRectAndRadius(
                Rect.fromLTWH(size.width * .24, size.height * .76 + flutua,
                    size.width * (.20 + onda.abs() * .08), 5),
                const Radius.circular(99)),
            _p(const Color(0xFFFDE68A)));
      case _CenaInicio.audioaulas:
        for (var i = 0; i < 3; i++) {
          canvas.drawArc(
              Rect.fromCircle(
                  center: Offset(size.width * .52, size.height * .47 + flutua),
                  radius: size.width * (.31 + i * .055)),
              -.62,
              1.24,
              false,
              _p(const Color(0xFFFDE68A).withValues(alpha: .34 - i * .08),
                  2.4)
                ..style = PaintingStyle.stroke);
        }
        canvas.drawArc(
            Rect.fromCircle(
                center: Offset(size.width * .52, size.height * .43 + flutua),
                radius: size.width * .205),
            math.pi * 1.08,
            math.pi * .72,
            false,
            _p(const Color(0xFF2B211C), 10)..style = PaintingStyle.stroke);
      case _CenaInicio.videoaulas:
        canvas.drawRRect(
            RRect.fromRectAndRadius(
                Rect.fromLTWH(size.width * .43, size.height * .73 + flutua,
                    size.width * .18, size.height * .07),
                const Radius.circular(4)),
            _p(const Color(0xFF1F2937)));
        canvas.drawRRect(
            RRect.fromRectAndRadius(
                Rect.fromLTWH(size.width * .30, size.height * .80 + flutua,
                    size.width * .44, 6),
                const Radius.circular(99)),
            _p(Colors.black.withValues(alpha: .38)));
        canvas.drawRRect(
            RRect.fromRectAndRadius(
                Rect.fromLTWH(size.width * .22, size.height * .64 + flutua,
                    size.width * .60, 5),
                const Radius.circular(99)),
            _p(Colors.white.withValues(alpha: .24)));
        canvas.drawRRect(
            RRect.fromRectAndRadius(
                Rect.fromLTWH(size.width * .22, size.height * .64 + flutua,
                    size.width * (.24 + onda.abs() * .10), 5),
                const Radius.circular(99)),
            _p(const Color(0xFFE61942)));
      case _CenaInicio.resumos:
        for (var i = 0; i < 4; i++) {
          canvas.drawLine(
              Offset(size.width * (.27 + i * .012),
                  size.height * (.82 + i * .018) + flutua),
              Offset(size.width * .72,
                  size.height * (.82 + i * .018) + flutua),
              _p(Colors.white.withValues(alpha: .34 - i * .05), 1.6));
        }
      default:
        break;
    }
  }

  void _livro(Canvas canvas, Size size, Color capa, Color detalhe) {
    final flutua = onda * size.height * .018;
    final rect = RRect.fromRectAndRadius(
      Rect.fromLTWH(size.width * .24, size.height * .20 + flutua,
          size.width * .52, size.height * .66),
      const Radius.circular(10),
    );
    canvas.drawRRect(
        rect.shift(const Offset(5, 7)),
        Paint()
          ..color = Colors.black.withValues(alpha: .30)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7));
    canvas.drawRRect(
        rect,
        _gradiente(rect.outerRect, [
          Color.lerp(capa, Colors.white, .24)!,
          capa,
          Color.lerp(capa, Colors.black, .34)!,
        ]));
    canvas.drawRect(
        Rect.fromLTWH(size.width * .24, size.height * .20 + flutua,
            size.width * .045, size.height * .66),
        _p(Colors.black.withValues(alpha: .24)));
    canvas.drawRect(
        Rect.fromLTWH(size.width * .292, size.height * .20 + flutua, 2,
            size.height * .66),
        _p(Colors.white.withValues(alpha: .34)));
    final pagina = RRect.fromRectAndRadius(
      Rect.fromLTWH(size.width * .31, size.height * .25 + flutua,
          size.width * .38, size.height * .56),
      const Radius.circular(7),
    );
    canvas.drawRRect(
        pagina,
        _gradiente(pagina.outerRect, [
          Colors.white,
          const Color(0xFFF5EFE0),
          const Color(0xFFE7DCC3),
        ]));
    for (var i = 0; i < 3; i++) {
      canvas.drawLine(
          Offset(size.width * .70, size.height * (.30 + i * .16) + flutua),
          Offset(size.width * .745, size.height * (.32 + i * .16) + flutua),
          _p(Colors.white.withValues(alpha: .52), 1.5));
    }
    for (var i = 0; i < 4; i++) {
      final y = size.height * (.38 + i * .10) + flutua;
      canvas.drawLine(
        Offset(size.width * .37, y),
        Offset(size.width * (.63 - (i.isOdd ? .08 : 0)), y),
        _p(detalhe.withValues(alpha: .55), 3),
      );
    }
    _icone(canvas, Icons.balance_outlined,
        Offset(size.width * .50, size.height * .31 + flutua), 25, detalhe);
  }

  // Padrao unico Pratique e fixe igual Ferramentas, ordem de
  // Mason em 2026-12-21: a cena trabalha so branco e a cor
  // propria do card, claro branco, cor do card e escuro
  // shadeVacatio(cor, -.35), a mesma regua do elemento
  // vazado de Ferramentas. Sem creme, dourado, verde ou
  // cinza soltos. Um gesto grande por card, chapado e sem
  // contorno claro, sombra projetada chapada sem blur para
  // nao derrubar FPS: responder, virar, cronometrar, avancar.
  Color get _claro => Colors.white;
  Color get _escuro => shadeVacatio(cor, -.35);

  void _letra(Canvas canvas, String letra, Offset centro, double tamanho,
      Color cor) {
    final tp = TextPainter(
      text: TextSpan(
        text: letra,
        style: TextStyle(
            fontSize: tamanho,
            height: 1,
            fontWeight: FontWeight.w400,
            color: cor),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, centro - Offset(tp.width / 2, tp.height / 2));
  }

  RRect _papel(Canvas canvas, Rect rect, double raio) {
    final papel = RRect.fromRectAndRadius(rect, Radius.circular(raio));
    canvas.drawRRect(papel.shift(Offset(rect.width * .05, rect.height * .06)),
        _p(_escuro.withValues(alpha: .28)));
    canvas.drawRRect(papel, _p(_claro));
    return papel;
  }

  void _certo(Canvas canvas, Offset centro, double r, double progresso,
      Color cor) {
    if (progresso <= 0) return;
    final a = centro + Offset(-r * .55, r * .05);
    final b = centro + Offset(-r * .12, r * .48);
    final d = centro + Offset(r * .62, -r * .52);
    final caminho = Path()..moveTo(a.dx, a.dy);
    if (progresso <= .4) {
      final meio = Offset.lerp(a, b, progresso / .4)!;
      caminho.lineTo(meio.dx, meio.dy);
    } else {
      caminho.lineTo(b.dx, b.dy);
      final meio = Offset.lerp(b, d, (progresso - .4) / .6)!;
      caminho.lineTo(meio.dx, meio.dy);
    }
    canvas.drawPath(
        caminho, _p(cor, r * .34)..style = PaintingStyle.stroke);
  }

  void _cenaQuestoesNova(Canvas canvas, Size size, double flutua) {
    final u = size.width / 100;
    final marca = _suave(_fase(.30, .68));
    final levanta = _suave(_fase(.84, 1));
    canvas.save();
    canvas.translate(size.width * .46, size.height * .53 + flutua);
    canvas.rotate(-.07 + onda * .014);
    final rect = Rect.fromCenter(
        center: Offset.zero, width: 62 * u, height: 76 * u);
    _papel(canvas, rect, 11 * u);
    // Cabecalho da prova com interrogacao grande.
    final topo = RRect.fromRectAndCorners(
      Rect.fromLTWH(rect.left, rect.top, rect.width, 17 * u),
      topLeft: Radius.circular(11 * u),
      topRight: Radius.circular(11 * u),
    );
    canvas.drawRRect(
        topo,
        _p(_escuro));
    _letra(canvas, '?', Offset(-19 * u, -29.5 * u), 17 * u, Colors.white);
    canvas.drawLine(Offset(-8 * u, -32 * u), Offset(20 * u, -32 * u),
        _p(Colors.white.withValues(alpha: .9), 3.6 * u));
    canvas.drawLine(Offset(-8 * u, -25 * u), Offset(12 * u, -25 * u),
        _p(Colors.white.withValues(alpha: .65), 3.2 * u));
    // Tres alternativas grandes, a do meio acende e ganha certo.
    const letras = ['A', 'B', 'C'];
    for (var i = 0; i < 3; i++) {
      final y = (-8 + i * 19) * u;
      final certa = i == 1;
      if (certa) {
        final faixa = RRect.fromRectAndRadius(
            Rect.fromLTWH(-27 * u, y - 8.5 * u, 54 * u, 17 * u),
            Radius.circular(8 * u));
        canvas.drawRRect(
            faixa,
            _p(cor.withValues(alpha: .18 + .30 * marca)));
        canvas.drawRRect(
            faixa,
            _p(_escuro.withValues(alpha: .35 + .65 * marca), 1.8 * u)
              ..style = PaintingStyle.stroke);
      }
      final centro = Offset(-18 * u, y);
      canvas.drawCircle(
          centro,
          7.2 * u,
          _p(certa
              ? Color.lerp(cor.withValues(alpha: .18), _escuro, marca)!
              : cor.withValues(alpha: .18)));
      if (certa && marca > .15) {
        _certo(canvas, centro, 6.4 * u, (marca - .15) / .85, Colors.white);
      } else {
        _letra(canvas, letras[i], centro, 9 * u,
            certa ? _escuro : _escuro.withValues(alpha: .55));
      }
      canvas.drawLine(Offset(-7 * u, y - 2.4 * u),
          Offset((certa ? 21 : 16 - i * 3) * u, y - 2.4 * u),
          _p(_escuro.withValues(alpha: certa ? .82 : .48), 3.8 * u));
      canvas.drawLine(Offset(-7 * u, y + 3.6 * u),
          Offset((certa ? 13 : 9) * u, y + 3.6 * u),
          _p(_escuro.withValues(alpha: .35), 3 * u));
    }
    canvas.restore();
    // Lapis grande apontando para a alternativa certa.
    final ponta = Offset(size.width * .70 + levanta * 14 * u,
        size.height * .62 + flutua - levanta * 12 * u);
    canvas.save();
    canvas.translate(ponta.dx, ponta.dy);
    canvas.rotate(-.78 + onda * .03 - levanta * .15);
    final corpo = RRect.fromRectAndRadius(
        Rect.fromLTWH(-5.5 * u, -46 * u, 11 * u, 42 * u),
        Radius.circular(4 * u));
    canvas.drawRRect(
        corpo.shift(Offset(3 * u, 4 * u)),
        _p(_escuro.withValues(alpha: .30)));
    canvas.drawRRect(
        corpo,
        _p(_escuro));
    canvas.drawRect(Rect.fromLTWH(-5.5 * u, -46 * u, 11 * u, 7 * u),
        _p(_claro));
    final grafite = Path()
      ..moveTo(-5.5 * u, -4 * u)
      ..lineTo(5.5 * u, -4 * u)
      ..lineTo(0, 9 * u)
      ..close();
    canvas.drawPath(grafite, _p(_claro));
    canvas.drawCircle(Offset(0, 6.4 * u), 2.2 * u, _p(_escuro));
    canvas.restore();
  }

  void _cenaFlashcardsNova(Canvas canvas, Size size, double flutua) {
    final u = size.width / 100;
    final centro = Offset(size.width * .50, size.height * .54 + flutua);
    final abre = math.sin(_suave(_fase(.04, .36)) * math.pi);
    final vira = _suave(_fase(.44, .72));
    final fecha = _suave(_fase(.87, 1));
    final leque = abre * (1 - fecha);
    void cartao(double dx, double giro, Color fundo,
        {double escalaX = 1, bool verso = false, bool frente = false}) {
      canvas.save();
      canvas.translate(centro.dx + dx, centro.dy);
      canvas.rotate(giro);
      canvas.scale(escalaX.abs().clamp(.05, 1.0), 1);
      final rect = Rect.fromCenter(
          center: Offset.zero, width: 64 * u, height: 50 * u);
      if (frente) {
        _papel(canvas, rect, 12 * u);
        canvas.drawRRect(
            RRect.fromRectAndRadius(rect, Radius.circular(12 * u)),
            _p(_escuro.withValues(alpha: .35), 2 * u)
              ..style = PaintingStyle.stroke);
      } else {
        final forma =
            RRect.fromRectAndRadius(rect, Radius.circular(12 * u));
        canvas.drawRRect(forma.shift(Offset(3 * u, 5 * u)),
            _p(_escuro.withValues(alpha: .25)));
        canvas.drawRRect(forma, _p(fundo));
      }
      if (frente && verso) {
        canvas.drawCircle(Offset(0, -8 * u), 13 * u,
            _p(_escuro));
        _certo(canvas, Offset(0, -8 * u), 10 * u, 1, Colors.white);
        canvas.drawLine(Offset(-17 * u, 13 * u), Offset(17 * u, 13 * u),
            _p(cor.withValues(alpha: .75), 4 * u));
        canvas.drawLine(Offset(-11 * u, 20 * u), Offset(11 * u, 20 * u),
            _p(_escuro.withValues(alpha: .35), 3.4 * u));
      } else if (frente) {
        _letra(canvas, '?', Offset(0, -7 * u), 34 * u,
            _escuro);
        canvas.drawLine(Offset(-17 * u, 15 * u), Offset(17 * u, 15 * u),
            _p(cor.withValues(alpha: .55), 4 * u));
      }
      canvas.restore();
    }

    cartao(-24 * u * leque, -.34 * leque - .05, _claro.withValues(alpha: .55));
    cartao(24 * u * leque, .34 * leque + .05, _claro.withValues(alpha: .80));
    cartao(0, -.03 + onda * .016, Colors.white,
        escalaX: math.cos(vira * math.pi), verso: vira > .5, frente: true);
  }

  void _cenaSimuladosNova(Canvas canvas, Size size, double flutua) {
    final u = size.width / 100;
    final progresso = _suave(_fase(.08, .84));
    canvas.save();
    canvas.translate(size.width * .44, size.height * .54 + flutua);
    canvas.rotate(.045 + onda * .012);
    final rect = Rect.fromCenter(
        center: Offset.zero, width: 60 * u, height: 76 * u);
    _papel(canvas, rect, 11 * u);
    final topo = RRect.fromRectAndCorners(
      Rect.fromLTWH(rect.left, rect.top, rect.width, 16 * u),
      topLeft: Radius.circular(11 * u),
      topRight: Radius.circular(11 * u),
    );
    canvas.drawRRect(
        topo,
        _p(_escuro));
    _icone(canvas, Icons.assignment_outlined, Offset(-18 * u, -30 * u),
        17 * u, Colors.white);
    canvas.drawLine(Offset(-7 * u, -33 * u), Offset(19 * u, -33 * u),
        _p(Colors.white.withValues(alpha: .9), 3.6 * u));
    canvas.drawLine(Offset(-7 * u, -26 * u), Offset(11 * u, -26 * u),
        _p(Colors.white.withValues(alpha: .65), 3.2 * u));
    for (var i = 0; i < 3; i++) {
      final y = (-7 + i * 17) * u;
      final feito = progresso * 3 > i;
      canvas.drawCircle(Offset(-18 * u, y), 7 * u,
          _p(feito ? _escuro : cor.withValues(alpha: .18)));
      if (feito) {
        _certo(canvas, Offset(-18 * u, y), 6 * u, 1, Colors.white);
      } else {
        _letra(canvas, '${i + 1}', Offset(-18 * u, y), 9 * u,
            _escuro);
      }
      canvas.drawLine(Offset(-7 * u, y - 2.4 * u),
          Offset((19 - i * 4) * u, y - 2.4 * u),
          _p(_escuro.withValues(alpha: .72), 3.8 * u));
      canvas.drawLine(Offset(-7 * u, y + 3.6 * u), Offset(9 * u, y + 3.6 * u),
          _p(_escuro.withValues(alpha: .35), 3 * u));
    }
    // Barra de progresso da prova.
    final barra = RRect.fromRectAndRadius(
        Rect.fromLTWH(-22 * u, 29 * u, 44 * u, 6.5 * u),
        Radius.circular(99));
    canvas.drawRRect(barra, _p(cor.withValues(alpha: .18)));
    if (progresso > 0) {
      canvas.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromLTWH(-22 * u, 29 * u, 44 * u * progresso, 6.5 * u),
              Radius.circular(99)),
          _p(cor));
    }
    canvas.restore();
    // Cronometro grande sobreposto, o tempo e a mensagem.
    final relogio = Offset(size.width * .79, size.height * .28 + flutua);
    final raio = 19 * u;
    canvas.drawCircle(
        relogio + Offset(3 * u, 5 * u),
        raio,
        _p(_escuro.withValues(alpha: .34)));
    canvas.drawRect(
        Rect.fromCenter(
            center: relogio + Offset(0, -raio - 3 * u),
            width: 10 * u,
            height: 6 * u),
        _p(_escuro));
    canvas.drawCircle(relogio, raio, _p(_claro));
    canvas.drawCircle(relogio, raio,
        _p(_escuro, 4.4 * u)..style = PaintingStyle.stroke);
    for (var i = 0; i < 4; i++) {
      final angulo = i * math.pi / 2;
      canvas.drawLine(
          relogio + Offset(math.cos(angulo), math.sin(angulo)) * raio * .72,
          relogio + Offset(math.cos(angulo), math.sin(angulo)) * raio * .88,
          _p(_escuro.withValues(alpha: .45), 2.6 * u));
    }
    final ponteiro = -math.pi / 2 + t * math.pi * 2;
    canvas.drawLine(
        relogio,
        relogio +
            Offset(math.cos(ponteiro), math.sin(ponteiro)) * raio * .68,
        _p(cor, 4 * u));
    canvas.drawCircle(relogio, 3.6 * u, _p(_escuro));
    final selo = Offset(size.width * .82, size.height * .78 + onda2 * 2 * u);
    final popSelo = _suave(_fase(.80, .94));
    canvas.drawCircle(selo, 13 * u * (.55 + .45 * popSelo),
        _p(_escuro.withValues(alpha: .35 + .65 * popSelo)));
    _certo(canvas, selo, 9 * u, popSelo, Colors.white);
  }

  void _cenaLicoesNova(Canvas canvas, Size size, double flutua) {
    final u = size.width / 100;
    final avanco = _suave(_fase(.06, .86));
    final degraus = [
      Offset(size.width * .24, size.height * .78 + flutua),
      Offset(size.width * .50, size.height * .56 + flutua),
      Offset(size.width * .76, size.height * .34 + flutua),
    ];
    // Trilha pontilhada ligando os degraus.
    for (var i = 0; i < 2; i++) {
      for (var j = 0; j < 5; j++) {
        final pos = Offset.lerp(degraus[i], degraus[i + 1], j / 4)!;
        final aceso = avanco * 2 >= i + j / 4;
        canvas.drawCircle(
            pos,
            2.4 * u,
            _p(aceso
                ? _claro
                : _claro.withValues(alpha: .38)));
      }
    }
    for (var i = 0; i < 3; i++) {
      final aceso = avanco * 2 >= i;
      final pulso = aceso
          ? 1 + math.sin(_fase(.06 + i * .4, .3 + i * .4) * math.pi) * .10
          : 1.0;
      final rect = Rect.fromCenter(
          center: degraus[i] + Offset(0, 10 * u),
          width: 34 * u * pulso,
          height: 15 * u);
      final forma = RRect.fromRectAndRadius(rect, Radius.circular(7 * u));
      canvas.drawRRect(
          forma.shift(Offset(2 * u, 4 * u)),
          _p(_escuro.withValues(alpha: .30)));
      // Degrau aceso escuro da cor do card com certo branco,
      // apagado branco translucido, alternando igual aos nos
      // de Mapas Mentais em Ferramentas.
      canvas.drawRRect(
          forma,
          _p(aceso ? _escuro : _claro.withValues(alpha: .45)));
      if (i < 2) {
        _certo(canvas, degraus[i] + Offset(0, 10 * u), 7 * u,
            aceso ? 1 : .35, aceso ? _claro : _escuro);
      }
    }
    // Trofeu no ultimo degrau, a recompensa do passo a passo.
    final trofeu = degraus[2] + Offset(0, -8 * u);
    _icone(canvas, Icons.emoji_events, trofeu, 30 * u, _claro);
    final posLuz = avanco < .5
        ? Offset.lerp(degraus[0], degraus[1], avanco * 2)!
        : Offset.lerp(degraus[1], degraus[2], (avanco - .5) * 2)!;
    canvas.drawCircle(posLuz, 8 * u, _p(_claro.withValues(alpha: .30)));
    canvas.drawCircle(posLuz, 3.6 * u, _p(_claro));
  }


  @override
  void paint(Canvas canvas, Size size) {
    // Pratique e fixe chapado igual Ferramentas: sem halo,
    // faisca, estrela, seta de virar, colunas, sombra de contato
    // contato nem luz final disputando o
    // quadro, so branco e cor propria do card. Tambem e FPS.
    final pratique = cena == _CenaInicio.questoes ||
        cena == _CenaInicio.flashcards ||
        cena == _CenaInicio.simulados ||
        cena == _CenaInicio.licoes;
    if (!pratique) _fundoProfundidade(canvas, size);
    final flutua = onda * size.height * .02;
    if (!pratique) _sombra(canvas, size, flutua);
    final centro = Offset(size.width * .52, size.height * .52 + flutua);
    switch (cena) {
      case _CenaInicio.questoes:
        _cenaQuestoesNova(canvas, size, flutua);
      case _CenaInicio.simulados:
        _cenaSimuladosNova(canvas, size, flutua);
      case _CenaInicio.flashcards:
        _cenaFlashcardsNova(canvas, size, flutua);
      case _CenaInicio.licoes:
        _cenaLicoesNova(canvas, size, flutua);
      case _CenaInicio.pilulas:
        canvas.save();
        canvas.translate(centro.dx + onda2 * 1.6, centro.dy);
        canvas.rotate(-.65 + onda * .045);
        final capsula = RRect.fromRectAndRadius(
            Rect.fromCenter(
                center: Offset.zero,
                width: size.width * .72,
                height: size.height * .34),
            const Radius.circular(999));
        canvas.drawRRect(
            capsula.shift(const Offset(5, 9)),
            Paint()
              ..color = Colors.black.withValues(alpha: .34)
              ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8));
        canvas.drawRRect(
            capsula,
            _gradiente(capsula.outerRect, [
              Colors.white,
              const Color(0xFFF8FAFC),
              const Color(0xFFCBD5E1),
            ], inicio: Alignment.topCenter, fim: Alignment.bottomCenter));
        canvas.save();
        canvas.clipRRect(capsula);
        final metade = Rect.fromLTWH(0, -size.height * .2, size.width * .4,
            size.height * .4);
        canvas.drawRect(
            metade,
            _gradiente(metade, [
              const Color(0xFFFBBF24),
              const Color(0xFFF59E0B),
              const Color(0xFFB45309),
            ], inicio: Alignment.topCenter, fim: Alignment.bottomCenter));
        canvas.drawRRect(
            RRect.fromRectAndRadius(
                Rect.fromLTWH(-size.width * .30, -size.height * .145,
                    size.width * .48, size.height * .055),
                const Radius.circular(999)),
            _p(Colors.white.withValues(alpha: .62)));
        canvas.restore();
        canvas.drawRRect(
            capsula,
            _p(Colors.white.withValues(alpha: .52), 1.4)
              ..style = PaintingStyle.stroke);
        canvas.restore();
        _icone(canvas, Icons.play_arrow,
            Offset(size.width * .52, size.height * .52 + flutua), 34,
            const Color(0xFF5B21B6));
        _notasMusicaSubindo(canvas, size);
      case _CenaInicio.filmes:
        final tela = RRect.fromRectAndRadius(
          Rect.fromLTWH(size.width * .16, size.height * .24 + flutua,
              size.width * .68, size.height * .48),
          const Radius.circular(14),
        );
        canvas.drawRRect(
            tela.shift(const Offset(5, 9)),
            Paint()
              ..color = Colors.black.withValues(alpha: .36)
              ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8));
        canvas.drawRRect(
            tela,
            _gradiente(tela.outerRect, [
              const Color(0xFF164E63),
              const Color(0xFF082F49),
              const Color(0xFF020617),
            ]));
        canvas.drawRRect(tela, _p(Colors.white.withValues(alpha: .85), 3)
          ..style = PaintingStyle.stroke);
        for (var i = 0; i < 5; i++) {
          final x = size.width * (.23 + i * .13);
          canvas.drawCircle(
              Offset(x, size.height * .31 + flutua), 4, _p(Colors.white));
          canvas.drawCircle(
              Offset(x, size.height * .65 + flutua), 4, _p(Colors.white));
        }
        _icone(canvas, Icons.play_circle_fill, centro, 52,
            const Color(0xFFFDE68A));
        _elementosJuridicosSubindo(canvas, size);
      case _CenaInicio.audioaulas:
        // Pessoa de fones ouvindo, notas flutuando.
        canvas.drawCircle(
            Offset(size.width * .52, size.height * .46 + flutua),
            size.width * .20,
            _p(const Color(0xFFF2C29B)));
        canvas.drawArc(
          Rect.fromCircle(
              center: Offset(size.width * .52, size.height * .46 + flutua),
              radius: size.width * .27),
          math.pi * 1.02,
          math.pi * .96,
          false,
          _p(const Color(0xFF451A03), 11)..style = PaintingStyle.stroke,
        );
        for (final lado in [-1, 1]) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromCenter(
                  center: Offset(size.width * (.52 + lado * .25),
                      size.height * .50 + flutua),
                  width: 24,
                  height: 42),
              const Radius.circular(12),
            ),
            _p(const Color(0xFF451A03)),
          );
        }
        for (final lado in [-1, 1]) {
          canvas.drawCircle(
              Offset(size.width * (.52 + lado * .07),
                  size.height * .45 + flutua),
              3.4,
              _p(const Color(0xFF451A03)));
        }
        canvas.drawArc(
          Rect.fromCircle(
              center: Offset(size.width * .52, size.height * .52 + flutua),
              radius: 13),
          .25,
          math.pi - .5,
          false,
          _p(const Color(0xFF451A03), 3.5)..style = PaintingStyle.stroke,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(size.width * .30, size.height * .68 + flutua,
                size.width * .44, size.height * .20),
            const Radius.circular(12),
          ),
          _p(const Color(0xFF92400E)),
        );
        _icone(
            canvas,
            Icons.music_note,
            Offset(size.width * .20, size.height * .28 + onda2 * 5),
            34,
            const Color(0xFFFDE68A));
        _icone(
            canvas,
            Icons.music_note,
            Offset(size.width * .84, size.height * .34 - onda2 * 5),
            27,
            Colors.white);
      case _CenaInicio.videoaulas:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(size.width * .14, size.height * .20 + flutua,
                size.width * .72, size.height * .52),
            const Radius.circular(16),
          ),
          _p(const Color(0xFF111827)),
        );
        _icone(canvas, Icons.play_circle_fill, centro, 58,
            const Color(0xFFE61942));
        _icone(
            canvas,
            Icons.balance_outlined,
            Offset(size.width * .80, size.height * .20 + onda2 * 3),
            30,
            const Color(0xFFFDE68A));
      case _CenaInicio.resumos:
        _livro(canvas, size, const Color(0xFF6D28D9),
            const Color(0xFF8B5CF6));
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(size.width * .36, size.height * .57 + flutua,
                size.width * .28, 13),
            const Radius.circular(4),
          ),
          _p(const Color(0xFFFDE68A).withValues(alpha: .85)),
        );
        _icone(
            canvas,
            Icons.edit_outlined,
            Offset(size.width * .82, size.height * .72 + onda2 * 4),
            34,
            const Color(0xFFFDE68A));
      case _CenaInicio.dicionario:
        _livro(canvas, size, const Color(0xFF1E40AF),
            const Color(0xFF2563EB));
        _icone(
            canvas,
            Icons.search,
            Offset(size.width * .80, size.height * .72 + onda2 * 4),
            40,
            const Color(0xFFFDE68A));
      case _CenaInicio.blog:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(size.width * .24, size.height * .18 + flutua,
                size.width * .52, size.height * .68),
            const Radius.circular(12),
          ),
          _p(Colors.white),
        );
        canvas.drawRect(
            Rect.fromLTWH(size.width * .24, size.height * .18 + flutua,
                size.width * .52, size.height * .20),
            _p(const Color(0xFFE11D48)));
        _icone(canvas, Icons.balance_outlined,
            Offset(size.width * .50, size.height * .28 + flutua), 28,
            Colors.white);
        for (var i = 0; i < 4; i++) {
          final y = size.height * (.48 + i * .09) + flutua;
          canvas.drawLine(Offset(size.width * .33, y),
              Offset(size.width * (.67 - (i.isOdd ? .10 : 0)), y),
              _p(const Color(0xFF9F1239).withValues(alpha: .50), 4));
        }
        _icone(
            canvas,
            Icons.edit_outlined,
            Offset(size.width * .84, size.height * .76 + onda2 * 4),
            32,
            const Color(0xFFFDE68A));
      case _CenaInicio.feed:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(size.width * .20, size.height * .22 + flutua,
                size.width * .60, size.height * .60),
            const Radius.circular(12),
          ),
          _p(Colors.white),
        );
        canvas.drawRect(
            Rect.fromLTWH(size.width * .28, size.height * .31 + flutua,
                size.width * .28, size.height * .20),
            _p(const Color(0xFFEA580C)));
        for (var i = 0; i < 3; i++) {
          final y = size.height * (.34 + i * .09) + flutua;
          canvas.drawLine(Offset(size.width * .61, y),
              Offset(size.width * .73, y),
              _p(const Color(0xFF9A3412).withValues(alpha: .55), 4));
        }
        for (var i = 0; i < 3; i++) {
          final y = size.height * (.60 + i * .08) + flutua;
          canvas.drawLine(Offset(size.width * .28, y),
              Offset(size.width * (.72 - (i.isOdd ? .12 : 0)), y),
              _p(const Color(0xFF9A3412).withValues(alpha: .45), 4));
        }
        _icone(
            canvas,
            Icons.campaign_outlined,
            Offset(size.width * .84, size.height * .24 + onda2 * 4),
            36,
            const Color(0xFFFDE68A));
      case _CenaInicio.professor:
      case _CenaInicio.chatJuridico:
        break;
    }
    if (!pratique) {
      _detalhesRealistas(canvas, size, flutua);
    }
  }

  @override
  bool shouldRepaint(_CenaInicioPainter old) =>
      old.t != t || old.cena != cena || old.cor != cor;
}

// Resumo da triagem no Inicio, regra 684, fundido aqui na
// correcao erro 1 da build 188 para a abertura nao crescer.


class ResumoTriagemInicio {
  const ResumoTriagemInicio({
    this.categoria,
    this.dorId,
    this.objetivoId,
    this.dificuldadeId,
    this.rotinaId,
  });

  final String? categoria;
  final String? dorId;
  final String? objetivoId;
  final String? dificuldadeId;
  final String? rotinaId;

  Map<String, dynamic> paraJson() => {
        'categoria': categoria,
        'dor': dorId,
        'objetivo': objetivoId,
        'dificuldade': dificuldadeId,
        'rotina': rotinaId,
      };

  factory ResumoTriagemInicio.deJson(Map dados) {
    String? texto(String campo) {
      final valor = dados[campo]?.toString().trim();
      return valor == null || valor.isEmpty ? null : valor;
    }

    return ResumoTriagemInicio(
      categoria: texto('categoria'),
      dorId: texto('dor'),
      objetivoId: texto('objetivo'),
      dificuldadeId: texto('dificuldade'),
      rotinaId: texto('rotina'),
    );
  }

  bool get vazio =>
      objetivoId == null && dificuldadeId == null && rotinaId == null;

  String? get materiaReforco => switch (dificuldadeId) {
        'constitucional' => 'Direito Constitucional',
        'penal' => 'Penal e Processo Penal',
        'civil' => 'Civil e Processo Civil',
        'administrativo_tributario' => 'Administrativo e Tributário',
        'trabalho_previdenciario' => 'Trabalho e Previdenciário',
        _ => null,
      };

  String? get metaRotina => switch (rotinaId) {
        '15min' => '15 minutos por dia',
        '30min' => '30 minutos por dia',
        '60min' => '1 hora por dia',
        '120min' => '2 horas ou mais por dia',
        'fins_de_semana' => 'blocos maiores nos fins de semana',
        _ => null,
      };

  /// Linha do card Licoes do dia. Nulo mantem o texto padrao.
  String? get textoLicoesDia {
    final meta = metaRotina;
    final materia = materiaReforco;
    if (meta != null && materia != null) {
      return 'Sua meta: $meta, com reforço em $materia';
    }
    if (meta != null) return 'Sua meta: $meta, um pouco todo dia';
    if (materia != null) return 'Reforço em $materia, um pouco todo dia';
    return switch (objetivoId) {
      'aprovacao' => 'Rumo à aprovação, um bloco por dia',
      'base' => 'Construindo a base, um bloco por dia',
      'fixacao' => 'Revisar e fixar, um bloco por dia',
      'constancia' => 'Constância vence: um bloco por dia',
      'pratica' => 'Segurança na prática, um bloco por dia',
      _ => null,
    };
  }

  /// Linha da secao Resumos em destaque. Nulo mantem o padrao.
  String? get textoResumos {
    final materia = materiaReforco;
    if (materia == null) return null;
    return 'Reforce $materia com os 8 métodos';
  }
}

String chaveResumoTriagemInicio(String userId) => 'triagem_resumo:$userId';

Future<void> salvarResumoTriagemInicio(
  String userId,
  ResumoTriagemInicio resumo,
) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        chaveResumoTriagemInicio(userId), jsonEncode(resumo.paraJson()));
    _cacheResumo = (userId: userId, futuro: Future.value(resumo));
  } catch (erro, stack) {
    registrarErroEstudos(erro, stack, 'triagem_resumo');
  }
}

({String userId, Future<ResumoTriagemInicio?> futuro})? _cacheResumo;

/// Uma leitura por conta e por abertura do aplicativo. O
/// Inicio monta com o texto padrao e troca a linha quando o
/// resumo volta, sem spinner e sem esperar rede.
Future<ResumoTriagemInicio?> carregarResumoTriagemInicio() {
  User? user;
  try {
    user = Supabase.instance.client.auth.currentUser;
  } catch (_) {
    return Future.value(null);
  }
  if (user == null) return Future.value(null);
  final cache = _cacheResumo;
  if (cache != null && cache.userId == user.id) return cache.futuro;
  final futuro = _carregar(user.id);
  _cacheResumo = (userId: user.id, futuro: futuro);
  return futuro;
}

Future<ResumoTriagemInicio?> _carregar(String userId) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final bruto = prefs.getString(chaveResumoTriagemInicio(userId));
    if (bruto != null) {
      final dados = jsonDecode(bruto);
      if (dados is Map) {
        final resumo = ResumoTriagemInicio.deJson(dados);
        if (!resumo.vazio) return resumo;
      }
    }
    final perfil = await Supabase.instance.client
        .from('profiles')
        .select(
            'categoria_perfil, objetivo_perfil, dificuldade_perfil, rotina_perfil, interesses')
        .eq('id', userId)
        .maybeSingle()
        .timeout(const Duration(seconds: 2));
    if (perfil == null) return null;
    final interesses = perfil['interesses'];
    final resumo = ResumoTriagemInicio(
      categoria: perfil['categoria_perfil']?.toString(),
      dorId: interesses is List && interesses.isNotEmpty
          ? interesses.first.toString()
          : null,
      objetivoId: perfil['objetivo_perfil']?.toString(),
      dificuldadeId: perfil['dificuldade_perfil']?.toString(),
      rotinaId: perfil['rotina_perfil']?.toString(),
    );
    if (resumo.vazio) return null;
    await salvarResumoTriagemInicio(userId, resumo);
    return resumo;
  } catch (erro, stack) {
    registrarErroEstudos(erro, stack, 'triagem_resumo');
    return null;
  }
}
