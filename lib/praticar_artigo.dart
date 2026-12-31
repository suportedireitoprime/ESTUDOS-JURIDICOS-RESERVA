// Praticar do artigo, regra 672, ordem de Wesley em 2026-12-29:
// abrir um artigo e clicar em Questoes, Flashcards ou Licoes abre
// direto ali, layout proprio so daquele artigo, sem redirecionar
// para a funcao geral. Contagem real do banco, artigo com letra
// tipo 3-C exato, voltar fecha para o artigo onde a pessoa estava.
import 'registro_erros.dart';

import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'artigo_praticar_cp.dart' show TelaLicaoCpPlayer;
import 'licoes_lei_seca_exercicios.dart' show licaoLeiSecaInterativa;
import 'modelos_lei.dart';
import 'questoes_flashcards_prime.dart';
import 'tema_estudos.dart';
import 'velocidade_percebida_estudos.dart' show EsqueletoListaEstudos;

enum ModoPraticarArtigo { questoes, flashcards, licoes }

// Titulo da tela e titulo do resumo no mesmo estilo, regra 603:
// negrito so em titulo ou destaque pontual.
const _estiloTituloPraticarArtigo = TextStyle(
  color: Colors.white,
  fontSize: 20,
  fontWeight: FontWeight.w800,
);

class TelaPraticarArtigo extends StatefulWidget {
  const TelaPraticarArtigo({
    super.key,
    required this.lei,
    required this.artigo,
    required this.modo,
    this.gateway,
  });
  final Lei lei;
  final Artigo artigo;
  final ModoPraticarArtigo modo;
  final QuestoesFlashcardsGateway? gateway;

  @override
  State<TelaPraticarArtigo> createState() => _TelaPraticarArtigoState();
}

class _TelaPraticarArtigoState extends State<TelaPraticarArtigo> {
  // Ja visto abre na hora: sessao do mesmo artigo guardada por
  // 10 minutos, revalidando depois do prazo. Sem isto, voltar
  // e tocar de novo baixava questoes e cards do artigo outra vez.
  static final _cacheSessao = <String, (DateTime, List<Object>)>{};
  static const _validadeCache = Duration(minutes: 10);
  late final QuestoesFlashcardsGateway _gateway =
      widget.gateway ?? SupabaseQuestoesFlashcardsGateway();
  bool _carregando = true;
  String? _erro;
  List<QuestaoPrime> _questoes = const [];
  List<FlashcardPrime> _cards = const [];
  int _idx = 0;
  int _acertos = 0;
  String? _escolhida;
  bool _virado = false;
  final Stopwatch _relogio = Stopwatch();

  String get _rotulo => rotuloArtigoVacatio(widget.artigo.numero);
  String get _slug =>
      widget.lei.id.isNotEmpty ? widget.lei.id : widget.lei.sigla.toLowerCase();
  int get _numeroBase =>
      int.tryParse(
        RegExp(r'\d+').firstMatch(widget.artigo.numero)?.group(0) ?? '',
      ) ??
      0;
  String get _titulo => switch (widget.modo) {
    ModoPraticarArtigo.questoes => 'Questões do artigo',
    ModoPraticarArtigo.flashcards => 'Flashcards do artigo',
    ModoPraticarArtigo.licoes => 'Lição do artigo',
  };
  int get _total => switch (widget.modo) {
    ModoPraticarArtigo.questoes => _questoes.length,
    ModoPraticarArtigo.flashcards => _cards.length,
    ModoPraticarArtigo.licoes => 1,
  };
  bool get _fim => !_carregando && _erro == null && _idx >= _total;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  Future<void> _carregar() async {
    setState(() {
      _carregando = true;
      _erro = null;
      _idx = 0;
      _acertos = 0;
      _escolhida = null;
      _virado = false;
    });
    final chaveCache =
        '${widget.modo.name}:$_slug:${widget.artigo.numero}';
    final emCache = _cacheSessao[chaveCache];
    if (emCache != null &&
        DateTime.now().difference(emCache.$1) < _validadeCache) {
      if (widget.modo == ModoPraticarArtigo.questoes) {
        _questoes = emCache.$2.cast<QuestaoPrime>();
      } else if (widget.modo == ModoPraticarArtigo.flashcards) {
        _cards = emCache.$2.cast<FlashcardPrime>();
      }
      _relogio
        ..reset()
        ..start();
      if (mounted) setState(() => _carregando = false);
      return;
    }
    try {
      // Prazo total de 25s: esqueleto nunca eterno, estourar
      // cai no erro honesto com tentar de novo, regra 685.
      if (widget.modo == ModoPraticarArtigo.questoes) {
        _questoes = await _gateway.questoes(
          FiltroQuestoesPrime(
            leiSlug: _slug,
            artigoNumero: _numeroBase,
            artigoRotulo: widget.artigo.numero,
            leiNome: widget.lei.nome,
            quantidadeTodas: true,
          ),
        ).timeout(const Duration(seconds: 25));
      } else if (widget.modo == ModoPraticarArtigo.flashcards) {
        _cards = await _gateway.flashcards(
          FiltroFlashcardsPrime(
            leiSlug: _slug,
            artigoNumero: _numeroBase,
            artigoRotulo: widget.artigo.numero,
            leiNome: widget.lei.nome,
            quantidade: 100000,
          ),
        ).timeout(const Duration(seconds: 25));
      }
      _cacheSessao[chaveCache] = (
        DateTime.now(),
        widget.modo == ModoPraticarArtigo.questoes
            ? List<Object>.of(_questoes)
            : List<Object>.of(_cards),
      );
      _relogio
        ..reset()
        ..start();
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'praticar_artigo');
      _erro = 'Não consegui carregar agora. Toque em tentar de novo.';
    }
    if (mounted) setState(() => _carregando = false);
  }

  void _responderQuestao(String letra) {
    if (_escolhida != null) return;
    final q = _questoes[_idx];
    final acertou = letra == q.gabarito;
    setState(() {
      _escolhida = letra;
      if (acertou) _acertos++;
    });
    unawaited(
      _gateway.registrarQuestao(
        q,
        letra,
        acertou,
        _relogio.elapsedMilliseconds,
      ),
    );
  }

  void _proximaQuestao() {
    setState(() {
      _idx++;
      _escolhida = null;
    });
    _relogio
      ..reset()
      ..start();
  }

  void _avaliarCard(bool acertou) {
    final c = _cards[_idx];
    if (acertou) _acertos++;
    unawaited(
      _gateway.registrarFlashcard(c, acertou ? 'compreendido' : 'revisar'),
    );
    setState(() {
      _idx++;
      _virado = false;
    });
  }

  Widget _cabecalho() => Padding(
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
    child: Row(
      children: [
        // Voltar padrao do aplicativo, mesmo circulo e alvo
        // de toque das outras telas, regra do cabecalho.
        BotaoVoltarEstudos(
          tooltip: 'Voltar ao artigo',
          onPressed: () => Navigator.maybePop(context),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _titulo,
                style: _estiloTituloPraticarArtigo,
              ),
              Text(
                '$_rotulo · ${widget.lei.nome}',
                style: const TextStyle(color: corMutedTexto, fontSize: 13),
              ),
            ],
          ),
        ),
        if (!_carregando && _total > 0 && !_fim)
          Text(
            '${_idx + 1} de $_total',
            style: const TextStyle(color: corMutedTexto, fontSize: 13),
          ),
      ],
    ),
  );

  Widget _progresso() => Padding(
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
    child: LinearProgressIndicator(
      value: _total == 0 ? 0 : (_idx.clamp(0, _total)) / _total,
      minHeight: 6,
      borderRadius: BorderRadius.circular(999),
      backgroundColor: corSuperficieLista,
      color: corPrincipal,
    ),
  );

  Widget _vazio(String texto) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.inbox_outlined, color: corMutedTexto, size: 44),
          const SizedBox(height: 12),
          Text(
            texto,
            textAlign: TextAlign.center,
            style: const TextStyle(color: corMutedTexto, fontSize: 15),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () => Navigator.maybePop(context),
            child: const Text('Voltar ao artigo'),
          ),
        ],
      ),
    ),
  );

  Widget _resumoFim() => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.emoji_events_outlined,
            color: corPrincipal,
            size: 48,
          ),
          const SizedBox(height: 12),
          Text(
            'Você fez $_total de $_total',
            style: _estiloTituloPraticarArtigo,
          ),
          const SizedBox(height: 6),
          Text(
            'Acertou $_acertos neste artigo.',
            style: const TextStyle(color: corMutedTexto, fontSize: 15),
          ),
          const SizedBox(height: 18),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              OutlinedButton(
                onPressed: _carregar,
                child: const Text('Praticar de novo'),
              ),
              const SizedBox(width: 10),
              FilledButton(
                onPressed: () => Navigator.maybePop(context),
                child: const Text('Voltar ao artigo'),
              ),
            ],
          ),
        ],
      ),
    ),
  );

  Widget _questao() {
    final q = _questoes[_idx];
    final letras = q.alternativas.keys.toList()..sort();
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: corSuperficieLista,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Text(
            q.enunciado,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              height: 1.45,
            ),
          ),
        ),
        const SizedBox(height: 14),
        for (final letra in letras) ...[
          InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => _responderQuestao(letra),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: corSuperficieLista,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: _escolhida == null
                      ? Colors.transparent
                      : letra == q.gabarito
                      ? const Color(0xFF22C55E)
                      : letra == _escolhida
                      ? corPrincipal
                      : Colors.transparent,
                  width: 1.6,
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${letra.toUpperCase()}) ',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      q.alternativas[letra] ?? '',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        height: 1.4,
                      ),
                    ),
                  ),
                  if (_escolhida != null && letra == q.gabarito)
                    const Icon(
                      Icons.check_circle,
                      color: Color(0xFF22C55E),
                      size: 20,
                    ),
                  if (_escolhida == letra && letra != q.gabarito)
                    const Icon(
                      Icons.cancel,
                      color: corPrincipal,
                      size: 20,
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
        ],
        if (_escolhida != null) ...[
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: corSuperficieLista,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Text(
              [
                _escolhida == q.gabarito
                    ? 'Acertou.'
                    : 'Não foi dessa vez. A correta é a ${q.gabarito.toUpperCase()}.',
                if ((q.explicacao ?? '').trim().isNotEmpty) q.explicacao!,
                if ((q.comentarioIncorretas ?? '').trim().isNotEmpty)
                  q.comentarioIncorretas!,
              ].join('\n\n'),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 15,
                height: 1.45,
              ),
            ),
          ),
          const SizedBox(height: 14),
          FilledButton(
            onPressed: _proximaQuestao,
            child: Text(
              _idx + 1 >= _total ? 'Ver resumo' : 'Próxima questão',
            ),
          ),
        ],
      ],
    );
  }

  Widget _flashcard() {
    final c = _cards[_idx];
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: () => setState(() => _virado = !_virado),
          child: Container(
            constraints: const BoxConstraints(minHeight: 260),
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: corSuperficieLista,
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  _virado ? 'Resposta' : 'Pergunta',
                  style: const TextStyle(
                    color: corMutedTexto,
                    fontSize: 12,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  _virado ? c.resposta : c.pergunta,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    height: 1.45,
                  ),
                ),
                if (_virado && (c.exemplo ?? '').trim().isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Text(
                    c.exemplo!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: corMutedTexto,
                      fontSize: 14,
                      height: 1.4,
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                Text(
                  _virado ? 'Toque para voltar' : 'Toque para virar',
                  style: const TextStyle(color: corMutedTexto, fontSize: 13),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        if (_virado)
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _avaliarCard(false),
                  icon: const Icon(Icons.close),
                  label: const Text('Errei'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => _avaliarCard(true),
                  icon: const Icon(Icons.check),
                  label: const Text('Acertei'),
                ),
              ),
            ],
          ),
      ],
    );
  }

  Widget _licao() {
    final artigo = licaoLeiSecaInterativa(
      chave: 'lei:$_slug:${widget.artigo.numero}',
      leiNome: widget.lei.nome,
      numero: widget.artigo.numero,
      titulo: widget.artigo.titulo,
      texto: widget.artigo.texto,
    );
    if (artigo == null) {
      return _vazio(
        'A lição deste artigo ainda não tem texto suficiente para montar os exercícios.',
      );
    }
    return TelaLicaoCpPlayer(
      artigo: artigo,
      rotuloVoltar: 'Voltar ao artigo',
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.modo == ModoPraticarArtigo.licoes) return _licao();
    return Scaffold(
      backgroundColor: corFundo,
      body: SafeArea(
        child: Column(
          children: [
            _cabecalho(),
            if (!_carregando && _total > 0) _progresso(),
            Expanded(
              child: _carregando
                  ? const Padding(
                      padding: EdgeInsets.fromLTRB(16, 16, 16, 32),
                      child: EsqueletoListaEstudos(linhas: 5),
                    )
                  : _erro != null
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _erro!,
                            style: const TextStyle(color: corMutedTexto),
                          ),
                          const SizedBox(height: 12),
                          FilledButton(
                            onPressed: _carregar,
                            child: const Text('Tentar de novo'),
                          ),
                        ],
                      ),
                    )
                  : _total == 0
                  ? _vazio(
                      widget.modo == ModoPraticarArtigo.questoes
                          ? 'Este artigo ainda não tem questões no acervo.'
                          : 'Este artigo ainda não tem flashcards no acervo.',
                    )
                  : _fim
                  ? _resumoFim()
                  : widget.modo == ModoPraticarArtigo.questoes
                  ? _questao()
                  : _flashcard(),
            ),
          ],
        ),
      ),
    );
  }
}
