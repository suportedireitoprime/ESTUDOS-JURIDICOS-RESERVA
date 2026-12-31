// Transcricao sincronizada das audioaulas, refeita por
// ordem de Mason em 2026-12-23 como texto mesmo: paragrafos
// organizados por capitulos e ideias, grifo na cor da
// funcao acompanhando a fala pelos tempos reais, tocar na
// frase pula o audio e a rolagem acompanha sem salto.
import 'dart:async';

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/gestures.dart' show TapGestureRecognizer;
import 'package:just_audio/just_audio.dart';
import 'package:material_ui/material_ui.dart';

import 'transcricao_modelos.dart';
export 'transcricao_modelos.dart';
import 'tema_estudos.dart'
    show leadingBotaoVoltarEstudos, larguraLeadingBotaoVoltarEstudos, alturaCabecalhoFixoEstudos, corSuperficieLista;

const _fundo = Color(0xFF181819);
const _muted = Color(0xFF9E9E9E);

/// Transcricao como texto mesmo, ordem de Mason em
/// 2026-12-23: texto corrido em paragrafos bem organizados
/// por capitulos e ideias, pontuacao e respiro de leitura,
/// grifo na cor da funcao acompanhando a fala pelos tempos
/// reais do banco, frase passada legivel, futura suave,
/// tocar na frase pula o audio para ela e a rolagem
/// acompanha sem salto brusco. Sem lista solta de frases e
/// sem palco de cenas.
class TranscricaoSincronizadaEstudos extends StatefulWidget {
  const TranscricaoSincronizadaEstudos({
    super.key,
    required this.frases,
    required this.segundos,
    this.tabelas = const {},
    this.corDestaque = const Color(0xFFE61942),
    this.aoTocarFrase,
  });

  final List<FraseTranscricaoEstudos> frases;
  final ValueListenable<double> segundos;
  final Map<int, TabelaTranscricaoEstudos> tabelas;
  final Color corDestaque;
  final void Function(FraseTranscricaoEstudos frase)? aoTocarFrase;

  @override
  State<TranscricaoSincronizadaEstudos> createState() =>
      _TranscricaoSincronizadaEstudosState();
}

class _TranscricaoSincronizadaEstudosState
    extends State<TranscricaoSincronizadaEstudos> {
  final _reconhecedores = <int, TapGestureRecognizer>{};
  // Preguicoso, regra 432: campo novo em tela aberta nao
  // nasce no hot reload.
  Map<int, GlobalKey>? _chavesParagrafoCache;
  Map<int, GlobalKey> get _chavesParagrafo =>
      _chavesParagrafoCache ??= <int, GlobalKey>{};
  final _rolagem = ScrollController();
  var _ultimaFrase = -2;
  var _ultimaPalavra = -2;
  var _ultimoParagrafoRolado = -2;
  DateTime? _rolagemManualAte;

  List<FraseTranscricaoEstudos>? _frasesMemo;
  List<(int, List<int>)>? _paragrafosMemo;

  /// Paragrafos na ordem da fala, agrupando as frases pelo
  /// numero do paragrafo gravado no banco. Memoizado pela
  /// identidade da lista: cada palavra falada remontava o
  /// agrupamento inteiro da transcricao.
  List<(int, List<int>)> get _paragrafos {
    if (identical(_frasesMemo, widget.frases) && _paragrafosMemo != null) {
      return _paragrafosMemo!;
    }
    _frasesMemo = widget.frases;
    final grupos = <(int, List<int>)>[];
    for (var i = 0; i < widget.frases.length; i++) {
      final p = widget.frases[i].paragrafo;
      if (grupos.isEmpty || grupos.last.$1 != p) {
        grupos.add((p, [i]));
      } else {
        grupos.last.$2.add(i);
      }
    }
    return _paragrafosMemo = grupos;
  }

  @override
  void initState() {
    super.initState();
    widget.segundos.addListener(_aoMover);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final atual =
          fraseAtualTranscricao(widget.frases, widget.segundos.value);
      if (atual > 0) _rolarParaParagrafo(widget.frases[atual].paragrafo);
    });
  }

  @override
  void didUpdateWidget(TranscricaoSincronizadaEstudos old) {
    super.didUpdateWidget(old);
    if (old.segundos != widget.segundos) {
      old.segundos.removeListener(_aoMover);
      widget.segundos.addListener(_aoMover);
    }
  }

  @override
  void dispose() {
    _rolagem.dispose();
    widget.segundos.removeListener(_aoMover);
    for (final r in _reconhecedores.values) {
      r.dispose();
    }
    super.dispose();
  }

  final _palavrasCache = Expando<int>('palavrasFrase');

  int _palavrasDaFrase(FraseTranscricaoEstudos frase) =>
      _palavrasCache[frase] ??= frase.texto.split(' ').length;

  void _aoMover() {
    if (!mounted) return;
    final segundos = widget.segundos.value;
    final atual = fraseAtualTranscricao(widget.frases, segundos);
    var palavra = -1;
    if (atual >= 0) {
      final frase = widget.frases[atual];
      if (frase.fim > frase.inicio) {
        final fracao =
            ((segundos - frase.inicio) / (frase.fim - frase.inicio))
                .clamp(0.0, 0.999);
        palavra = (fracao * _palavrasDaFrase(frase)).floor();
      }
    }
    if (atual == _ultimaFrase && palavra == _ultimaPalavra) return;
    final mudouParagrafo = atual >= 0 &&
        (_ultimaFrase < 0 ||
            widget.frases[atual].paragrafo !=
                widget.frases[_ultimaFrase].paragrafo);
    _ultimaFrase = atual;
    _ultimaPalavra = palavra;
    setState(() {});
    if (mudouParagrafo) {
      _rolarParaParagrafo(widget.frases[atual].paragrafo);
    }
  }

  void _rolarParaParagrafo(int paragrafo) {
    if (paragrafo == _ultimoParagrafoRolado) return;
    final manual = _rolagemManualAte;
    if (manual != null && DateTime.now().isBefore(manual)) return;
    _ultimoParagrafoRolado = paragrafo;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      var contexto = _chavesParagrafo[paragrafo]?.currentContext;
      if (contexto == null && _rolagem.hasClients) {
        // Paragrafo longe ainda nao existe na lista preguicosa,
        // como ao retomar no meio da aula: salta pela fracao do
        // texto ja falado e confere de novo no quadro seguinte.
        final paragrafos = _paragrafos;
        final posicao = paragrafos.indexWhere((p) => p.$1 == paragrafo);
        if (posicao > 0 && paragrafos.length > 1) {
          final destino = _rolagem.position.maxScrollExtent *
              posicao /
              (paragrafos.length - 1);
          _rolagem.jumpTo(
              destino.clamp(0.0, _rolagem.position.maxScrollExtent));
          WidgetsBinding.instance.addPostFrameCallback((_) {
            final perto = _chavesParagrafo[paragrafo]?.currentContext;
            if (!mounted || perto == null) return;
            Scrollable.ensureVisible(
              perto,
              alignment: .28,
              duration: const Duration(milliseconds: 350),
              curve: Curves.easeOutCubic,
            );
          });
          return;
        }
      }
      if (contexto == null) return;
      Scrollable.ensureVisible(
        contexto,
        alignment: .28,
        duration: const Duration(milliseconds: 650),
        curve: Curves.easeOutCubic,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final segundos = widget.segundos.value;
    final atual = fraseAtualTranscricao(widget.frases, segundos);
    final paragrafos = _paragrafos;
    return NotificationListener<ScrollStartNotification>(
      onNotification: (n) {
        // Rolagem da pessoa manda: o acompanhamento espera
        // um pouco antes de puxar o texto de volta.
        if (n.dragDetails != null) {
          _rolagemManualAte =
              DateTime.now().add(const Duration(seconds: 4));
          _ultimoParagrafoRolado = -2;
        }
        return false;
      },
      // Preguicoso por paragrafo: antes a Column montava a
      // transcricao inteira e cada palavra falada remontava
      // todas as frases. Agora so paragrafo perto da tela
      // existe, e o grifo por palavra so quebra a frase atual.
      child: ListView.builder(
        controller: _rolagem,
        cacheExtent: 1200,
        key: const Key('transcricao-sincronizada'),
        padding: const EdgeInsets.fromLTRB(22, 24, 22, 36),
        itemCount: paragrafos.length,
        itemBuilder: (context, g) {
          final paragrafo = paragrafos[g];
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: Column(
                key: g == 0
                    ? const Key('transcricao-texto-corrido')
                    : null,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (g > 0) const SizedBox(height: 18),
                  KeyedSubtree(
                    key: _chavesParagrafo.putIfAbsent(
                      paragrafo.$1,
                      GlobalKey.new,
                    ),
                    child: _paragrafo(
                      paragrafo.$1,
                      paragrafo.$2,
                      atual,
                      segundos,
                    ),
                  ),
                  if (widget.tabelas.containsKey(paragrafo.$1)) ...[
                    const SizedBox(height: 18),
                    _tabela(widget.tabelas[paragrafo.$1]!),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _paragrafo(
    int numero,
    List<int> indices,
    int atual,
    double segundos,
  ) {
    final primeira = widget.frases[indices.first];
    // Titulo de capitulo: cabecalho proprio, com fio na cor
    // da funcao, e o resto do paragrafo como texto abaixo.
    if (primeira.formato == FormatoFraseTranscricao.titulo) {
      final resto = indices.skip(1).toList();
      return Column(
        key: Key('transcricao-capitulo-$numero'),
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 10),
          Container(
            width: 44,
            height: 5,
            decoration: BoxDecoration(
              color: widget.corDestaque,
              borderRadius: BorderRadius.circular(99),
            ),
          ),
          const SizedBox(height: 12),
          RichText(
            text: _spanFrase(
              indices.first,
              atual,
              segundos,
              tamanho: 24,
              pesoBase: FontWeight.w400,
            ),
          ),
          if (resto.isNotEmpty) ...[
            const SizedBox(height: 12),
            _textoCorrido(resto, atual, segundos),
          ],
        ],
      );
    }
    if (primeira.formato == FormatoFraseTranscricao.citacao) {
      return Container(
        key: Key('transcricao-paragrafo-$numero'),
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
        decoration: BoxDecoration(
          color: corSuperficieLista,
          borderRadius: BorderRadius.circular(16),
          border: Border(
            left: BorderSide(color: widget.corDestaque, width: 5),
          ),
        ),
        child: _textoCorrido(indices, atual, segundos, italico: true),
      );
    }
    if (primeira.formato == FormatoFraseTranscricao.topico) {
      return Column(
        key: Key('transcricao-paragrafo-$numero'),
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final i in indices)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 10, right: 12),
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: widget.corDestaque,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                  Expanded(child: _textoCorrido([i], atual, segundos)),
                ],
              ),
            ),
        ],
      );
    }
    return KeyedSubtree(
      key: Key('transcricao-paragrafo-$numero'),
      child: _textoCorrido(
        indices,
        atual,
        segundos,
        destaque:
            primeira.formato == FormatoFraseTranscricao.destaque,
      ),
    );
  }

  /// Frases do paragrafo emendadas como texto de verdade,
  /// com espaco entre elas e a pontuacao original.
  Widget _textoCorrido(
    List<int> indices,
    int atual,
    double segundos, {
    bool italico = false,
    bool destaque = false,
  }) {
    return RichText(
      text: TextSpan(
        children: [
          for (var k = 0; k < indices.length; k++) ...[
            if (k > 0) const TextSpan(text: ' '),
            _spanFrase(
              indices[k],
              atual,
              segundos,
              tamanho: destaque ? 20 : 17.5,
              italico: italico,
              pesoBase: destaque ? FontWeight.w400 : FontWeight.w400,
            ),
          ],
        ],
      ),
    );
  }

  Widget _tabela(TabelaTranscricaoEstudos tabela) {
    Widget celula(String texto, {bool cabecalho = false}) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Text(
        texto,
        textAlign: TextAlign.center,
        style: TextStyle(
          color: cabecalho ? Colors.white : const Color(0xFFE8EAF0),
          fontSize: 14.5,
          height: 1.35,
          fontWeight: cabecalho ? FontWeight.w600 : FontWeight.w400,
        ),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          tabela.titulo,
          style: TextStyle(
            color: widget.corDestaque,
            fontSize: 14,
            fontWeight: FontWeight.w600,
            letterSpacing: 1.1,
          ),
        ),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: Table(
            border: TableBorder.all(color: Colors.white12),
            children: [
              TableRow(
                decoration: BoxDecoration(color: widget.corDestaque),
                children: [
                  for (final c in tabela.cabecalho)
                    celula(c, cabecalho: true),
                ],
              ),
              for (var l = 0; l < tabela.linhas.length; l++)
                TableRow(
                  decoration: BoxDecoration(
                    color: l.isEven
                        ? corSuperficieLista
                        : const Color(0xFF23242A),
                  ),
                  children: [for (final c in tabela.linhas[l]) celula(c)],
                ),
            ],
          ),
        ),
      ],
    );
  }

  TextSpan _spanFrase(
    int indice,
    int atual,
    double segundos, {
    required double tamanho,
    bool italico = false,
    FontWeight pesoBase = FontWeight.w400,
  }) {
    final frase = widget.frases[indice];
    final ehAtual = indice == atual;
    final jaFalada = atual >= 0 && indice < atual;
    final palavras =
        ehAtual ? frase.texto.trim().split(RegExp(r'\s+')) : const <String>[];
    var palavraAtual = -1;
    if (ehAtual && frase.fim > frase.inicio) {
      final fracao =
          ((segundos - frase.inicio) / (frase.fim - frase.inicio))
              .clamp(0.0, 0.999);
      palavraAtual = (fracao * palavras.length).floor();
    }
    final reconhecedor = _reconhecedores.putIfAbsent(
      indice,
      TapGestureRecognizer.new,
    )..onTap = () => widget.aoTocarFrase?.call(frase);
    if (!ehAtual) {
      // Frase passada ou futura e um span so, sem quebrar em
      // palavra por palavra a cada quadro da fala.
      return TextSpan(
        recognizer: reconhecedor,
        text: frase.texto.trim(),
        style: TextStyle(
          color: jaFalada
              ? const Color(0xFFE4E4E7)
              : Colors.white.withValues(alpha: .45),
          fontSize: tamanho,
          height: 1.65,
          fontStyle: italico ? FontStyle.italic : FontStyle.normal,
          fontWeight: pesoBase,
        ),
      );
    }
    return TextSpan(
      recognizer: reconhecedor,
      children: [
        for (var p = 0; p < palavras.length; p++) ...[
          TextSpan(
            recognizer: reconhecedor,
            text: palavras[p],
            style: TextStyle(
              // Grifo conforme a fala: a frase do instante
              // grifada na cor da funcao, palavra ja falada
              // mais forte, passada legivel, futura suave.
              color: ehAtual
                  ? Colors.white
                  : jaFalada
                  ? const Color(0xFFE4E4E7)
                  : Colors.white.withValues(alpha: .45),
              fontSize: tamanho,
              height: 1.65,
              fontStyle: italico ? FontStyle.italic : FontStyle.normal,
              fontWeight: ehAtual ? FontWeight.w400 : pesoBase,
              backgroundColor: ehAtual
                  ? widget.corDestaque.withValues(
                      alpha: p <= palavraAtual ? .62 : .30,
                    )
                  : null,
            ),
          ),
          if (p < palavras.length - 1)
            TextSpan(
              recognizer: reconhecedor,
              text: ' ',
              style: TextStyle(
                fontSize: tamanho,
                height: 1.65,
                backgroundColor: ehAtual
                    ? widget.corDestaque.withValues(
                        alpha: p < palavraAtual ? .62 : .30,
                      )
                    : null,
              ),
            ),
        ],
      ],
    );
  }
}

/// Tela da audioaula com player e transcricao paragrafo a
/// paragrafo. Sem URL de audio ainda, mostra a previa do
/// destaque andando pelo texto, sem fingir que o audio tocou.
class TelaAudioaulaTranscricaoEstudos extends StatefulWidget {
  const TelaAudioaulaTranscricaoEstudos({
    super.key,
    required this.titulo,
    required this.subtitulo,
    required this.frases,
    required this.duracaoSegundos,
    this.tabelas = const {},
    this.audioUrl = '',
    this.corDestaque = const Color(0xFFE61942),
  });

  final String titulo;
  final String subtitulo;
  final List<FraseTranscricaoEstudos> frases;
  final double duracaoSegundos;
  final Map<int, TabelaTranscricaoEstudos> tabelas;
  final String audioUrl;
  final Color corDestaque;

  @override
  State<TelaAudioaulaTranscricaoEstudos> createState() =>
      _TelaAudioaulaTranscricaoEstudosState();
}

class _TelaAudioaulaTranscricaoEstudosState
    extends State<TelaAudioaulaTranscricaoEstudos> {
  final _posicao = ValueNotifier<double>(0);
  AudioPlayer? _player;
  StreamSubscription<Duration>? _assinatura;
  Timer? _previa;
  var _tocando = false;
  var _velocidade = 1.0;

  bool get _temAudio => widget.audioUrl.isNotEmpty;

  @override
  void initState() {
    super.initState();
    if (_temAudio) {
      _player = AudioPlayer();
      _assinatura = _player!.positionStream.listen((d) {
        _posicao.value = d.inMilliseconds / 1000;
      });
      _player!.setUrl(widget.audioUrl).catchError((_) => null);
    }
  }

  @override
  void dispose() {
    _previa?.cancel();
    _assinatura?.cancel();
    _player?.dispose();
    _posicao.dispose();
    super.dispose();
  }

  Future<void> _alternar() async {
    if (_temAudio) {
      if (_tocando) {
        await _player!.pause();
      } else {
        await _player!.play();
      }
      if (mounted) setState(() => _tocando = !_tocando);
      return;
    }
    if (_tocando) {
      _previa?.cancel();
      setState(() => _tocando = false);
      return;
    }
    setState(() => _tocando = true);
    _previa = Timer.periodic(const Duration(milliseconds: 100), (_) {
      final proximo = _posicao.value + 0.1 * _velocidade;
      if (proximo >= widget.duracaoSegundos) {
        _posicao.value = widget.duracaoSegundos;
        _previa?.cancel();
        if (mounted) setState(() => _tocando = false);
      } else {
        _posicao.value = proximo;
      }
    });
  }

  void _pularPara(double segundos) {
    _posicao.value = segundos.clamp(0, widget.duracaoSegundos);
    if (_temAudio) {
      _player!.seek(Duration(milliseconds: (segundos * 1000).round()));
    }
  }

  String _tempo(double segundos) {
    final s = segundos.floor();
    return '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _fundo,
      appBar: AppBar(
        backgroundColor: _fundo,
        elevation: 0,
        toolbarHeight: alturaCabecalhoFixoEstudos,
        leadingWidth: larguraLeadingBotaoVoltarEstudos,
        leading: leadingBotaoVoltarEstudos(onPressed: () => Navigator.of(context).maybePop()),
        title: Text(
          widget.titulo,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 19,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                widget.subtitulo,
                style: const TextStyle(color: _muted, fontSize: 13),
              ),
            ),
          ),
          Expanded(
            child: TranscricaoSincronizadaEstudos(
              frases: widget.frases,
              segundos: _posicao,
              tabelas: widget.tabelas,
              corDestaque: widget.corDestaque,
              aoTocarFrase: (frase) => _pularPara(frase.inicio),
            ),
          ),
          _barraPlayer(),
        ],
      ),
    );
  }

  Widget _barraPlayer() {
    return Container(
      color: corSuperficieLista,
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 18),
      child: ValueListenableBuilder<double>(
        valueListenable: _posicao,
        builder: (context, posicao, _) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Text(
                  _tempo(posicao),
                  style: const TextStyle(color: _muted, fontSize: 12),
                ),
                Expanded(
                  child: Slider(
                    value: posicao.clamp(0, widget.duracaoSegundos),
                    max: widget.duracaoSegundos,
                    activeColor: widget.corDestaque,
                    inactiveColor: Colors.white24,
                    onChanged: _pularPara,
                  ),
                ),
                Text(
                  _tempo(widget.duracaoSegundos),
                  style: const TextStyle(color: _muted, fontSize: 12),
                ),
              ],
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  tooltip: 'Voltar 10 segundos',
                  icon: const Icon(Icons.replay_10, color: Colors.white),
                  onPressed: () => _pularPara(_posicao.value - 10),
                ),
                FilledButton(
                  key: const Key('audioaula-transcricao-play'),
                  style: FilledButton.styleFrom(
                    backgroundColor: widget.corDestaque,
                    shape: const CircleBorder(),
                    padding: const EdgeInsets.all(16),
                  ),
                  onPressed: _alternar,
                  child: Icon(
                    _tocando ? Icons.pause_rounded : Icons.play_arrow_rounded,
                    color: Colors.white,
                    size: 28,
                  ),
                ),
                IconButton(
                  tooltip: 'Avançar 10 segundos',
                  icon: const Icon(Icons.forward_10, color: Colors.white),
                  onPressed: () => _pularPara(_posicao.value + 10),
                ),
                TextButton(
                  onPressed: () {
                    setState(() {
                      _velocidade = switch (_velocidade) {
                        1.0 => 1.25,
                        1.25 => 1.5,
                        1.5 => 2.0,
                        _ => 1.0,
                      };
                    });
                    _player?.setSpeed(_velocidade);
                  },
                  child: Text(
                    '${_velocidade}x',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ),
              ],
            ),
            if (!_temAudio)
              const Text(
                'Prévia do destaque no texto. O áudio entra aqui '
                'assim que subir para o servidor.',
                style: TextStyle(color: _muted, fontSize: 11.5),
              ),
          ],
        ),
      ),
    );
  }
}
