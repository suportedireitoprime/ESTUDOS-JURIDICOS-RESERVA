// Internas e funcoes soltas convertidas do Vacatio real:
// pages/ApresentacaoPlayer.tsx, rota /apresentacao/:id do livro, e
// pages/OutrasNormasLista.tsx, rota /normas/:slug. Mesmo Supabase:
// apresentacoes_narradas, apresentacao_slides, apresentacao_likes,
// apresentacao_favoritos, apresentacao_comentarios e resenha_diaria.
import 'registro_erros.dart';
import 'tema_estudos.dart'
    show
        leadingBotaoVoltarEstudos,
        larguraLeadingBotaoVoltarEstudos,
        BotaoVoltarEstudos;

import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:just_audio/just_audio.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import 'auth_config.dart';
import 'carregamento_honesto.dart';

const _principal = Color(0xFFE61942);
const _fundo = Color(0xFF181819);
const _card = Color(0xFF2E3036);
const _borda = Color(0xFF444852);
const _muted = Color(0xFF9E9E9E);
const _margem = 16.0;

String _txt(Object? v) => v?.toString().trim() ?? '';

String formatarTempoApresentacao(num segundos) {
  if (!segundos.isFinite || segundos < 0) return '--:--';
  final m = segundos ~/ 60;
  final s = (segundos % 60).round();
  return '$m:${s.toString().padLeft(2, '0')}';
}

// ---------------------------------------------------------------------
// Apresentacao narrada do livro, /apresentacao/:id
// ---------------------------------------------------------------------

class SlideApresentacao {
  const SlideApresentacao({
    required this.indice,
    this.imagemUrl,
    this.audioUrl,
    this.roteiro,
  });
  final int indice;
  final String? imagemUrl;
  final String? audioUrl;
  final String? roteiro;

  factory SlideApresentacao.deLinha(Map<String, dynamic> r) =>
      SlideApresentacao(
        indice: (r['slide_index'] as num?)?.toInt() ?? 0,
        imagemUrl: _txt(r['imagem_url']).isEmpty ? null : _txt(r['imagem_url']),
        audioUrl: _txt(r['audio_url']).isEmpty ? null : _txt(r['audio_url']),
        roteiro: _txt(r['roteiro']).isEmpty ? null : _txt(r['roteiro']),
      );
}

class ComentarioApresentacao {
  const ComentarioApresentacao({
    required this.id,
    required this.texto,
    required this.criadoEm,
  });
  final String id;
  final String texto;
  final String criadoEm;

  factory ComentarioApresentacao.deLinha(Map<String, dynamic> r) =>
      ComentarioApresentacao(
        id: _txt(r['id']),
        texto: _txt(r['texto']),
        criadoEm: _txt(r['created_at']),
      );
}

class DadosApresentacao {
  const DadosApresentacao({
    required this.id,
    required this.titulo,
    this.descricao,
    required this.slides,
    this.curtidas = 0,
    this.curtido = false,
    this.favorito = false,
    this.comentarios = const [],
    this.usuarioId,
  });
  final String id;
  final String titulo;
  final String? descricao;
  final List<SlideApresentacao> slides;
  final int curtidas;
  final bool curtido;
  final bool favorito;
  final List<ComentarioApresentacao> comentarios;
  final String? usuarioId;
}

/// Consulta igual ao ApresentacaoPlayer real, mesmas tabelas.
Future<DadosApresentacao?> carregarApresentacaoSupabase(String id) async {
  if (supabaseAnonKeyVacatio.isEmpty) return null;
  final cliente = Supabase.instance.client;
  final usuario = cliente.auth.currentUser;
  final apres = await cliente
      .from('apresentacoes_narradas')
      .select('id, titulo, descricao, total_slides, livro_tabela, livro_id')
      .eq('id', id)
      .maybeSingle()
      .timeout(const Duration(seconds: 15));
  if (apres == null) return null;
  final slidesRows = await cliente
      .from('apresentacao_slides')
      .select('slide_index, imagem_url, audio_url, roteiro')
      .eq('apresentacao_id', id)
      .order('slide_index')
      .timeout(const Duration(seconds: 15));
  var curtidas = 0;
  var curtido = false;
  var favorito = false;
  var comentarios = <ComentarioApresentacao>[];
  try {
    curtidas = await cliente
        .from('apresentacao_likes')
        .count(CountOption.exact)
        .eq('apresentacao_id', id)
        .timeout(const Duration(seconds: 12));
  } catch (erro, stack) {
    registrarErroEstudos(erro, stack, 'internas_normas');
  }
  try {
    final rows = await cliente
        .from('apresentacao_comentarios')
        .select('id, texto, created_at')
        .eq('apresentacao_id', id)
        .order('created_at', ascending: false)
        .limit(100)
        .timeout(const Duration(seconds: 12));
    comentarios = (rows as List)
        .cast<Map<String, dynamic>>()
        .map(ComentarioApresentacao.deLinha)
        .toList();
  } catch (erro, stack) {
    registrarErroEstudos(erro, stack, 'internas_normas');
  }
  if (usuario != null) {
    try {
      final like = await cliente
          .from('apresentacao_likes')
          .select('id')
          .eq('apresentacao_id', id)
          .eq('user_id', usuario.id)
          .maybeSingle();
      curtido = like != null;
      final fav = await cliente
          .from('apresentacao_favoritos')
          .select('id')
          .eq('apresentacao_id', id)
          .eq('user_id', usuario.id)
          .maybeSingle();
      favorito = fav != null;
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'internas_normas');
    }
  }
  return DadosApresentacao(
    id: _txt(apres['id']),
    titulo: _txt(apres['titulo']),
    descricao: _txt(apres['descricao']).isEmpty
        ? null
        : _txt(apres['descricao']),
    slides: (slidesRows as List)
        .cast<Map<String, dynamic>>()
        .map(SlideApresentacao.deLinha)
        .toList(),
    curtidas: curtidas,
    curtido: curtido,
    favorito: favorito,
    comentarios: comentarios,
    usuarioId: usuario?.id,
  );
}

/// Id da apresentacao publicada do livro, igual ao LivroDetailSheet
/// real: variantes da colecao em livro_tabela.
Future<String?> buscarApresentacaoDoLivro({
  required Object livroId,
  required String colecaoId,
}) async {
  if (supabaseAnonKeyVacatio.isEmpty) return null;
  final variantes = <String>{
    colecaoId,
    'biblioteca_$colecaoId',
    'biblioteca_${colecaoId.replaceAll('-', '_')}',
  }.toList();
  try {
    final linha = await Supabase.instance.client
        .from('apresentacoes_narradas')
        .select('id')
        .eq('livro_id', '$livroId')
        .inFilter('livro_tabela', variantes)
        .eq('publicada', true)
        .maybeSingle()
        .timeout(const Duration(seconds: 12));
    final id = _txt(linha?['id']);
    return id.isEmpty ? null : id;
  } catch (_) {
    return null;
  }
}

class TelaApresentacaoLivro extends StatefulWidget {
  const TelaApresentacaoLivro({
    super.key,
    required this.apresentacaoId,
    this.carregar,
  });

  /// Rota /apresentacao/:id do real.
  final String apresentacaoId;

  /// Injetavel para teste. Sem ele, Supabase de verdade.
  final Future<DadosApresentacao?> Function(String id)? carregar;

  @override
  State<TelaApresentacaoLivro> createState() => _TelaApresentacaoState();
}

class _TelaApresentacaoState extends State<TelaApresentacaoLivro> {
  final _player = AudioPlayer();
  final _campoComentario = TextEditingController();
  StreamSubscription<PlayerState>? _assinatura;
  DadosApresentacao? _dados;
  bool _carregando = true;
  int _idx = 0;
  bool _tocando = false;
  bool _preparando = false;
  bool _deitado = false;
  bool _curtido = false;
  bool _favorito = false;
  int _curtidas = 0;
  List<ComentarioApresentacao> _comentarios = const [];
  List<Duration> _duracoes = const [];
  Duration _posicao = Duration.zero;

  List<SlideApresentacao> get _slides => _dados?.slides ?? const [];

  @override
  void initState() {
    super.initState();
    _assinatura = _player.playerStateStream.listen((estado) {
      if (!mounted) return;
      setState(() => _tocando = estado.playing);
      if (estado.processingState == ProcessingState.completed) {
        _continuarProximo();
      }
    });
    _player.positionStream.listen((posicao) {
      // Freio: redesenha no maximo a cada 250 ms de posicao,
      // nao a cada aviso do player.
      if (!mounted) return;
      if ((posicao - _posicao).abs() < const Duration(milliseconds: 250) &&
          posicao != Duration.zero) {
        return;
      }
      setState(() => _posicao = posicao);
    });
    _abrir();
  }

  @override
  void dispose() {
    _assinatura?.cancel();
    _player.dispose();
    _campoComentario.dispose();
    super.dispose();
  }

  Future<void> _abrir() async {
    try {
      final dados = await (widget.carregar ?? carregarApresentacaoSupabase)(
        widget.apresentacaoId,
      );
      if (!mounted) return;
      setState(() {
        _dados = dados;
        _carregando = false;
        _curtido = dados?.curtido ?? false;
        _favorito = dados?.favorito ?? false;
        _curtidas = dados?.curtidas ?? 0;
        _comentarios = dados?.comentarios ?? const [];
      });
      if (dados != null && dados.slides.isNotEmpty) {
        // So o provavel aquece: slide atual e proximo, imagem
        // no tamanho da tela e duracao medida sob demanda.
        _aquecerSlides(0);
        unawaited(_medirDuracoesAte(1));
        unawaited(_prepararSlide(0));
      }
    } catch (_) {
      if (mounted) setState(() => _carregando = false);
    }
  }

  void _aquecerSlides(int indice) {
    if (!mounted) return;
    for (final i in [indice, indice + 1]) {
      if (i < 0 || i >= _slides.length) continue;
      final url = _slides[i].imagemUrl;
      if (url != null) {
        precacheImage(
          ResizeImage(NetworkImage(url), width: 1280),
          context,
        ).catchError((_) {});
      }
    }
  }

  bool _medindoDuracoes = false;

  /// Mede so ate o slide provavel, atual mais proximo. Medir
  /// o audio de todos os slides na abertura disputava rede
  /// com o primeiro slide.
  Future<void> _medirDuracoesAte(int indice) async {
    if (_medindoDuracoes) return;
    _medindoDuracoes = true;
    final medidor = AudioPlayer();
    try {
      final alvo = indice.clamp(0, _slides.length - 1);
      while (_duracoes.length <= alvo) {
        final slide = _slides[_duracoes.length];
        var duracao = Duration.zero;
        final url = slide.audioUrl;
        if (url != null) {
          try {
            duracao =
                await medidor
                    .setUrl(url)
                    .timeout(const Duration(seconds: 10)) ??
                Duration.zero;
          } catch (erro, stack) {
            registrarErroEstudos(erro, stack, 'internas_normas');
          }
        }
        if (!mounted) return;
        setState(() => _duracoes = [..._duracoes, duracao]);
      }
    } finally {
      _medindoDuracoes = false;
      await medidor.dispose();
    }
  }

  Future<void> _prepararSlide(int i) async {
    final url = _slides[i].audioUrl;
    if (url == null) return;
    try {
      await _player.setUrl(url);
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'internas_normas');
    }
  }

  Future<void> _tocarSlide(int i, {required bool autoplay}) async {
    final url = _slides[i].audioUrl;
    if (url == null) {
      await _player.stop();
      if (autoplay && mounted) _aviso('Este slide ainda não tem narração');
      return;
    }
    try {
      setState(() => _preparando = true);
      await _player.setUrl(url);
      if (autoplay) await _player.play();
    } catch (_) {
      if (mounted) _aviso('Não foi possível reproduzir o áudio deste slide');
    } finally {
      if (mounted) setState(() => _preparando = false);
    }
  }

  void _irPara(int novo) {
    if (novo < 0 || novo >= _slides.length) {
      _player.pause();
      return;
    }
    final estavaTocando = _tocando;
    setState(() {
      _idx = novo;
      _posicao = Duration.zero;
    });
    _aquecerSlides(novo);
    unawaited(_medirDuracoesAte(novo + 1));
    unawaited(_tocarSlide(novo, autoplay: estavaTocando));
  }

  void _continuarProximo() {
    final proximo = _idx + 1;
    if (proximo >= _slides.length) {
      if (mounted) setState(() => _tocando = false);
      return;
    }
    setState(() {
      _idx = proximo;
      _posicao = Duration.zero;
    });
    _aquecerSlides(proximo);
    unawaited(_medirDuracoesAte(proximo + 1));
    unawaited(_tocarSlide(proximo, autoplay: true));
  }

  Future<void> _alternarPlay() async {
    if (_tocando) {
      await _player.pause();
      return;
    }
    if (_player.audioSource == null ||
        _player.processingState == ProcessingState.completed) {
      await _tocarSlide(_idx, autoplay: true);
    } else {
      await _player.play();
    }
  }

  void _aviso(String texto) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(texto)));
  }

  Future<void> _curtir() async {
    final usuarioId = _dados?.usuarioId;
    if (usuarioId == null) {
      _aviso('Entre para curtir');
      return;
    }
    final cliente = Supabase.instance.client;
    try {
      if (_curtido) {
        await cliente
            .from('apresentacao_likes')
            .delete()
            .eq('apresentacao_id', widget.apresentacaoId)
            .eq('user_id', usuarioId);
        setState(() {
          _curtido = false;
          _curtidas = _curtidas > 0 ? _curtidas - 1 : 0;
        });
      } else {
        await cliente.from('apresentacao_likes').insert({
          'apresentacao_id': widget.apresentacaoId,
          'user_id': usuarioId,
        });
        setState(() {
          _curtido = true;
          _curtidas++;
        });
      }
    } catch (_) {
      _aviso('Não foi possível curtir agora.');
    }
  }

  Future<void> _favoritar() async {
    final usuarioId = _dados?.usuarioId;
    if (usuarioId == null) {
      _aviso('Entre para favoritar');
      return;
    }
    final cliente = Supabase.instance.client;
    try {
      if (_favorito) {
        await cliente
            .from('apresentacao_favoritos')
            .delete()
            .eq('apresentacao_id', widget.apresentacaoId)
            .eq('user_id', usuarioId);
        setState(() => _favorito = false);
      } else {
        await cliente.from('apresentacao_favoritos').insert({
          'apresentacao_id': widget.apresentacaoId,
          'user_id': usuarioId,
        });
        setState(() => _favorito = true);
        _aviso('Adicionada aos favoritos');
      }
    } catch (_) {
      _aviso('Não foi possível favoritar agora.');
    }
  }

  Future<void> _compartilhar() async {
    final url = 'https://vacatio.com.br/apresentacao/${widget.apresentacaoId}';
    try {
      await SharePlus.instance.share(
        ShareParams(
          text: url,
          subject: _dados?.titulo ?? 'Apresentação narrada',
        ),
      );
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'internas_normas');
    }
  }

  Future<void> _enviarComentario() async {
    final texto = _campoComentario.text.trim();
    final usuarioId = _dados?.usuarioId;
    if (texto.isEmpty) return;
    if (usuarioId == null) {
      _aviso('Entre para comentar');
      return;
    }
    try {
      final linha = await Supabase.instance.client
          .from('apresentacao_comentarios')
          .insert({
            'apresentacao_id': widget.apresentacaoId,
            'user_id': usuarioId,
            'texto': texto,
          })
          .select('id, texto, created_at')
          .single();
      setState(() {
        _comentarios = [ComentarioApresentacao.deLinha(linha), ..._comentarios];
        _campoComentario.clear();
      });
    } catch (_) {
      _aviso('Não foi possível comentar');
    }
  }

  void _abrirComentarios() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: _card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (contextoFolha) => StatefulBuilder(
        builder: (contextoFolha, atualizar) => SizedBox(
          height: MediaQuery.sizeOf(contextoFolha).height * .7,
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              _margem,
              16,
              _margem,
              16 + MediaQuery.viewInsetsOf(contextoFolha).bottom,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Comentários',
                  style: TextStyle(
                    fontFamily: 'PlusJakartaSans',
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: _comentarios.isEmpty
                      ? const Text(
                          'Seja o primeiro a comentar.',
                          style: TextStyle(color: _muted, fontSize: 14),
                        )
                      : ListView.separated(
                          itemCount: _comentarios.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 12),
                          itemBuilder: (_, i) {
                            final comentario = _comentarios[i];
                            final data = DateTime.tryParse(comentario.criadoEm);
                            return Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                border: Border.all(color: _borda),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    comentario.texto,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 14,
                                    ),
                                  ),
                                  if (data != null) ...[
                                    const SizedBox(height: 4),
                                    Text(
                                      '${data.day.toString().padLeft(2, '0')}/${data.month.toString().padLeft(2, '0')}/${data.year}',
                                      style: const TextStyle(
                                        color: _muted,
                                        fontSize: 11,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            );
                          },
                        ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _campoComentario,
                        style: const TextStyle(color: Colors.white),
                        decoration: InputDecoration(
                          hintText: 'Escreva um comentário…',
                          hintStyle: const TextStyle(color: _muted),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      tooltip: 'Enviar comentário',
                      onPressed: () async {
                        await _enviarComentario();
                        atualizar(() {});
                      },
                      icon: const Icon(Icons.send, size: 18),
                      style: IconButton.styleFrom(
                        backgroundColor: _principal,
                        minimumSize: const Size(44, 44),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_carregando) {
      return const Scaffold(
        backgroundColor: Color(0xFF181819),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(color: Colors.white70),
              SizedBox(height: 12),
              Text(
                'Carregando slides…',
                style: TextStyle(color: Colors.white54, fontSize: 12),
              ),
            ],
          ),
        ),
      );
    }
    final dados = _dados;
    if (dados == null || _slides.isEmpty) {
      return Scaffold(
        backgroundColor: Color(0xFF181819),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Apresentação indisponível.',
                style: TextStyle(color: Colors.white70),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => Navigator.maybePop(context),
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white.withValues(alpha: .1),
                ),
                child: const Text('Voltar'),
              ),
            ],
          ),
        ),
      );
    }
    final slide = _slides[_idx];
    final duracaoSlide = _idx < _duracoes.length
        ? _duracoes[_idx]
        : Duration.zero;
    final total = _duracoes.fold(Duration.zero, (a, b) => a + b);
    final tudoMedido = _duracoes.length == _slides.length;
    final anterior = _duracoes.take(_idx).fold(Duration.zero, (a, b) => a + b);
    final pctSlide = duracaoSlide.inMilliseconds > 0
        ? (_posicao.inMilliseconds / duracaoSlide.inMilliseconds).clamp(
            0.0,
            1.0,
          )
        : 0.0;
    final restante = duracaoSlide > _posicao
        ? duracaoSlide - _posicao
        : Duration.zero;
    final pctTotal = total.inMilliseconds > 0
        ? ((anterior + _posicao).inMilliseconds / total.inMilliseconds).clamp(
            0.0,
            1.0,
          )
        : (_idx + 1) / _slides.length;
    return Scaffold(
      backgroundColor: Color(0xFF181819),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  BotaoVoltarEstudos(
                    onPressed: () => Navigator.maybePop(context),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          dados.titulo,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: 'PlusJakartaSans',
                            fontSize: 14,
                            fontWeight: FontWeight.w400,
                            color: Colors.white,
                          ),
                        ),
                        Text(
                          'Slide ${_idx + 1} de ${_slides.length}'
                          '${total > Duration.zero ? ' · ${tudoMedido ? '' : '~'}${formatarTempoApresentacao(total.inSeconds)} no total' : ''}',
                          style: const TextStyle(
                            fontSize: 11,
                            color: Colors.white60,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Girar tela',
                    onPressed: () => setState(() => _deitado = !_deitado),
                    icon: const Icon(Icons.rotate_right, color: Colors.white),
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.white.withValues(alpha: .1),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
              child: Column(
                children: [
                  LinearProgressIndicator(
                    value: pctSlide,
                    minHeight: 6,
                    backgroundColor: Colors.white.withValues(alpha: .15),
                    valueColor: const AlwaysStoppedAnimation(_principal),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Slide ${_idx + 1}',
                        style: const TextStyle(
                          fontSize: 10,
                          color: Colors.white54,
                        ),
                      ),
                      Text(
                        duracaoSlide > Duration.zero
                            ? '-${formatarTempoApresentacao(restante.inSeconds)}'
                            : 'sem narração',
                        style: const TextStyle(
                          fontSize: 10,
                          color: Colors.white54,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Expanded(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Transform.rotate(
                    angle: _deitado ? 1.5708 : 0,
                    child: Transform.scale(
                      scale: _deitado ? .72 : 1,
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 420),
                        child: slide.imagemUrl != null
                            ? ClipRRect(
                                key: ValueKey(_idx),
                                borderRadius: BorderRadius.circular(16),
                                child: Image.network(
                                  slide.imagemUrl!,
                                  cacheWidth: 1280,
                                  fit: BoxFit.contain,
                                  errorBuilder: (_, __, ___) =>
                                      const AspectRatio(
                                        aspectRatio: 16 / 9,
                                        child: ColoredBox(
                                          color: Color(0x1AFFFFFF),
                                        ),
                                      ),
                                ),
                              )
                            : const AspectRatio(
                                key: ValueKey('sem-imagem'),
                                aspectRatio: 16 / 9,
                                child: ColoredBox(color: Color(0x1AFFFFFF)),
                              ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  LinearProgressIndicator(
                    value: pctTotal,
                    minHeight: 4,
                    backgroundColor: Colors.white.withValues(alpha: .15),
                    valueColor: const AlwaysStoppedAnimation(_principal),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        formatarTempoApresentacao(
                          (anterior + _posicao).inSeconds,
                        ),
                        style: const TextStyle(
                          fontSize: 11,
                          color: Colors.white60,
                        ),
                      ),
                      Text(
                        duracaoSlide > Duration.zero
                            ? 'slide ${formatarTempoApresentacao(_posicao.inSeconds)} / ${formatarTempoApresentacao(duracaoSlide.inSeconds)}'
                            : 'sem narração',
                        style: const TextStyle(
                          fontSize: 11,
                          color: Colors.white60,
                        ),
                      ),
                      Text(
                        total > Duration.zero
                            ? formatarTempoApresentacao(total.inSeconds)
                            : '--:--',
                        style: const TextStyle(
                          fontSize: 11,
                          color: Colors.white60,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      IconButton(
                        tooltip: 'Slide anterior',
                        onPressed: _idx == 0 ? null : () => _irPara(_idx - 1),
                        icon: const Icon(
                          Icons.chevron_left,
                          color: Colors.white,
                        ),
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.white.withValues(alpha: .1),
                          minimumSize: const Size(44, 44),
                        ),
                      ),
                      const SizedBox(width: 16),
                      IconButton.filled(
                        key: const Key('apresentacao-play'),
                        tooltip: _tocando ? 'Pausar' : 'Reproduzir',
                        onPressed: _alternarPlay,
                        icon: _preparando
                            ? const SizedBox(
                                width: 28,
                                height: 28,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Icon(
                                _tocando ? Icons.pause : Icons.play_arrow,
                                size: 28,
                              ),
                        style: IconButton.styleFrom(
                          backgroundColor: _principal,
                          minimumSize: const Size(64, 64),
                        ),
                      ),
                      const SizedBox(width: 16),
                      IconButton(
                        tooltip: 'Próximo slide',
                        onPressed: _idx == _slides.length - 1
                            ? null
                            : () => _irPara(_idx + 1),
                        icon: const Icon(
                          Icons.chevron_right,
                          color: Colors.white,
                        ),
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.white.withValues(alpha: .1),
                          minimumSize: const Size(44, 44),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _acaoSocial(
                        icone: _curtido
                            ? Icons.favorite
                            : Icons.favorite_border,
                        rotulo: '$_curtidas',
                        ativo: _curtido,
                        onTap: _curtir,
                      ),
                      _acaoSocial(
                        icone: Icons.chat_bubble_outline,
                        rotulo: '${_comentarios.length}',
                        ativo: false,
                        onTap: _abrirComentarios,
                      ),
                      _acaoSocial(
                        icone: Icons.share_outlined,
                        rotulo: 'Enviar',
                        ativo: false,
                        onTap: _compartilhar,
                      ),
                      _acaoSocial(
                        icone: _favorito ? Icons.star : Icons.star_border,
                        rotulo: 'Salvar',
                        ativo: _favorito,
                        onTap: _favoritar,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _acaoSocial({
    required IconData icone,
    required String rotulo,
    required bool ativo,
    required VoidCallback onTap,
  }) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(12),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icone, size: 24, color: ativo ? _principal : Colors.white),
          const SizedBox(height: 4),
          Text(
            rotulo,
            style: const TextStyle(fontSize: 11, color: Colors.white),
          ),
        ],
      ),
    ),
  );
}

// ---------------------------------------------------------------------
// Outras normas, /normas/:slug
// ---------------------------------------------------------------------

class MetaNormasVacatio {
  const MetaNormasVacatio({
    required this.tipo,
    required this.titulo,
    required this.subtitulo,
    required this.descricao,
    required this.capa,
  });
  final String tipo;
  final String titulo;
  final String subtitulo;
  final String descricao;
  final String capa;
}

/// META do OutrasNormasLista real, mesmos slugs e textos.
const metasNormasVacatio = <String, MetaNormasVacatio>{
  'leis': MetaNormasVacatio(
    tipo: 'Lei',
    titulo: 'Leis Ordinárias',
    subtitulo: 'Publicadas no DOU',
    descricao:
        'Leis ordinárias federais publicadas no Diário Oficial da União.',
    capa: 'assets/images/normas/norma-cover-lei.webp',
  ),
  'leis-complementares': MetaNormasVacatio(
    tipo: 'Lei Complementar',
    titulo: 'Leis Complementares',
    subtitulo: 'Complementares à Constituição',
    descricao: 'Normas que complementam a Constituição Federal, exigindo maioria absoluta.',
    capa: 'assets/images/normas/norma-cover-lc.webp',
  ),
  'decretos': MetaNormasVacatio(
    tipo: 'Decreto',
    titulo: 'Decretos',
    subtitulo: 'Regulamentos do Executivo',
    descricao:
        'Decretos do Poder Executivo publicados no Diário Oficial da União.',
    capa: 'assets/images/normas/norma-cover-decreto.webp',
  ),
  'medidas-provisorias': MetaNormasVacatio(
    tipo: 'Medida Provisória',
    titulo: 'Medidas Provisórias',
    subtitulo: 'Editadas pelo Presidente',
    descricao: 'Atos com força de lei editados pelo Presidente da República, com vigência temporária.',
    capa: 'assets/images/normas/norma-cover-mp.webp',
  ),
};

class NormaVacatio {
  const NormaVacatio({
    required this.id,
    required this.tipoAto,
    required this.numeroAto,
    this.ementa,
    this.url,
    this.textoCompleto,
    this.explicacao,
    this.dataPublicacao,
    this.dataDou,
  });
  final String id;
  final String tipoAto;
  final String numeroAto;
  final String? ementa;
  final String? url;
  final String? textoCompleto;
  final String? explicacao;
  final String? dataPublicacao;
  final String? dataDou;

  factory NormaVacatio.deLinha(Map<String, dynamic> r) => NormaVacatio(
    id: _txt(r['id']),
    tipoAto: _txt(r['tipo_ato']),
    numeroAto: _txt(r['numero_ato']),
    ementa: _txt(r['ementa']).isEmpty ? null : _txt(r['ementa']),
    url: _txt(r['url']).isEmpty ? null : _txt(r['url']),
    textoCompleto: _txt(r['texto_completo']).isEmpty
        ? null
        : _txt(r['texto_completo']),
    explicacao: _txt(r['explicacao']).isEmpty ? null : _txt(r['explicacao']),
    dataPublicacao: _txt(r['data_publicacao']).isEmpty
        ? null
        : _txt(r['data_publicacao']),
    dataDou: _txt(r['data_dou']).isEmpty ? null : _txt(r['data_dou']),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'tipo_ato': tipoAto,
    'numero_ato': numeroAto,
    'ementa': ementa,
    'url': url,
    'texto_completo': textoCompleto,
    'explicacao': explicacao,
    'data_publicacao': dataPublicacao,
    'data_dou': dataDou,
  };

  NormaVacatio copiarCom({String? textoCompleto, String? explicacao}) =>
      NormaVacatio(
        id: id,
        tipoAto: tipoAto,
        numeroAto: numeroAto,
        ementa: ementa,
        url: url,
        textoCompleto: textoCompleto ?? this.textoCompleto,
        explicacao: explicacao ?? this.explicacao,
        dataPublicacao: dataPublicacao,
        dataDou: dataDou,
      );
}

/// cleanText do real.
String? limparTextoNorma(String? texto) {
  if (texto == null) return null;
  final limpo = texto
      .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
      .replaceAll(RegExp(r'</p>', caseSensitive: false), '\n')
      .replaceAll(RegExp(r'<[^>]+>'), '')
      .replaceAll('\u00A0', ' ')
      .replaceAll('\r', '')
      .trim();
  return limpo.isEmpty ? null : limpo;
}

String formatarDataNorma(String? iso) {
  if (iso == null || iso.isEmpty) return '';
  final partes = iso.substring(0, iso.length < 10 ? iso.length : 10).split('-');
  if (partes.length != 3) return iso;
  return '${partes[2]}/${partes[1]}/${partes[0]}';
}

/// Mesma consulta do real: resenha_diaria por tipo, data_dou desc,
/// limite 500.
Future<List<NormaVacatio>> carregarNormasSupabase(String tipo) async {
  if (supabaseAnonKeyVacatio.isEmpty) {
    throw StateError('Chave publica nao configurada nesta build.');
  }
  // Lista leve: texto completo e explicacao so descem ao abrir o
  // ato, no detalhe. Antes, 500 atos baixavam o inteiro teor para
  // uma lista que so mostra numero, ementa e data.
  final rows = await Supabase.instance.client
      .from('resenha_diaria')
      .select('id,tipo_ato,numero_ato,ementa,url,data_publicacao,data_dou')
      .eq('tipo_ato', tipo)
      .order('data_dou', ascending: false)
      .limit(500)
      .timeout(const Duration(seconds: 20));
  return (rows as List)
      .cast<Map<String, dynamic>>()
      .map(NormaVacatio.deLinha)
      .toList();
}

class TelaOutrasNormas extends StatefulWidget {
  const TelaOutrasNormas({super.key, required this.slug, this.carregar});

  /// Rota /normas/:slug do real.
  final String slug;

  /// Injetavel para teste. Sem ele, Supabase de verdade.
  final Future<List<NormaVacatio>> Function(String tipo)? carregar;

  @override
  State<TelaOutrasNormas> createState() => _TelaOutrasNormasState();
}

class _TelaOutrasNormasState extends State<TelaOutrasNormas> {
  List<NormaVacatio> _itens = const [];
  bool _carregando = true;
  bool _erro = false;
  String _busca = '';

  MetaNormasVacatio? get _meta => metasNormasVacatio[widget.slug];

  @override
  void initState() {
    super.initState();
    _abrir();
  }

  Future<void> _abrir() async {
    if (mounted) {
      setState(() {
        _carregando = _itens.isEmpty;
        _erro = false;
      });
    }
    final meta = _meta;
    if (meta == null) {
      setState(() => _carregando = false);
      return;
    }
    // Snapshot local primeiro, mesma chave outras-normas:<tipo>.
    final chave = 'outras-normas:${meta.tipo}';
    var tinhaCache = false;
    try {
      final prefs = await SharedPreferences.getInstance();
      final bruto = prefs.getString(chave);
      if (bruto != null && bruto.isNotEmpty) {
        final lista = (jsonDecode(bruto) as List)
            .cast<Map<String, dynamic>>()
            .map(NormaVacatio.deLinha)
            .toList();
        if (lista.isNotEmpty && mounted) {
          tinhaCache = true;
          setState(() {
            _itens = lista;
            _carregando = false;
          });
        }
      }
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'internas_normas');
    }
    try {
      final lista = await (widget.carregar ?? carregarNormasSupabase)(
        meta.tipo,
      ).comPrazoHonesto();
      if (!mounted) return;
      if (lista.isNotEmpty) {
        setState(() => _itens = lista);
        try {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString(
            chave,
            jsonEncode(lista.map((n) => n.toJson()).toList()),
          );
        } catch (erro, stack) {
          registrarErroEstudos(erro, stack, 'internas_normas');
        }
      }
      setState(() => _carregando = false);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _carregando = false;
        _erro = !tinhaCache;
      });
    }
  }

  List<NormaVacatio> get _filtrados {
    final q = _busca.trim().toLowerCase();
    if (q.isEmpty) return _itens;
    return _itens
        .where(
          (n) =>
              n.numeroAto.toLowerCase().contains(q) ||
              (n.ementa ?? '').toLowerCase().contains(q),
        )
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final meta = _meta;
    if (meta == null) {
      return Scaffold(
        backgroundColor: _fundo,
        appBar: AppBar(
          leadingWidth: Navigator.canPop(context)
              ? larguraLeadingBotaoVoltarEstudos
              : null,
          leading: Navigator.canPop(context)
              ? leadingBotaoVoltarEstudos(
                  onPressed: () => Navigator.maybePop(context),
                )
              : null,
          backgroundColor: _fundo,
          title: const Text('Não encontrado'),
        ),
        body: const Center(
          child: Text(
            'Categoria inválida.',
            style: TextStyle(color: _muted, fontSize: 14),
          ),
        ),
      );
    }
    final filtrados = _filtrados;
    return Scaffold(
      backgroundColor: _fundo,
      appBar: AppBar(
        backgroundColor: _fundo,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leadingWidth: larguraLeadingBotaoVoltarEstudos,
        leading: leadingBotaoVoltarEstudos(
          onPressed: () => Navigator.maybePop(context),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              meta.titulo,
              style: const TextStyle(
                fontFamily: 'PlusJakartaSans',
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
            Text(
              meta.subtitulo,
              style: const TextStyle(fontSize: 12, color: _muted),
            ),
          ],
        ),
      ),
      // Preguicoso por ato: ate 500 normas montavam de uma vez
      // numa Column. Agora cabecalho em caixa e atos em
      // SliverList, so o perto da tela existe.
      body: CustomScrollView(
        cacheExtent: 600,
        slivers: [
          SliverToBoxAdapter(
            child: Column(children: [
          SizedBox(
            height: MediaQuery.sizeOf(context).width >= 768 ? 224 : 176,
            child: Stack(
              children: [
                Positioned.fill(
                  child: Image.asset(
                    meta.capa,
                    cacheWidth: 1280,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) =>
                        const ColoredBox(color: _card),
                  ),
                ),
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.bottomCenter,
                        end: Alignment.topCenter,
                        colors: [
                          _fundo,
                          _fundo.withValues(alpha: .6),
                          _fundo.withValues(alpha: .1),
                        ],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 20,
                  right: 20,
                  bottom: 16,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Image.asset(
                        'assets/images/brasao-republica.webp',
                        width: 40,
                        height: 40,
                        cacheWidth: 120,
                        errorBuilder: (_, __, ___) =>
                            const SizedBox(width: 40, height: 40),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              meta.titulo,
                              style: const TextStyle(
                                fontFamily: 'PlusJakartaSans',
                                fontSize: 24,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                            Text(
                              meta.descricao,
                              style: const TextStyle(
                                fontSize: 12,
                                color: _muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(_margem, 16, _margem, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  key: const Key('normas-busca'),
                  style: const TextStyle(color: Colors.white, fontSize: 14),
                  decoration: InputDecoration(
                    hintText: 'Buscar em ${meta.titulo.toLowerCase()}...',
                    hintStyle: const TextStyle(color: _muted),
                    prefixIcon: const Icon(
                      Icons.search,
                      size: 16,
                      color: _muted,
                    ),
                    filled: true,
                    fillColor: const Color(0xFF2E3036),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(999),
                      borderSide: const BorderSide(color: _borda),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(999),
                      borderSide: const BorderSide(color: _borda),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(999),
                      borderSide: BorderSide(
                        color: _principal.withValues(alpha: .6),
                      ),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                  ),
                  onChanged: (v) => setState(() => _busca = v),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: _principal.withValues(alpha: .15),
                        border: Border.all(
                          color: _principal.withValues(alpha: .2),
                        ),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '${filtrados.length} ${filtrados.length == 1 ? 'ato' : 'atos'}',
                        style: const TextStyle(fontSize: 12, color: _principal),
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'Fonte: Diário Oficial da União',
                      style: TextStyle(fontSize: 11, color: _muted),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (_carregando)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 48),
              child: Center(
                child: CircularProgressIndicator(color: _principal),
              ),
            )
          else if (filtrados.isEmpty && !_erro)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 64),
              child: Column(
                children: [
                  Icon(Icons.info_outline, size: 32, color: _muted),
                  SizedBox(height: 12),
                  Text(
                    'Nenhum ato encontrado.',
                    style: TextStyle(color: _muted, fontSize: 14),
                  ),
                ],
              ),
            )
            ]),
          ),
          if (!_carregando && filtrados.isNotEmpty)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(_margem, 16, _margem, 48),
              sliver: SliverList.builder(
                itemCount: filtrados.length,
                itemBuilder: (context, indice) {
                  final norma = filtrados[indice];
                  return Column(children: [

                    InkWell(
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => TelaDetalheNorma(norma: norma),
                        ),
                      ),
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 100),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: _card,
                          border: Border.all(color: _borda),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Image.asset(
                              'assets/images/brasao-republica.webp',
                              width: 36,
                              height: 36,
                              cacheWidth: 108,
                              errorBuilder: (_, __, ___) =>
                                  const SizedBox(width: 36, height: 36),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Wrap(
                                    spacing: 8,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: _principal.withValues(
                                            alpha: .15,
                                          ),
                                          border: Border.all(
                                            color: _principal.withValues(
                                              alpha: .2,
                                            ),
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            999,
                                          ),
                                        ),
                                        child: Text(
                                          norma.tipoAto,
                                          style: const TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w400,
                                            color: _principal,
                                          ),
                                        ),
                                      ),
                                      if (norma.dataDou != null)
                                        Text(
                                          formatarDataNorma(norma.dataDou),
                                          style: const TextStyle(
                                            fontSize: 11,
                                            color: _muted,
                                          ),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    norma.numeroAto,
                                    style: const TextStyle(
                                      fontFamily: 'PlusJakartaSans',
                                      fontSize: 15,
                                      fontWeight: FontWeight.w400,
                                      color: Colors.white,
                                      height: 1.35,
                                    ),
                                  ),
                                  if (norma.ementa != null &&
                                      norma.ementa != norma.numeroAto) ...[
                                    const SizedBox(height: 4),
                                    Text(
                                      norma.ementa!,
                                      maxLines: 3,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        color: _muted,
                                        height: 1.45,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            const Icon(
                              Icons.chevron_right,
                              size: 20,
                              color: _muted,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                  ]);
                },
              ),
            ),
          if (_erro && !_carregando)
            SliverToBoxAdapter(
              child: ErroCarregamentoHonestoEstudos(
                mensagem:
                    'Não consegui ler as normas agora. Confira a conexão.',
                aoTentarDeNovo: _abrir,
              ),
            ),
        ],
      ),
    );
  }
}
/// Inteiro teor da norma, LeiOrdinariaDetail do real: abas Inteiro
/// Teor e Explicacao. popular-texto-resenha descartada por
/// Mason em 2026-12-19: texto so o ja gravado na linha, faltando
/// mostra ementa e link oficial.
class TelaDetalheNorma extends StatefulWidget {
  const TelaDetalheNorma({super.key, required this.norma});
  final NormaVacatio norma;
  @override
  State<TelaDetalheNorma> createState() => _TelaDetalheNormaState();
}

class _TelaDetalheNormaState extends State<TelaDetalheNorma> {
  late NormaVacatio _norma = widget.norma;
  bool _buscandoTexto = false;

  @override
  void initState() {
    super.initState();
    if (limparTextoNorma(_norma.textoCompleto) == null) {
      _buscarTextoGravado();
    }
  }

  Future<void> _buscarTextoGravado() async {
    if (supabaseAnonKeyVacatio.isEmpty) return;
    setState(() => _buscandoTexto = true);
    try {
      final cliente = Supabase.instance.client;
      // So o banco: a lista leve nao traz o texto, mas ele pode
      // ja existir gravado pela coleta da resenha.
      final linha = await cliente
          .from('resenha_diaria')
          .select('texto_completo,explicacao')
          .eq('id', _norma.id)
          .maybeSingle()
          .timeout(const Duration(seconds: 15));
      final dados = linha;
      if (dados != null && mounted) {
        setState(
          () => _norma = _norma.copiarCom(
            textoCompleto: _txt(dados['texto_completo']).isEmpty
                ? null
                : _txt(dados['texto_completo']),
            explicacao: _txt(dados['explicacao']).isEmpty
                ? null
                : _txt(dados['explicacao']),
          ),
        );
      }
    } catch (_) {
      // Silencioso igual ao real, a tela mostra o que ja tem.
    } finally {
      if (mounted) setState(() => _buscandoTexto = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final texto = limparTextoNorma(_norma.textoCompleto);
    final paragrafos = (texto ?? '')
        .split(RegExp(r'\n\s*\n'))
        .map((p) => p.trim())
        .where((p) => p.isNotEmpty)
        .toList();
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: _fundo,
        appBar: AppBar(
          backgroundColor: _fundo,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          leadingWidth: larguraLeadingBotaoVoltarEstudos,
          leading: leadingBotaoVoltarEstudos(
            onPressed: () => Navigator.maybePop(context),
          ),
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Titulo completo do ato em 2 linhas, sem
              // reticencias, padrao Radar 2026-12-24.
              Text(
                _norma.numeroAto,
                maxLines: 2,
                softWrap: true,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              Text(
                '${_norma.tipoAto} · ${formatarDataNorma(_norma.dataPublicacao ?? _norma.dataDou)}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, color: _muted),
              ),
            ],
          ),
          actions: [
            if ((_norma.url ?? '').isNotEmpty)
              IconButton(
                icon: const Icon(Icons.open_in_new, size: 20, color: _muted),
                tooltip: 'Acessar no Portal do Planalto',
                onPressed: () => launchUrl(
                  Uri.parse(_norma.url!),
                  mode: LaunchMode.externalApplication,
                ),
              ),
          ],
          bottom: const TabBar(
            labelColor: Colors.white,
            unselectedLabelColor: _muted,
            indicatorColor: _principal,
            tabs: [
              Tab(text: 'Inteiro Teor'),
              Tab(text: 'Explicação'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            ListView(
              padding: const EdgeInsets.fromLTRB(_margem, 16, _margem, 96),
              children: [
                if ((_norma.ementa ?? '').isNotEmpty) ...[
                  Text(
                    _norma.ementa!,
                    style: const TextStyle(
                      fontSize: 14,
                      height: 1.6,
                      fontStyle: FontStyle.italic,
                      color: _muted,
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                if (_buscandoTexto)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 32),
                    child: Center(
                      child: CircularProgressIndicator(color: _principal),
                    ),
                  )
                else if (paragrafos.isEmpty)
                  const Text(
                    'Texto completo ainda não disponível para este ato.',
                    style: TextStyle(color: _muted, fontSize: 14),
                  )
                else
                  for (final paragrafo in paragrafos) ...[
                    SelectableText(
                      paragrafo,
                      style: TextStyle(
                        fontSize: 15,
                        height: 1.65,
                        color: Colors.white.withValues(alpha: .92),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
              ],
            ),
            ListView(
              padding: const EdgeInsets.fromLTRB(_margem, 16, _margem, 96),
              children: [
                SelectableText(
                  limparTextoNorma(_norma.explicacao) ??
                      'Sem análise de impacto para este ato ainda.',
                  style: TextStyle(
                    fontSize: 15,
                    height: 1.65,
                    color: Colors.white.withValues(alpha: .92),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
