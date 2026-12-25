import 'registro_erros.dart';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_config.dart';
import 'card_animacao_elegante.dart';
import 'design_vacatio.dart';
import 'desktop_vacatio.dart' show ehDesktopVacatio;
import 'biblioteca_modelo.dart' show BibliotecaLocal, LivroBiblioteca;
import 'estudos_dados.dart'
    show SessaoEstudoVacatio, SupabaseEstudosGateway, nomesTabelasEstudoVacatio;
import 'feed_dados.dart' show NoticiaFeed, carregarNoticiasFeed, filtrarNoticiasFeed;
import 'audiobooks_inicio.dart';
import 'inicio_personagens.dart';
import 'player_audio.dart';
import 'player_global.dart' show abrirUmaVezAudioEstudos;
import 'desempenho_inicio.dart';
import 'rotas_deferred.dart' show TelaPilulasVacatioDeferred;
import 'rolagem_fluida.dart'
    show
        CarrosselAutomaticoInicioEstudos,
        CarrosselInicioEstudos;
import 'professor_personagem.dart';

const _principal = Color(0xFFE61942);
const _fundo = Color(0xFF181819);
const _card = Color(0xFF2E3036);
const _muted = Color(0xFF9E9E9E);
const _borda = Color(0x1FFFFFFF);
const metaDiariaInicio = 20;

String saudacaoInicio(DateTime agora) {
  if (agora.hour >= 5 && agora.hour < 12) return 'Bom dia';
  if (agora.hour >= 12 && agora.hour < 18) return 'Boa tarde';
  return 'Boa noite';
}

DateTime _dia(DateTime d) => DateTime(d.year, d.month, d.day);

List<DateTime> semanaInicio(DateTime agora) {
  final hoje = _dia(agora);
  final segunda = hoje.subtract(Duration(days: hoje.weekday - 1));
  return [for (var i = 0; i < 7; i++) segunda.add(Duration(days: i))];
}

int atividadesNoDiaInicio(List<SessaoEstudoVacatio> sessoes, DateTime dia) {
  final alvo = _dia(dia);
  return sessoes
      .where((s) => _dia(s.createdAt) == alvo)
      .fold(0, (soma, s) => soma + math.max(1, s.total));
}

int sequenciaDiasInicio(List<SessaoEstudoVacatio> sessoes, DateTime agora) {
  final dias = sessoes.map((s) => _dia(s.createdAt)).toSet();
  var cursor = _dia(agora);
  if (!dias.contains(cursor)) {
    cursor = cursor.subtract(const Duration(days: 1));
    if (!dias.contains(cursor)) return 0;
  }
  var total = 0;
  while (dias.contains(cursor)) {
    total++;
    cursor = cursor.subtract(const Duration(days: 1));
  }
  return total;
}

typedef AbrirDestinoInicio = void Function(BuildContext context);
typedef AbrirLivroInicio = void Function(
    BuildContext context, String titulo, String url);

enum TipoRecomendacaoInicio { audiobook, leitura, questoes, flashcards, licoes }

/// Faixa de datas estilo noticias: hoje e os proximos seis dias.
List<DateTime> datasRecomendacaoInicio(DateTime agora) {
  final hoje = _dia(agora);
  return [for (var i = 0; i < 7; i++) hoje.add(Duration(days: i))];
}

/// Cada data tem uma tarefa real, alternando audiobook classico, leitura,
/// questoes, flashcards e licoes. Deterministico pela data, sem inventar.
/// Ancora: 2026-12-18 cai em audiobook, depois leitura e questoes.
TipoRecomendacaoInicio tipoRecomendacaoInicio(DateTime data) {
  final dias = _dia(data).difference(DateTime(1970)).inDays;
  return TipoRecomendacaoInicio.values[dias % TipoRecomendacaoInicio.values.length];
}

class TelaInicio extends StatefulWidget {
  const TelaInicio({
    super.key,
    required this.onBuscar,
    required this.onMenu,
    required this.onNotificacoes,
    required this.onProfessor,
    required this.onChatJuridico,
    required this.onAudioaulas,
    required this.onResumos,
    this.onMapas,
    required this.onQuestoes,
    required this.onFlashcards,
    required this.onLicoes,
    required this.onLeis,
    required this.onBiblioteca,
    required this.onAulasInterativas,
    required this.onPilulas,
    required this.onPraticar,
    this.onFeed,
    this.onContinuarLivro,
    this.agora,
    this.nomeUsuario,
    this.carregarSessoes,
    this.carregarNoticia,
    this.carregarLivroRecente,
  });

  final AbrirDestinoInicio onBuscar;
  final AbrirDestinoInicio onMenu;
  final AbrirDestinoInicio onNotificacoes;
  final AbrirDestinoInicio onProfessor;
  final AbrirDestinoInicio onChatJuridico;
  final AbrirDestinoInicio onAudioaulas;
  final AbrirDestinoInicio onResumos;
  final AbrirDestinoInicio? onMapas;
  final AbrirDestinoInicio onQuestoes;
  final AbrirDestinoInicio onFlashcards;
  final AbrirDestinoInicio onLicoes;
  final AbrirDestinoInicio onLeis;
  final AbrirDestinoInicio onBiblioteca;
  final AbrirDestinoInicio onAulasInterativas;
  final AbrirDestinoInicio onPilulas;
  final AbrirDestinoInicio onPraticar;
  final AbrirDestinoInicio? onFeed;
  final AbrirLivroInicio? onContinuarLivro;
  final DateTime? agora;
  final String? nomeUsuario;
  final Future<List<SessaoEstudoVacatio>> Function()? carregarSessoes;
  final Future<NoticiaFeed?> Function()? carregarNoticia;
  final Future<(LivroBiblioteca, int)?> Function()? carregarLivroRecente;

  @override
  State<TelaInicio> createState() => _TelaInicioState();
}

class _TelaInicioState extends State<TelaInicio> {
  List<SessaoEstudoVacatio> _sessoes = const [];
  NoticiaFeed? _noticia;
  LivroBiblioteca? _livroRecente;
  int _paginaLivro = 1;
  bool _carregando = true;
  DateTime? _dataSelecionada;

  DateTime get _agora => widget.agora ?? DateTime.now();

  String get _nome {
    final injetado = widget.nomeUsuario?.trim();
    if (injetado != null && injetado.isNotEmpty) return injetado;
    if (supabaseAnonKeyVacatio.isEmpty) return 'estudante';
    try {
      final usuario = Supabase.instance.client.auth.currentUser;
      final meta = usuario?.userMetadata;
      final nome = (meta?['display_name'] ?? meta?['full_name'] ?? meta?['name'])
          ?.toString()
          .trim();
      if (nome != null && nome.isNotEmpty) return nome.split(' ').first;
      final email = usuario?.email?.split('@').first.trim();
      if (email != null && email.isNotEmpty) return email;
    } catch (erro, stack) { registrarErroEstudos(erro, stack, 'inicio'); }
    return 'estudante';
  }

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  Future<NoticiaFeed?> _noticiaDoDia() async {
    // Noticia do Inicio e a mais recente pura, sem o ciclo da
    // aba Todas das Noticias Juridicas, regra 522.
    final lista = filtrarNoticiasFeed(await carregarNoticiasFeed(), '',
        agora: _agora, alternarTodas: false);
    if (lista.isEmpty) return null;
    return lista.firstWhere(
      (n) => _dia(n.dataPublicacao) == _dia(_agora),
      orElse: () => lista.first,
    );
  }

  Future<(LivroBiblioteca, int)?> _livroRecenteReal() async {
    final recentes = await BibliotecaLocal.recentes();
    for (final livro in recentes) {
      if (livro.pdf.trim().isEmpty) continue;
      final prefs = await SharedPreferences.getInstance();
      return (livro, prefs.getInt('pdf_pagina_${livro.pdf}') ?? 1);
    }
    return null;
  }

  Future<void> _carregar() async {
    final sessoesFuturo = (widget.carregarSessoes ??
            () => SupabaseEstudosGateway().sessoes())()
        .catchError((_) => <SessaoEstudoVacatio>[]);
    final noticiaFuturo = (widget.carregarNoticia ?? _noticiaDoDia)()
        .catchError((_) => null);
    final livroFuturo =
        (widget.carregarLivroRecente ?? _livroRecenteReal)()
            .catchError((_) => null);
    final sessoes = await sessoesFuturo;
    final noticia = await noticiaFuturo;
    final livro = await livroFuturo;
    if (!mounted) return;
    setState(() {
      _sessoes = sessoes;
      _noticia = noticia;
      _livroRecente = livro?.$1;
      _paginaLivro = livro?.$2 ?? 1;
      _carregando = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final largura = MediaQuery.sizeOf(context).width;
    final desktop = largura >= 1024;
    final margem = desktop ? 32.0 : 16.0;
    final conteudoMax = desktop ? 1120.0 : double.infinity;
    final hoje = atividadesNoDiaInicio(_sessoes, _agora);
    final sequencia = sequenciaDiasInicio(_sessoes, _agora);
    final dataRecomendacao = _dataSelecionada ?? _dia(_agora);
    final tipoRecomendacao = tipoRecomendacaoInicio(dataRecomendacao);
    final audiobook = audiobookDoDiaInicio(dataRecomendacao);

    return ColoredBox(
      color: _fundo,
      child: RefreshIndicator(
        color: _principal,
        onRefresh: _carregar,
        child: SingleChildScrollView(
          // Chave nova: redesenho nao herda rolagem antiga no vazio.
          key: const ValueKey('inicio-scroll-topo-v2'),
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _cabecalho(context, margem, desktop),
            Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: conteudoMax),
                child: Padding(
                  padding: EdgeInsets.fromLTRB(margem, 22, margem, 120),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _datasRecomendacao(dataRecomendacao),
                      const SizedBox(height: 16),
                      _tituloSecao(
                          _dia(dataRecomendacao) == _dia(_agora)
                              ? 'Recomendação do dia'
                              : 'Recomendação de ${dataRecomendacao.day.toString().padLeft(2, '0')}/${dataRecomendacao.month.toString().padLeft(2, '0')}',
                          switch (tipoRecomendacao) {
                            TipoRecomendacaoInicio.audiobook =>
                              'Um clássico do Direito para ouvir',
                            TipoRecomendacaoInicio.leitura =>
                              'Um clássico do Direito para ler',
                            TipoRecomendacaoInicio.questoes =>
                              'Treine com questões reais',
                            TipoRecomendacaoInicio.flashcards =>
                              'Revise com flashcards reais',
                            TipoRecomendacaoInicio.licoes =>
                              'Aprenda com lições dos artigos',
                          }),
                      const SizedBox(height: 12),
                      _recomendacao(context, tipoRecomendacao, audiobook),
                      const SizedBox(height: 12),
                      _faixaNoticiaDia(context),
                      const SizedBox(height: 28),
                      CardDesempenhoInicio(
                        sessoes: _sessoes,
                        agora: _agora,
                        atividadesHoje: hoje,
                        metaDiaria: metaDiariaInicio,
                        sequencia: sequencia,
                        carregando: _carregando,
                      ),
                      if (_continuar(context) case final continuar?) ...[
                        const SizedBox(height: 16),
                        continuar,
                      ],
                      const SizedBox(height: 28),
                      _tituloSecao('Para agora', 'Fale ou pergunte, sem rodeio'),
                      const SizedBox(height: 12),
                      IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(child: _cardProfessor(context)),
                            const SizedBox(width: 12),
                            Expanded(child: _cardChatJuridico(context)),
                          ],
                        ),
                      ),
                      const SizedBox(height: 28),
                      SecaoAprendaDoSeuJeitoVacatio(
                        margem: margem,
                        onAudioaulas: widget.onAudioaulas,
                        onPilulas: widget.onPilulas,
                        onResumos: widget.onResumos,
                        onMapas: widget.onMapas,
                        onBiblioteca: widget.onBiblioteca,
                        onAulasInterativas: widget.onAulasInterativas,
                      ),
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


  Widget _datasRecomendacao(DateTime selecionada) {
    const diasSemana = ['SEG', 'TER', 'QUA', 'QUI', 'SEX', 'SÁB', 'DOM'];
    const meses = ['JAN', 'FEV', 'MAR', 'ABR', 'MAI', 'JUN', 'JUL', 'AGO', 'SET', 'OUT', 'NOV', 'DEZ'];
    final datas = datasRecomendacaoInicio(_agora);
    return SizedBox(
      height: 72,
      child: ListView.separated(
        key: const Key('inicio-datas'),
        scrollDirection: Axis.horizontal,
        cacheExtent: 180,
        physics: const BouncingScrollPhysics(
            decelerationRate: ScrollDecelerationRate.fast),
        itemCount: datas.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final data = datas[i];
          final ativa = _dia(data) == _dia(selecionada);
          final hoje = i == 0;
          return Material(
            color: Colors.transparent,
            child: InkWell(
              key: Key('inicio-data-${data.year}-${data.month.toString().padLeft(2, '0')}-${data.day.toString().padLeft(2, '0')}'),
              borderRadius: BorderRadius.circular(18),
              onTap: () => setState(() => _dataSelecionada = data),
              child: Ink(
                width: 58,
                decoration: BoxDecoration(
                  color: ativa ? _principal : _card,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                      color: ativa ? _principal : _borda),
                  boxShadow: ativa
                      ? [BoxShadow(color: _principal.withValues(alpha: .35), blurRadius: 16, offset: const Offset(0, 7))]
                      : null,
                ),
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Text(hoje ? 'HOJE' : diasSemana[data.weekday - 1],
                      style: TextStyle(
                          color: ativa ? Colors.white : _muted,
                          fontSize: 9,
                          fontWeight: FontWeight.w600,
                          letterSpacing: .8)),
                  const SizedBox(height: 2),
                  Text('${data.day}',
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          height: 1,
                          fontWeight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Text(meses[data.month - 1],
                      style: TextStyle(
                          color: ativa
                              ? Colors.white.withValues(alpha: .85)
                              : _muted,
                          fontSize: 8.5,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 1)),
                ]),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _recomendacao(BuildContext context, TipoRecomendacaoInicio tipo,
      AudiobookClassicoInicio livro) {
    return switch (tipo) {
      TipoRecomendacaoInicio.audiobook =>
        _recomendacaoAudiobook(context, livro),
      TipoRecomendacaoInicio.leitura =>
        _recomendacaoAudiobook(context, livro, leitura: true),
      TipoRecomendacaoInicio.questoes => _recomendacaoPraticar(
          context,
          chave: 'inicio-recomendacao-questoes',
          selo: 'PRATICAR',
          titulo: 'Questões do dia',
          descricao:
              'Responda questões reais, veja o gabarito comentado e avance na meta de hoje.',
          meta: 'Meta de hoje: $metaDiariaInicio atividades',
          icone: Icons.fact_check_outlined,
          cores: const [Color(0xFF7C2D12), Color(0xFF431407)],
          cor: const Color(0xFFFB923C),
          onTap: () => widget.onQuestoes(context),
        ),
      TipoRecomendacaoInicio.flashcards => _recomendacaoPraticar(
          context,
          chave: 'inicio-recomendacao-flashcards',
          selo: 'REVISAR',
          titulo: 'Flashcards do dia',
          descricao:
              'Revise cartões reais dos artigos e fixe o que mais cai, um toque de cada vez.',
          meta: 'Meta de hoje: $metaDiariaInicio atividades',
          icone: Icons.layers_outlined,
          cores: const [Color(0xFF312E81), Color(0xFF1E1B4B)],
          cor: const Color(0xFFA5B4FC),
          onTap: () => widget.onFlashcards(context),
        ),
      TipoRecomendacaoInicio.licoes => _recomendacaoPraticar(
          context,
          chave: 'inicio-recomendacao-licoes',
          selo: 'APRENDER',
          titulo: 'Lições do dia',
          descricao:
              'Leia lições reais dos artigos, com ideia, explicação e exemplo, sem pressa.',
          meta: 'Uma lição por vez, no seu ritmo',
          icone: Icons.school_outlined,
          cores: const [Color(0xFF134E4A), Color(0xFF042F2E)],
          cor: const Color(0xFF5EEAD4),
          onTap: () => widget.onLicoes(context),
        ),
    };
  }

  Widget _recomendacaoPraticar(
    BuildContext context, {
    required String chave,
    required String selo,
    required String titulo,
    required String descricao,
    required String meta,
    required IconData icone,
    required List<Color> cores,
    required Color cor,
    required VoidCallback onTap,
  }) =>
      CardAnimadoEleganteEstudos(
        chaveCard: chave,
        indice: 0,
        raio: 26,
        child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: Key(chave),
          borderRadius: BorderRadius.circular(26),
          onTap: onTap,
          child: Ink(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: cores),
              borderRadius: BorderRadius.circular(26),
              border: Border.all(color: cor.withValues(alpha: .30)),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Container(
                  width: 104,
                  height: 156,
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: .22),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: cor.withValues(alpha: .35)),
                  ),
                  child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(icone, color: cor, size: 46),
                        const SizedBox(height: 10),
                        Text(selo,
                            style: TextStyle(
                                color: cor,
                                fontSize: 9,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 1.2)),
                      ]),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 9, vertical: 5),
                          decoration: BoxDecoration(
                            color: cor.withValues(alpha: .16),
                            borderRadius: BorderRadius.circular(999),
                            border:
                                Border.all(color: cor.withValues(alpha: .38)),
                          ),
                          child: Text(selo,
                              style: TextStyle(
                                  color: cor,
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 1.05)),
                        ),
                        const SizedBox(height: 10),
                        Text(titulo,
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 19,
                                height: 1.16,
                                fontWeight: FontWeight.w700,
                                shadows: sombrasContornoTituloCardEstudos)),
                        const SizedBox(height: 8),
                        Text(descricao,
                            maxLines: 4,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                color: Colors.white.withValues(alpha: .76),
                                fontSize: 12.5,
                                height: 1.38)),
                        const SizedBox(height: 12),
                        Text(meta,
                            style: TextStyle(
                                color: Colors.white.withValues(alpha: .58),
                                fontSize: 11.5,
                                fontWeight: FontWeight.w400)),
                        const SizedBox(height: 12),
                        Row(children: [
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                                color: cor, shape: BoxShape.circle),
                            child: const Icon(Icons.arrow_forward,
                                color: Color(0xFF111827), size: 26),
                          ),
                          const SizedBox(width: 11),
                          const Expanded(
                            child: Text('Abrir agora',
                                style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w400)),
                          ),
                        ]),
                      ]),
                ),
              ]),
            ),
          ),
        ),
        ),
      );

  Widget _recomendacaoAudiobook(
      BuildContext context, AudiobookClassicoInicio livro,
      {bool leitura = false}) {
    void ouvir() {
      if (leitura) {
        widget.onBiblioteca(context);
        return;
      }
      abrirPlayerAudioVacatio(
          context,
          FaixaAudioVacatio(
            titulo: livro.titulo,
            subtitulo: '${livro.autor} · ${livro.capituloInicial}',
            url: livro.audioUrl,
            cor: const Color(0xFFD97706),
            icone: Icons.headphones,
          ),
        );
    }
    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: Key(leitura ? 'inicio-recomendacao-leitura' : 'inicio-recomendacao-audiobook'),
        borderRadius: BorderRadius.circular(26),
        onTap: ouvir,
        child: Ink(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF3B2412), Color(0xFF1C1410), Color(0xFF120E0C)],
            ),
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: const Color(0xFFF59E0B).withValues(alpha: .28)),
            boxShadow: [
              BoxShadow(
                  color: const Color(0xFFD97706).withValues(alpha: .18),
                  blurRadius: 28,
                  offset: const Offset(0, 14)),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(26),
            child: Stack(children: [
              Positioned(
                right: -44,
                top: -54,
                child: Container(
                  width: 170,
                  height: 170,
                  decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0xFFF59E0B).withValues(alpha: .10)),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Capa do classico a esquerda, como capa de audiobook.
                    Container(
                      width: 104,
                      height: 156,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: [
                          BoxShadow(
                              color: Colors.black.withValues(alpha: .45),
                              blurRadius: 18,
                              offset: const Offset(0, 10)),
                        ],
                      ),
                      clipBehavior: Clip.antiAlias,
                      // Capa mini embutida, regra 489: abre na
                      // hora sem rede, 220px cobre o card de 104.
                      child: Image.asset(
                        capaMiniAssetAudiobook(livro.id),
                        cacheWidth: 300,
                        fit: BoxFit.cover,
                        gaplessPlayback: true,
                        errorBuilder: (_, __, ___) => Container(
                          color: const Color(0xFF92400E),
                          alignment: Alignment.center,
                          child: const Icon(Icons.menu_book,
                              color: Color(0xFFFDE68A), size: 42),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 9, vertical: 5),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF59E0B)
                                  .withValues(alpha: .16),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                  color: const Color(0xFFF59E0B)
                                      .withValues(alpha: .38)),
                            ),
                            child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                      leitura
                                          ? Icons.menu_book_outlined
                                          : Icons.headphones,
                                      color: const Color(0xFFFDE68A),
                                      size: 14),
                                  const SizedBox(width: 5),
                                  const Text('AUDIOBOOK CLÁSSICO',
                                      style: TextStyle(
                                          color: Color(0xFFFDE68A),
                                          fontSize: 9.5,
                                          fontWeight: FontWeight.w600,
                                          letterSpacing: 1.05)),
                                ]),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(livro.titulo,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 19,
                                  height: 1.16,
                                  fontWeight: FontWeight.w700,
                                  shadows:
                                      sombrasContornoTituloCardEstudos)),
                          const SizedBox(height: 4),
                          Text(livro.autor,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  color: Color(0xFFFBBF24),
                                  fontSize: 13,
                                  fontWeight: FontWeight.w400)),
                          const SizedBox(height: 8),
                          Text(livro.descricao,
                              maxLines: 4,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                  color: Colors.white.withValues(alpha: .76),
                                  fontSize: 12.5,
                                  height: 1.38)),
                          const SizedBox(height: 12),
                          Text(
                              '${livro.capitulos} capítulos · ${livro.duracao}',
                              style: TextStyle(
                                  color: Colors.white.withValues(alpha: .58),
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w400)),
                          const SizedBox(height: 12),
                          Row(children: [
                            Container(
                              key: const Key('inicio-recomendacao-play'),
                              width: 48,
                              height: 48,
                              decoration: const BoxDecoration(
                                color: Color(0xFFF59E0B),
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                      color: Color(0x66F59E0B),
                                      blurRadius: 16,
                                      offset: Offset(0, 7)),
                                ],
                              ),
                              child: Icon(leitura ? Icons.menu_book_outlined : Icons.play_arrow_rounded,
                                  color: const Color(0xFF451A03), size: 28),
                            ),
                            const SizedBox(width: 11),
                            Expanded(
                              child: Text(leitura ? 'Ler na Biblioteca' : 'Ouvir agora',
                                  style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 15,
                                      fontWeight: FontWeight.w400)),
                            ),
                          ]),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _faixaNoticiaDia(BuildContext context) {
    final noticia = _noticia;
    final hora = noticia == null
        ? ''
        : '${noticia.dataPublicacao.hour.toString().padLeft(2, '0')}:${noticia.dataPublicacao.minute.toString().padLeft(2, '0')}';
    return Material(
      color: _card,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        key: const Key('inicio-noticia-dia'),
        borderRadius: BorderRadius.circular(16),
        onTap: widget.onFeed == null ? null : () => widget.onFeed!(context),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _borda),
          ),
          child: Row(children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: _principal.withValues(alpha: .14),
                borderRadius: BorderRadius.circular(11),
              ),
              child: const Icon(Icons.newspaper_outlined,
                  color: _principal, size: 19),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                        noticia == null
                            ? 'NOTÍCIA DO DIA'
                            : 'NOTÍCIA DO DIA · ${noticia.rotuloFonte} · $hora',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: _principal,
                            fontSize: 9.5,
                            fontWeight: FontWeight.w600,
                            letterSpacing: .8)),
                    const SizedBox(height: 2),
                    Text(
                        noticia?.titulo ??
                            'Abrir as notícias jurídicas de hoje',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w400,
                            shadows: sombrasContornoTituloCardEstudos)),
                  ]),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.chevron_right, color: _muted, size: 20),
          ]),
        ),
      ),
    );
  }

  /// Continuar so aparece com dado real: livro recente com pagina
  /// salva ganha da sessao, senao a sessao mais recente de questoes
  /// ou flashcards, senao o livro recente. Sem dado, sem card falso.
  Widget? _continuar(BuildContext context) {
    final livro = _livroRecente;
    final sessoes = [..._sessoes]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final sessao = sessoes
        .where((s) => s.mode == 'questoes' || s.mode == 'flashcards')
        .firstOrNull;
    if (livro != null && _paginaLivro > 1) {
      return _cardContinuar(
        context,
        icone: Icons.menu_book_outlined,
        titulo: livro.titulo,
        detalhe: livro.autor.isEmpty
            ? 'Página $_paginaLivro · Biblioteca'
            : '${livro.autor} · página $_paginaLivro',
        onTap: () => widget.onContinuarLivro == null
            ? widget.onBiblioteca(context)
            : widget.onContinuarLivro!(context, livro.titulo, livro.pdf),
      );
    }
    if (sessao != null) {
      final questoes = sessao.mode == 'questoes';
      final lei = nomesTabelasEstudoVacatio[sessao.tabelaNome] ??
          sessao.tabelaNome;
      final artigo = sessao.artigoNumero.trim().isEmpty
          ? ''
          : ' · Art. ${sessao.artigoNumero.trim()}';
      return _cardContinuar(
        context,
        icone: questoes
            ? Icons.fact_check_outlined
            : Icons.layers_outlined,
        titulo: questoes ? 'Questões$artigo' : 'Flashcards$artigo',
        detalhe:
            '$lei · ${sessao.correct} de ${sessao.total} na última sessão',
        onTap: () => questoes
            ? widget.onQuestoes(context)
            : widget.onFlashcards(context),
      );
    }
    if (livro != null) {
      return _cardContinuar(
        context,
        icone: Icons.menu_book_outlined,
        titulo: livro.titulo,
        detalhe: livro.autor.isEmpty
            ? 'Biblioteca · começar a leitura'
            : '${livro.autor} · Biblioteca',
        onTap: () => widget.onContinuarLivro == null
            ? widget.onBiblioteca(context)
            : widget.onContinuarLivro!(context, livro.titulo, livro.pdf),
      );
    }
    return null;
  }

  Widget _cardContinuar(
    BuildContext context, {
    required IconData icone,
    required String titulo,
    required String detalhe,
    required VoidCallback onTap,
  }) =>
      Material(
        color: _card,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          key: const Key('inicio-continuar'),
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: _borda),
            ),
            child: Row(children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: _principal.withValues(alpha: .14),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(icone, color: _principal, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('CONTINUAR DE ONDE PAROU',
                          style: TextStyle(
                              color: _principal,
                              fontSize: 9.5,
                              fontWeight: FontWeight.w600,
                              letterSpacing: .8)),
                      const SizedBox(height: 3),
                      Text(titulo,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 15,
                              fontWeight: FontWeight.w400,
                              shadows: sombrasContornoTituloCardEstudos)),
                      const SizedBox(height: 2),
                      Text(detalhe,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style:
                              const TextStyle(color: _muted, fontSize: 12.5)),
                    ]),
              ),
              const SizedBox(width: 10),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: _principal,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Text('Continuar',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w400)),
              ),
            ]),
          ),
        ),
      );

  Widget _cabecalho(BuildContext context, double margem, bool desktop) {
    final data = _agora;
    const dias = ['segunda-feira','terça-feira','quarta-feira','quinta-feira','sexta-feira','sábado','domingo'];
    const meses = ['janeiro','fevereiro','março','abril','maio','junho','julho','agosto','setembro','outubro','novembro','dezembro'];
    final insetTopo = desktop ? 0.0 : MediaQuery.paddingOf(context).top;
    // Topo compacto sem painel vermelho grande: mais espaco para
    // recomendacao, radar, Professor e Chat Juridico. Menu, notificacoes, logo,
    // nome e saudacao continuam, elegantes e responsivos. Sem barra
    // de pesquisar no Inicio, a busca fica em Leis.
    return Container(
      key: const Key('inicio-painel'),
      decoration: const BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
            colors: [Color(0xFF17171B), Color(0xFF0C0F12)]),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(children: [
        const Positioned.fill(
            child: BrilhoAmbiente(prata: true, animar: false)),
        Align(alignment: Alignment.topCenter, child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: desktop ? 1120 : double.infinity),
          child: Padding(
            padding: EdgeInsets.fromLTRB(margem, 8 + insetTopo, margem, 10),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                ClipRRect(borderRadius: BorderRadius.circular(13),
                  child: Image.asset('assets/images/logo-estudos-juridicos.webp',
                      width: 42, height: 42, fit: BoxFit.cover, cacheWidth: 126)),
                const SizedBox(width: 11),
                const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('ESTUDOS JURÍDICOS', style: TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w600, letterSpacing: 1.3)),
                  Text('USO PROFISSIONAL', style: TextStyle(color: Color(0xFFFDE68A), fontSize: 9.5, fontWeight: FontWeight.w600, letterSpacing: 2)),
                ])),
                _botaoCapaInicio(chave: 'inicio-menu', icone: Icons.menu, rotulo: 'Abrir menu', onTap: () => widget.onMenu(context)),
                const SizedBox(width: 9),
                _botaoCapaInicio(chave: 'inicio-notificacoes', icone: Icons.notifications_none, rotulo: 'Notificações', onTap: () => widget.onNotificacoes(context)),
              ]),
              const SizedBox(height: 6),
              Text('${saudacaoInicio(data)}, $_nome', maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: Colors.white, fontSize: desktop ? 32 : 23, height: 1.08, fontWeight: FontWeight.w400)),
              const SizedBox(height: 3),
              Text('${dias[data.weekday - 1]}, ${data.day} de ${meses[data.month - 1]}. Seu Direito, organizado para hoje.',
                  maxLines: 2, overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: Colors.white.withValues(alpha: .72), fontSize: 13.5, height: 1.3)),
            ]),
          ),
        )),
      ]),
    );
  }

  Widget _botaoCapaInicio({
    required String chave,
    required IconData icone,
    required String rotulo,
    required VoidCallback onTap,
  }) =>
      Semantics(
        button: true,
        label: rotulo,
        child: Material(
          color: Colors.black.withValues(alpha: .28),
          shape: const CircleBorder(),
          child: InkWell(
            key: Key(chave),
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border:
                    Border.all(color: Colors.white.withValues(alpha: .24)),
              ),
              child: Icon(icone, color: Colors.white, size: 23),
            ),
          ),
        ),
      );

  Widget _tituloSecao(String titulo, String subtitulo) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(titulo,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w700)),
          const SizedBox(height: 2),
          Text(subtitulo, style: const TextStyle(color: _muted, fontSize: 12.5)),
        ],
      );

  Widget _cardProfessor(BuildContext context) => Material(
        color: Colors.transparent,
        child: InkWell(
          key: const Key('inicio-professor'),
          borderRadius: BorderRadius.circular(24),
          onTap: () => widget.onProfessor(context),
          child: Ink(
            height: 190,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFFBE123C), _principal, Color(0xFF8F1028)],
                stops: [0, .55, 1],
              ),
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: _principal.withValues(alpha: .30),
                  blurRadius: 26,
                  offset: const Offset(0, 12),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: LayoutBuilder(builder: (context, box) {
                final personagem = math.min(158.0, box.maxWidth * .92);
                return Stack(children: [
                  Positioned(
                    right: -34,
                    top: -42,
                    child: Container(
                      width: 132,
                      height: 132,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: .10),
                      ),
                    ),
                  ),
                  Positioned(
                    left: -46,
                    bottom: -58,
                    child: Container(
                      width: 126,
                      height: 126,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.black.withValues(alpha: .10),
                      ),
                    ),
                  ),
                  // Personagem grande nascendo da base do card. O recorte
                  // fica só no tronco inferior, rosto e mãos aparecem inteiros.
                  Positioned(
                    right: -personagem * .16,
                    bottom: -personagem * .30,
                    child: IgnorePointer(
                      child: PersonagemProfessor2D(
                        key: const Key('inicio-professor-personagem'),
                        falando: true,
                        ouvindo: false,
                        tamanho: personagem,
                        animar: false,
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 17, 12, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Selo encolhe inteiro em tela estreita ou
                        // fonte grande, igual ao botao do card.
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 9, vertical: 5),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: .20),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                                color: Colors.white.withValues(alpha: .22)),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.graphic_eq,
                                  color: Color(0xFFFDE68A), size: 14),
                              SizedBox(width: 5),
                              Text('AO VIVO',
                                  style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 9,
                                      fontWeight: FontWeight.w600,
                                      letterSpacing: 1.1)),
                            ],
                          ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text('Professor',
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: 21,
                                height: 1.05,
                                fontWeight: FontWeight.w700,
                                shadows: sombrasContornoTituloCardEstudos)),
                        const Spacer(),
                        // Botao encolhe inteiro em tela estreita ou
                        // fonte grande, sem estourar o card.
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Container(
                          key: const Key('inicio-professor-falar'),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 13, vertical: 9),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.mic_none,
                                  color: _principal, size: 16),
                              SizedBox(width: 6),
                              Text('Falar agora',
                                  style: TextStyle(
                                      color: _principal,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w400)),
                            ],
                          ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ]);
              }),
            ),
          ),
        ),
      );

  // Ao lado do Professor fica o Chat Juridico, ordem de Mason em
  // Horus fora de Ferramentas desde 2026-12-23, regra 534:
  // ele fica na fileira do Inicio, na busca e na rota.
  Widget _cardChatJuridico(BuildContext context) => Material(
        color: Colors.transparent,
        child: InkWell(
          key: const Key('inicio-chat-juridico'),
          borderRadius: BorderRadius.circular(24),
          onTap: () => widget.onChatJuridico(context),
          child: Ink(
            height: 190,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF497585), Color(0xFF164E63), Color(0xFF113D4D)],
                stops: [0, .55, 1],
              ),
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF0891B2).withValues(alpha: .30),
                  blurRadius: 26,
                  offset: const Offset(0, 12),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: LayoutBuilder(builder: (context, box) {
                final personagem = math.min(172.0, box.maxWidth * 1.02);
                return Stack(children: [
                  Positioned(
                    right: -38,
                    top: -44,
                    child: Container(
                      width: 138,
                      height: 138,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: .10),
                      ),
                    ),
                  ),
                  Positioned(
                    right: -personagem * .18,
                    bottom: -personagem * .16,
                    child: IgnorePointer(
                      child: PersonagemChatJuridico2D(
                        key: const Key('inicio-chat-juridico-personagem'),
                        tamanho: personagem,
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 17, 12, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Selo encolhe inteiro em tela estreita ou
                        // fonte grande, igual ao botao do card.
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 9, vertical: 5),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: .20),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                                color: Colors.white.withValues(alpha: .22)),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.chat_bubble_outline,
                                  color: Color(0xFFFDE68A), size: 14),
                              SizedBox(width: 5),
                              Text('TIRE DÚVIDAS',
                                  style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 9,
                                      fontWeight: FontWeight.w600,
                                      letterSpacing: 1.1)),
                            ],
                          ),
                          ),
                        ),
                        const SizedBox(height: 13),
                        const Text('Chat Jurídico',
                            maxLines: 2,
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: 21,
                                height: 1.05,
                                fontWeight: FontWeight.w700,
                                shadows: sombrasContornoTituloCardEstudos)),
                        const Spacer(),
                        // Botao encolhe inteiro em tela estreita ou
                        // fonte grande, sem estourar o card.
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Container(
                          key: const Key('inicio-chat-juridico-perguntar'),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 13, vertical: 9),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.chat_bubble_outline,
                                  color: Color(0xFF155E75), size: 16),
                              SizedBox(width: 6),
                              Text('Perguntar agora',
                                  style: TextStyle(
                                      color: Color(0xFF155E75),
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w400)),
                            ],
                          ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ]);
              }),
            ),
          ),
        ),
      );

}



/// Resumos em lista de 2 por linha no celular e 6 na mesma
/// linha no desktop largo, ordem de Wesley em 2026-12-25,
/// abaixo do Aprenda em audio,
/// ordem de Wesley em 2026-12-23, regra 488: sai o carrossel e
/// entram 6 metodos em 3 linhas, todos visiveis sem arrastar.
/// O SQ3R foi o sacrificado da vitrine porque duplica o Cornell,
/// perguntas e revisao, e o Feynman, recitar sem olhar, e so tem
/// o piloto CP 1 a 5. Conteudo, rota e leitor SQ3R continuam
/// vivos dentro de Resumos, nada foi apagado. Cena de cada
/// metodo parada no quadro final completo, sem animacao,
/// ordem de Wesley em 2026-12-23.
class SecaoResumosInicioVacatio extends StatelessWidget {
  const SecaoResumosInicioVacatio({
    super.key,
    required this.onMetodo,
    required this.onMapas,
    this.margem = 16,
  });
  final void Function(BuildContext context, String metodo) onMetodo;
  final AbrirDestinoInicio onMapas;
  final double margem;

  // Cards um pouco mais baixos e mais largos, todos
  // exatamente do mesmo tamanho, ordem de Wesley em
  // 2026-12-23 pelo print: cena parada completa no lado
  // direito em cima e titulo inteiro embaixo, sem um card
  // grande e outro pequeno, sem descricao e sem animacao.
  // A grade de 2 por linha usa Expanded nas duas colunas,
  // margem lateral menor e respiro menor entre colunas,
  // entao cada card ganha largura real na tela. Altura
  // 112 no celular e 120 em tela larga, com a conta sem
  // overflow: respiro de cima 62 mais titulo de 36 mais
  // respiro de baixo 8 somam 106, abaixo de 112 e 120.
  // Titulo em FittedBox com escala de texto travada em
  // 1.3, fonte ampliada encolhe sem estourar nem cortar.
  static const larguraCardCelular = 166.0;
  static const alturaCardCelular = 112.0;
  static const larguraCardTelaLarga = 178.0;
  static const alturaCardTelaLarga = 120.0;

  static Size tamanhoCard(double larguraTela) => larguraTela >= 640
      ? const Size(larguraCardTelaLarga, alturaCardTelaLarga)
      : const Size(larguraCardCelular, alturaCardCelular);

  @override
  Widget build(BuildContext context) {
    // So cena em cima e titulo embaixo, sem descricao,
    // ordem de Wesley em 2026-12-23 pelo print: descricao
    // poluía o card e cortava com reticencias.
    final metodos = <(String, String, IconData, Color, String?)>[
      // Ordem de Wesley em 2026-12-23, regra 525: Metodo
      // Conceitual, Mapas Mentais, Metodo Cornell, Metodo
      // Feynman, Tabelas Comparativas e Metodo Fluxogramas.
      ('inicio-resumos-conceituais', 'Método\nConceitual', Icons.menu_book_outlined, Color(0xFF065F46), 'conceitos'),
      ('inicio-resumos-mapas', 'Mapas\nMentais', Icons.hub_outlined, Color(0xFF5B21B6), null),
      ('inicio-resumos-cornell', 'Método\nCornell', Icons.view_column_outlined, Color(0xFF1E40AF), 'cornell'),
      ('inicio-resumos-feynman', 'Método\nFeynman', Icons.record_voice_over_outlined, Color(0xFF78350F), 'feynman'),
      ('inicio-resumos-comparativas', 'Tabelas\nComparativas', Icons.table_chart_outlined, Color(0xFF9D174D), 'comparativas'),
      ('inicio-resumos-fluxogramas', 'Método\nFluxogramas', Icons.account_tree_outlined, Color(0xFF365314), 'fluxograma'),
    ];
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const TituloSecaoVacatio('Resumos'),
      const SizedBox(height: 20),
      Padding(
        padding: EdgeInsets.symmetric(
            horizontal: margem > 12 ? margem - 4 : margem),
        child: Builder(builder: (context) {
          // Desktop largo, ordem de Wesley em 2026-12-25:
          // os 6 Resumos na mesma linha aproveitando a
          // largura, sem quebrar para a linha de baixo.
          // Celular continua 2 por linha em 3 linhas.
          final desktop = MediaQuery.sizeOf(context).width >= 1024;
          final porLinha = desktop ? metodos.length : 2;
          return Column(
            key: const Key('inicio-resumos-grade'),
            children: [
              for (var linha = 0;
                  linha < metodos.length;
                  linha += porLinha) ...[
                if (linha > 0) const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (var coluna = 0;
                        coluna < porLinha &&
                            linha + coluna < metodos.length;
                        coluna++) ...[
                      if (coluna > 0) const SizedBox(width: 8),
                      Expanded(
                        child: SizedBox(
                          height: SecaoResumosInicioVacatio.tamanhoCard(
                                  MediaQuery.sizeOf(context).width)
                              .height,
                          child: _cardMetodo(
                              context, metodos[linha + coluna],
                              linha + coluna, ''),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ],
          );
        }),
      ),
    ]);
  }

  Widget _cardMetodo(
    BuildContext context,
    (String, String, IconData, Color, String?) metodo,
    int indice,
    String sufixo,
  ) {
    final (chave, titulo, icone, cor, destino) = metodo;
    // Cada metodo com a sua cena propria parada no quadro
    // final completo, ordem de Wesley em 2026-12-23: nos
    // Resumos nao anima, o desenho inteiro ja pronto.
    final personagem = switch (chave) {
      'inicio-resumos-conceituais' => PersonagemResumos2D(
          key: Key('$chave-personagem$sufixo'),
          tamanho: 62,
          paradoCompleto: true),
      'inicio-resumos-cornell' => PersonagemCornell2D(
          key: Key('$chave-personagem$sufixo'),
          tamanho: 62,
          paradoCompleto: true),
      'inicio-resumos-feynman' => PersonagemFeynman2D(
          key: Key('$chave-personagem$sufixo'),
          tamanho: 62,
          paradoCompleto: true),
      'inicio-resumos-mapas' => PersonagemMapasMentais2D(
          key: Key('$chave-personagem$sufixo'),
          tamanho: 62,
          paradoCompleto: true),
      'inicio-resumos-comparativas' => PersonagemComparativas2D(
          key: Key('$chave-personagem$sufixo'),
          tamanho: 62,
          paradoCompleto: true),
      'inicio-resumos-fluxogramas' => PersonagemFluxogramas2D(
          key: Key('$chave-personagem$sufixo'),
          tamanho: 62,
          paradoCompleto: true),
      _ => null,
    };
    final telaLarga = MediaQuery.sizeOf(context).width >= 640;
    return CardAnimadoEleganteEstudos(
      chaveCard: '$chave$sufixo',
      indice: indice,
      raio: 16,
      semAnimacao: true,
      child: Stack(clipBehavior: Clip.none, children: [
        Positioned.fill(
          child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: Key('$chave$sufixo'),
          borderRadius: BorderRadius.circular(16),
          onTap: () => destino == null
              ? onMapas(context)
              : onMetodo(context, destino),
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
                  shadeVacatio(cor, .22),
                  cor,
                  shadeVacatio(cor, -.22),
                ],
                stops: const [0, .55, 1],
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: const [AnimacaoCardEleganteEstudos.sombraCard],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Stack(children: [
                  // Transparente de fundo no lado esquerdo em
                  // cima, ordem de Wesley em 2026-12-23 pelo
                  // print, regra 521: a cena colorida parada
                  // continua no lado direito em cima e o
                  // titulo inteiro embaixo, sem o transparente
                  // atras do titulo atrapalhando a leitura.
                  Positioned(
                    left: -8,
                    top: -8,
                    child: IgnorePointer(
                      child: Icon(icone,
                          size: telaLarga ? 64 : 56,
                          color: Colors.white.withValues(alpha: .15)),
                    ),
                  ),
                  Positioned.fill(
                    child: IgnorePointer(
                      child: MediaQuery.withClampedTextScaling(
                        minScaleFactor: 1,
                        maxScaleFactor: 1.3,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(11, 62, 11, 8),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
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
                                        // Titulo em ate 2 linhas na fonte
                                        // de Ferramentas, sem cortar:
                                        // nome comprido quebra na linha
                                        // ja marcada, nunca reticencias.
                                        // Titulo inteiro sem cortar nem
                                        // abreviar, ordem de Wesley em
                                        // 2026-12-23 pelo print: nome
                                        // comprido encolhe a fonte ate
                                        // caber na largura livre do
                                        // card, em qualquer tela.
                                        SizedBox(
                                          height: 36,
                                          child: Align(
                                            alignment:
                                                Alignment.bottomLeft,
                                            child: FittedBox(
                                              fit: BoxFit.scaleDown,
                                              alignment:
                                                  Alignment.bottomLeft,
                                              child: Text(titulo,
                                              maxLines: 2,
                                              softWrap: false,
                                              style: TextStyle(
                                              // Barlow, mais estreita
                                              // que a Plus Jakarta:
                                              // titulo comprido cabe
                                              // inteiro sem abreviar.
                                              fontFamily: 'Barlow',
                                              color: Colors.white,
                                              fontSize: telaLarga ? 18 : 17,
                                              letterSpacing: -.2,
                                              height: 1,
                                              fontWeight: FontWeight.w600,
                                                shadows:
                                                    sombrasContornoTituloCardEstudos,
                                              )),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const Padding(
                                    padding: EdgeInsets.only(bottom: 2),
                                    child: Icon(Icons.chevron_right,
                                        color: Color(0xB3FFFFFF), size: 16),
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
        // Cena parada completa no lado direito em cima,
        // ordem de Wesley em 2026-12-23 pelo print, titulo
        // embaixo e todos os cards no mesmo tamanho.
        Positioned(
          right: 8,
          top: 6,
          child: IgnorePointer(
            child: RepaintBoundary(
              key: Key('$chave-cena$sufixo'),
              child: SizedBox(
                width: 62,
                height: 62,
                child: personagem ??
                    Icon(icone,
                        size: 56,
                        color: Colors.white.withValues(alpha: .92)),
              ),
            ),
          ),
        ),
      ]),
    );
  }
}

/// Aprenda do seu jeito reutilizavel: saiu da tela antiga de Inicio e
/// vive abaixo de Ferramentas no novo Inicio, carrossel automatico
/// compacto com Audioaulas, Pilulas, Resumos, Mapas Mentais,
/// Biblioteca e
/// Aulas Interativas em 2D. Biblioteca e Aulas Interativas moram so
/// aqui, sem duplicar no Mergulhe no Direito, ordem de Mason em
/// 2026-12-18.
class SecaoAprendaDoSeuJeitoVacatio extends StatelessWidget {
  const SecaoAprendaDoSeuJeitoVacatio({
    super.key,
    required this.onAudioaulas,
    required this.onResumos,
    this.onMapas,
    required this.onBiblioteca,
    required this.onAulasInterativas,
    this.margem = 16,
    this.onPilulas,
    this.onAudiobooks,
    this.mostrarVerTodos = true,
  });
  final AbrirDestinoInicio onAudioaulas;
  final AbrirDestinoInicio onResumos;
  final AbrirDestinoInicio? onMapas;
  final AbrirDestinoInicio onBiblioteca;
  // Obrigatorio de proposito: Aulas e a aba central do rodape e
  // quem monta a navegacao principal entrega a troca de aba. Sem
  // callback, o card empurrava uma copia sem rodape e voltar da
  // aula nao mostrava o menu, ordem de Mason em 2026-12-19.
  final AbrirDestinoInicio onAulasInterativas;
  // Pilulas no Aprenda, ordem de Mason em 2026-12-19. Sem
  // callback, abre a tela real direto, igual a Mapas Mentais.
  final AbrirDestinoInicio? onPilulas;
  final AbrirDestinoInicio? onAudiobooks;
  final double margem;
  // Explorar ja e a tela de ver todos: la o botao nao se repete.
  // No Inicio, Ver todos e so do desktop, ordem de Mason em
  // 2026-12-18. Celular e tablet ficam sem o botao, com o titulo
  // ocupando a largura toda.
  final bool mostrarVerTodos;
  // Cards expandidos, correcao de Mason em 2026-12-20 as
  // 23:20 pelo print de Simulados e Licoes: 152 por 236 era
  // pequeno, a descricao entrava sobre a cena clara da direita
  // e a segunda linha sumia, parecendo cortada. Altura e
  // largura moram aqui para Pratique e fixe e Aprenda do seu
  // jeito nunca divergirem de tamanho.
  // Wesley em 2026-12-23: Aprenda em audio no mesmo
  // tamanho que os Resumos tinham antes de virarem grade
  // baixa, um pouco mais compacto e menor que os 168 por
  // 204 e 180 por 204 anteriores, mas expansivo: cresce
  // de 160 por 184 no celular para 172 por 192 em tela
  // larga, com cena, titulo e descricao responsivos sem
  // corte dentro do card.
  static const larguraCardCelular = 160.0;
  static const alturaCardCelular = 184.0;
  static const larguraMaximaCard = 172.0;
  static const alturaCardTelaLarga = 192.0;

  static Size tamanhoCard(double larguraTela) => larguraTela >= 640
      ? const Size(larguraMaximaCard, alturaCardTelaLarga)
      : const Size(larguraCardCelular, alturaCardCelular);

  static double larguraCard(double larguraTela) =>
      tamanhoCard(larguraTela).width;

  @override
  Widget build(BuildContext context) {
    final mostrarVerTodosDesktop =
        mostrarVerTodos && ehDesktopVacatio(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Titulo igual ao de Ferramentas, ordem de Mason
              // em 2026-12-19: TituloSecaoVacatio unico,
              // BebasNeue 22 em caixa alta com o risquinho
              // vermelho do lado esquerdo, subtitulo recuado
              // em 16 alinhado com o comeco do titulo.
              // Sem descricao abaixo do titulo, ordem de
              // Mason em 2026-12-23.
              TituloSecaoVacatio('Aprenda em áudio'),
            ],
          ),
        ),
        if (mostrarVerTodosDesktop) ...[
          const SizedBox(width: 12),
          // Explorar enxuto no topo da secao, no lugar do banner
          // grande que ocupava a largura toda abaixo dos cards.
          Material(
            color: Colors.transparent,
            child: InkWell(
              key: const Key('inicio-aprenda-ver-todos'),
              borderRadius: BorderRadius.circular(999),
              onTap: () => Navigator.pushNamed(context, '/explorar'),
              child: Ink(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [
                    Color(0xFF0F766E),
                    Color(0xFF134E4A),
                  ]),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                      color: const Color(0xFF2DD4BF).withValues(alpha: .45)),
                  boxShadow: [
                    BoxShadow(
                        color: const Color(0xFF0F766E).withValues(alpha: .35),
                        blurRadius: 14,
                        offset: const Offset(0, 6)),
                  ],
                ),
                child: const Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.explore_outlined,
                      color: Color(0xFF99F6E4), size: 16),
                  SizedBox(width: 6),
                  Text('Ver todos',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w400)),
                  SizedBox(width: 4),
                  Icon(Icons.arrow_forward,
                      color: Color(0xFF99F6E4), size: 15),
                ]),
              ),
            ),
          ),
        ],
      ]),
      const SizedBox(height: 12),
      LayoutBuilder(builder: (context, box) {
        final construtores = <Widget Function(String)>[
          (sufixo) => _cardFuncao2D(
            sufixoChave: sufixo,
            chave: 'inicio-pilulas',
            icone: Icons.medication_outlined,
            titulo: 'Pílulas',
            texto: 'Um artigo por vez, em dois minutos',
            // Regra 606: base escura da familia, topo clareado
            // 22 por cento ainda com contraste de 4,5 para o
            // titulo branco em toda parada do gradiente.
            cores: const [Color(0xFF7F52C6), Color(0xFF5B21B6), Color(0xFF471A8E)],
            personagem: PersonagemPilulas2D(
                key: Key('inicio-pilulas-personagem$sufixo'), tamanho: 76),
            onTap: () => onPilulas != null
                ? onPilulas!(context)
                : Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const TelaPilulasVacatioDeferred())),
          ),
          (sufixo) => _cardFuncao2D(
            sufixoChave: sufixo,
            chave: 'inicio-audioaulas',
            icone: Icons.headphones_outlined,
            titulo: 'Matérias',
            texto: 'Coloque os fones e avance ouvindo',
            cores: const [Color(0xFFB06146), Color(0xFF9A3412), Color(0xFF78290E)],
            personagem: PersonagemAudioaulas2D(
                key: Key('inicio-audioaulas-personagem$sufixo'), tamanho: 76),
            onTap: () => onAudioaulas(context),
          ),
          (sufixo) => _cardFuncao2D(
            sufixoChave: sufixo,
            chave: 'inicio-audiobooks',
            icone: Icons.library_music_outlined,
            titulo: 'Audiobooks',
            texto: 'Clássicos completos para ouvir',
            cores: const [Color(0xFF477572), Color(0xFF134E4A), Color(0xFF0F3D3A)],
            personagem: PersonagemBiblioteca2D(
                key: Key('inicio-audiobooks-personagem$sufixo'), tamanho: 76),
            onTap: () => onAudiobooks?.call(context),
          ),
          (sufixo) => _cardFuncao2D(
            sufixoChave: sufixo,
            chave: 'inicio-sumulas',
            icone: Icons.gavel_outlined,
            titulo: 'Súmulas',
            texto: 'Ouça cada súmula explicada',
            cores: const [Color(0xFFB44665), Color(0xFF9F1239), Color(0xFF7C0E2C)],
            personagem: PersonagemSumulas2D(
                key: Key('inicio-sumulas-personagem$sufixo'), tamanho: 76),
            onTap: () => abrirUmaVezAudioEstudos(
              'sumulas-audio',
              () => Navigator.pushNamed<void>(context, '/sumulas-audio'),
            ),
          ),
          (sufixo) => _cardFuncao2D(
            sufixoChave: sufixo,
            chave: 'inicio-lei-seca',
            icone: Icons.menu_book_outlined,
            titulo: 'Lei Seca',
            texto: 'Ouça a lei artigo por artigo',
            cores: const [Color(0xFF506AC1), Color(0xFF1E40AF), Color(0xFF173289)],
            personagem: PersonagemLeiSeca2D(
                key: Key('inicio-lei-seca-personagem$sufixo'), tamanho: 76),
            onTap: () => abrirUmaVezAudioEstudos(
              'lei-seca-audio',
              () => Navigator.pushNamed<void>(context, '/lei-seca-audio'),
            ),
          ),
        ];
        // Questoes Comentadas desativada no Aprenda em audio por
        // ordem de Wesley em 2026-12-23, regra 441: card fora do
        // carrossel, funcao, rota e dados preservados.
        // Card no tamanho antigo dos Resumos, compacto e
        // expansivo em tela larga, carrossel infinito
        // voltando ao primeiro e destaque central com zoom
        // igual Pratique e Ferramentas: card do meio maior,
        // laterais menores e mais apagados, acompanhando a
        // rolagem pelo mesmo motor.
        final tamanhoCard =
            SecaoAprendaDoSeuJeitoVacatio.tamanhoCard(
                MediaQuery.sizeOf(context).width);
        return CarrosselAutomaticoInicioEstudos(
          chaveLista: const Key('inicio-aprenda-tres'),
          foco: CarrosselInicioEstudos.aprenda,
          construtores: construtores,
          larguraCard: tamanhoCard.width,
          larguraTotal: box.maxWidth + margem * 2,
          alturaCard: tamanhoCard.height,
          respiro: 10,
          destaqueCentral: true,
          margemEsquerda: margem,
        );
      }),
    ]);
  }

  Widget _cardFuncao2D({
    required String chave,
    String sufixoChave = '',
    required IconData icone,
    required String titulo,
    required String texto,
    required List<Color> cores,
    required Widget personagem,
    required VoidCallback onTap,
  }) {
    const ordem = [
      'inicio-pilulas',
      'inicio-audioaulas',
      'inicio-audiobooks',
      'inicio-sumulas',
      'inicio-lei-seca',
    ];
    final indice = ordem.indexOf(chave);
    // Mesmo desenho de Ferramentas, ordem de Mason em
    // 2026-12-21: raio 16, gradiente da cor propria, sem
    // contorno claro, so sombra, sem halo nem brilho,
    // ordem de Mason em 2026-12-23, marca dagua, sem icone
    // branco no canto, personagem no topo a direita, titulo e
    // descricao curta pequena, sem caixa alta, embaixo.
    final cor = cores[1];
    return CardAnimadoEleganteEstudos(
      chaveCard: '$chave$sufixoChave',
      indice: indice < 0 ? 0 : indice,
      raio: 16,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: Key('$chave$sufixoChave'),
          borderRadius: BorderRadius.circular(16),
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
                  shadeVacatio(cor, .22),
                  cor,
                  shadeVacatio(cor, -.22),
                ],
                stops: const [0, .55, 1],
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: const [AnimacaoCardEleganteEstudos.sombraCard],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: LayoutBuilder(builder: (context, box) {
                // Cena proporcional ao card compacto, sem
                // invadir titulo e descricao de baixo.
                final larguraPersonagem =
                    math.min(118.0, box.maxWidth * 0.70);
                return Stack(children: [
                  Positioned(
                    right: -8,
                    bottom: -8,
                    child: IgnorePointer(
                      child: Icon(icone,
                          size: 56,
                          color: Colors.white.withValues(alpha: .15)),
                    ),
                  ),
                  Positioned(
                    right: 0,
                    top: 0,
                    child: IgnorePointer(
                      child: RepaintBoundary(
                        child: SizedBox(
                          width: larguraPersonagem,
                          height: larguraPersonagem,
                          child: FittedBox(
                              fit: BoxFit.contain, child: personagem),
                        ),
                      ),
                    ),
                  ),
                  Positioned.fill(
                    child: IgnorePointer(
                      child: MediaQuery.withClampedTextScaling(
                        minScaleFactor: 1,
                        maxScaleFactor: 1.3,
                        child: Padding(
                          padding: const EdgeInsets.all(11),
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
                                        // Titulo inteiro sem cortar nem
                                        // abreviar no card compacto:
                                        // Barlow estreita e FittedBox
                                        // encolhendo so o necessario
                                        // para caber na largura livre.
                                        SizedBox(
                                          height: box.maxWidth < 172 ? 40 : 42,
                                          child: Align(
                                            alignment: Alignment.bottomLeft,
                                            child: FittedBox(
                                              fit: BoxFit.scaleDown,
                                              alignment: Alignment.centerLeft,
                                              child: Text(titulo,
                                                  maxLines: 1,
                                                  softWrap: false,
                                                  style: TextStyle(
                                                      fontFamily: 'Barlow',
                                                      color: Colors.white,
                                                      fontSize:
                                                          box.maxWidth < 172
                                                              ? 19
                                                              : 20,
                                                      letterSpacing: -.2,
                                                      height: 1.05,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                      shadows:
                                                          sombrasContornoTituloCardEstudos)),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(texto,
                                            key: Key('$chave-descricao$sufixoChave'),
                                            maxLines: 3,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                                fontSize: 9,
                                                fontWeight: FontWeight.w600,
                                                letterSpacing: 0,
                                                height: 1.18,
                                                color: Color(0xE6FFFFFF))),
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
                ]);
              }),
            ),
          ),
        ),
      ),
    );
  }
}
