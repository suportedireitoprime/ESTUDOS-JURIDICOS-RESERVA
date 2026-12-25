// Praticar a partir da resposta do Chat Jurídico, regra 563.
//
// A prática monta sessão com questões e flashcards reais já guardados
// no banco, buscados pelo tema. Nada é inventado e nenhuma chamada
// nova de geração consome cota: tema sem material volta vazio honesto.
// Resultado fica em cache no aparelho e pode ser salvo em caderno de
// questões na conta, com espelho local, e deck local de flashcards.
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const _principal = Color(0xFFE61942);
const _fundo = Color(0xFF181819);
const _card = Color(0xFF2E3036);
const _muted = Color(0xFF9E9E9E);
const _borda = Color(0xFF444852);

class ItemPraticaChat {
  const ItemPraticaChat({
    required this.id,
    required this.tipo,
    required this.pergunta,
    this.alternativas = const [],
    this.gabarito = -1,
    this.resposta = '',
    this.explicacao = '',
    this.tema = '',
  });

  final String id;

  /// questao ou flashcard.
  final String tipo;
  final String pergunta;
  final List<String> alternativas;
  final int gabarito;
  final String resposta;
  final String explicacao;
  final String tema;

  Map<String, dynamic> toJson() => {
        'id': id,
        'tipo': tipo,
        'pergunta': pergunta,
        'alternativas': alternativas,
        'gabarito': gabarito,
        'resposta': resposta,
        'explicacao': explicacao,
        'tema': tema,
      };

  static ItemPraticaChat? deJson(Object? v) {
    if (v is! Map) return null;
    final pergunta = '${v['pergunta'] ?? ''}'.trim();
    if (pergunta.isEmpty) return null;
    return ItemPraticaChat(
      id: '${v['id'] ?? ''}',
      tipo: v['tipo'] == 'flashcard' ? 'flashcard' : 'questao',
      pergunta: pergunta,
      alternativas: [
        for (final a in (v['alternativas'] as List? ?? const []))
          if ('$a'.trim().isNotEmpty) '$a'.trim(),
      ],
      gabarito: (v['gabarito'] as num?)?.toInt() ?? -1,
      resposta: '${v['resposta'] ?? ''}',
      explicacao: '${v['explicacao'] ?? ''}',
      tema: '${v['tema'] ?? ''}',
    );
  }
}

typedef GerarPraticaChat = Future<List<ItemPraticaChat>> Function({
  required String tema,
  required bool questoes,
  required bool flashcards,
  required int quantidade,
  required String dificuldade,
});

const _paradas = {
  'o', 'a', 'os', 'as', 'de', 'da', 'do', 'das', 'dos', 'e', 'em', 'no',
  'na', 'nos', 'nas', 'que', 'qual', 'quais', 'como', 'por', 'para',
  'com', 'sem', 'sobre', 'explique', 'explica', 'diferenca', 'entre',
  'funciona', 'sao', 'é', 'um', 'uma', 'ao', 'aos', 'se', 'me',
};

String _semAcento(String v) => v
    .toLowerCase()
    .replaceAll(RegExp(r'[áàâã]'), 'a')
    .replaceAll(RegExp(r'[éê]'), 'e')
    .replaceAll('í', 'i')
    .replaceAll(RegExp(r'[óôõ]'), 'o')
    .replaceAll('ú', 'u')
    .replaceAll('ç', 'c');

/// Tema inicial da prática: a pergunta da pessoa, limpa e curta.
String temaPraticaChatJuridico(String pergunta, String resposta) {
  var tema = pergunta.trim().replaceAll(RegExp(r'\s+'), ' ');
  tema = tema.replaceAll(RegExp(r'^(o que é|o que e|explique|explica|como funciona|qual é|qual e)\s+', caseSensitive: false), '');
  tema = tema.replaceAll(RegExp(r'[?.!]+$'), '').trim();
  if (tema.isEmpty) {
    final titulo = RegExp(r'^#{1,3}\s*(.+)$', multiLine: true).firstMatch(resposta);
    tema = (titulo?.group(1) ?? 'Tema da resposta').trim();
  }
  if (tema.length > 90) tema = tema.substring(0, 90).trim();
  return tema.isEmpty ? 'Tema da resposta' : tema;
}

List<String> termosPraticaChatJuridico(String tema) {
  final termos = <String>[];
  for (final bruto in _semAcento(tema).split(RegExp(r'[^a-z0-9]+'))) {
    if (bruto.length < 3 || _paradas.contains(bruto)) continue;
    if (!termos.contains(bruto)) termos.add(bruto);
  }
  return termos.take(5).toList();
}

String _escaparIlike(String v) =>
    v.replaceAll(r'\', r'\\').replaceAll('%', r'\%').replaceAll('_', r'\_');

int _pontos(Map<String, dynamic> linha, List<String> termos, List<String> campos) {
  final texto = _semAcento(campos.map((c) => '${linha[c] ?? ''}').join(' '));
  var pontos = 0;
  for (final termo in termos) {
    if (texto.contains(termo)) pontos++;
  }
  return pontos;
}

/// Busca real no banco. Dificuldade ordena preferência, nunca inventa
/// item nem esconde tudo quando o nível pedido não existe no tema.
Future<List<ItemPraticaChat>> gerarPraticaChatSupabase({
  required String tema,
  required bool questoes,
  required bool flashcards,
  required int quantidade,
  required String dificuldade,
}) async {
  final termos = termosPraticaChatJuridico(tema);
  if (termos.isEmpty) return const [];
  final db = Supabase.instance.client;
  final itens = <ItemPraticaChat>[];
  final porTipo = (questoes && flashcards) ? (quantidade / 2).ceil() : quantidade;

  if (questoes) {
    final achadas = <String, Map<String, dynamic>>{};
    for (final termo in termos) {
      for (final campo in const ['tema_central', 'assunto', 'disciplina', 'enunciado']) {
        try {
          final linhas = await db
              .from('questoes')
              .select('id,disciplina,assunto,tema_central,nivel,enunciado,alt_a,alt_b,alt_c,alt_d,alt_e,gabarito_oficial,correct_comment,base_legal')
              .ilike(campo, '%${_escaparIlike(termo)}%')
              .limit(60)
              .timeout(const Duration(seconds: 20));
          for (final linha in linhas) {
            achadas['${linha['id']}'] = Map<String, dynamic>.from(linha);
          }
        } catch (_) {
          // Coluna ou rede falhando num campo não derruba os outros.
        }
      }
    }
    final ordenadas = achadas.values.toList()
      ..sort((a, b) {
        int bonus(Map<String, dynamic> l) =>
            _semAcento('${l['nivel'] ?? ''}').contains(_semAcento(dificuldade)) ? 2 : 0;
        final pa = _pontos(a, termos, const ['tema_central', 'assunto', 'disciplina', 'enunciado']) + bonus(a);
        final pb = _pontos(b, termos, const ['tema_central', 'assunto', 'disciplina', 'enunciado']) + bonus(b);
        return pb.compareTo(pa);
      });
    for (final linha in ordenadas.take(porTipo)) {
      final alternativas = [
        for (final letra in const ['a', 'b', 'c', 'd', 'e'])
          if ('${linha['alt_$letra'] ?? ''}'.trim().isNotEmpty)
            '${linha['alt_$letra']}'.trim(),
      ];
      final gabaritoLetra = '${linha['gabarito_oficial'] ?? ''}'.trim().toLowerCase();
      final gabarito = gabaritoLetra.isEmpty ? -1 : gabaritoLetra.codeUnitAt(0) - 97;
      if (alternativas.length < 2 || gabarito < 0 || gabarito >= alternativas.length) continue;
      itens.add(ItemPraticaChat(
        id: '${linha['id']}',
        tipo: 'questao',
        pergunta: '${linha['enunciado'] ?? ''}'.trim(),
        alternativas: alternativas,
        gabarito: gabarito,
        explicacao: [
          '${linha['correct_comment'] ?? ''}'.trim(),
          if ('${linha['base_legal'] ?? ''}'.trim().isNotEmpty)
            'Base legal: ${'${linha['base_legal']}'.trim()}',
        ].where((e) => e.isNotEmpty).join('\n'),
        tema: '${linha['tema_central'] ?? linha['assunto'] ?? tema}',
      ));
    }
  }

  if (flashcards) {
    final achados = <String, Map<String, dynamic>>{};
    for (final termo in termos) {
      for (final campo in const ['tema', 'subtema', 'area', 'pergunta']) {
        try {
          final linhas = await db
              .from('flashcards_cards')
              .select('id,area,tema,subtema,pergunta,resposta,exemplo,base_legal,dica')
              .ilike(campo, '%${_escaparIlike(termo)}%')
              .limit(60)
              .timeout(const Duration(seconds: 20));
          for (final linha in linhas) {
            achados['${linha['id']}'] = Map<String, dynamic>.from(linha);
          }
        } catch (_) {}
      }
    }
    final ordenados = achados.values.toList()
      ..sort((a, b) => _pontos(b, termos, const ['tema', 'subtema', 'area', 'pergunta'])
          .compareTo(_pontos(a, termos, const ['tema', 'subtema', 'area', 'pergunta'])));
    for (final linha in ordenados.take(porTipo)) {
      final pergunta = '${linha['pergunta'] ?? ''}'.trim();
      final resposta = '${linha['resposta'] ?? ''}'.trim();
      if (pergunta.isEmpty || resposta.isEmpty) continue;
      itens.add(ItemPraticaChat(
        id: '${linha['id']}',
        tipo: 'flashcard',
        pergunta: pergunta,
        resposta: resposta,
        explicacao: [
          if ('${linha['exemplo'] ?? ''}'.trim().isNotEmpty) 'Exemplo: ${'${linha['exemplo']}'.trim()}',
          if ('${linha['dica'] ?? ''}'.trim().isNotEmpty) 'Dica: ${'${linha['dica']}'.trim()}',
          if ('${linha['base_legal'] ?? ''}'.trim().isNotEmpty) 'Base legal: ${'${linha['base_legal']}'.trim()}',
        ].join('\n'),
        tema: '${linha['tema'] ?? tema}',
      ));
    }
  }
  return itens.take(quantidade).toList();
}

/// Botão Praticar chamativo com reflexo discreto varrendo.
class BotaoPraticarChatJuridico extends StatefulWidget {
  const BotaoPraticarChatJuridico({super.key, required this.onPressed});
  final VoidCallback onPressed;

  @override
  State<BotaoPraticarChatJuridico> createState() => _BotaoPraticarState();
}

class _BotaoPraticarState extends State<BotaoPraticarChatJuridico>
    with SingleTickerProviderStateMixin {
  late final AnimationController _reflexo = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // O reflexo ja sumia com reducao de movimento, mas o
    // controlador seguia repetindo escondido, regra 613.
    if (MediaQuery.disableAnimationsOf(context)) {
      _reflexo.stop();
      _reflexo.value = 0;
    } else if (!_reflexo.isAnimating) {
      _reflexo.repeat();
    }
  }

  @override
  void dispose() {
    _reflexo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final parado = MediaQuery.disableAnimationsOf(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: Stack(children: [
        FilledButton.icon(
          key: const Key('chat-praticar'),
          onPressed: widget.onPressed,
          style: FilledButton.styleFrom(
            backgroundColor: _principal,
            foregroundColor: Colors.white,
            minimumSize: const Size(0, 46),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
            textStyle: const TextStyle(fontWeight: FontWeight.w400),
          ),
          icon: const Icon(Icons.fitness_center_outlined, size: 18),
          label: const Text('Praticar'),
        ),
        if (!parado)
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: _reflexo,
                builder: (context, _) {
                  final x = -1.4 + _reflexo.value * 2.8;
                  return DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment(x - .35, 0),
                        end: Alignment(x + .35, 0),
                        colors: [
                          Colors.white.withValues(alpha: 0),
                          Colors.white.withValues(alpha: .28),
                          Colors.white.withValues(alpha: 0),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
      ]),
    );
  }
}

class FolhaPraticarChatJuridico extends StatefulWidget {
  const FolhaPraticarChatJuridico({
    super.key,
    required this.temaInicial,
    this.premium = true,
    this.gerarPratica,
  });

  final String temaInicial;

  /// Plano gratuito pratica até 5 itens, Premium até 20.
  final bool premium;
  final GerarPraticaChat? gerarPratica;

  @override
  State<FolhaPraticarChatJuridico> createState() => _FolhaPraticarState();
}

class _FolhaPraticarState extends State<FolhaPraticarChatJuridico> {
  late final TextEditingController _tema =
      TextEditingController(text: widget.temaInicial);
  bool _questoes = true;
  bool _flashcards = true;
  int _quantidade = 10;
  String _dificuldade = 'média';
  bool _gerando = false;
  bool _salvando = false;
  bool _doCache = false;
  String? _aviso;
  List<ItemPraticaChat> _itens = const [];
  final _respondidas = <int, int>{};
  final _virados = <int>{};
  final _rolagem = ScrollController();
  final _chaveResultado = GlobalKey();

  int get _teto => widget.premium ? 20 : 5;

  @override
  void dispose() {
    _tema.dispose();
    _rolagem.dispose();
    super.dispose();
  }

  String get _chaveCache =>
      '${_semAcento(_tema.text.trim())}|$_questoes|$_flashcards|$_quantidade|$_dificuldade';

  Future<void> _gerar() async {
    final tema = _tema.text.trim();
    if (tema.isEmpty || (!_questoes && !_flashcards)) {
      setState(() => _aviso = 'Escreva o tema e escolha questões, flashcards ou os dois.');
      return;
    }
    setState(() {
      _gerando = true;
      _aviso = null;
      _doCache = false;
      _respondidas.clear();
      _virados.clear();
    });
    try {
      // Build 176 erro 4: cache e so atalho. Se a leitura ou
      // a gravacao local falhar, a pratica gera do mesmo
      // jeito em vez de cair no aviso de erro sem itens.
      SharedPreferences? prefs;
      var cache = <String, dynamic>{};
      try {
        prefs = await SharedPreferences.getInstance();
        final bruto = prefs.getString('chat_pratica_cache_v1');
        if (bruto != null) {
          cache = Map<String, dynamic>.from(jsonDecode(bruto) as Map);
        }
      } catch (_) {
        prefs = null;
        cache = <String, dynamic>{};
      }
      final guardado = cache[_chaveCache];
      List<ItemPraticaChat> itens;
      if (guardado is List && guardado.isNotEmpty) {
        itens = [for (final v in guardado) if (ItemPraticaChat.deJson(v) != null) ItemPraticaChat.deJson(v)!];
        _doCache = itens.isNotEmpty;
      } else {
        itens = await (widget.gerarPratica ?? gerarPraticaChatSupabase)(
          tema: tema,
          questoes: _questoes,
          flashcards: _flashcards,
          quantidade: _quantidade.clamp(1, _teto),
          dificuldade: _dificuldade,
        );
        if (itens.isNotEmpty && prefs != null) {
          cache[_chaveCache] = itens.map((e) => e.toJson()).toList();
          try {
            await prefs.setString(
                'chat_pratica_cache_v1', jsonEncode(cache));
          } catch (_) {
            // Sem cache a pratica continua aberta aqui.
          }
        }
      }
      if (!mounted) return;
      setState(() {
        _itens = itens;
        _gerando = false;
        _aviso = itens.isEmpty
            ? 'Ainda não há questões ou flashcards guardados para esse tema. Tente um tema mais curto, como o nome do instituto ou do artigo.'
            : null;
      });
      if (itens.isNotEmpty) {
        // O resultado nasce abaixo do botao, fora da dobra em
        // tela baixa: desce ate ele para a pessoa ver que a
        // pratica montou, sem precisar cacar rolando.
        WidgetsBinding.instance.addPostFrameCallback((_) {
          final contexto = _chaveResultado.currentContext;
          if (!mounted || contexto == null) return;
          Scrollable.ensureVisible(
            contexto,
            alignment: 0.05,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut,
          );
        });
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _gerando = false;
        _aviso = 'Não consegui montar a prática agora. Confira a conexão e tente de novo.';
      });
    }
  }

  Future<void> _salvar() async {
    if (_itens.isEmpty || _salvando) return;
    setState(() => _salvando = true);
    final tema = _tema.text.trim();
    final nome = 'Chat: $tema';
    try {
      final prefs = await SharedPreferences.getInstance();
      final questoes = _itens.where((e) => e.tipo == 'questao').toList();
      final cards = _itens.where((e) => e.tipo == 'flashcard').toList();
      if (questoes.isNotEmpty) {
        final filtros = {
          'origem': 'chat_juridico',
          'tema': tema,
          'questao_ids': questoes.map((e) => e.id).toList(),
          'quantidade': questoes.length,
        };
        final locais = prefs.getStringList('questoes_cadernos_locais_v1') ?? [];
        locais.add(jsonEncode({
          'id': 'local-${DateTime.now().millisecondsSinceEpoch}',
          'nome': nome,
          'descricao': 'Prática criada a partir do Chat Jurídico',
          'cor': '#E61942',
          'filtros': filtros,
          'created_at': DateTime.now().toUtc().toIso8601String(),
        }));
        await prefs.setStringList('questoes_cadernos_locais_v1', locais);
        try {
          final db = Supabase.instance.client;
          final usuario = db.auth.currentUser;
          if (usuario != null) {
            await db.from('questoes_cadernos').insert({
              'user_id': usuario.id,
              'nome': nome,
              'descricao': 'Prática criada a partir do Chat Jurídico',
              'cor': '#E61942',
              'icone': 'notebook',
              'filtros': filtros,
              'total_estimado': questoes.length,
            });
          }
        } catch (_) {
          // Espelho local continua valendo sem rede.
        }
      }
      if (cards.isNotEmpty) {
        final decks = prefs.getStringList('flashcards_decks_locais_v1') ?? [];
        decks.add(jsonEncode({
          'id': 'local-${DateTime.now().millisecondsSinceEpoch}',
          'nome': nome,
          'tema': tema,
          'card_ids': cards.map((e) => e.id).toList(),
          'created_at': DateTime.now().toUtc().toIso8601String(),
        }));
        await prefs.setStringList('flashcards_decks_locais_v1', decks);
      }
      if (!mounted) return;
      setState(() {
        _salvando = false;
        _aviso = 'Salvo. Questões no caderno e flashcards no deck deste aparelho.';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _salvando = false;
        _aviso = 'Não consegui salvar agora. A prática continua aberta aqui.';
      });
    }
  }

  Widget _escolha(String rotulo, bool ativo, VoidCallback aoTocar) => ChoiceChip(
        label: Text(rotulo),
        selected: ativo,
        onSelected: (_) => aoTocar(),
        selectedColor: _principal,
        backgroundColor: _card,
        side: const BorderSide(color: _borda),
        labelStyle: TextStyle(
          color: ativo ? Colors.white : _muted,
          fontWeight: FontWeight.w400,
        ),
      );

  @override
  Widget build(BuildContext context) {
    final altura = MediaQuery.sizeOf(context).height;
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: altura * .88),
        child: Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 12, 4),
              child: Row(children: [
                const Icon(Icons.fitness_center_outlined, color: _principal),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text('Praticar este tema',
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.w400, color: Colors.white)),
                ),
                IconButton(
                  tooltip: 'Fechar',
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close, color: Colors.white),
                ),
              ]),
            ),
            Flexible(
              child: ListView(
                controller: _rolagem,
                shrinkWrap: true,
                // Resultado logo abaixo da dobra ja nasce
                // montado para a rolagem automatica achar o
                // cabecalho dele.
                cacheExtent: 1200,
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                children: [
                  TextField(
                    key: const Key('chat-praticar-tema'),
                    controller: _tema,
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w400),
                    decoration: const InputDecoration(
                      labelText: 'Tema',
                      labelStyle: TextStyle(color: _muted, fontWeight: FontWeight.w400),
                      hintText: 'Ex.: boa-fé objetiva',
                      hintStyle: TextStyle(color: _muted, fontWeight: FontWeight.w400),
                      filled: true,
                      fillColor: _fundo,
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    _escolha('Questões e flashcards', _questoes && _flashcards,
                        () => setState(() { _questoes = true; _flashcards = true; })),
                    _escolha('Só questões', _questoes && !_flashcards,
                        () => setState(() { _questoes = true; _flashcards = false; })),
                    _escolha('Só flashcards', !_questoes && _flashcards,
                        () => setState(() { _questoes = false; _flashcards = true; })),
                  ]),
                  const SizedBox(height: 14),
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    for (final q in const [5, 10, 20])
                      _escolha('$q itens', _quantidade == q,
                          () => setState(() => _quantidade = q.clamp(1, _teto))),
                    for (final d in const ['fácil', 'média', 'difícil'])
                      _escolha(d, _dificuldade == d,
                          () => setState(() => _dificuldade = d)),
                  ]),
                  const SizedBox(height: 10),
                  Text(
                    widget.premium
                        ? 'Prática com questões e flashcards reais do banco, até 20 itens.'
                        : 'Plano gratuito pratica até 5 itens. Premium libera até 20.',
                    style: const TextStyle(color: _muted, height: 1.35, fontWeight: FontWeight.w400),
                  ),
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    key: const Key('chat-praticar-gerar'),
                    onPressed: _gerando ? null : _gerar,
                    style: FilledButton.styleFrom(
                      backgroundColor: _principal,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(double.infinity, 50),
                      textStyle: const TextStyle(fontWeight: FontWeight.w400),
                    ),
                    icon: _gerando
                        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : const Icon(Icons.play_arrow_outlined),
                    label: Text(_gerando ? 'Montando prática' : 'Gerar prática'),
                  ),
                  if (_aviso != null) ...[
                    const SizedBox(height: 12),
                    Text(_aviso!,
                        style: const TextStyle(color: Colors.white, height: 1.4, fontWeight: FontWeight.w400)),
                  ],
                  if (_itens.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Row(key: _chaveResultado, children: [
                      Expanded(
                        child: Text(
                          '${_itens.length} itens${_doCache ? ', do cache deste aparelho' : ''}',
                          style: const TextStyle(color: _muted, fontWeight: FontWeight.w400),
                        ),
                      ),
                      TextButton.icon(
                        key: const Key('chat-praticar-salvar'),
                        onPressed: _salvando ? null : _salvar,
                        icon: const Icon(Icons.bookmark_add_outlined, size: 18),
                        label: const Text('Salvar'),
                      ),
                    ]),
                    for (final (i, item) in _itens.indexed) _item(i, item),
                  ],
                ],
              ),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _item(int i, ItemPraticaChat item) {
    final respondida = _respondidas[i];
    final virado = _virados.contains(i);
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _fundo,
        border: Border.all(color: _borda),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(
          item.tipo == 'questao' ? 'Questão ${i + 1}' : 'Flashcard ${i + 1}',
          style: const TextStyle(color: _principal, fontWeight: FontWeight.w400),
        ),
        const SizedBox(height: 8),
        Text(item.pergunta,
            style: const TextStyle(color: Colors.white, height: 1.45, fontWeight: FontWeight.w400)),
        if (item.tipo == 'questao') ...[
          const SizedBox(height: 10),
          for (final (j, alternativa) in item.alternativas.indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: OutlinedButton(
                onPressed: respondida == null
                    ? () => setState(() => _respondidas[i] = j)
                    : null,
                style: OutlinedButton.styleFrom(
                  alignment: Alignment.centerLeft,
                  foregroundColor: Colors.white,
                  side: BorderSide(
                    color: respondida == null
                        ? _borda
                        : j == item.gabarito
                            ? const Color(0xFF2E9E5B)
                            : j == respondida
                                ? _principal
                                : _borda,
                  ),
                  textStyle: const TextStyle(fontWeight: FontWeight.w400),
                ),
                child: Text('${String.fromCharCode(65 + j)}. $alternativa'),
              ),
            ),
          if (respondida != null) ...[
            Text(
              respondida == item.gabarito
                  ? 'Você acertou.'
                  : 'Gabarito: alternativa ${String.fromCharCode(65 + item.gabarito)}.',
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w400),
            ),
            if (item.explicacao.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(item.explicacao,
                  style: const TextStyle(color: _muted, height: 1.4, fontWeight: FontWeight.w400)),
            ],
          ],
        ] else ...[
          const SizedBox(height: 10),
          if (!virado)
            OutlinedButton(
              onPressed: () => setState(() => _virados.add(i)),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white,
                side: const BorderSide(color: _borda),
                textStyle: const TextStyle(fontWeight: FontWeight.w400),
              ),
              child: const Text('Virar card'),
            )
          else ...[
            Text(item.resposta,
                style: const TextStyle(color: Colors.white, height: 1.45, fontWeight: FontWeight.w400)),
            if (item.explicacao.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(item.explicacao,
                  style: const TextStyle(color: _muted, height: 1.4, fontWeight: FontWeight.w400)),
            ],
          ],
        ],
      ]),
    );
  }
}
