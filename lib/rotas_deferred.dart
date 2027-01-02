import 'dart:async';

import 'package:flutter/foundation.dart' show ValueListenable;

import 'package:material_ui/material_ui.dart';

import 'biblioteca_modelo.dart'
    show AbrirPdf, AbrirPdfLivro, LivroBiblioteca;
import 'feed_posts_modelo.dart' show PostResumidoFeed;
import 'horus_modelos.dart' show AbaHorus;
import 'meu_espaco_modelos.dart' show TipoItemMeuEspaco;
import 'player_modelos.dart' show EstudoAudioPlayerEstudos;
import 'transcricao_modelos.dart'
    show
        FraseTranscricaoEstudos,
        QuestaoVisualTranscricaoEstudos,
        TabelaTranscricaoEstudos;
import 'notificacoes_modelo.dart'
    show AbrirItemNotificacaoEstudos;
import 'modelos_lei.dart' show Artigo, Lei;
import 'livro_audio_resumo.dart'
    show AudiobookLivroClassico, ResumoLivroClassico;
import 'player_audio.dart' show FaixaAudioVacatio;
import 'player_global.dart' show PlayerGlobalVacatio;
import 'professor_modelos.dart' show LeiProfessor, ModoProfessor;
import 'transicoes_pagina.dart' show RotaPaginaEstudos;

import 'admin_cadastros.dart' deferred as admin_cadastros;
import 'admin_clientes.dart' deferred as admin_clientes;
import 'admin_funcoes.dart' deferred as admin_funcoes;
import 'atlas_juridico_admin.dart' deferred as atlas_admin;
import 'admin_horus.dart' deferred as admin_horus;
import 'admin_animacoes_motor1829.dart' deferred as admin_animacoes;
import 'animacao_joao_literal.dart' deferred as animacao_joao;
import 'direito_desenhado_admin.dart' deferred as direito_desenhado_admin;
import 'direito_desenhado_artigo5.dart' deferred as direito_desenhado_artigo5;
import 'direito_desenhado_artigos12.dart' deferred as direito_desenhado_artigos12;
import 'aulas_interativas.dart' deferred as aulas;
import 'estatisticas_pessoa.dart' deferred as estatisticas;
import 'grafo_explicacao.dart' deferred as grafo;
import 'jurisprudencia.dart' deferred as jurisprudencia;
import 'jurisprudencia_profunda.dart' deferred as jurisprudencia_profunda;
import 'lei_seca_audio.dart' deferred as lei_seca_audio;
import 'mapas_mentais_prime.dart' deferred as mapas_mentais;
import 'questoes_comentadas_audio.dart' deferred as questoes_comentadas_audio;
import 'sumulas_audio.dart' deferred as sumulas_audio;
import 'tutoriais.dart' deferred as tutoriais;
// Leva de 2026-12-23, ordem de Mason: Pilulas, Blog, Filmes,
// Offline, Audioaulas, Chat e Videoaulas fora da abertura.
import 'audioaulas.dart' deferred as audioaulas;
import 'audioaulas_menu.dart' deferred as audioaulas_menu;
import 'audioaulas_transcricao.dart' deferred as audioaulas_transcricao;
import 'blog.dart' deferred as blog;
import 'chat_juridico.dart' deferred as chat_juridico;
import 'filmes_juridicos.dart' deferred as filmes hide StatusFilmeRotulo;
import 'offline.dart' deferred as offline;
import 'pilulas.dart' deferred as pilulas;
import 'videoaulas.dart' deferred as videoaulas;
import 'artigo_praticar_cp.dart' deferred as artigo_praticar_cp;
import 'praticar_artigo.dart' deferred as praticar_artigo;
import 'audiobook_imersivo.dart' deferred as audiobook_imersivo;
import 'audiobooks_telas.dart' deferred as audiobooks_telas;
import 'biblioteca.dart' deferred as biblioteca;
import 'boletins.dart' deferred as boletins;
import 'conta.dart' deferred as conta;
import 'conta_planos.dart' deferred as conta_planos hide OrigemAssinaturaRotulo;
import 'dicionario.dart' deferred as dicionario;
import 'documentos_prime.dart' deferred as documentos_prime;
import 'estudar.dart' deferred as estudar;
import 'estudo.dart' deferred as estudo;
import 'estudos.dart' deferred as estudos;
import 'feed.dart' deferred as feed hide AreaNoticiaFeedX;
import 'feed_desktop.dart' deferred as feed_desktop;
import 'ferramentas.dart' deferred as ferramentas;
import 'flashcards_prime_pagina.dart' deferred as flashcards_pagina;
import 'horus.dart' deferred as horus;
import 'landing_page.dart' deferred as landing;
import 'professor.dart' deferred as professor;
import 'questoes_prime_pagina.dart' deferred as questoes_pagina;
import 'radar.dart' deferred as radar hide CriterioRankingRadarX;
import 'resumos.dart' deferred as resumos;
import 'simulados_prime_pagina.dart' deferred as simulados_pagina;
import 'internas_normas.dart' deferred as internas_normas;
import 'newsletter.dart' deferred as newsletter;
import 'novidades.dart' deferred as novidades;
import 'praticar.dart' deferred as praticar;
import 'praticar_opcoes.dart' deferred as praticar_opcoes;
import 'suporte_sobre.dart' deferred as suporte_sobre;
import 'suporte_chamados.dart' deferred as suporte_chamados;
import 'documentos_legais.dart' deferred as documentos_legais;
import 'tela_artigo_aberto.dart' deferred as tela_artigo_aberto;
import 'tela_busca_leis.dart' deferred as tela_busca_leis;
import 'tela_lei_aberta.dart' deferred as tela_lei_aberta;
import 'tela_todas_funcoes.dart' deferred as tela_todas_funcoes;
import 'anotacoes.dart' deferred as anotacoes;
import 'busca_geral_inicio.dart' deferred as busca_geral_inicio;
import 'lembretes.dart' deferred as lembretes;
import 'meu_espaco.dart' deferred as meu_espaco;
import 'pessoal.dart' deferred as pessoal;
import 'busca_universal.dart' deferred as busca_universal;
import 'compartilhado.dart' deferred as compartilhado;
import 'desktop_promo.dart' deferred as desktop_promo;
import 'google_leitura.dart' deferred as google_leitura;
import 'google_lugares.dart' deferred as google_lugares;
import 'google_servicos.dart' deferred as google_servicos;
import 'notificacoes_central.dart' deferred as notificacoes_central;
import 'deep_links_telas.dart' deferred as deep_links_telas;
import 'player_transcricao.dart' deferred as player_transcricao;
import 'tela_catalogo_completo.dart' deferred as tela_catalogo_completo;
import 'tela_menu_lateral.dart' deferred as tela_menu_lateral;

/// Fase 1 Flutter Web, ordem de Mason em 2026-12-21: dividir
/// por rotas. Estas telas pesadas so baixam quando a pessoa
/// abre a rota, nao na abertura do site. No Android e no iOS
/// loadLibrary e imediato e nada muda para a pessoa.
///
/// Regra da fronteira: nenhum outro arquivo do aplicativo pode
/// importar estas bibliotecas direto, senao o compilador puxa
/// o codigo de volta para o pacote inicial e a divisao some.
/// Teste em test/rotas_deferred_test.dart trava isso.
class _RotaDeferred extends StatefulWidget {
  const _RotaDeferred({
    required this.nome,
    required this.carregar,
    required this.montar,
  });

  final String nome;
  final Future<void> Function() carregar;
  final Widget Function() montar;

  @override
  State<_RotaDeferred> createState() => _RotaDeferredState();
}

/// Dispara o loadLibrary na zona raiz, nunca na zona de quem
/// chamou. Causa comum da build 173: a pre-carga das abas e a
/// primeira rota interna chamavam loadLibrary dentro da zona
/// controlada do teste (FakeAsync); encerrado aquele teste, a
/// conclusao da carga ficava presa numa zona morta, a fila de
/// bibliotecas deferred nunca andava e toda tela interna
/// seguinte ficava no indicador para sempre, com o
/// FutureBuilder em waiting e sem erro. Na zona raiz a carga
/// sempre conclui; quem ouve o futuro continua na propria
/// zona, entao o FutureBuilder rebuilda normal. No aplicativo
/// real a zona ja e a raiz e nada muda para a pessoa.
Future<void> _carregarBibliotecaDeferred(
        Future<void> Function() carregar) =>
    Zone.root.run(carregar);

class _RotaDeferredState extends State<_RotaDeferred> {
  late Future<void> _carga;

  @override
  void initState() {
    super.initState();
    _carga = _carregarBibliotecaDeferred(widget.carregar);
  }

  void _tentarDeNovo() {
    setState(() {
      _carga = _carregarBibliotecaDeferred(widget.carregar);
    });
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: _carga,
      builder: (context, estado) {
        if (estado.connectionState == ConnectionState.done &&
            !estado.hasError) {
          return widget.montar();
        }
        // Reserva dentro de lista rolavel nao pode ser Scaffold:
        // altura infinita quebra o layout e a folha nunca fecha
        // direito. Sem altura limitada, caixa fixa de espera.
        return LayoutBuilder(
          builder: (context, limites) {
            final conteudo = Center(
              child: estado.hasError
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.cloud_off_outlined,
                        color: Colors.white70,
                        size: 40,
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'Nao foi possivel abrir ${widget.nome}.',
                        style: const TextStyle(color: Colors.white),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 14),
                      FilledButton(
                        onPressed: _tentarDeNovo,
                        child: const Text('Tentar de novo'),
                      ),
                    ],
                  )
                  : const CircularProgressIndicator(
                      color: Color(0xFFE61942)),
            );
            if (!limites.hasBoundedHeight) {
              return SizedBox(height: 240, child: conteudo);
            }
            return Scaffold(
              backgroundColor: const Color(0xFF181819),
              body: conteudo,
            );
          },
        );
      },
    );
  }
}

bool _abasDeferredPreCarregando = false;

/// Pre-carrega em segundo plano as duas abas deferred do
/// rodape, Aulas e Tutoriais, depois de a abertura assentar.
/// Aba do rodape nao pode mostrar indicador nem piscar ao
/// tocar, regra de Mason: o codigo continua fora do pacote
/// inicial do site, so baixa depois da primeira tela, sem
/// segurar a abertura. Chamar de novo nao refaz o trabalho.
void precarregarAbasDeferredEstudos() {
  if (_abasDeferredPreCarregando) return;
  _abasDeferredPreCarregando = true;
  // Sumulas tambem pre-carrega depois do primeiro quadro, em
  // paralelo: fora do pacote inicial, mas o toque abre direto
  // sem indicador na pratica.
  unawaited(_carregarBibliotecaDeferred(jurisprudencia.loadLibrary).catchError((_) {}));
  // Biblioteca e aba do rodape: pre-carrega depois do primeiro
  // quadro, igual Aulas e Tutoriais, sem segurar a abertura.
  unawaited(_carregarBibliotecaDeferred(biblioteca.loadLibrary).catchError((_) {}));
  // Sino de notificacoes tambem pre-carrega, regra 620: tocar
  // no sino desliza o painel na hora, sem esperar a biblioteca.
  unawaited(_carregarBibliotecaDeferred(notificacoes_central.loadLibrary).catchError((_) {}));
  unawaited(() async {
    try {
      await _carregarBibliotecaDeferred(aulas.loadLibrary);
    } catch (_) {
      // Sem rede o clique na aba mostra a reserva com tentar
      // de novo, igual a rota deferred comum.
    }
    try {
      await _carregarBibliotecaDeferred(tutoriais.loadLibrary);
    } catch (_) {
      // Idem: pre-carga falhar nao quebra a abertura.
    }
    // Praticar tambem pre-carrega em momento ocioso, regra 529:
    // Flashcards, Questoes e Simulados abrem no toque sem tela de
    // carregamento do codigo deferred. Em fila, sem rajada na abertura.
    for (final carregar in [
      questoes_pagina.loadLibrary,
      flashcards_pagina.loadLibrary,
      simulados_pagina.loadLibrary,
      // Pilulas tambem aquece em momento ocioso, regra 676:
      // rota muito tocada nao pode cair no indicador deferred
      // na primeira abertura, que parecia travamento.
      pilulas.loadLibrary,
      // Licoes tambem aquece em momento ocioso, regra 679:
      // biblioteca estudo fria fazia o primeiro toque em
      // Licoes cair no indicador deferred.
      estudo.loadLibrary,
    ]) {
      try {
        await _carregarBibliotecaDeferred(carregar);
      } catch (_) {
        // Falha de pre-carga nao quebra a abertura.
      }
    }
  }());
}

/// Aulas Interativas, aba do rodape, codigo fora da abertura.
class TelaAulasInterativasDeferred extends StatelessWidget {
  const TelaAulasInterativasDeferred({super.key, this.onVoltar});

  final VoidCallback? onVoltar;

  @override
  Widget build(BuildContext context) {
    return _RotaDeferred(
      nome: 'Aulas',
      carregar: aulas.loadLibrary,
      montar: () => aulas.TelaAulasInterativas(onVoltar: onVoltar),
    );
  }
}

/// Tutoriais, aba do rodape, codigo fora da abertura.
class TelaTutoriaisDeferred extends StatelessWidget {
  const TelaTutoriaisDeferred(
      {super.key, this.telasTutorial, this.telasTutorialVade});

  final List<Widget>? telasTutorial;

  /// Telas reais dos 9 capitulos do Vade Mecum completo,
  /// uma distinta por capitulo, regra 601.
  final List<Widget>? telasTutorialVade;

  @override
  Widget build(BuildContext context) {
    return _RotaDeferred(
      nome: 'Tutoriais',
      carregar: tutoriais.loadLibrary,
      montar: () => tutoriais.TelaTutoriais(
          telasTutorial: telasTutorial,
          telasTutorialVade: telasTutorialVade),
    );
  }
}

/// Estatisticas da pessoa, aberta pelo painel, fora da abertura.
class TelaEstatisticasPessoaDeferred extends StatelessWidget {
  const TelaEstatisticasPessoaDeferred({super.key});

  @override
  Widget build(BuildContext context) {
    return _RotaDeferred(
      nome: 'Estatisticas',
      carregar: estatisticas.loadLibrary,
      montar: () => estatisticas.TelaEstatisticasPessoa(),
    );
  }
}

/// Artigo simples para o Grafo, sem arrastar o tipo da
/// biblioteca deferred para o pacote inicial.
typedef ArtigoGrafoDeferred = ({String numero, String texto});

/// Grafo de conexoes do artigo, fora da abertura.
class TelaGrafoArtigosDeferred extends StatelessWidget {
  const TelaGrafoArtigosDeferred({
    super.key,
    this.leiId,
    this.tabelaNome,
    this.leiNome,
    this.artigoNumero,
    this.artigosIniciais,
  });

  final String? leiId;
  final String? tabelaNome;
  final String? leiNome;
  final String? artigoNumero;
  final List<ArtigoGrafoDeferred>? artigosIniciais;

  @override
  Widget build(BuildContext context) {
    return _RotaDeferred(
      nome: 'Grafo de conexoes',
      carregar: grafo.loadLibrary,
      montar: () => grafo.TelaGrafoArtigos(
        leiId: leiId,
        tabelaNome: tabelaNome,
        leiNome: leiNome,
        artigoNumero: artigoNumero,
        artigosIniciais: artigosIniciais == null
            ? null
            : [
                for (final a in artigosIniciais!)
                  grafo.ArtigoGrafoVacatio(numero: a.numero, texto: a.texto),
              ],
      ),
    );
  }
}

/// Lei simples para a Explicacao da Lei, sem arrastar o tipo
/// da biblioteca deferred para o pacote inicial.
typedef LeiExplicacaoDeferred = ({
  String id,
  String nome,
  String sigla,
  String tipo,
  String tabela,
  Color cor,
});

/// Mapas Mentais Prime, fora da abertura.
class TelaMapasMentaisPrimeDeferred extends StatelessWidget {
  const TelaMapasMentaisPrimeDeferred({super.key});

  @override
  Widget build(BuildContext context) {
    return _RotaDeferred(
      nome: 'Mapas Mentais',
      carregar: mapas_mentais.loadLibrary,
      montar: () => mapas_mentais.TelaMapasMentaisPrime(),
    );
  }
}

/// Abre o mapa mental principal do artigo, carregando a biblioteca sob demanda.
Future<bool> abrirMapaMentalArtigoPrimeDeferred(
  BuildContext context, {
  required String leiId,
  required String numeroArtigo,
}) async {
  await _carregarBibliotecaDeferred(mapas_mentais.loadLibrary);
  if (!context.mounted) return false;
  return mapas_mentais.abrirMapaMentalArtigoPrime(
    context,
    leiId: leiId,
    numeroArtigo: numeroArtigo,
  );
}

/// Quantidade de colecoes de jurisprudencia para o card do
/// catalogo, sem puxar a biblioteca deferred para a abertura.
/// So as 6 categorias de sumulas: prontas, informativos e teses
/// zerados e escondidos na auditoria de 2026-12-31. Teste de
/// jurisprudencia trava o mesmo numero.
const quantidadeColecoesJurisprudenciaEstudos = 6;

/// Sumulas, fora da abertura: primeira tela so com as categorias
/// Vinculantes, STF, STJ, TST, TSE e STM, nesta ordem.
class TelaJurisprudenciaDeferred extends StatelessWidget {
  const TelaJurisprudenciaDeferred({super.key});

  @override
  Widget build(BuildContext context) {
    return _RotaDeferred(
      nome: 'Sumulas',
      carregar: jurisprudencia.loadLibrary,
      montar: () => jurisprudencia.TelaJurisprudencia(),
    );
  }
}

/// Folha de categorias das Sumulas, carregando o chunk antes de
/// abrir. Com a pre-carga depois da abertura, o toque e direto.
Future<void> abrirSumulasFolhaEstudosDeferred(BuildContext context) async {
  await _carregarBibliotecaDeferred(jurisprudencia.loadLibrary);
  if (!context.mounted) return;
  await jurisprudencia.abrirSumulasFolhaEstudos(context);
}

/// Jurisprudencia do Artigo, fora da abertura.
class TelaJurisprudenciaArtigoDeferred extends StatelessWidget {
  const TelaJurisprudenciaArtigoDeferred({
    super.key,
    required this.slugLei,
    required this.numeroArtigo,
    required this.nomeLei,
    required this.siglaLei,
    this.idLei,
    this.descricaoLei,
  });

  final String slugLei;
  final String numeroArtigo;
  final String nomeLei;
  final String siglaLei;
  final String? idLei;
  final String? descricaoLei;

  @override
  Widget build(BuildContext context) {
    return _RotaDeferred(
      nome: 'Jurisprudencia',
      carregar: jurisprudencia_profunda.loadLibrary,
      montar: () => jurisprudencia_profunda.TelaJurisprudenciaArtigo(
        slugLei: slugLei,
        numeroArtigo: numeroArtigo,
        nomeLei: nomeLei,
        siglaLei: siglaLei,
        idLei: idLei ?? '',
        descricaoLei: descricaoLei ?? '',
      ),
    );
  }
}

/// Pesquisas prontas por tribunal (STF/STJ), fora da abertura.
class TelaPesquisasProntasListaDeferred extends StatelessWidget {
  const TelaPesquisasProntasListaDeferred({super.key, required this.tribunal});

  final String tribunal;

  @override
  Widget build(BuildContext context) {
    return _RotaDeferred(
      nome: 'Pesquisas prontas $tribunal',
      carregar: jurisprudencia_profunda.loadLibrary,
      montar: () =>
          jurisprudencia_profunda.TelaPesquisasProntasLista(tribunal: tribunal),
    );
  }
}

/// Teses por edicao (STF/STJ), fora da abertura.
class TelaTesesTribunalDeferred extends StatelessWidget {
  const TelaTesesTribunalDeferred({super.key, required this.tribunal});

  final String tribunal;

  @override
  Widget build(BuildContext context) {
    return _RotaDeferred(
      nome: 'Teses $tribunal',
      carregar: jurisprudencia_profunda.loadLibrary,
      montar: () =>
          jurisprudencia_profunda.TelaTesesTribunal(tribunal: tribunal),
    );
  }
}


/// Atlas limpo, regra 588: tocar num nó do globo abre direto a
/// função nossa filtrada pela lei e pelo artigo escolhidos.
/// Flashcards e Questões entram na sessão do artigo, Lição pela
/// chave real, Resumo só abre direto com artigo exato, Lei Seca
/// já filtrada, Mapa pelo abridor do artigo e Chat com a
/// pergunta copiada no campo, sem enviar sozinho.
Future<void> _abrirFuncaoAtlas(
  BuildContext context,
  String funcaoId,
  Map<String, Object?> argumentos,
) async {
  final leiId = argumentos['leiId']?.toString() ?? 'cp';
  final leiNome = argumentos['leiNome']?.toString() ?? 'Código Penal';
  final leiSigla = argumentos['leiSigla']?.toString() ?? leiId.toUpperCase();
  final artigo = argumentos['artigo'] is int
      ? argumentos['artigo'] as int
      : int.tryParse('${argumentos['artigo']}') ?? 5;
  final materia = argumentos['materia']?.toString();
  final termo = argumentos['termo']?.toString() ?? '';
  final pergunta = argumentos['perguntaChat']?.toString() ?? '';

  Future<void> empurrar(Widget tela) async {
    if (!context.mounted) return;
    await Navigator.of(context).push(
      RotaPaginaEstudos<void>(builder: (_) => tela),
    );
  }

  switch (funcaoId) {
    case 'ler-artigo':
      await empurrar(
        TelaLeiAberta(
          lei: Lei(
            id: leiId,
            nome: leiNome,
            sigla: leiSigla,
            descricao: argumentos['leiDescricao']?.toString() ?? '',
            tipo: argumentos['leiTipo']?.toString() ?? 'codigo',
            tabela: argumentos['leiTabela']?.toString() ?? '',
            cor: Color(
              argumentos['leiCor'] is int
                  ? argumentos['leiCor'] as int
                  : 0xFFDC2626,
            ),
            artigos: const [],
          ),
          artigoInicial: '$artigo',
        ),
      );
    case 'flashcards':
      await _carregarBibliotecaDeferred(estudo.loadLibrary);
      await empurrar(
        estudo.TelaFlashcardsPrime(
          filtroInicial: estudo.FiltroFlashcardsPrime(
            quantidade: 50,
            leiSlug: leiId,
            artigoNumero: artigo,
            leiNome: leiNome,
            materia: materia,
          ),
        ),
      );
    case 'questoes':
      await _carregarBibliotecaDeferred(estudo.loadLibrary);
      await empurrar(
        estudo.TelaQuestoesPrime(
          praticar: true,
          modoArtigo: true,
          tituloSessao: '$leiSigla · Artigo $artigo',
          filtroInicial: estudo.FiltroQuestoesPrime(
            quantidade: 20,
            quantidadeTodas: true,
            leiSlug: leiId,
            artigoNumero: artigo,
            leiNome: leiNome,
            materia: materia,
          ),
        ),
      );
    case 'licao':
      await empurrar(
        TelaLicoes(
          leiSlugInicial: leiId,
          artigoInicial: artigo,
          leiNomeInicial: leiNome,
          materiaInicial: materia,
        ),
      );
    case 'resumo':
      await empurrar(
        TelaResumosJuridicos(
          leiSlugInicial: leiId,
          artigoInicial: artigo,
          leiNomeInicial: leiNome,
          materiaInicial: materia,
          termoInicial: termo,
        ),
      );
    case 'lei-seca':
      await empurrar(
        TelaLeiSecaAudioDeferred(
          leiSlugInicial: leiId,
          artigoInicial: artigo,
          leiNomeInicial: leiNome,
        ),
      );
    case 'mapa':
      final abriu = await abrirMapaMentalArtigoPrimeDeferred(
        context,
        leiId: leiId,
        numeroArtigo: '$artigo',
      );
      if (!abriu && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '0 mapas encontrados para o artigo $artigo de $leiNome.',
            ),
          ),
        );
      }
    case 'chat':
      await abrirChatJuridicoDeferred(context, perguntaInicial: pergunta);
  }
}

/// Painel de funcoes Admin, fora da abertura dos alunos.
class TelaAtlasJuridicoAdminDeferred extends StatelessWidget {
  const TelaAtlasJuridicoAdminDeferred({super.key});
  @override Widget build(BuildContext context) => _RotaDeferred(
      nome: 'Atlas Jurídico', carregar: atlas_admin.loadLibrary,
      montar: () => atlas_admin.TelaAtlasJuridicoAdmin(
            onAbrirFuncao: (contexto, funcao, argumentos) =>
                _abrirFuncaoAtlas(contexto, funcao.id, argumentos),
          ));
}
class TelaAdminFuncoesVacatioDeferred extends StatelessWidget {
  const TelaAdminFuncoesVacatioDeferred({super.key});

  @override
  Widget build(BuildContext context) {
    return _RotaDeferred(
      nome: 'Funcoes Admin',
      carregar: admin_funcoes.loadLibrary,
      montar: () => admin_funcoes.TelaAdminFuncoesVacatio(),
    );
  }
}

/// Clientes Admin, fora da abertura dos alunos.
class TelaAdminClientesEstudosDeferred extends StatelessWidget {
  const TelaAdminClientesEstudosDeferred({super.key});

  @override
  Widget build(BuildContext context) {
    return _RotaDeferred(
      nome: 'Clientes Admin',
      carregar: admin_clientes.loadLibrary,
      montar: () => admin_clientes.TelaAdminClientesEstudos(),
    );
  }
}

/// Cadastros Admin, fora da abertura dos alunos.
class TelaAdminCadastrosEstudosDeferred extends StatelessWidget {
  const TelaAdminCadastrosEstudosDeferred({super.key});

  @override
  Widget build(BuildContext context) {
    return _RotaDeferred(
      nome: 'Cadastros Admin',
      carregar: admin_cadastros.loadLibrary,
      montar: () => admin_cadastros.TelaAdminCadastrosEstudos(),
    );
  }
}

/// Suporte Admin, chamados e conversa em tempo real, fora da abertura.
class TelaAdminSuporteEstudosDeferred extends StatelessWidget {
  const TelaAdminSuporteEstudosDeferred({super.key});

  @override
  Widget build(BuildContext context) {
    return _RotaDeferred(
      nome: 'Suporte Admin',
      carregar: suporte_chamados.loadLibrary,
      montar: () =>
          suporte_chamados.TelaSuporteChamadosEstudos(admin: true),
    );
  }
}

/// Horus Admin, fora da abertura dos alunos.
class TelaAdminHorusEstudosDeferred extends StatelessWidget {
  const TelaAdminHorusEstudosDeferred({super.key});

  @override
  Widget build(BuildContext context) {
    return _RotaDeferred(
      nome: 'Horus Admin',
      carregar: admin_horus.loadLibrary,
      montar: () => admin_horus.TelaAdminHorusEstudos(),
    );
  }
}

/// Animacoes Motor 1829 Admin, fora da abertura dos alunos.
/// Era tela pronta sem entrada: o item Animacoes do admin
/// prometia Motor 1829 e abria outra tela.
class TelaAdminAnimacoesMotor1829Deferred extends StatelessWidget {
  const TelaAdminAnimacoesMotor1829Deferred({super.key});

  @override
  Widget build(BuildContext context) {
    return _RotaDeferred(
      nome: 'Animacoes Motor 1829',
      carregar: admin_animacoes.loadLibrary,
      montar: () => admin_animacoes.TelaAdminAnimacoesMotor1829(),
    );
  }
}

/// Animacao Joao Admin, fora da abertura dos alunos.
class TelaAnimacaoJoaoLiteralDeferred extends StatelessWidget {
  const TelaAnimacaoJoaoLiteralDeferred({super.key});

  @override
  Widget build(BuildContext context) {
    return _RotaDeferred(
      nome: 'Animacao Joao',
      carregar: animacao_joao.loadLibrary,
      montar: () => animacao_joao.TelaAnimacaoJoaoLiteral(),
    );
  }
}

/// Explicacao da Lei, fora da abertura.
class TelaExplicacaoLeiDeferred extends StatelessWidget {
  const TelaExplicacaoLeiDeferred({super.key, required this.leis});

  final List<LeiExplicacaoDeferred> leis;

  @override
  Widget build(BuildContext context) {
    return _RotaDeferred(
      nome: 'Explicacao da Lei',
      carregar: grafo.loadLibrary,
      montar: () => grafo.TelaExplicacaoLei(
        leis: [
          for (final lei in leis)
            grafo.LeiExplicacaoVacatio(
              id: lei.id,
              nome: lei.nome,
              sigla: lei.sigla,
              tipo: lei.tipo,
              tabela: lei.tabela,
              cor: lei.cor,
            ),
        ],
      ),
    );
  }
}

/// Sumulas em audio, fora da abertura: card novo do Aprenda em
/// audio, ordem de Mason em 2026-12-23. Categorias por
/// importancia e lista das audioaulas de cada tribunal.
class TelaSumulasAudioDeferred extends StatelessWidget {
  const TelaSumulasAudioDeferred({super.key});

  @override
  Widget build(BuildContext context) {
    return _RotaDeferred(
      nome: 'Súmulas em áudio',
      carregar: sumulas_audio.loadLibrary,
      montar: () => sumulas_audio.TelaSumulasAudioEstudos(),
    );
  }
}

/// Lei Seca em audio, fora da abertura: card novo do Aprenda
/// em audio, ordem de Mason em 2026-12-23. Leis mais cobradas
/// primeiro e artigos de cada lei.
class TelaLeiSecaAudioDeferred extends StatelessWidget {
  const TelaLeiSecaAudioDeferred({
    super.key,
    this.atalhoInicial,
    this.leiSlugInicial,
    this.artigoInicial,
    this.leiNomeInicial,
    this.faixaInicial,
    this.faixaFinal,
  });
  /// Atalho do menu de Audioaulas, regra 702: recentes,
  /// favoritos, continuar ou estatistica abrindo ja na secao.
  final String? atalhoInicial;
  final String? leiSlugInicial;
  final int? artigoInicial;
  final String? leiNomeInicial;
  final int? faixaInicial;
  final int? faixaFinal;

  @override
  Widget build(BuildContext context) {
    return _RotaDeferred(
      nome: 'Lei Seca em áudio',
      carregar: lei_seca_audio.loadLibrary,
      montar: () => lei_seca_audio.TelaLeiSecaAudioEstudos(
        atalhoInicial: atalhoInicial,
        leiSlugInicial: leiSlugInicial,
        artigoInicial: artigoInicial,
        leiNomeInicial: leiNomeInicial,
        faixaInicial: faixaInicial,
        faixaFinal: faixaFinal,
      ),
    );
  }
}


/// Questoes Comentadas em audio, fora da abertura: card novo
/// do Aprenda em audio, ordem de Mason em 2026-12-23. Materias
/// mais cobradas primeiro e questoes comentadas do banco.
class TelaQuestoesComentadasAudioDeferred extends StatelessWidget {
  const TelaQuestoesComentadasAudioDeferred({super.key});

  @override
  Widget build(BuildContext context) {
    return _RotaDeferred(
      nome: 'Questões Comentadas em áudio',
      carregar: questoes_comentadas_audio.loadLibrary,
      montar: () =>
          questoes_comentadas_audio.TelaQuestoesComentadasAudioEstudos(),
    );
  }
}


/// Direito Desenhado, artigo 5 do Codigo Penal, fora da
/// abertura: lousa com imagens aprovada por Mason em
/// 2026-12-23, codigo literal do artefato em asset.
class TelaDireitoDesenhadoArtigo5CpDeferred extends StatelessWidget {
  const TelaDireitoDesenhadoArtigo5CpDeferred({super.key});

  @override
  Widget build(BuildContext context) {
    return _RotaDeferred(
      nome: 'Direito Desenhado, artigo 5 do Código Penal',
      carregar: direito_desenhado_artigo5.loadLibrary,
      montar: () =>
          direito_desenhado_artigo5.TelaDireitoDesenhadoArtigo5Cp(),
    );
  }
}


/// Direito Desenhado, artigos 1 e 2 do Codigo Penal, mesmo
/// estilo e mesma mecanica da lousa com imagens do artigo 5
/// aprovada por Mason em 2026-12-23.
class TelaDireitoDesenhadoArtigo1CpDeferred extends StatelessWidget {
  const TelaDireitoDesenhadoArtigo1CpDeferred({super.key});

  @override
  Widget build(BuildContext context) {
    return _RotaDeferred(
      nome: 'Direito Desenhado, artigo 1 do Código Penal',
      carregar: direito_desenhado_artigos12.loadLibrary,
      montar: () =>
          direito_desenhado_artigos12.TelaDireitoDesenhadoArtigo1Cp(),
    );
  }
}

class TelaDireitoDesenhadoArtigo2CpDeferred extends StatelessWidget {
  const TelaDireitoDesenhadoArtigo2CpDeferred({super.key});

  @override
  Widget build(BuildContext context) {
    return _RotaDeferred(
      nome: 'Direito Desenhado, artigo 2 do Código Penal',
      carregar: direito_desenhado_artigos12.loadLibrary,
      montar: () =>
          direito_desenhado_artigos12.TelaDireitoDesenhadoArtigo2Cp(),
    );
  }
}


/// Direito Desenhado nas funcoes Admin, ordem de Mason em
/// 2026-12-23: painel igual as Aulas Interativas, areas
/// vazias e Penal com Noçoes Gerais e a primeira aula.
class TelaDireitoDesenhadoAdminDeferred extends StatelessWidget {
  const TelaDireitoDesenhadoAdminDeferred({super.key});

  @override
  Widget build(BuildContext context) {
    return _RotaDeferred(
      nome: 'Direito Desenhado',
      carregar: direito_desenhado_admin.loadLibrary,
      montar: () =>
          direito_desenhado_admin.TelaDireitoDesenhadoAdmin(),
    );
  }
}


/// Pilulas, fora da abertura: primeira abertura mostra o
/// carregamento honesto do _RotaDeferred, sem tela vazia.
class TelaPilulasVacatioDeferred extends StatelessWidget {
  const TelaPilulasVacatioDeferred({super.key, this.leiInicialId});

  final String? leiInicialId;

  @override
  Widget build(BuildContext context) {
    return _RotaDeferred(
      nome: 'Pílulas',
      carregar: pilulas.loadLibrary,
      montar: () => pilulas.TelaPilulasVacatio(leiInicialId: leiInicialId),
    );
  }
}

/// Blog, fora da abertura. Os casos e a cronologia do Senado
/// so sao importados pelo Blog, entao saem junto no mesmo
/// carregamento sob demanda.
class TelaBlogDeferred extends StatelessWidget {
  const TelaBlogDeferred({super.key});

  @override
  Widget build(BuildContext context) {
    return _RotaDeferred(
      nome: 'Blog',
      carregar: blog.loadLibrary,
      montar: () => blog.TelaBlog(),
    );
  }
}

/// Filmes Juridicos, fora da abertura. A capa compartilhada com
/// Meu Espaco mora em filmes_capas.dart, pequena, na abertura.
class TelaFilmesJuridicosDeferred extends StatelessWidget {
  const TelaFilmesJuridicosDeferred({
    super.key,
    this.obraIdInicial,
    this.abaInicial,
  });

  final String? obraIdInicial;
  final String? abaInicial;

  @override
  Widget build(BuildContext context) {
    return _RotaDeferred(
      nome: 'Filmes Jurídicos',
      carregar: filmes.loadLibrary,
      montar: () => filmes.TelaFilmesJuridicos(
        obraIdInicial: obraIdInicial,
        abaInicial: abaInicial,
      ),
    );
  }
}

/// Modo Offline, fora da abertura. O servico de downloads
/// continua na abertura porque o player global e a Biblioteca
/// ja usam ele, entao so a tela sai.
class TelaOfflineVacatioDeferred extends StatelessWidget {
  const TelaOfflineVacatioDeferred({super.key, this.aoVoltar});

  final VoidCallback? aoVoltar;

  @override
  Widget build(BuildContext context) {
    return _RotaDeferred(
      nome: 'Offline',
      carregar: offline.loadLibrary,
      montar: () => offline.TelaOfflineVacatio(aoVoltar: aoVoltar),
    );
  }
}

/// Leis offline, fora da abertura.
class TelaOfflineLeisVacatioDeferred extends StatelessWidget {
  const TelaOfflineLeisVacatioDeferred({super.key});

  @override
  Widget build(BuildContext context) {
    return _RotaDeferred(
      nome: 'Leis offline',
      carregar: offline.loadLibrary,
      montar: () => offline.TelaOfflineLeisVacatio(),
    );
  }
}

/// Livros offline, fora da abertura.
class TelaOfflineLivrosVacatioDeferred extends StatelessWidget {
  const TelaOfflineLivrosVacatioDeferred({super.key, this.onEscolherLivros});

  final VoidCallback? onEscolherLivros;

  @override
  Widget build(BuildContext context) {
    return _RotaDeferred(
      nome: 'Livros offline',
      carregar: offline.loadLibrary,
      montar: () =>
          offline.TelaOfflineLivrosVacatio(onEscolherLivros: onEscolherLivros),
    );
  }
}

/// Biblioteca offline, fora da abertura.
class TelaBibliotecaOfflineVacatioDeferred extends StatelessWidget {
  const TelaBibliotecaOfflineVacatioDeferred({super.key});

  @override
  Widget build(BuildContext context) {
    return _RotaDeferred(
      nome: 'Biblioteca offline',
      carregar: offline.loadLibrary,
      montar: () => offline.TelaBibliotecaOfflineVacatio(),
    );
  }
}

/// Menu principal de Audioaulas, fora da abertura, regra
/// 702: Materias e Lei Seca numa porta so, com as funcoes.
class TelaAudioaulasMenuDeferred extends StatelessWidget {
  const TelaAudioaulasMenuDeferred({super.key});

  @override
  Widget build(BuildContext context) {
    return _RotaDeferred(
      nome: 'Audioaulas',
      carregar: audioaulas_menu.loadLibrary,
      montar: () => audioaulas_menu.TelaAudioaulasMenu(),
    );
  }
}

/// Audioaulas de Materias, fora da abertura.
class TelaAudioaulasAcervoDeferred extends StatelessWidget {
  const TelaAudioaulasAcervoDeferred({
    super.key,
    this.areaInicial,
    this.secaoInicial,
  });

  final String? areaInicial;

  /// Secao do menu de Audioaulas, regra 702: recentes,
  /// favoritos, baixados, continuar ou estatistica.
  final String? secaoInicial;

  @override
  Widget build(BuildContext context) {
    return _RotaDeferred(
      nome: 'Matérias em áudio',
      carregar: audioaulas.loadLibrary,
      montar: () => audioaulas.TelaAudioaulasAcervo(
        areaInicial: areaInicial,
        secaoInicial: secaoInicial,
      ),
    );
  }
}

/// Aula de audio simples para a busca da abertura, sem arrastar
/// o tipo da biblioteca deferred para o pacote inicial. A faixa
/// ja vem montada pela propria aula, igual ao toque na tela.
typedef AulaAudioBuscaDeferred = ({
  int id,
  String titulo,
  String area,
  String tema,
  String descricao,
  FaixaAudioVacatio faixa,
});

AulaAudioBuscaDeferred _aulaAudioBusca({
  required int id,
  required String titulo,
  required String area,
  required String tema,
  required String descricao,
  required FaixaAudioVacatio faixa,
}) =>
    (
      id: id,
      titulo: titulo,
      area: area,
      tema: tema,
      descricao: descricao,
      faixa: faixa,
    );

/// Catalogo inteiro de Audioaulas para o indice da busca
/// universal, carregando a biblioteca sob demanda na primeira
/// busca. Antes a busca importava a tela inteira na abertura.
Future<List<AulaAudioBuscaDeferred>> catalogoAudioaulasBuscaDeferred() async {
  await _carregarBibliotecaDeferred(audioaulas.loadLibrary);
  final catalogo = await audioaulas.CatalogoAudioaulasVacatio.carregarAsset();
  return [
    for (final aula in catalogo.aulas)
      _aulaAudioBusca(
        id: aula.id,
        titulo: aula.titulo,
        area: aula.area,
        tema: aula.tema,
        descricao: aula.descricao,
        faixa: aula.faixa(),
      ),
  ];
}

/// Busca de Audioaulas da busca geral, mesma busca do catalogo
/// real, carregando a biblioteca sob demanda na primeira busca.
Future<List<AulaAudioBuscaDeferred>> buscarAudioaulasDeferred(
    String termo) async {
  await _carregarBibliotecaDeferred(audioaulas.loadLibrary);
  final catalogo = await audioaulas.CatalogoAudioaulasVacatio.carregarAsset();
  return [
    for (final aula in catalogo.buscar(termo))
      _aulaAudioBusca(
        id: aula.id,
        titulo: aula.titulo,
        area: aula.area,
        tema: aula.tema,
        descricao: aula.descricao,
        faixa: aula.faixa(),
      ),
  ];
}

/// Chat Juridico, fora da abertura, para as rotas nomeadas e o
/// catalogo de rotas. O toque nos cards usa
/// abrirChatJuridicoDeferred, que mantem a rota dedicada com a
/// transicao propria do Chat.
class TelaChatJuridicoDeferred extends StatelessWidget {
  const TelaChatJuridicoDeferred({
    super.key,
    this.perguntaInicial = '',
    this.onVoltar,
    this.onAbrirPremium,
  });

  final String perguntaInicial;
  final VoidCallback? onVoltar;
  final VoidCallback? onAbrirPremium;

  @override
  Widget build(BuildContext context) {
    return _RotaDeferred(
      nome: 'Chat Jurídico',
      carregar: chat_juridico.loadLibrary,
      montar: () => chat_juridico.TelaChatJuridico(
        perguntaInicial: perguntaInicial,
        onVoltar: onVoltar,
        onAbrirPremium: onAbrirPremium,
      ),
    );
  }
}

/// Abre o Chat Juridico carregando a biblioteca antes, para a
/// rota dedicada e a transicao propria entrarem inteiras. Na
/// primeira abertura no site o toque espera o download do
/// codigo do Chat, sem tela vazia fingida; se o download
/// falhar, avisa na tela e a pessoa toca de novo.
Future<void> abrirChatJuridicoDeferred(
  BuildContext context, {
  String perguntaInicial = '',
  VoidCallback? onAbrirPremium,
}) async {
  try {
    await _carregarBibliotecaDeferred(chat_juridico.loadLibrary);
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
              'Não foi possível abrir o Chat Jurídico. Tente de novo.'),
        ),
      );
    }
    return;
  }
  if (!context.mounted) return;
  await chat_juridico.abrirChatJuridico(
    context,
    perguntaInicial: perguntaInicial,
    onAbrirPremium: onAbrirPremium,
  );
}

/// Acesso simples para o Professor, sem arrastar o tipo da
/// biblioteca deferred para a abertura. Premium nulo quer dizer
/// nao deu para conferir e quem decide e o servidor, igual a
/// conferencia real do Chat.
typedef AcessoChatJuridicoDeferred = ({bool logado, bool? premium});

/// Conferencia de acesso do Professor usando a mesma conferencia
/// real do Chat, carregando a biblioteca sob demanda. Se o
/// codigo nao baixar, premium nulo deixa o servidor decidir no
/// envio, sem travar quem ja pagou, igual ao erro tratado na
/// conferencia real.
Future<AcessoChatJuridicoDeferred> verificarAcessoChatJuridicoDeferred() async {
  try {
    await _carregarBibliotecaDeferred(chat_juridico.loadLibrary);
    final acesso = await chat_juridico.verificarAcessoChatJuridicoSupabase();
    return (logado: acesso.logado, premium: acesso.premium);
  } catch (_) {
    return (logado: true, premium: null);
  }
}

/// Videoaulas, fora da abertura. O catalogo compartilhado com a
/// Videoaula do artigo mora em videoaulas_catalogo.dart,
/// pequeno, na abertura.
class TelaVideoaulasDeferred extends StatelessWidget {
  const TelaVideoaulasDeferred({super.key});

  @override
  Widget build(BuildContext context) {
    return _RotaDeferred(
      nome: 'Videoaulas',
      carregar: videoaulas.loadLibrary,
      montar: () => videoaulas.TelaVideoaulas(),
    );
  }
}

// ---------------------------------------------------------------------
// Segunda e demais levas deferred, ordem de Mason em 2026-12-23:
// tudo que pode sair da abertura sai, so fica o essencial da
// primeira tela, login, splash, rodape e Inicio leve. Cada
// wrapper abaixo tem o mesmo nome da tela real, para os pontos
// de abertura nao mudarem, e carrega a biblioteca so no toque,
// com indicador honesto na primeira abertura. Parametro de
// injecao de teste fica na tela real, que o teste importa
// direto; o aplicativo nao passa nenhum deles.
// ---------------------------------------------------------------------

class TelaResumosJuridicos extends StatelessWidget {
  const TelaResumosJuridicos({
    super.key,
    this.onVoltar,
    this.metodoInicial,
    this.onAbrirLegislacao,
    this.onVerTodaLegislacao,
    this.contagensLegislacao = const {},
    this.leiSlugInicial,
    this.artigoInicial,
    this.leiNomeInicial,
    this.materiaInicial,
    this.termoInicial = '',
  });
  final VoidCallback? onVoltar;
  final String? metodoInicial;
  final void Function(String categoria)? onAbrirLegislacao;
  final VoidCallback? onVerTodaLegislacao;
  final Map<String, int> contagensLegislacao;
  final String? leiSlugInicial;
  final int? artigoInicial;
  final String? leiNomeInicial;
  final String? materiaInicial;
  final String termoInicial;
  @override
  Widget build(BuildContext context) => _RotaDeferred(
        nome: 'Resumos',
        carregar: resumos.loadLibrary,
        montar: () => resumos.TelaResumosJuridicos(
          onVoltar: onVoltar,
          metodoInicial: metodoInicial,
          onAbrirLegislacao: onAbrirLegislacao,
          onVerTodaLegislacao: onVerTodaLegislacao,
          contagensLegislacao: contagensLegislacao,
          leiSlugInicial: leiSlugInicial,
          artigoInicial: artigoInicial,
          leiNomeInicial: leiNomeInicial,
          materiaInicial: materiaInicial,
          termoInicial: termoInicial,
        ),
      );
}

class TelaPerfilVacatio extends StatelessWidget {
  const TelaPerfilVacatio({super.key, this.onAbrirPlanos, this.onEntrar, this.onSair});
  final VoidCallback? onAbrirPlanos;
  final VoidCallback? onEntrar;
  final VoidCallback? onSair;
  @override
  Widget build(BuildContext context) => _RotaDeferred(
        nome: 'Perfil',
        carregar: conta_planos.loadLibrary,
        montar: () => conta_planos.TelaPerfilVacatio(
            onAbrirPlanos: onAbrirPlanos, onEntrar: onEntrar, onSair: onSair),
      );
}

class TelaPlanosVacatio extends StatelessWidget {
  const TelaPlanosVacatio({super.key});
  @override
  Widget build(BuildContext context) => _RotaDeferred(
        nome: 'Planos',
        carregar: conta_planos.loadLibrary,
        montar: () => conta_planos.TelaPlanosVacatio(),
      );
}

class TelaConfiguracoesVacatio extends StatelessWidget {
  const TelaConfiguracoesVacatio({
    super.key,
    this.onHorus,
    this.onSeguranca,
    this.onLembretes,
    this.onSobre,
    this.onOffline,
    this.versaoApp,
  });
  final VoidCallback? onHorus;
  final VoidCallback? onSeguranca;
  final VoidCallback? onLembretes;
  final VoidCallback? onSobre;
  final VoidCallback? onOffline;
  final String? versaoApp;
  @override
  Widget build(BuildContext context) => _RotaDeferred(
        nome: 'Configurações',
        carregar: conta_planos.loadLibrary,
        montar: () => versaoApp == null
            ? conta_planos.TelaConfiguracoesVacatio(
                onHorus: onHorus,
                onSeguranca: onSeguranca,
                onLembretes: onLembretes,
                onSobre: onSobre,
                onOffline: onOffline)
            : conta_planos.TelaConfiguracoesVacatio(
                onHorus: onHorus,
                onSeguranca: onSeguranca,
                onLembretes: onLembretes,
                onSobre: onSobre,
                onOffline: onOffline,
                versaoApp: versaoApp!),
      );
}

class TelaRadares extends StatelessWidget {
  const TelaRadares({super.key});
  @override
  Widget build(BuildContext context) => _RotaDeferred(
      nome: 'Radares',
      carregar: radar.loadLibrary,
      montar: () => radar.TelaRadares());
}

class TelaRadarLegislativo extends StatelessWidget {
  const TelaRadarLegislativo({super.key});
  @override
  Widget build(BuildContext context) => _RotaDeferred(
      nome: 'Radar',
      carregar: radar.loadLibrary,
      montar: () => radar.TelaRadarLegislativo());
}

typedef TelaRadar = TelaRadarLegislativo;

class TelaRadar360 extends StatelessWidget {
  const TelaRadar360({super.key});
  @override
  Widget build(BuildContext context) => _RotaDeferred(
      nome: 'Radar 360',
      carregar: radar.loadLibrary,
      montar: () => radar.TelaRadar360());
}

class TelaRadarDeputados extends StatelessWidget {
  const TelaRadarDeputados({super.key});
  @override
  Widget build(BuildContext context) => _RotaDeferred(
      nome: 'Deputados',
      carregar: radar.loadLibrary,
      montar: () => radar.TelaRadarDeputados());
}

class TelaRadarVotacoes extends StatelessWidget {
  const TelaRadarVotacoes({super.key});
  @override
  Widget build(BuildContext context) => _RotaDeferred(
      nome: 'Votações',
      carregar: radar.loadLibrary,
      montar: () => radar.TelaRadarVotacoes());
}

class TelaRadarRankings extends StatelessWidget {
  const TelaRadarRankings({super.key});
  @override
  Widget build(BuildContext context) => _RotaDeferred(
      nome: 'Rankings',
      carregar: radar.loadLibrary,
      montar: () => radar.TelaRadarRankings());
}

class TelaRadarProposicoes extends StatelessWidget {
  const TelaRadarProposicoes({super.key});
  @override
  Widget build(BuildContext context) => _RotaDeferred(
      nome: 'Proposições',
      carregar: radar.loadLibrary,
      montar: () => radar.TelaRadarProposicoes());
}

class TelaProfessor extends StatelessWidget {
  const TelaProfessor({
    super.key,
    this.onVoltar,
    this.onAbrirPremium,
    this.modoInicial = ModoProfessor.livre,
    this.leisCatalogo,
  });
  final VoidCallback? onVoltar;
  final VoidCallback? onAbrirPremium;
  final ModoProfessor modoInicial;
  final List<LeiProfessor>? leisCatalogo;
  @override
  Widget build(BuildContext context) => _RotaDeferred(
        nome: 'Professor',
        carregar: professor.loadLibrary,
        montar: () => leisCatalogo == null
            ? professor.TelaProfessor(
                onVoltar: onVoltar,
                onAbrirPremium: onAbrirPremium,
                modoInicial: modoInicial)
            : professor.TelaProfessor(
                onVoltar: onVoltar,
                onAbrirPremium: onAbrirPremium,
                modoInicial: modoInicial,
                leisCatalogo: leisCatalogo!),
      );
}

class TelaQuestoesPrimePagina extends StatelessWidget {
  const TelaQuestoesPrimePagina({super.key, this.praticar = false});
  final bool praticar;
  @override
  Widget build(BuildContext context) => _RotaDeferred(
        nome: 'Questões',
        carregar: questoes_pagina.loadLibrary,
        montar: () =>
            questoes_pagina.TelaQuestoesPrimePagina(praticar: praticar),
      );
}

typedef TelaQuestoes = TelaQuestoesPrimePagina;

class TelaFlashcardsPrimePagina extends StatelessWidget {
  const TelaFlashcardsPrimePagina({super.key});
  @override
  Widget build(BuildContext context) => _RotaDeferred(
        nome: 'Flashcards',
        carregar: flashcards_pagina.loadLibrary,
        montar: () => flashcards_pagina.TelaFlashcardsPrimePagina(),
      );
}

class TelaFlashcards extends StatelessWidget {
  const TelaFlashcards({super.key});
  @override
  Widget build(BuildContext context) => const TelaFlashcardsPrimePagina();
}

class TelaSimuladosPrimePagina extends StatelessWidget {
  const TelaSimuladosPrimePagina({super.key});
  @override
  Widget build(BuildContext context) => _RotaDeferred(
        nome: 'Simulados',
        carregar: simulados_pagina.loadLibrary,
        montar: () => simulados_pagina.TelaSimuladosPrimePagina(),
      );
}

class TelaPraticarVacatio extends StatelessWidget {
  const TelaPraticarVacatio({super.key});
  @override
  Widget build(BuildContext context) => _RotaDeferred(
        nome: 'Praticar',
        carregar: estudar.loadLibrary,
        montar: () => estudar.TelaPraticarVacatio(),
      );
}

class TelaEstudarVacatio extends StatelessWidget {
  const TelaEstudarVacatio({
    super.key,
    this.onQuestoes,
    this.onFlashcards,
    this.onMapaMental,
    this.onDesempenho,
    this.onPraticar,
  });
  final VoidCallback? onQuestoes;
  final VoidCallback? onFlashcards;
  final VoidCallback? onMapaMental;
  final VoidCallback? onDesempenho;
  final VoidCallback? onPraticar;
  @override
  Widget build(BuildContext context) => _RotaDeferred(
        nome: 'Estudar',
        carregar: estudar.loadLibrary,
        montar: () => estudar.TelaEstudarVacatio(
          onQuestoes: onQuestoes,
          onFlashcards: onFlashcards,
          onMapaMental: onMapaMental,
          onDesempenho: onDesempenho,
          onPraticar: onPraticar,
        ),
      );
}

class TelaEstudosVacatio extends StatelessWidget {
  const TelaEstudosVacatio({
    super.key,
    this.onQuestoes,
    this.onFlashcards,
    this.onResumos,
    this.onDesempenho,
    this.onRevisar,
  });
  final VoidCallback? onQuestoes;
  final VoidCallback? onFlashcards;
  final VoidCallback? onResumos;
  final VoidCallback? onDesempenho;
  final void Function(String tabela, String artigo)? onRevisar;
  @override
  Widget build(BuildContext context) => _RotaDeferred(
        nome: 'Estudos',
        carregar: estudos.loadLibrary,
        montar: () => estudos.TelaEstudosVacatio(
          onQuestoes: onQuestoes,
          onFlashcards: onFlashcards,
          onResumos: onResumos,
          onDesempenho: onDesempenho,
          onRevisar: onRevisar,
        ),
      );
}

class TelaHorus extends StatelessWidget {
  const TelaHorus({
    super.key,
    this.abaInicial = AbaHorus.inicio,
    this.onVoltar,
    this.onAbrirPremium,
  });
  final AbaHorus abaInicial;
  final VoidCallback? onVoltar;
  final VoidCallback? onAbrirPremium;
  @override
  Widget build(BuildContext context) => _RotaDeferred(
        nome: 'Horus',
        carregar: horus.loadLibrary,
        montar: () => horus.TelaHorus(
            abaInicial: abaInicial,
            onVoltar: onVoltar,
            onAbrirPremium: onAbrirPremium),
      );
}

class TelaFeed extends StatelessWidget {
  const TelaFeed({super.key, this.noticiaIdInicial});
  final String? noticiaIdInicial;
  @override
  Widget build(BuildContext context) => _RotaDeferred(
        nome: 'Notícias',
        carregar: feed.loadLibrary,
        montar: () => feed.TelaFeed(noticiaIdInicial: noticiaIdInicial),
      );
}

class TelaFeedDesktop extends StatelessWidget {
  const TelaFeedDesktop({super.key, this.onVerTodas});
  final VoidCallback? onVerTodas;
  @override
  Widget build(BuildContext context) => _RotaDeferred(
        nome: 'Notícias',
        carregar: feed_desktop.loadLibrary,
        montar: () => feed_desktop.TelaFeedDesktop(onVerTodas: onVerTodas),
      );
}

class TelaBoletins extends StatelessWidget {
  const TelaBoletins(
      {super.key, this.tipoInicial, this.boletimIdInicial, this.cenaInicial});
  final String? tipoInicial;
  final String? boletimIdInicial;
  // Cena escolhida no deck do card, regra 549: play e Ver
  // boletim abrem o player na cena da capa escolhida.
  final int? cenaInicial;
  @override
  Widget build(BuildContext context) => _RotaDeferred(
        nome: 'Boletins',
        carregar: boletins.loadLibrary,
        montar: () => boletins.TelaBoletins(
            tipoInicial: tipoInicial,
            boletimIdInicial: boletimIdInicial,
            cenaInicial: cenaInicial),
      );
}

class TelaDicionario extends StatelessWidget {
  const TelaDicionario({super.key, this.buscaInicial = ''});
  final String buscaInicial;
  @override
  Widget build(BuildContext context) => _RotaDeferred(
        nome: 'Dicionário',
        carregar: dicionario.loadLibrary,
        montar: () => dicionario.TelaDicionario(buscaInicial: buscaInicial),
      );
}

/// Documentos Prontos igual ao APP.PRIME, regra 706: peticoes,
/// contratos e modelos da pasta do Drive, tela deferred.
class TelaDocumentosPrime extends StatelessWidget {
  const TelaDocumentosPrime({super.key});
  @override
  Widget build(BuildContext context) => _RotaDeferred(
        nome: 'Documentos',
        carregar: documentos_prime.loadLibrary,
        montar: () => documentos_prime.TelaDocumentosPrime(),
      );
}

class TelaBiblioteca extends StatelessWidget {
  const TelaBiblioteca({
    super.key,
    required this.onVoltar,
    required this.abrirPdf,
    this.abrirPdfLivro,
  });
  final VoidCallback onVoltar;
  final AbrirPdf abrirPdf;
  final AbrirPdfLivro? abrirPdfLivro;
  @override
  Widget build(BuildContext context) => _RotaDeferred(
        nome: 'Biblioteca',
        carregar: biblioteca.loadLibrary,
        montar: () => biblioteca.TelaBiblioteca(
            onVoltar: onVoltar, abrirPdf: abrirPdf, abrirPdfLivro: abrirPdfLivro),
      );
}

class TelaLandingPageEstudos extends StatelessWidget {
  const TelaLandingPageEstudos({
    super.key,
    required this.onIniciarJornada,
    required this.onEntrar,
  });
  final VoidCallback onIniciarJornada;
  final VoidCallback onEntrar;
  @override
  Widget build(BuildContext context) => _RotaDeferred(
        nome: 'Estudos Jurídicos',
        carregar: landing.loadLibrary,
        montar: () => landing.TelaLandingPageEstudos(
            onIniciarJornada: onIniciarJornada, onEntrar: onEntrar),
      );
}

class TelaFerramentasVacatio extends StatelessWidget {
  const TelaFerramentasVacatio({
    super.key,
    required this.abrirBiblioteca,
    this.onVoltar,
  });
  final Widget Function(BuildContext) abrirBiblioteca;
  final VoidCallback? onVoltar;
  @override
  Widget build(BuildContext context) => _RotaDeferred(
        nome: 'Ferramentas',
        carregar: ferramentas.loadLibrary,
        montar: () => ferramentas.TelaFerramentasVacatio(
            abrirBiblioteca: abrirBiblioteca, onVoltar: onVoltar),
      );
}

class TelaLicoes extends StatelessWidget {
  const TelaLicoes({
    super.key,
    this.leiSlugInicial,
    this.artigoInicial,
    this.leiNomeInicial,
    this.materiaInicial,
  });
  final String? leiSlugInicial;
  final int? artigoInicial;
  final String? leiNomeInicial;
  final String? materiaInicial;
  @override
  Widget build(BuildContext context) => _RotaDeferred(
        nome: 'Lições',
        carregar: estudo.loadLibrary,
        montar: () => estudo.TelaLicoes(
          leiSlugInicial: leiSlugInicial,
          artigoInicial: artigoInicial,
          leiNomeInicial: leiNomeInicial,
          materiaInicial: materiaInicial,
        ),
      );
}

class TelaChatHorus extends StatelessWidget {
  const TelaChatHorus({super.key});
  @override
  Widget build(BuildContext context) => _RotaDeferred(
        nome: 'Chat Horus',
        carregar: estudo.loadLibrary,
        montar: () => estudo.TelaChatHorus(),
      );
}

class TelaPraticarArtigoCp extends StatelessWidget {
  const TelaPraticarArtigoCp({super.key, required this.numero});
  final int numero;
  @override
  Widget build(BuildContext context) => _RotaDeferred(
        nome: 'Praticar o artigo',
        carregar: artigo_praticar_cp.loadLibrary,
        montar: () => artigo_praticar_cp.TelaPraticarArtigoCp(numero: numero),
      );
}

/// Regra 672: praticar so do artigo aberto, layout proprio,
/// sem redirecionar para Questões, Flashcards ou Lições gerais.
class TelaPraticarArtigo extends StatelessWidget {
  const TelaPraticarArtigo({
    super.key,
    required this.lei,
    required this.artigo,
    required this.modo,
  });
  final Lei lei;
  final Artigo artigo;
  final int modo;
  @override
  Widget build(BuildContext context) => _RotaDeferred(
        nome: 'Praticar o artigo',
        carregar: praticar_artigo.loadLibrary,
        montar: () => praticar_artigo.TelaPraticarArtigo(
          lei: lei,
          artigo: artigo,
          modo: praticar_artigo.ModoPraticarArtigo.values[modo],
        ),
      );
}

class TelaAudiobooksTodosInicio extends StatelessWidget {
  const TelaAudiobooksTodosInicio({
    super.key,
    required this.livros,
    required this.player,
    this.abrirLivro,
    this.abrirBiblioteca,
  });
  final List<LivroBiblioteca> livros;
  final PlayerGlobalVacatio player;
  final void Function(LivroBiblioteca livro)? abrirLivro;
  final VoidCallback? abrirBiblioteca;
  @override
  Widget build(BuildContext context) => _RotaDeferred(
        nome: 'Audiobooks',
        carregar: audiobooks_telas.loadLibrary,
        montar: () => audiobooks_telas.TelaAudiobooksTodosInicio(
            livros: livros,
            player: player,
            abrirLivro: abrirLivro,
            abrirBiblioteca: abrirBiblioteca),
      );
}

class TelaAudiobookImersivoInicio extends StatelessWidget {
  const TelaAudiobookImersivoInicio({
    super.key,
    required this.audiobook,
    required this.player,
    this.livro,
    this.abrirLivro,
  });
  final AudiobookLivroClassico audiobook;
  final PlayerGlobalVacatio player;
  final LivroBiblioteca? livro;
  final void Function(LivroBiblioteca livro)? abrirLivro;
  @override
  Widget build(BuildContext context) => _RotaDeferred(
        nome: 'Audiobook',
        carregar: audiobooks_telas.loadLibrary,
        montar: () => audiobooks_telas.TelaAudiobookImersivoInicio(
            audiobook: audiobook,
            player: player,
            livro: livro,
            abrirLivro: abrirLivro),
      );
}

class TelaResumoImersivoInicio extends StatelessWidget {
  const TelaResumoImersivoInicio({
    super.key,
    required this.resumo,
    required this.player,
    this.livro,
    this.abrirLivro,
  });
  final ResumoLivroClassico resumo;
  final PlayerGlobalVacatio player;
  final LivroBiblioteca? livro;
  final void Function(LivroBiblioteca livro)? abrirLivro;
  @override
  Widget build(BuildContext context) => _RotaDeferred(
        nome: 'Resumo em áudio',
        carregar: audiobooks_telas.loadLibrary,
        montar: () => audiobooks_telas.TelaResumoImersivoInicio(
            resumo: resumo,
            player: player,
            livro: livro,
            abrirLivro: abrirLivro),
      );
}

/// Slug do Exploradores, leve, para o carrossel do Inicio
/// desviar para a tela imersiva sem importar o player pesado.
const slugAudiobookExploradoresCavernasDeferred =
    'o-caso-dos-exploradores-de-cavernas';

Future<void> abrirAudiobookExploradoresCavernasDeferred(
  BuildContext context, {
  VoidCallback? aoLerPdf,
}) async {
  await _carregarBibliotecaDeferred(audiobook_imersivo.loadLibrary);
  if (!context.mounted) return;
  await audiobook_imersivo.abrirAudiobookExploradoresCavernas(context,
      aoLerPdf: aoLerPdf);
}

class TelaPraticarAreaVacatio extends StatelessWidget {
  const TelaPraticarAreaVacatio({super.key, required this.areaSlug});
  final String areaSlug;
  @override
  Widget build(BuildContext context) => _RotaDeferred(
        nome: 'Praticar',
        carregar: praticar.loadLibrary,
        montar: () => praticar.TelaPraticarAreaVacatio(areaSlug: areaSlug),
      );
}

class TelaPraticarLeiVacatio extends StatelessWidget {
  const TelaPraticarLeiVacatio({super.key, required this.leiSlug});
  final String leiSlug;
  @override
  Widget build(BuildContext context) => _RotaDeferred(
        nome: 'Praticar',
        carregar: praticar.loadLibrary,
        montar: () => praticar.TelaPraticarLeiVacatio(leiSlug: leiSlug),
      );
}

class TelaPraticarSessaoVacatio extends StatelessWidget {
  const TelaPraticarSessaoVacatio({
    super.key,
    required this.leiSlug,
    this.bloco,
    this.titulo,
    this.inicio,
    this.fim,
    this.artigoIdFoco,
    this.onSair,
  });
  final String leiSlug;
  final String? bloco;
  final String? titulo;
  final int? inicio;
  final int? fim;
  final String? artigoIdFoco;
  final VoidCallback? onSair;
  @override
  Widget build(BuildContext context) => _RotaDeferred(
        nome: 'Praticar',
        carregar: praticar.loadLibrary,
        montar: () => praticar.TelaPraticarSessaoVacatio(
          leiSlug: leiSlug,
          bloco: bloco,
          titulo: titulo,
          inicio: inicio,
          fim: fim,
          artigoIdFoco: artigoIdFoco,
          onSair: onSair,
        ),
      );
}

class TelaRadarDeputadoDetalhe extends StatelessWidget {
  const TelaRadarDeputadoDetalhe({super.key, required this.id, this.onVoltar});
  final String id;
  final VoidCallback? onVoltar;
  @override
  Widget build(BuildContext context) => _RotaDeferred(
        nome: 'Deputado',
        carregar: radar.loadLibrary,
        montar: () =>
            radar.TelaRadarDeputadoDetalhe(id: id, onVoltar: onVoltar),
      );
}

class TelaRadarPLDetalhe extends StatelessWidget {
  const TelaRadarPLDetalhe({
    super.key,
    required this.id,
    this.onVoltar,
    this.offline = false,
  });
  final String id;
  final VoidCallback? onVoltar;
  final bool offline;
  @override
  Widget build(BuildContext context) => _RotaDeferred(
        nome: 'Proposição',
        carregar: radar.loadLibrary,
        montar: () => radar.TelaRadarPLDetalhe(
            id: id, onVoltar: onVoltar, offline: offline),
      );
}

class TelaApresentacaoLivro extends StatelessWidget {
  const TelaApresentacaoLivro({super.key, required this.apresentacaoId});
  final String apresentacaoId;
  @override
  Widget build(BuildContext context) => _RotaDeferred(
        nome: 'Apresentação do livro',
        carregar: internas_normas.loadLibrary,
        montar: () => internas_normas.TelaApresentacaoLivro(
            apresentacaoId: apresentacaoId),
      );
}

class TelaOutrasNormas extends StatelessWidget {
  const TelaOutrasNormas({super.key, required this.slug});
  final String slug;
  @override
  Widget build(BuildContext context) => _RotaDeferred(
        nome: 'Normas',
        carregar: internas_normas.loadLibrary,
        montar: () => internas_normas.TelaOutrasNormas(slug: slug),
      );
}

class TelaNovidades extends StatelessWidget {
  const TelaNovidades({super.key, this.onVoltar});
  final VoidCallback? onVoltar;
  @override
  Widget build(BuildContext context) => _RotaDeferred(
        nome: 'Novidades',
        carregar: novidades.loadLibrary,
        montar: () => novidades.TelaNovidades(onVoltar: onVoltar),
      );
}

class TelaSuporteVacatio extends StatelessWidget {
  const TelaSuporteVacatio({super.key, this.onVoltar});
  final VoidCallback? onVoltar;
  @override
  Widget build(BuildContext context) => _RotaDeferred(
        nome: 'Suporte',
        carregar: suporte_sobre.loadLibrary,
        montar: () => suporte_sobre.TelaSuporteVacatio(onVoltar: onVoltar),
      );
}

class TelaSobreVacatio extends StatelessWidget {
  const TelaSobreVacatio({super.key, this.onVoltar});
  final VoidCallback? onVoltar;
  @override
  Widget build(BuildContext context) => _RotaDeferred(
        nome: 'Sobre',
        carregar: suporte_sobre.loadLibrary,
        montar: () => suporte_sobre.TelaSobreVacatio(onVoltar: onVoltar),
      );
}

class TelaDocumentoLegalDeferred extends StatelessWidget {
  const TelaDocumentoLegalDeferred({super.key, required this.tipo});
  final String tipo;
  @override
  Widget build(BuildContext context) => _RotaDeferred(
        nome: tipo == 'termos' ? 'Termos de Uso' : 'Privacidade',
        carregar: documentos_legais.loadLibrary,
        montar: () =>
            documentos_legais.TelaDocumentoLegalEstudos(tipo: tipo),
      );
}

class TelaNewsletterVacatio extends StatelessWidget {
  const TelaNewsletterVacatio({super.key, this.onVoltar, this.emailInicial});
  final VoidCallback? onVoltar;
  final String? emailInicial;
  @override
  Widget build(BuildContext context) => _RotaDeferred(
        nome: 'Newsletter',
        carregar: newsletter.loadLibrary,
        montar: () => newsletter.TelaNewsletterVacatio(
            onVoltar: onVoltar, emailInicial: emailInicial),
      );
}

class TelaPraticarOpcoesVacatio extends StatelessWidget {
  const TelaPraticarOpcoesVacatio({super.key});
  @override
  Widget build(BuildContext context) => _RotaDeferred(
        nome: 'Praticar',
        carregar: praticar_opcoes.loadLibrary,
        montar: () => praticar_opcoes.TelaPraticarOpcoesVacatio(),
      );
}

Future<void> mostrarFolhaPraticarVacatioDeferred(BuildContext context) async {
  await _carregarBibliotecaDeferred(praticar_opcoes.loadLibrary);
  if (!context.mounted) return;
  await praticar_opcoes.mostrarFolhaPraticarVacatio(context);
}


class VisualizadorPostResumidoVacatio extends StatelessWidget {
  const VisualizadorPostResumidoVacatio({
    super.key,
    required this.post,
    required this.onFechar,
  });
  final PostResumidoFeed post;
  final VoidCallback onFechar;
  @override
  Widget build(BuildContext context) => _RotaDeferred(
        nome: 'Post resumido',
        carregar: feed_desktop.loadLibrary,
        montar: () => feed_desktop.VisualizadorPostResumidoVacatio(
            post: post, onFechar: onFechar),
      );
}


class TelaConta extends StatelessWidget {
  const TelaConta({super.key});
  @override
  Widget build(BuildContext context) => _RotaDeferred(
        nome: 'Conta',
        carregar: conta.loadLibrary,
        montar: () => conta.TelaConta(),
      );
}

class TelaBuscaLeis extends StatelessWidget {
  const TelaBuscaLeis({super.key, this.buscaInicial = ''});
  final String buscaInicial;
  @override
  Widget build(BuildContext context) => _RotaDeferred(
        nome: 'Buscar leis',
        carregar: tela_busca_leis.loadLibrary,
        montar: () => tela_busca_leis.TelaBuscaLeis(buscaInicial: buscaInicial),
      );
}

class TelaCategoriaLeis extends StatelessWidget {
  const TelaCategoriaLeis({super.key, required this.categoria});
  final String categoria;
  @override
  Widget build(BuildContext context) => _RotaDeferred(
        nome: 'Categoria de leis',
        carregar: tela_busca_leis.loadLibrary,
        montar: () => tela_busca_leis.TelaCategoriaLeis(categoria: categoria),
      );
}

class TelaBuscaLeiAberta extends StatelessWidget {
  const TelaBuscaLeiAberta({
    super.key,
    required this.lei,
    required this.artigos,
    required this.recentes,
  });
  final Lei lei;
  final List<Artigo> artigos;
  final List<String> recentes;
  @override
  Widget build(BuildContext context) => _RotaDeferred(
        nome: 'Buscar na lei',
        carregar: tela_busca_leis.loadLibrary,
        montar: () => tela_busca_leis.TelaBuscaLeiAberta(
            lei: lei, artigos: artigos, recentes: recentes),
      );
}

class TelaLeiAberta extends StatelessWidget {
  const TelaLeiAberta({
    super.key,
    required this.lei,
    this.offline = false,
    this.artigoInicial,
  });
  final Lei lei;
  final bool offline;
  final String? artigoInicial;
  @override
  Widget build(BuildContext context) => _RotaDeferred(
        nome: 'Lei',
        carregar: tela_lei_aberta.loadLibrary,
        montar: () => tela_lei_aberta.TelaLeiAberta(
            lei: lei, offline: offline, artigoInicial: artigoInicial),
      );
}

class TelaPdf extends StatelessWidget {
  const TelaPdf({
    super.key,
    required this.titulo,
    required this.url,
    this.livro,
    this.heroTagCapa,
  });
  final String titulo;
  final String url;
  final LivroBiblioteca? livro;
  final Object? heroTagCapa;
  @override
  Widget build(BuildContext context) => _RotaDeferred(
        nome: 'Livro',
        carregar: tela_artigo_aberto.loadLibrary,
        montar: () => tela_artigo_aberto.TelaPdf(
            titulo: titulo, url: url, livro: livro, heroTagCapa: heroTagCapa),
      );
}

class TelaArtigoAberto extends StatelessWidget {
  const TelaArtigoAberto({
    super.key,
    required this.lei,
    required this.artigo,
    this.artigos,
  });
  final Lei lei;
  final Artigo artigo;
  final List<Artigo>? artigos;
  @override
  Widget build(BuildContext context) => _RotaDeferred(
        nome: 'Artigo',
        carregar: tela_artigo_aberto.loadLibrary,
        montar: () => tela_artigo_aberto.TelaArtigoAberto(
            lei: lei, artigo: artigo, artigos: artigos),
      );
}

class TelaAulaArtigo extends StatelessWidget {
  const TelaAulaArtigo({super.key, required this.lei, required this.artigo});
  final Lei lei;
  final Artigo artigo;
  @override
  Widget build(BuildContext context) => _RotaDeferred(
        nome: 'Aula do artigo',
        carregar: tela_artigo_aberto.loadLibrary,
        montar: () =>
            tela_artigo_aberto.TelaAulaArtigo(lei: lei, artigo: artigo),
      );
}

class TelaTodasFuncoes extends StatelessWidget {
  const TelaTodasFuncoes({super.key});
  @override
  Widget build(BuildContext context) => _RotaDeferred(
        nome: 'Todas as funções',
        carregar: tela_todas_funcoes.loadLibrary,
        montar: () => tela_todas_funcoes.TelaTodasFuncoes(),
      );
}

class TelaItensContaVacatio extends StatelessWidget {
  const TelaItensContaVacatio({super.key, required this.tipo});
  final TipoItemMeuEspaco tipo;
  @override
  Widget build(BuildContext context) => _RotaDeferred(
        nome: 'Meu espaço',
        carregar: meu_espaco.loadLibrary,
        montar: () => meu_espaco.TelaItensContaVacatio(tipo: tipo),
      );
}

class TelaMeuEspacoVacatio extends StatelessWidget {
  const TelaMeuEspacoVacatio({super.key});
  @override
  Widget build(BuildContext context) => _RotaDeferred(
        nome: 'Meu espaço',
        carregar: meu_espaco.loadLibrary,
        montar: () => meu_espaco.TelaMeuEspacoVacatio(),
      );
}

class TelaAnotacoesVacatio extends StatelessWidget {
  const TelaAnotacoesVacatio({super.key});
  @override
  Widget build(BuildContext context) => _RotaDeferred(
        nome: 'Anotações',
        carregar: anotacoes.loadLibrary,
        montar: () => anotacoes.TelaAnotacoesVacatio(),
      );
}

class TelaMeusArtigosVacatio extends StatelessWidget {
  const TelaMeusArtigosVacatio({super.key});
  @override
  Widget build(BuildContext context) => _RotaDeferred(
        nome: 'Meus artigos',
        carregar: pessoal.loadLibrary,
        montar: () => pessoal.TelaMeusArtigosVacatio(),
      );
}

class TelaMeusAvisosVacatio extends StatelessWidget {
  const TelaMeusAvisosVacatio({super.key});
  @override
  Widget build(BuildContext context) => _RotaDeferred(
        nome: 'Meus avisos',
        carregar: pessoal.loadLibrary,
        montar: () => pessoal.TelaMeusAvisosVacatio(),
      );
}

class TelaMinhasLeisVacatio extends StatelessWidget {
  const TelaMinhasLeisVacatio({super.key});
  @override
  Widget build(BuildContext context) => _RotaDeferred(
        nome: 'Minhas leis',
        carregar: pessoal.loadLibrary,
        montar: () => pessoal.TelaMinhasLeisVacatio(),
      );
}

class TelaMeusLivrosVacatio extends StatelessWidget {
  const TelaMeusLivrosVacatio({super.key});
  @override
  Widget build(BuildContext context) => _RotaDeferred(
        nome: 'Meus livros',
        carregar: pessoal.loadLibrary,
        montar: () => pessoal.TelaMeusLivrosVacatio(),
      );
}

class TelaMeusFilmesVacatio extends StatelessWidget {
  const TelaMeusFilmesVacatio({super.key});
  @override
  Widget build(BuildContext context) => _RotaDeferred(
        nome: 'Meus filmes',
        carregar: pessoal.loadLibrary,
        montar: () => pessoal.TelaMeusFilmesVacatio(),
      );
}

class TelaMinhasJurisprudenciasVacatio extends StatelessWidget {
  const TelaMinhasJurisprudenciasVacatio({super.key});
  @override
  Widget build(BuildContext context) => _RotaDeferred(
        nome: 'Minhas jurisprudências',
        carregar: pessoal.loadLibrary,
        montar: () => pessoal.TelaMinhasJurisprudenciasVacatio(),
      );
}

class TelaMinhasTematicasVacatio extends StatelessWidget {
  const TelaMinhasTematicasVacatio({super.key});
  @override
  Widget build(BuildContext context) => _RotaDeferred(
        nome: 'Minhas temáticas',
        carregar: pessoal.loadLibrary,
        montar: () => pessoal.TelaMinhasTematicasVacatio(),
      );
}

class TelaLembretesEstudoVacatio extends StatelessWidget {
  const TelaLembretesEstudoVacatio({super.key});
  @override
  Widget build(BuildContext context) => _RotaDeferred(
        nome: 'Lembretes de estudo',
        carregar: lembretes.loadLibrary,
        montar: () => lembretes.TelaLembretesEstudoVacatio(),
      );
}

class TelaMeusLembretesVacatio extends StatelessWidget {
  const TelaMeusLembretesVacatio({super.key});
  @override
  Widget build(BuildContext context) => _RotaDeferred(
        nome: 'Meus lembretes',
        carregar: lembretes.loadLibrary,
        montar: () => lembretes.TelaMeusLembretesVacatio(),
      );
}

class TelaPreferenciasLembretesVacatio extends StatelessWidget {
  const TelaPreferenciasLembretesVacatio({super.key});
  @override
  Widget build(BuildContext context) => _RotaDeferred(
        nome: 'Preferências de lembretes',
        carregar: lembretes.loadLibrary,
        montar: () => lembretes.TelaPreferenciasLembretesVacatio(),
      );
}

class TelaBuscaGeralInicio extends StatelessWidget {
  const TelaBuscaGeralInicio({super.key});
  @override
  Widget build(BuildContext context) => _RotaDeferred(
        nome: 'Busca',
        carregar: busca_geral_inicio.loadLibrary,
        montar: () => busca_geral_inicio.TelaBuscaGeralInicio(),
      );
}

Future<void> abrirBuscaGeralInicioVacatioDeferred(
    BuildContext context) async {
  await _carregarBibliotecaDeferred(busca_geral_inicio.loadLibrary);
  if (!context.mounted) return;
  await busca_geral_inicio.abrirBuscaGeralInicioVacatio(context);
}


class TelaGoogleEstudos extends StatelessWidget {
  const TelaGoogleEstudos({super.key});
  @override
  Widget build(BuildContext context) => _RotaDeferred(
        nome: 'Google',
        carregar: google_servicos.loadLibrary,
        montar: () => google_servicos.TelaGoogleEstudos(),
      );
}

class TelaAdminGoogleEstudos extends StatelessWidget {
  const TelaAdminGoogleEstudos({super.key});
  @override
  Widget build(BuildContext context) => _RotaDeferred(
        nome: 'Google',
        carregar: google_servicos.loadLibrary,
        montar: () => google_servicos.TelaAdminGoogleEstudos(),
      );
}

class TelaLugaresPertoEstudos extends StatelessWidget {
  const TelaLugaresPertoEstudos({super.key});
  @override
  Widget build(BuildContext context) => _RotaDeferred(
        nome: 'Locais jurídicos',
        carregar: google_lugares.loadLibrary,
        montar: () => google_lugares.TelaLugaresPertoEstudos(),
      );
}

class TelaLerFotoEstudos extends StatelessWidget {
  const TelaLerFotoEstudos({super.key});
  @override
  Widget build(BuildContext context) => _RotaDeferred(
        nome: 'Ler foto',
        carregar: google_leitura.loadLibrary,
        montar: () => google_leitura.TelaLerFotoEstudos(),
      );
}

class TelaDesktopPromoVacatio extends StatelessWidget {
  const TelaDesktopPromoVacatio({super.key});
  @override
  Widget build(BuildContext context) => _RotaDeferred(
        nome: 'Desktop',
        carregar: desktop_promo.loadLibrary,
        montar: () => desktop_promo.TelaDesktopPromoVacatio(),
      );
}

class TelaCompartilhadoVacatio extends StatelessWidget {
  const TelaCompartilhadoVacatio({super.key});
  @override
  Widget build(BuildContext context) => _RotaDeferred(
        nome: 'Compartilhado',
        carregar: compartilhado.loadLibrary,
        montar: () => compartilhado.TelaCompartilhadoVacatio(),
      );
}

class TelaCentralNotificacoes extends StatelessWidget {
  const TelaCentralNotificacoes({super.key, this.onAbrirItem, this.agora});
  final AbrirItemNotificacaoEstudos? onAbrirItem;
  final DateTime? agora;
  @override
  Widget build(BuildContext context) => _RotaDeferred(
        nome: 'Notificações',
        carregar: notificacoes_central.loadLibrary,
        montar: () => notificacoes_central.TelaCentralNotificacoes(
            onAbrirItem: onAbrirItem, agora: agora),
      );
}

Future<void> abrirCentralNotificacoesEstudosDeferred(
  BuildContext context, {
  AbrirItemNotificacaoEstudos? onAbrirItem,
}) async {
  await _carregarBibliotecaDeferred(notificacoes_central.loadLibrary);
  if (!context.mounted) return;
  await notificacoes_central.abrirCentralNotificacoesEstudos(context,
      onAbrirItem: onAbrirItem);
}

class TelaBuscaUniversal extends StatelessWidget {
  const TelaBuscaUniversal({super.key, this.onAbrirFuncao});
  final void Function(String idFuncao)? onAbrirFuncao;
  @override
  Widget build(BuildContext context) => _RotaDeferred(
        nome: 'Busca',
        carregar: busca_universal.loadLibrary,
        montar: () =>
            busca_universal.TelaBuscaUniversal(onAbrirFuncao: onAbrirFuncao),
      );
}

Future<void> abrirBuscaUniversalEstudosDeferred(
  BuildContext context, {
  void Function(String idFuncao)? onAbrirFuncao,
}) async {
  await _carregarBibliotecaDeferred(busca_universal.loadLibrary);
  if (!context.mounted) return;
  await busca_universal.abrirBuscaUniversalEstudos(context,
      onAbrirFuncao: onAbrirFuncao);
}

/// Baixa e monta o chunk deferred da transcricao e do estudo
/// em segundo plano, para a folha do player nao esperar essa
/// parte no toque, regra 484. Chamar ao tocar o audio e ao
/// comecar a subir a folha, nunca aguardar no caminho.
void precarregarTranscricaoPlayerEstudos() {
  unawaited(player_transcricao.loadLibrary().catchError((Object _) {}));
}

/// Transcricao das Materias por aula_id, regra 702, fora da
/// abertura: busca na tabela audioaulas_materias_transcricoes
/// em paralelo com o play. Nulo e sem transcricao ainda,
/// sem sessao ou erro, e o audio segue sem travar.
Future<({List<FraseTranscricaoEstudos> frases, String? texto})?>
    buscarTranscricaoMateriasDeferred(int aulaId) async {
  try {
    await _carregarBibliotecaDeferred(audioaulas_transcricao.loadLibrary);
    final pronta =
        await audioaulas_transcricao.buscarTranscricaoAudioaulaMaterias(
      aulaId,
    );
    if (pronta == null) return null;
    return (frases: pronta.frases, texto: pronta.texto);
  } catch (_) {
    return null;
  }
}

class SecaoTranscricaoPlayerEstudos extends StatelessWidget {
  const SecaoTranscricaoPlayerEstudos({
    super.key,
    required this.segundos,
    required this.cor,
    this.frases = const [],
    this.tabelas = const {},
    this.texto,
    this.fonteTitulo,
    this.fonteTexto,
    this.fonteDescricao,
    this.fonteEhArtigo = false,
    this.estudo,
    this.questaoVisual,
    this.aoBuscarSegundos,
    this.transcricaoLigada = false,
    this.aoMudarTranscricao,
  });
  final ValueListenable<double> segundos;
  final Color cor;
  final List<FraseTranscricaoEstudos> frases;
  final Map<int, TabelaTranscricaoEstudos> tabelas;
  final String? texto;
  final String? fonteTitulo;
  final String? fonteTexto;
  final String? fonteDescricao;
  final bool fonteEhArtigo;
  final EstudoAudioPlayerEstudos? estudo;
  final QuestaoVisualTranscricaoEstudos? questaoVisual;
  final void Function(double segundos)? aoBuscarSegundos;
  final bool transcricaoLigada;
  final ValueChanged<bool>? aoMudarTranscricao;
  @override
  Widget build(BuildContext context) => _RotaDeferred(
        nome: 'Transcrição',
        carregar: player_transcricao.loadLibrary,
        montar: () => player_transcricao.SecaoTranscricaoPlayerEstudos(
          segundos: segundos,
          cor: cor,
          frases: frases,
          tabelas: tabelas,
          texto: texto,
          fonteTitulo: fonteTitulo,
          fonteTexto: fonteTexto,
          fonteDescricao: fonteDescricao,
          fonteEhArtigo: fonteEhArtigo,
          estudo: estudo,
          questaoVisual: questaoVisual,
          aoBuscarSegundos: aoBuscarSegundos,
          transcricaoLigada: transcricaoLigada,
          aoMudarTranscricao: aoMudarTranscricao,
        ),
      );
}

class TelaDesktopLinkVacatio extends StatelessWidget {
  const TelaDesktopLinkVacatio({super.key, required this.token, this.onFechar});
  final String token;
  final VoidCallback? onFechar;
  @override
  Widget build(BuildContext context) => _RotaDeferred(
        nome: 'Desktop',
        carregar: deep_links_telas.loadLibrary,
        montar: () => deep_links_telas.TelaDesktopLinkVacatio(
            token: token, onFechar: onFechar),
      );
}

class TelaResetSenhaDeepLinkVacatio extends StatelessWidget {
  const TelaResetSenhaDeepLinkVacatio({
    super.key,
    required this.parametros,
    this.onConcluido,
  });
  final Map<String, String> parametros;
  final VoidCallback? onConcluido;
  @override
  Widget build(BuildContext context) => _RotaDeferred(
        nome: 'Nova senha',
        carregar: deep_links_telas.loadLibrary,
        montar: () => deep_links_telas.TelaResetSenhaDeepLinkVacatio(
            parametros: parametros, onConcluido: onConcluido),
      );
}

class TelaPostsResumidosVacatio extends StatelessWidget {
  const TelaPostsResumidosVacatio({super.key, this.postIdInicial});
  final String? postIdInicial;
  @override
  Widget build(BuildContext context) => _RotaDeferred(
        nome: 'Posts resumidos',
        carregar: deep_links_telas.loadLibrary,
        montar: () => deep_links_telas.TelaPostsResumidosVacatio(
            postIdInicial: postIdInicial),
      );
}

class TelaCatalogoCompleto extends StatelessWidget {
  const TelaCatalogoCompleto({super.key});
  @override
  Widget build(BuildContext context) => _RotaDeferred(
        nome: 'Catálogo de leis',
        carregar: tela_catalogo_completo.loadLibrary,
        montar: () => tela_catalogo_completo.TelaCatalogoCompleto(),
      );
}

class TelaFavoritosArtigos extends StatelessWidget {
  const TelaFavoritosArtigos({super.key});
  @override
  Widget build(BuildContext context) => _RotaDeferred(
        nome: 'Favoritos',
        carregar: tela_catalogo_completo.loadLibrary,
        montar: () => tela_catalogo_completo.TelaFavoritosArtigos(),
      );
}

class TelaMenuLateral extends StatelessWidget {
  const TelaMenuLateral({super.key});
  @override
  Widget build(BuildContext context) => _RotaDeferred(
        nome: 'Menu',
        carregar: tela_menu_lateral.loadLibrary,
        montar: () => tela_menu_lateral.TelaMenuLateral(),
      );
}


/// Rota do Professor no deslize global da direita para a
/// esquerda, igual a real, correcao de Wesley em 2026-12-23.
/// O desbloqueio da voz acontece no primeiro toque na tela do
/// Professor, que ja escuta qualquer toque.
class RotaProfessorInstantanea extends RotaPaginaEstudos<void> {
  RotaProfessorInstantanea({required super.builder});
}

Future<void> mostrarDetalheLivroDeferred(
  BuildContext context,
  LivroBiblioteca livro, {
  required AbrirPdf abrirPdf,
  AbrirPdfLivro? abrirPdfLivro,
  Object? heroTagCapa,
}) async {
  await _carregarBibliotecaDeferred(biblioteca.loadLibrary);
  if (!context.mounted) return;
  biblioteca.mostrarDetalheLivro(context, livro,
      abrirPdf: abrirPdf, abrirPdfLivro: abrirPdfLivro, heroTagCapa: heroTagCapa);
}

Future<void> abrirBuscaLeisVacatioDeferred(BuildContext context) async {
  await _carregarBibliotecaDeferred(tela_catalogo_completo.loadLibrary);
  if (!context.mounted) return;
  await tela_catalogo_completo.abrirBuscaLeisVacatio(context);
}
