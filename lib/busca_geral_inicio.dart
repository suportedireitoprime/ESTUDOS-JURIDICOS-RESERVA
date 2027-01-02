import 'registro_erros.dart';
import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'tema_estudos.dart';
import 'velocidade_percebida_estudos.dart';
import 'biblioteca_modelo.dart';
import 'modelos_lei.dart';

import 'player_audio.dart';
import 'dart:math' as math;
import 'professor_modelos.dart';
import 'resumos.dart' show ResumoJuridico, LeitorResumoJuridico;
import 'resumos_catalogo_prime.dart';
import 'dicionario.dart' show carregarTermosDicionarioEmLotes;
import 'rotas_deferred.dart';
import 'main.dart';
import 'busca_universal.dart' show buscarArtigosBuscaEstudos;
import 'conteudo_remoto.dart' show slugBancoLeiEstudos;
import 'tela_conteudo_legado.dart';

/// Busca principal do Inicio. Diferente da busca de Leis, aqui nao
/// existe modo Numero nem teclado de artigo: a pessoa escreve um
/// tema ou uma funcao e recebe tudo que cita aquilo, agrupado por
/// tipo, sempre com destino real. Fonte que falha ou esta sem chave
/// simplesmente nao entra, sem resultado inventado.
Future<void> abrirBuscaGeralInicioVacatio(BuildContext context) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Fechar busca geral',
    barrierColor: Colors.black.withValues(alpha: .82),
    transitionDuration: const Duration(milliseconds: 260),
    // Sem desfoque de fundo de tela cheia: ele viajava junto com
    // a folha e reborrava a tela inteira a cada quadro da
    // abertura, com a tela de baixo animando atras. A barreira
    // preta de 0,82 ja esconde o fundo, o desfoque nao pagava
    // o custo. Auditoria de rotas de 2026-12-19.
    pageBuilder: (context, _, __) => const TelaBuscaGeralInicio(),
    transitionBuilder: (context, animacao, _, filho) => SlideTransition(
      position: Tween<Offset>(begin: const Offset(0, 1), end: Offset.zero)
          .animate(CurvedAnimation(
              parent: animacao, curve: const Cubic(.32, .72, 0, 1))),
      child: filho,
    ),
  );
}

class _ResultadoBuscaGeral {
  const _ResultadoBuscaGeral({
    required this.grupo,
    required this.titulo,
    required this.subtitulo,
    required this.icone,
    required this.cor,
    required this.abrir,
    this.relevancia = 3,
  });
  final String grupo;
  final String titulo;
  final String subtitulo;
  final IconData icone;
  final Color cor;
  final int relevancia;
  final void Function(BuildContext context) abrir;
}

/// Linha da lista achatada da busca: cabecalho de grupo ou
/// resultado, para o ListView.builder montar so o que esta perto
/// da tela em vez dos cerca de 230 cards de uma vez.
class _LinhaBuscaGeral {
  const _LinhaBuscaGeral.grupo(this.grupo, this.quantidade)
      : resultado = null;
  const _LinhaBuscaGeral.resultado(this.resultado)
      : grupo = null,
        quantidade = 0;
  final String? grupo;
  final int quantidade;
  final _ResultadoBuscaGeral? resultado;
}

class TelaBuscaGeralInicio extends StatefulWidget {
  const TelaBuscaGeralInicio({super.key});

  @override
  State<TelaBuscaGeralInicio> createState() => _TelaBuscaGeralInicioState();
}

class _TelaBuscaGeralInicioState extends State<TelaBuscaGeralInicio> {
  final _campo = TextEditingController();
  Timer? _debounce;
  String _busca = '';
  bool _buscando = false;
  int _token = 0;
  List<_ResultadoBuscaGeral> _resultados = const [];
  // Agrupamento achatado memoizado: nasce junto com o resultado
  // novo, nunca de novo a cada build.
  List<_LinhaBuscaGeral> _linhas = const [];
  List<String> _recentes = const [];

  static const _chaveRecentesBusca = 'busca_geral_recentes_v1';

  // Artigo vem do indice do servidor, sem baixar lei nenhuma.
  // Antes a primeira busca baixava o texto integral de todas as
  // leis e guardava o indice inteiro na memoria da sessao.
  static Map<String, Lei>? _leiPorSlugBanco;
  static final _cacheBlocos =
      <String, (DateTime, Future<List<(String, String)>>)>{
  };

  // Posicao de cada grupo precomputada: o comparador nao varre
  // a lista de grupos a cada comparacao da ordenacao.
  static final _posicaoGrupo = {
    for (var i = 0; i < _ordemGrupos.length; i++) _ordemGrupos[i]: i,
  };

  static const _ordemGrupos = [
    'Funções',
    'Leis e artigos',
    'Audioaulas',
    'Vídeos e filmes',
    'Resumos',
    'Mapas Mentais',
    'Biblioteca e PDFs',
    'Questões',
    'Flashcards',
    'Dicionário',
    'Blog',
  ];

  @override
  void initState() {
    super.initState();
    _carregarRecentes();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _token++;
    _campo.dispose();
    super.dispose();
  }

  Future<void> _carregarRecentes() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final recentes = prefs.getStringList(_chaveRecentesBusca) ?? const [];
      if (mounted) setState(() => _recentes = recentes.take(8).toList());
    } catch (erro, stack) { registrarErroEstudos(erro, stack, 'busca_geral_inicio'); }
  }

  /// Recente so nasce de busca confirmada, enviar ou abrir resultado,
  /// nunca de cada tecla. Repetido sobe para o topo, sem duplicar.
  Future<void> _registrarRecente(String termo) async {
    final limpo = termo.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (normalizarBuscaLei(limpo).length < 2) return;
    final recentes = [
      limpo,
      for (final recente in _recentes)
        if (normalizarBuscaLei(recente) != normalizarBuscaLei(limpo))
          recente,
    ].take(8).toList();
    if (mounted) setState(() => _recentes = recentes);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_chaveRecentesBusca, recentes);
    } catch (erro, stack) { registrarErroEstudos(erro, stack, 'busca_geral_inicio'); }
  }

  Future<void> _limparRecentes() async {
    setState(() => _recentes = const []);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_chaveRecentesBusca);
    } catch (erro, stack) { registrarErroEstudos(erro, stack, 'busca_geral_inicio'); }
  }

  void _usarTermo(String termo) {
    _campo.text = termo;
    _campo.selection = TextSelection.collapsed(offset: _campo.text.length);
    _aoDigitar(termo);
  }

  bool _casa(String alvo, String termo) {
    final normalizado = normalizarBuscaLei(alvo);
    return termo
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .every(normalizado.contains);
  }

  int _relevancia(String titulo, String termo) {
    final t = normalizarBuscaLei(titulo);
    if (t == termo) return 0;
    if (t.startsWith(termo)) return 1;
    if (t.contains(termo)) return 2;
    return 3;
  }

  /// Troca o resultado e o agrupamento achatado de uma vez so.
  void _definirResultados(List<_ResultadoBuscaGeral> resultados) {
    _resultados = resultados;
    final grupos = <String, List<_ResultadoBuscaGeral>>{};
    for (final resultado in resultados) {
      grupos.putIfAbsent(resultado.grupo, () => []).add(resultado);
    }
    _linhas = [
      for (final grupo in _ordemGrupos)
        if ((grupos[grupo] ?? const []).isNotEmpty) ...[
          _LinhaBuscaGeral.grupo(grupo, grupos[grupo]!.length),
          for (final resultado in grupos[grupo]!)
            _LinhaBuscaGeral.resultado(resultado),
        ],
    ];
  }

  /// Relevancia calculada uma vez por item, antes de ordenar,
  /// nunca dentro do comparador a cada comparacao.
  List<(T, int)> _ordenarPorRelevancia<T>(
      Iterable<T> itens, String Function(T item) titulo, String termo) {
    return [for (final item in itens) (item, _relevancia(titulo(item), termo))]
      ..sort((a, b) => a.$2 - b.$2);
  }

  String _trecho(String texto, String termo) {
    final limpo = limparMarkdown(texto).replaceAll(RegExp(r'\s+'), ' ');
    if (limpo.length <= 150) return limpo;
    final pos = normalizarBuscaLei(limpo).indexOf(termo.split(' ').first);
    final inicio = pos <= 45 ? 0 : pos - 45;
    final fim = math.min(limpo.length, inicio + 150);
    return '${inicio > 0 ? '...' : ''}${limpo.substring(inicio, fim)}${fim < limpo.length ? '...' : ''}';
  }

  void _aoDigitar(String valor) {
    _debounce?.cancel();
    setState(() => _busca = valor);
    if (normalizarBuscaLei(valor).length < 2) {
      // Invalida busca em andamento: resultado velho nao volta para a
      // tela depois que a pessoa apagou o campo.
      _token++;
      setState(() {
        _definirResultados(const []);
        _buscando = false;
      });
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 320), _buscar);
  }

  Future<List<T>> _seguro<T>(Future<List<T>> Function() fonte) async {
    try {
      return await fonte();
    } catch (_) {
      return <T>[];
    }
  }

  Future<void> _buscar() async {
    // Foto do termo no disparo: fonte lenta nao pode misturar o que
    // a pessoa digitou depois com o resultado desta busca.
    final termoOriginal = _busca.trim();
    final termo = normalizarBuscaLei(termoOriginal);
    if (termo.length < 2) return;
    final token = ++_token;
    // Funcoes sao locais e aparecem na hora, sem esperar as fontes
    // lentas de rede e de leis embutidas terminarem.
    setState(() {
      _buscando = true;
      _definirResultados(_funcoes(termo));
    });
    final lotes = await Future.wait<List<_ResultadoBuscaGeral>>([
      _seguro(() async => _funcoes(termo)),
      _seguro(() => _leisEArtigos(termo)),
      _seguro(() => _audioaulas(termo)),
      _seguro(() => _videos(termo, termoOriginal)),
      _seguro(() => _resumos(termo, termoOriginal)),
      _seguro(() => _mapasMentais(termo)),
      _seguro(() => _biblioteca(termo)),
      _seguro(() => _blocosEstudo(termo, 'pergunta')),
      _seguro(() => _blocosEstudo(termo, 'flashcard')),
      _seguro(() => _dicionario(termo)),
      _seguro(() => _blog(termo, termoOriginal)),
    ]);
    if (!mounted || token != _token) return;
    // Mesmo item vindo de duas fontes aparece uma vez so.
    final vistos = <String>{};
    final todos = lotes
        .expand((l) => l)
        .where((r) => vistos.add(
            '${r.grupo}|${normalizarBuscaLei(r.titulo)}|${normalizarBuscaLei(r.subtitulo)}'))
        .toList()
      ..sort((a, b) {
        final grupo =
            (_posicaoGrupo[a.grupo] ?? _ordemGrupos.length) -
                (_posicaoGrupo[b.grupo] ?? _ordemGrupos.length);
        if (grupo != 0) return grupo;
        final rel = a.relevancia - b.relevancia;
        if (rel != 0) return rel;
        return a.titulo.compareTo(b.titulo);
      });
    setState(() {
      _definirResultados(todos);
      _buscando = false;
    });
  }

  void _empurrar(BuildContext context, Widget tela) {
    final navegador = Navigator.of(context);
    navegador.pop();
    // Professor entra e sai sem animacao, ordem de Mason em
    // 2026-12-19, tambem vindo da busca geral.
    if (tela.key == const ValueKey('professor-busca-geral')) {
      navegador.push(RotaProfessorInstantanea(builder: (_) => tela));
    } else {
      navegador.push(MaterialPageRoute(builder: (_) => tela));
    }
  }

  List<_ResultadoBuscaGeral> _funcoes(String termo) {
    final funcoes =
        <(String, String, String, IconData, Color, Widget Function())>[
      (
        'Professor',
        'Fale, mostre e aprenda ao vivo',
        'professor voz aula duvida explicar',
        Icons.school_outlined,
        corPrincipal,
        () => Builder(
            key: const ValueKey('professor-busca-geral'),
            builder: (context) => TelaProfessor(
                  onVoltar: () => Navigator.of(context).maybePop(),
                  onAbrirPremium: () => Navigator.of(context).push(
                      MaterialPageRoute(
                          builder: (_) => const TelaPlanosVacatio())),
                  leisCatalogo: [
                    for (final lei in catalogoCompleto)
                      LeiProfessor(lei.id, lei.nome, lei.sigla, lei.descricao,
                          lei.tabela, lei.tags),
                  ],
                )),
      ),
      (
        'Chat Jurídico',
        'Tire dúvidas em segundos',
        'chat juridico pergunta duvida assistente',
        Icons.chat_bubble_outline,
        const Color(0xFF7C3AED),
        () => Builder(
            builder: (context) => TelaChatJuridicoDeferred(
                  onAbrirPremium: () => Navigator.of(context).push(
                      MaterialPageRoute(
                          builder: (_) => const TelaPlanosVacatio())),
                )),
      ),
      (
        'Audioaulas',
        'Matérias e Lei Seca em áudio',
        'audioaula audio aula ouvir podcast video materias lei seca',
        Icons.headphones_outlined,
        const Color(0xFFF59E0B),
        () => const TelaAudioaulasMenuDeferred(),
      ),
      (
        'Questões',
        'Treine com questões comentadas',
        'questao questoes oab prova simulado',
        Icons.help_outline,
        const Color(0xFF22C55E),
        () => const TelaQuestoes(),
      ),
      (
        'Flashcards',
        'Fixe o conteúdo com revisão',
        'flashcard cartao revisao memorizar',
        Icons.layers_outlined,
        const Color(0xFF38BDF8),
        () => const TelaFlashcards(),
      ),
      (
        'Resumos Jurídicos',
        'Resumos por área e tema',
        'resumo resumos cornell feynman',
        Icons.summarize_outlined,
        const Color(0xFF10B981),
        () => Builder(
            builder: (context) => TelaResumosJuridicos(
                  contagensLegislacao: contagensCatalogoVade,
                  onAbrirLegislacao: (categoria) =>
                      abrirCategoriaLegislacaoEstudos(context, categoria),
                  onVerTodaLegislacao: () =>
                      abrirCatalogoLegislacaoEstudos(context),
                )),
      ),
      (
        'Mapas Mentais',
        'Mapas, infográficos, fluxogramas e diagramas',
        'mapa mapas mental mentais infografico fluxograma diagrama visual',
        Icons.hub_outlined,
        const Color(0xFFA855F7),
        () => const TelaMapasMentaisPrimeDeferred(),
      ),
      (
        'Biblioteca',
        'Livros e PDFs jurídicos',
        'biblioteca livro livros pdf leitura',
        Icons.menu_book_outlined,
        const Color(0xFF0EA5E9),
        () => Builder(
            builder: (context) => TelaBiblioteca(
                  onVoltar: () => Navigator.of(context).maybePop(),
                  abrirPdf: (titulo, url) => Navigator.of(context).push(
                      MaterialPageRoute(
                          builder: (_) => TelaPdf(titulo: titulo, url: url))),
                  abrirPdfLivro: abrirPdfLivroBiblioteca(context),
                )),
      ),
      (
        'Leis',
        'Códigos, estatutos e leis especiais',
        'lei leis codigo estatuto artigo legislacao',
        Icons.balance_outlined,
        corPrincipal,
        () => const TelaLeis(),
      ),
      (
        'Pílulas',
        'Áudio curto de cada artigo',
        'pilula pilulas audio artigo ouvir',
        Icons.medication_outlined,
        const Color(0xFFA855F7),
        () => const TelaPilulasVacatioDeferred(),
      ),
      (
        'Praticar',
        'Questões, flashcards, simulados e lições',
        'praticar treino questao flashcards licoes',
        Icons.bolt_outlined,
        const Color(0xFFEAB308),
        () => const TelaPraticarOpcoesVacatio(),
      ),
      (
        'Dicionário Jurídico',
        'Termos explicados para leigo',
        'dicionario termo significado latim',
        Icons.translate_outlined,
        const Color(0xFF2563EB),
        () => const TelaDicionario(),
      ),
      (
        'Documentos Prontos',
        'Petições, Contratos e modelos jurídicos',
        'documentos peticao peticoes contrato contratos modelo modelos peca pecas procuracao recurso',
        Icons.folder_open_outlined,
        const Color(0xFFF59E0B),
        () => const TelaDocumentosPrime(),
      ),
      (
        'Blog',
        'Artigos e leituras jurídicas',
        'blog artigo leitura texto',
        Icons.article_outlined,
        const Color(0xFF7C3AED),
        () => const TelaBlogDeferred(),
      ),
      (
        'Feed',
        'Notícias jurídicas do dia',
        'feed noticia noticias jornal migalhas gran',
        Icons.newspaper_outlined,
        const Color(0xFF0284C7),
        () => const TelaFeed(),
      ),
      (
        'Boletins de Leis',
        'Leis novas do dia, explicadas',
        'boletim boletins leis novas lei nova diario oficial normas video',
        Icons.balance_outlined,
        const Color(0xFFB45309),
        () => const TelaBoletins(),
      ),
      (
        'Boletins de Notícias',
        'Manchetes jurídicas do dia',
        'boletim boletins noticias manchetes jornal video',
        Icons.newspaper_outlined,
        const Color(0xFFC2410C),
        () => const TelaBoletins(tipoInicial: 'noticias'),
      ),
      (
        'Boletins de Concursos',
        'Editais e vagas de concurso do dia',
        'boletim boletins concursos concurso edital vagas video',
        Icons.school_outlined,
        const Color(0xFF2563EB),
        () => const TelaBoletins(tipoInicial: 'concursos'),
      ),
      (
        'Jurisprudência',
        'Súmulas e teses dos tribunais',
        'jurisprudencia sumula tese tribunal stf stj',
        Icons.gavel_outlined,
        const Color(0xFFB45309),
        () => TelaJurisprudenciaDeferred(),
      ),
      (
        'Radar',
        'Leis novas e atividade legislativa',
        'radar lei nova deputado votacao congresso',
        Icons.radar_outlined,
        const Color(0xFF0891B2),
        () => const TelaRadares(),
      ),
      // Regra 665: Ferramentas fora da busca geral.
      (
        'Meu Espaço',
        'Favoritos, grifos e anotações',
        'favoritos grifos anotacoes historico meu espaco',
        Icons.bookmark_border,
        const Color(0xFFF59E0B),
        () => const TelaMeuEspacoVacatio(),
      ),
      (
        'Planos',
        'Assinatura e Premium',
        'plano planos premium assinatura pagar',
        Icons.workspace_premium_outlined,
        const Color(0xFFF59E0B),
        () => const TelaPlanosVacatio(),
      ),
      (
        'Perfil',
        'Conta e dados pessoais',
        'perfil conta usuario dados',
        Icons.person_outline,
        const Color(0xFF64748B),
        () => const TelaPerfilVacatio(),
      ),
      (
        'Suporte',
        'Ajuda da equipe',
        'suporte ajuda problema contato',
        Icons.support_agent_outlined,
        const Color(0xFF16A34A),
        () => const TelaSuporteVacatio(),
      ),
      (
        'Novidades',
        'Atualizações do aplicativo',
        'novidades atualizacoes versao',
        Icons.notifications_none,
        const Color(0xFF0284C7),
        () => const TelaNovidades(),
      ),
      (
        'Modo Offline',
        'Downloads para estudar sem internet',
        'offline download baixar sem internet',
        Icons.download_outlined,
        const Color(0xFF475569),
        () => const TelaOfflineVacatioDeferred(),
      ),
      (
        'Versão Desktop',
        'Estude no computador com tudo sincronizado',
        'desktop computador pc notebook tela grande sincronizado',
        Icons.monitor_outlined,
        const Color(0xFF7C3AED),
        () => const TelaDesktopPromoVacatio(),
      ),
    ];
    return [
      for (final f in funcoes)
        // Regra 678, ordem de Wesley em 2026-12-30: busca nao
        // oferece Versao Desktop em largura nenhuma, mesma
        // funcao escondida do painel e do carrossel. Entrada,
        // tela e rota /desktop vivas por dentro.
        if (f.$1 != 'Versão Desktop' &&
            _casa('${f.$1} ${f.$2} ${f.$3}', termo))
          _ResultadoBuscaGeral(
            grupo: 'Funções',
            titulo: f.$1,
            subtitulo: f.$2,
            icone: f.$4,
            cor: f.$5,
            relevancia: _relevancia(f.$1, termo),
            abrir: (context) {
              if (f.$1 == 'Chat Jurídico') {
                Navigator.of(context).pop();
                abrirChatJuridicoDeferred(
                  context,
                  onAbrirPremium: () => Navigator.of(context).push(
                      MaterialPageRoute(
                          builder: (_) => const TelaPlanosVacatio())),
                );
                return;
              }
              _empurrar(context, f.$6());
            },
          ),
    ];
  }

  Future<List<_ResultadoBuscaGeral>> _leisEArtigos(String termo) async {
    final saida = <_ResultadoBuscaGeral>[
      for (final lei in catalogoInicial)
        if (leiCasaBusca(lei, termo))
          _ResultadoBuscaGeral(
            grupo: 'Leis e artigos',
            titulo: lei.nome,
            subtitulo: descricaoNumeroAnoLei(lei),
            icone: Icons.balance_outlined,
            cor: corPrincipal,
            relevancia: _relevancia(lei.nome, termo),
            abrir: (context) =>
                _empurrar(context, TelaLeiAberta(lei: lei)),
          ),
    ];
    final mapa = _leiPorSlugBanco ??= {
      for (final lei in catalogoInicial)
        slugBancoLeiEstudos(lei.id, tabela: lei.tabela): lei,
    };
    try {
      final achados = await buscarArtigosBuscaEstudos(termo, limite: 24);
      for (final item in achados) {
        final lei = mapa[item.leiSlug];
        if (lei == null) continue;
        saida.add(_ResultadoBuscaGeral(
          grupo: 'Leis e artigos',
          titulo:
              '${lei.sigla} Art. ${item.numero}${item.titulo.isEmpty ? '' : ' · ${item.titulo}'}',
          subtitulo: item.trecho,
          icone: Icons.description_outlined,
          cor: const Color(0xFFF59E0B),
          relevancia: 1 + _relevancia(item.titulo, termo),
          abrir: (context) async {
            // So a lei do resultado tocado abre, com o artigo
            // integral na folha.
            final navegador = Navigator.of(context);
            final artigos = await LeisEmbutidas.carregar(lei);
            final exato = artigos
                    .where((a) =>
                        normalizarBuscaLei(a.numero) ==
                        normalizarBuscaLei('Art. ${item.numero}'))
                    .firstOrNull ??
                Artigo('Art. ${item.numero}', item.titulo, item.trecho);
            navegador.pop();
            await abrirArtigoFolhaVacatio(navegador.context, lei, exato,
                artigos.isEmpty ? [exato] : artigos);
          },
        ));
      }
    } catch (_) {
      // Sem rede, leis pelo nome continuam aparecendo e nenhum
      // catalogo inteiro desce para procurar artigo.
    }
    return saida.take(32).toList();
  }

  Future<List<_ResultadoBuscaGeral>> _audioaulas(String termo) async {
    final aulas = _ordenarPorRelevancia(
        await buscarAudioaulasDeferred(termo), (a) => a.titulo, termo);
    return [
      for (final (aula, relevancia) in aulas.take(24))
        _ResultadoBuscaGeral(
          grupo: 'Audioaulas',
          titulo: aula.titulo,
          subtitulo:
              '${aula.area}${aula.tema.isEmpty ? '' : ' · ${aula.tema}'}',
          icone: Icons.headphones_outlined,
          cor: const Color(0xFFF59E0B),
          relevancia: relevancia,
          abrir: (context) {
            Navigator.of(context).pop();
            abrirPlayerAudioVacatio(context, aula.faixa);
          },
        ),
    ];
  }

  // PostgREST nao aceita frase com espacos solta no or. Busca no
  // banco pela palavra mais forte e confere a frase inteira local.
  String _filtroIlike(String termo) {
    final palavras = termo
        .replaceAll(RegExp(r'[%(),"]'), ' ')
        .split(RegExp(r'\s+'))
        .where((p) => p.length >= 3)
        .toList()
      ..sort((a, b) => b.length.compareTo(a.length));
    return palavras.isEmpty ? termo.trim() : palavras.first;
  }

  Future<List<_ResultadoBuscaGeral>> _videos(
      String termo, String termoOriginal) async {
    if (supabaseAnonKey.isEmpty) return const [];
    final q = _filtroIlike(termoOriginal);
    final data = await Supabase.instance.client
        .from('tematica_juridica_obras')
        .select(
            'id,titulo,titulo_original,sinopse,categorias_juridicas,trailer_youtube_id')
        .eq('ativo', true)
        .or('titulo.ilike.%$q%,titulo_original.ilike.%$q%,sinopse.ilike.%$q%')
        .limit(20)
        .timeout(const Duration(seconds: 12));
    final linhas = (data as List).cast<Map<String, dynamic>>();
    return [
      for (final r in linhas)
        if (txtBiblioteca(r['titulo']).isNotEmpty &&
            _casa(
                '${r['titulo']} ${r['titulo_original']} ${r['sinopse']} '
                '${r['categorias_juridicas']}',
                termo))
          _ResultadoBuscaGeral(
            // Mesmo nome declarado em _ordemGrupos: nome diferente
            // entrava na contagem e nunca aparecia na tela.
            grupo: 'Vídeos e filmes',
            titulo: txtBiblioteca(r['titulo']),
            subtitulo: _trecho(txtBiblioteca(r['sinopse']), termo),
            icone: Icons.play_circle_outline,
            cor: const Color(0xFFDC2626),
            relevancia: _relevancia(txtBiblioteca(r['titulo']), termo),
            abrir: (context) => _empurrar(
                context, TelaFilmesJuridicosDeferred(obraIdInicial: txtBiblioteca(r['id']))),
          ),
    ].take(20).toList();
  }

  Future<List<_ResultadoBuscaGeral>> _resumos(
      String termo, String termoOriginal) async {
    if (supabaseAnonKey.isEmpty) return const [];
    final q = _filtroIlike(termoOriginal);
    // Consulta leve de lista: markdown, exemplos e termos sao o
    // conteudo integral e so descem do resumo tocado. O filtro
    // no servidor continua citando o markdown, sem baixar ele.
    final data = await Supabase.instance.client
        .from('resumos_juridicos')
        .select('id,area,tema,subtema,ordem_subtema')
        .or('area.ilike.%$q%,tema.ilike.%$q%,subtema.ilike.%$q%,markdown.ilike.%$q%')
        .limit(24)
        .timeout(const Duration(seconds: 12));
    final resumos = _ordenarPorRelevancia(
        (data as List)
            .cast<Map<String, dynamic>>()
            .map(ResumoJuridico.deLinha)
            .where((r) => r.id.isNotEmpty),
        (r) => r.titulo,
        termo);
    return [
      for (final (resumo, relevancia) in resumos)
        _ResultadoBuscaGeral(
          grupo: 'Resumos',
          titulo: resumo.titulo,
          subtitulo: '${resumo.area} · ${resumo.tema}',
          icone: Icons.summarize_outlined,
          cor: const Color(0xFF10B981),
          relevancia: relevancia,
          abrir: (context) async {
            final navegador = Navigator.of(context);
            var completo = resumo;
            try {
              final linha = await Supabase.instance.client
                  .from('resumos_juridicos')
                  .select('id,area,tema,subtema,ordem_subtema,markdown,exemplos,termos')
                  .eq('id', resumo.id)
                  .maybeSingle()
                  .timeout(const Duration(seconds: 12));
              if (linha != null) {
                completo = ResumoJuridico.deLinha(
                    Map<String, dynamic>.from(linha));
              }
            } catch (_) {
              // Sem rede o leitor abre com o que a lista ja tem.
            }
            navegador.pop();
            await navegador.push(MaterialPageRoute(
                builder: (_) => LeitorResumoJuridico(resumo: completo)));
          },
        ),
    ];
  }

  Future<List<_ResultadoBuscaGeral>> _mapasMentais(String termo) async {
    final catalogo = await carregarCatalogoResumosPrime();
    final achados = buscarCatalogoResumosPrime(catalogo, termo, limite: 24);
    return [
      for (final achado in achados)
        _ResultadoBuscaGeral(
          grupo: 'Mapas Mentais',
          titulo: achado.titulo,
          subtitulo: achado.subtema != null
              ? 'Mapa mental · ${achado.area} · ${achado.tema}'
              : achado.tema != null
                  ? 'Mapa mental · ${achado.area}'
                  : 'Mapa mental · Matéria',
          icone: Icons.hub_outlined,
          cor: const Color(0xFFA855F7),
          relevancia: _relevancia(achado.titulo, termo),
          abrir: (context) =>
              _empurrar(context, const TelaMapasMentaisPrimeDeferred()),
        ),
    ];
  }

  // Alvo normalizado guardado por livro: a busca nao normaliza
  // titulo, autor, area e colecao de todos a cada tecla.
  static final _alvoLivro = Expando<String>('alvoBuscaLivro');

  Future<List<_ResultadoBuscaGeral>> _biblioteca(String termo) async {
    final livros = await carregarLivrosBibliotecaVacatio();
    final palavras =
        termo.split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    final achados = _ordenarPorRelevancia(
        livros.where((l) {
          final alvo = _alvoLivro[l] ??= normalizarBuscaLei(
              '${l.titulo} ${l.autor} ${l.area} ${l.colecaoNome}');
          return palavras.every(alvo.contains);
        }),
        (l) => l.titulo,
        termo);
    return [
      for (final (livro, relevancia) in achados.take(24))
        _ResultadoBuscaGeral(
          grupo: 'Biblioteca e PDFs',
          titulo: livro.titulo,
          subtitulo: [
            livro.colecaoNome,
            if (livro.autor.isNotEmpty) livro.autor,
            if (livro.area.isNotEmpty) livro.area,
            if (livro.pdf.isNotEmpty) 'PDF',
          ].join(' · '),
          icone: Icons.menu_book_outlined,
          cor: const Color(0xFF0EA5E9),
          relevancia: relevancia,
          abrir: (context) {
            final navegador = Navigator.of(context);
            navegador.pop();
            mostrarDetalheLivroDeferred(context, livro,
                abrirPdf: (titulo, url) => navegador.push(MaterialPageRoute(
                    builder: (_) => TelaPdf(titulo: titulo, url: url))),
                abrirPdfLivro: abrirPdfLivroBiblioteca(context,
                    navegador: navegador));
          },
        ),
    ];
  }

  Future<List<_ResultadoBuscaGeral>> _blocosEstudo(
      String termo, String tipo) async {
    if (supabaseAnonKey.isEmpty) return const [];
    // Mil linhas por tipo nao descem a cada tecla: cache de cinco
    // minutos com o alvo ja normalizado uma vez. Antes cada busca
    // remontava e normalizava o payload integral das mil linhas.
    final agora = DateTime.now();
    final emCache = _cacheBlocos[tipo];
    final Future<List<(String, String)>> fonte;
    if (emCache != null &&
        agora.difference(emCache.$1) < const Duration(minutes: 5)) {
      fonte = emCache.$2;
    } else {
      fonte = () async {
        final rows = await buscarTabela('aprender_blocos',
            select: 'id,payload', filtros: {'tipo': tipo}, limite: 1000);
        String textoDe(Object? valor) => switch (valor) {
              Map mapa => mapa.values.map(textoDe).join(' '),
              List lista => lista.map(textoDe).join(' '),
              String texto => texto,
              _ => '',
            };
        return [
          for (final row in rows)
            if (row['payload'] is Map)
              (
                txtBiblioteca((row['payload'] as Map)['frente'] ??
                    (row['payload'] as Map)['pergunta'] ??
                    (row['payload'] as Map)['titulo'] ??
                    (row['payload'] as Map)['tema']),
                normalizarBuscaLei(
                    textoDe((row['payload'] as Map).cast<String, dynamic>())),
              ),
        ].where((item) => item.$1.isNotEmpty).toList();
      }();
      _cacheBlocos[tipo] = (agora, fonte);
      fonte.catchError((_) {
        _cacheBlocos.remove(tipo);
        return <(String, String)>[];
      });
    }
    final indice = await fonte;
    final palavras = termo.split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    final saida = <_ResultadoBuscaGeral>[];
    for (final (titulo, alvo) in indice) {
      if (!palavras.every(alvo.contains)) continue;
      final questao = tipo == 'pergunta';
      saida.add(_ResultadoBuscaGeral(
        grupo: questao ? 'Questões' : 'Flashcards',
        titulo: _trecho(titulo, termo),
        subtitulo: questao
            ? 'Questão que cita o tema pesquisado'
            : 'Flashcard que cita o tema pesquisado',
        icone: questao ? Icons.help_outline : Icons.layers_outlined,
        cor: questao ? const Color(0xFF22C55E) : const Color(0xFF38BDF8),
        relevancia: _relevancia(titulo, termo),
        abrir: (context) => _empurrar(
            context, questao ? const TelaQuestoes() : const TelaFlashcards()),
      ));
      if (saida.length >= 20) break;
    }
    return saida;
  }

  Future<List<_ResultadoBuscaGeral>> _dicionario(String termo) async {
    // Mesmo carregamento em lotes e mesmo cache em memoria do
    // Dicionario: buscar aqui nao decodifica 2,6 MB de uma vez.
    final todos = await carregarTermosDicionarioEmLotes();
    final palavras = termo.split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    final termos = _ordenarPorRelevancia(
        todos.where(
            (t) => palavras.every(t.textoBuscaNormalizado.contains)),
        (t) => t.palavra,
        termo);
    return [
      for (final (termoDicionario, relevancia) in termos.take(20))
        _ResultadoBuscaGeral(
          grupo: 'Dicionário',
          titulo: termoDicionario.palavra,
          subtitulo: _trecho(termoDicionario.significado, termo),
          icone: Icons.translate_outlined,
          cor: const Color(0xFF2563EB),
          relevancia: relevancia,
          abrir: (context) => _empurrar(context,
              TelaDicionario(buscaInicial: termoDicionario.palavra)),
        ),
    ];
  }

  Future<List<_ResultadoBuscaGeral>> _blog(
      String termo, String termoOriginal) async {
    if (supabaseAnonKey.isEmpty) return const [];
    final q = _filtroIlike(termoOriginal);
    final data = await Supabase.instance.client
        .from('blog_edicao_posts')
        .select('id,titulo,resumo,imagem_url,categoria')
        .eq('publicado', true)
        .or('titulo.ilike.%$q%,resumo.ilike.%$q%,categoria.ilike.%$q%,conteudo_md.ilike.%$q%')
        .limit(20)
        .timeout(const Duration(seconds: 12));
    // Sem conteudo_md na lista, o acerto do servidor vale: ele
    // ja filtrou pela palavra mais forte tambem no conteudo.
    final linhas = _ordenarPorRelevancia(
        (data as List).cast<Map<String, dynamic>>(),
        (r) => txtBiblioteca(r['titulo']),
        termo);
    return [
      for (final (r, relevancia) in linhas.take(20))
        _ResultadoBuscaGeral(
          grupo: 'Blog',
          titulo: txtBiblioteca(r['titulo']),
          subtitulo: _trecho(
              txtBiblioteca(r['resumo']).isEmpty
                  ? txtBiblioteca(r['conteudo_md'])
                  : txtBiblioteca(r['resumo']),
              termo),
          icone: Icons.article_outlined,
          cor: const Color(0xFF7C3AED),
          relevancia: relevancia,
          abrir: (context) => _empurrar(
              context,
              TelaDetalheConteudo(
                  item: ItemConteudo(
                titulo: txtBiblioteca(r['titulo']),
                subtitulo: txtBiblioteca(r['categoria']),
                texto: txtBiblioteca(r['resumo']),
                imagem: txtBiblioteca(r['imagem_url']),
                meta: 'Blog',
                id: r['id'],
                tabela: 'blog_edicao_posts',
              ))),
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final tamanho = MediaQuery.sizeOf(context);
    final desktop = tamanho.width >= 1024;
    final termo = normalizarBuscaLei(_busca);
    return Material(
      type: MaterialType.transparency,
      child: Align(
        alignment: desktop ? Alignment.topCenter : Alignment.bottomCenter,
        child: Container(
          key: const Key('busca-geral-inicio'),
          width: desktop ? math.min(1040, tamanho.width - 48) : double.infinity,
          height: desktop
              ? tamanho.height * .92
              : math.min(tamanho.height * .92,
                  tamanho.height - MediaQuery.paddingOf(context).top - 18),
          margin: desktop
              ? EdgeInsets.only(top: tamanho.height * .03)
              : const EdgeInsets.fromLTRB(10, 0, 10, 10),
          decoration: BoxDecoration(
            color: const Color(0xFF181819),
            borderRadius: BorderRadius.circular(desktop ? 24 : 28),
            border: Border.all(color: Colors.white.withValues(alpha: .10)),
            boxShadow: const [
              BoxShadow(
                  color: Color(0x99000000),
                  blurRadius: 36,
                  offset: Offset(0, 18)),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(children: [
            Container(
              padding: const EdgeInsets.fromLTRB(18, 12, 14, 16),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xFF1F0207),
                    Color(0xFF4A0512),
                    Color(0xFF7A071C)
                  ],
                ),
              ),
              child: Column(children: [
                Container(
                  width: 40,
                  height: 6,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: .3),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                const SizedBox(height: 14),
                Row(children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Buscar em tudo',
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: 22,
                                fontWeight: FontWeight.w700)),
                        SizedBox(height: 3),
                        Text(
                            'Tema, função, resumo, áudio, vídeo, PDF e mais',
                            style: TextStyle(
                                color: Color(0xCCFFFFFF), fontSize: 13)),
                      ],
                    ),
                  ),
                  IconButton(
                    key: const Key('busca-geral-fechar'),
                    tooltip: 'Fechar',
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: const Icon(Icons.close, color: Colors.white),
                    style: IconButton.styleFrom(
                        backgroundColor:
                            Colors.white.withValues(alpha: .12)),
                  ),
                ]),
                const SizedBox(height: 14),
                TextField(
                  key: const Key('busca-geral-campo'),
                  controller: _campo,
                  autofocus: true,
                  keyboardType: TextInputType.text,
                  textInputAction: TextInputAction.search,
                  onChanged: _aoDigitar,
                  onSubmitted: (_) {
                    _registrarRecente(_busca);
                    _buscar();
                  },
                  style: const TextStyle(color: Colors.white, fontSize: 16),
                  decoration: InputDecoration(
                    hintText: 'Ex.: princípio da legalidade',
                    hintStyle: TextStyle(
                        color: Colors.white.withValues(alpha: .55)),
                    prefixIcon: const Icon(Icons.search, color: Colors.white),
                    suffixIcon: _busca.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Limpar',
                            onPressed: () {
                              _campo.clear();
                              _aoDigitar('');
                            },
                            icon: const Icon(Icons.clear,
                                color: Colors.white70),
                          ),
                    filled: true,
                    fillColor: Colors.black.withValues(alpha: .42),
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 18, vertical: 16),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(999),
                      borderSide:
                          BorderSide(color: Colors.white.withValues(alpha: .16)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(999),
                      borderSide:
                          BorderSide(color: Colors.white.withValues(alpha: .16)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(999),
                      borderSide: const BorderSide(color: Colors.white),
                    ),
                  ),
                ),
              ]),
            ),
            Expanded(
              child: termo.length < 2
                  ? _estadoInicial()
                  : _buscando && _resultados.isEmpty
                      ? ListView(
                          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                          children: const [
                            // Regra 660: etapas e esqueleto no lugar
                            // da rodinha sozinha em tela vazia.
                            ProgressoEtapasEstudos(
                              etapas: [
                                'Procurando nas leis e artigos',
                                'Procurando em aulas e resumos',
                                'Organizando os resultados',
                              ],
                              etapaAtual: 0,
                              detalhe:
                                  'Os resultados entram aqui conforme são achados.',
                              prazoTexto:
                                  'Costuma levar poucos segundos.',
                            ),
                            SizedBox(height: 16),
                            EsqueletoListaEstudos(linhas: 4),
                          ],
                        )
                      : _resultados.isEmpty
                          ? _semResultado()
                          : ListView.builder(
                              // Folga limitada para rolagem suave,
                              // sem montar os cerca de 230 cards.
                              cacheExtent: 900,
                              padding:
                                  const EdgeInsets.fromLTRB(16, 16, 16, 32),
                              // Cabecalho de contagem, aviso de busca
                              // em andamento quando houver e as linhas
                              // achatadas memoizadas. So o perto da
                              // tela monta, grupo e desenho iguais.
                              itemCount:
                                  _linhas.length + (_buscando ? 2 : 1),
                              itemBuilder: (context, indice) {
                                var i = indice;
                                if (_buscando) {
                                  if (i == 0) {
                                    return Padding(
                                      padding:
                                          const EdgeInsets.only(bottom: 14),
                                      child: ProgressoEtapasEstudos(
                                        etapas: const [
                                          'Procurando nas leis e artigos',
                                          'Procurando em aulas e resumos',
                                          'Organizando os resultados',
                                        ],
                                        etapaAtual: 1,
                                        detalhe:
                                            '${_resultados.length} resultado${_resultados.length == 1 ? '' : 's'} já achado${_resultados.length == 1 ? '' : 's'}, procurando o resto.',
                                        prazoTexto:
                                            'Costuma levar poucos segundos.',
                                      ),
                                    );
                                  }
                                  i--;
                                }
                                if (i == 0) {
                                  return Text(
                                    '${_resultados.length} resultado${_resultados.length == 1 ? '' : 's'} para "${_busca.trim()}"',
                                    style: const TextStyle(
                                        color: corMutedTexto,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w400),
                                  );
                                }
                                final linha = _linhas[i - 1];
                                final resultado = linha.resultado;
                                if (resultado != null) {
                                  return _linhaResultado(resultado);
                                }
                                return Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    const SizedBox(height: 22),
                                    Row(children: [
                                      Expanded(
                                        child: Text(linha.grupo!,
                                            style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 17,
                                                fontWeight: FontWeight.w700)),
                                      ),
                                      Text('${linha.quantidade}',
                                          style: const TextStyle(
                                              color: corMutedTexto,
                                              fontWeight: FontWeight.w400)),
                                    ]),
                                    const SizedBox(height: 10),
                                  ],
                                );
                              },
                            ),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _estadoInicial() {
    const sugestoes = [
      'princípio da legalidade',
      'resumo direito penal',
      'audioaula constitucional',
      'biblioteca PDF',
      'questões OAB',
      'professor',
    ];
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 32),
      children: [
        const Icon(Icons.travel_explore_outlined,
            color: corPrincipal, size: 42),
        const SizedBox(height: 14),
        const Text('Pesquise um tema e veja tudo que cita ele',
            style: TextStyle(
                color: Colors.white,
                fontSize: 19,
                fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        const Text(
          'Funções, leis, artigos, audioaulas, vídeos, resumos, mapas mentais, livros em PDF, questões, flashcards, dicionário e blog, agrupados por tipo.',
          style: TextStyle(color: corMutedTexto, height: 1.45),
        ),
        if (_recentes.isNotEmpty) ...[
          const SizedBox(height: 20),
          Row(children: [
            const Expanded(
              child: Text('Buscas recentes',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w400)),
            ),
            TextButton(
              onPressed: _limparRecentes,
              child: const Text('Limpar'),
            ),
          ]),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final recente in _recentes)
                ActionChip(
                  avatar: const Icon(Icons.history, size: 16),
                  label: Text(recente),
                  onPressed: () => _usarTermo(recente),
                ),
            ],
          ),
        ],
        const SizedBox(height: 20),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final sugestao in sugestoes)
              ActionChip(
                label: Text(sugestao),
                onPressed: () => _usarTermo(sugestao),
              ),
          ],
        ),
      ],
    );
  }

  Widget _semResultado() => const Center(
        child: Padding(
          padding: EdgeInsets.all(28),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.search_off_outlined,
                color: corMutedTexto, size: 42),
            SizedBox(height: 14),
            Text('Nada encontrado com esse termo',
                textAlign: TextAlign.center,
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w700)),
            SizedBox(height: 8),
            Text(
              'Tente um tema mais curto ou o nome de uma função, como resumo, biblioteca ou professor.',
              textAlign: TextAlign.center,
              style: TextStyle(color: corMutedTexto, height: 1.45),
            ),
          ]),
        ),
      );

  Widget _linhaResultado(_ResultadoBuscaGeral resultado) => Padding(
        padding: const EdgeInsets.only(bottom: 9),
        child: Material(
          color: const Color(0xFF2E3036),
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () {
              _registrarRecente(_busca);
              resultado.abrir(context);
            },
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: Colors.white.withValues(alpha: .08)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: resultado.cor.withValues(alpha: .16),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(resultado.icone,
                        color: resultado.cor, size: 23),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(resultado.titulo,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                                height: 1.3,
                                fontWeight: FontWeight.w400)),
                        if (resultado.subtitulo.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(resultado.subtitulo,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  color: corMutedTexto,
                                  fontSize: 13,
                                  height: 1.35)),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(Icons.chevron_right, color: corMutedTexto),
                ],
              ),
            ),
          ),
        ),
      );
}
