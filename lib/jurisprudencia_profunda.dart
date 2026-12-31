// Jurisprudencia profunda convertida do Vacatio real:
// pages/JurisprudenciaArtigo.tsx (/jurisprudencia/:slugLei/:numeroArtigo),
// pages/PesquisasProntasLista.tsx (/jurisprudencia/prontas/:tribunal),
// pages/PesquisasProntasTema.tsx (/jurisprudencia/prontas/:tribunal/:slug),
// pages/TesesTribunal.tsx (/jurisprudencia/teses-stj e teses-stf) e
// services pesquisasProntasService e tesesService. Mesmo Supabase,
// mesmas tabelas e mesmas funcoes do real.
import 'registro_erros.dart';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import 'auth_config.dart';
import 'tema_estudos.dart'
    show
        BotaoVoltarEstudos, alturaCabecalhoFixoEstudos;
import 'jurisprudencia_modelos.dart';

export 'jurisprudencia_modelos.dart';

const _verde = Color(0xFF10B981);
const _verdeEscuro = Color(0xFF065F46);
const _fundo = Color(0xFF181819);
const _card = Color(0xFF2E3036);
const _muted = Color(0xFF9E9E9E);
const _amarelo = Color(0xFFFACC15);
const _azulStf = Color(0xFF2563EB);
const _violetaStj = Color(0xFF7C3AED);
const _ceuStf = Color(0xFF0284C7);

String _txt(Object? v) => v?.toString().trim() ?? '';
int _int(Object? v) => v is num ? v.toInt() : int.tryParse(_txt(v)) ?? 0;

bool get _semSupabase => supabaseAnonKeyVacatio.isEmpty;
SupabaseClient get _db => Supabase.instance.client;

Future<void> _abrirUrl(String url) async {
  final uri = Uri.tryParse(url);
  if (uri == null) return;
  await launchUrl(uri, mode: LaunchMode.externalApplication);
}

void _aviso(BuildContext context, String texto) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(texto)));
}

Future<void> _copiar(BuildContext context, String texto) async {
  await Clipboard.setData(ClipboardData(text: texto));
  if (context.mounted) _aviso(context, 'Copiado');
}

// ------------------------------------------------------------ carregadores

typedef CarregarJurisArtigo = Future<JurisArtigoResultado> Function({
  required bool force,
});
typedef CarregarProntas = Future<List<PesquisaProntaTema>> Function();
typedef CarregarTemaPronto = Future<PesquisaProntaTema?> Function();
typedef CarregarAcordaos = Future<List<AcordaoPronto>> Function(
  PesquisaProntaTema tema, {
  required bool force,
});
typedef CarregarEdicoesTeses = Future<List<TeseEdicao>> Function();
typedef CarregarItensTeses = Future<List<TeseItem>> Function(TeseEdicao edicao);

Future<List<Map<String, dynamic>>> _linhas(dynamic query) async {
  final data = await (query as Future).timeout(const Duration(seconds: 25));
  return [
    for (final r in (data as List))
      if (r is Map) r.cast<String, dynamic>(),
  ];
}

Map<String, dynamic> _mapaResposta(Object? data) {
  if (data is Map) return data.cast<String, dynamic>();
  if (data is String && data.isNotEmpty) {
    try {
      final decoded = jsonDecode(data);
      if (decoded is Map) return decoded.cast<String, dynamic>();
    } catch (erro, stack) { registrarErroEstudos(erro, stack, 'jurisprudencia_profunda'); }
  }
  return const {};
}

/// Carregamento real da rota do artigo: mapa, descoberta e Corpus927,
/// na mesma ordem de JurisprudenciaArtigo.tsx.
Future<JurisArtigoResultado> carregarJurisArtigoReal({
  required String slugLei,
  required String numeroArtigo,
  String nomeLei = '',
  String siglaLei = '',
  String idLei = '',
  String descricaoLei = '',
  required bool force,
}) async {
  if (_semSupabase) {
    throw StateError('Supabase nao configurado nesta build.');
  }
  final numero = numeroArtigoJuris(numeroArtigo);
  final candidatos = <String>{
    slugLei,
    slugLei.toLowerCase(),
    if (idLei.isNotEmpty) idLei,
    if (siglaLei.isNotEmpty) siglaLei,
    if (idLei.isNotEmpty) 'estatuto-$idLei',
    if (idLei.isNotEmpty) 'lei-$idLei',
    if (idLei.isNotEmpty) 'codigo-$idLei',
  }.toList();

  final mapas = await _linhas(
    _db
        .from('jurisprudencia_leis_map')
        .select('corpus_lei_id, nome_exibicao, ativo')
        .inFilter('slug_local', candidatos),
  );
  Map<String, dynamic>? mapa;
  for (final m in mapas) {
    if (m['ativo'] == true) {
      mapa = m;
      break;
    }
  }

  var nomeExibicao = nomeLei.isNotEmpty ? nomeLei : slugLei;
  int corpusId;
  if (mapa == null) {
    // Auto-descoberta, igual ao descobrirLei do real.
    corpusId = -1;
    try {
      Map<String, dynamic>? lei;
      final leis = await _linhas(
        _db
            .from('vade_mecum_leis')
            .select('slug, nome, numero_lei, ano_lei')
            .eq('slug', slugLei)
            .limit(1),
      );
      if (leis.isNotEmpty) lei = leis.first;
      final nomeBusca =
          _txt(lei?['nome']).isNotEmpty ? _txt(lei?['nome']) : nomeExibicao;
      final numeroLei = _txt(lei?['numero_lei']).isNotEmpty
          ? _txt(lei?['numero_lei'])
          : RegExp(r'\d[\d.]*').firstMatch(descricaoLei)?.group(0);
      final resp = await _db.functions.invoke(
        'corpus927-descobrir',
        body: {
          'slug_local': slugLei,
          'nome': nomeBusca,
          'numero_lei': numeroLei,
          'ano_lei': lei?['ano_lei'],
          'apply': true,
        },
      ).timeout(const Duration(seconds: 30));
      final json = _mapaResposta(resp.data);
      final matched = json['matched'];
      if (json['confident'] == true && matched is Map) {
        corpusId = _int(matched['corpus_lei_id']);
        nomeExibicao = nomeBusca.isNotEmpty ? nomeBusca : _txt(matched['nome']);
      } else {
        nomeExibicao = nomeBusca;
      }
    } catch (_) {
      corpusId = -1;
    }
  } else {
    corpusId = _int(mapa['corpus_lei_id']);
    if (_txt(mapa['nome_exibicao']).isNotEmpty) {
      nomeExibicao = _txt(mapa['nome_exibicao']);
    }
  }

  var favoritos = <String>{};
  try {
    final favs = await _linhas(
      _db
          .from('jurisprudencia_favoritos')
          .select('corpus_item_id')
          .eq('slug_local', slugLei)
          .eq('numero_artigo', numero)
          .limit(500),
    );
    favoritos = {for (final f in favs) _txt(f['corpus_item_id'])};
  } catch (erro, stack) { registrarErroEstudos(erro, stack, 'jurisprudencia_profunda'); }

  if (corpusId == -1) {
    return JurisArtigoResultado(
      nomeLei: nomeExibicao,
      categorias: const [],
      totalItens: 0,
      naoIndexada: true,
      favoritos: favoritos,
    );
  }

  final resp = await _db.functions.invoke(
    'corpus927-fetch',
    body: {
      'corpus_lei_id': corpusId,
      'numero_artigo': numero,
      'force': force,
    },
  ).timeout(const Duration(seconds: 45));
  final json = _mapaResposta(resp.data);
  if (_txt(json['error']).isNotEmpty) {
    throw StateError(_txt(json['error']));
  }
  final categorias = [
    for (final c in (json['categorias'] as List? ?? const []))
      if (c is Map) JurisCategoriaArtigo.deMapa(c.cast<String, dynamic>()),
  ];
  return JurisArtigoResultado(
    nomeLei: nomeExibicao,
    categorias: categorias,
    totalItens: _int(json['total_itens']),
    favoritos: favoritos,
  );
}

Color _corTribunal(String tribunal) => tribunal == 'STF' ? _azulStf : _verde;

Widget _seloTribunal(String tribunal, {bool ativo = false}) {
  final cor = _corTribunal(tribunal);
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: ativo ? cor : cor.withValues(alpha: 0.18),
      borderRadius: BorderRadius.circular(6),
      border: Border.all(color: cor.withValues(alpha: 0.45)),
    ),
    child: Text(
      tribunal,
      style: TextStyle(
        fontSize: 10,
        letterSpacing: 1,
        fontWeight: FontWeight.w600,
        color: ativo ? Colors.white : cor,
      ),
    ),
  );
}

/// /jurisprudencia/:slugLei/:numeroArtigo do real.
class TelaJurisprudenciaArtigo extends StatefulWidget {
  const TelaJurisprudenciaArtigo({
    super.key,
    required this.slugLei,
    required this.numeroArtigo,
    this.nomeLei = '',
    this.siglaLei = '',
    this.idLei = '',
    this.descricaoLei = '',
    this.carregar,
  });
  final String slugLei;
  final String numeroArtigo;
  final String nomeLei;
  final String siglaLei;
  final String idLei;
  final String descricaoLei;
  final CarregarJurisArtigo? carregar;

  @override
  State<TelaJurisprudenciaArtigo> createState() =>
      _TelaJurisprudenciaArtigoState();
}

class _TelaJurisprudenciaArtigoState extends State<TelaJurisprudenciaArtigo> {
  JurisArtigoResultado? _resultado;
  Object? _erro;
  bool _carregando = true;
  bool _atualizando = false;
  String _aba = 'todos'; // todos, favoritos ou tribunal
  String _busca = '';
  Set<String> _favoritos = {};

  String get _numero => numeroArtigoJuris(widget.numeroArtigo);
  String get _nomeLei =>
      _resultado?.nomeLei ??
      (widget.nomeLei.isNotEmpty ? widget.nomeLei : widget.slugLei);

  @override
  void initState() {
    super.initState();
    _carregar(force: false);
  }

  Future<void> _carregar({required bool force}) async {
    setState(() {
      if (force) {
        _atualizando = true;
      } else {
        _carregando = true;
      }
      _erro = null;
    });
    try {
      final r = widget.carregar != null
          ? await widget.carregar!(force: force)
          : await carregarJurisArtigoReal(
              slugLei: widget.slugLei,
              numeroArtigo: widget.numeroArtigo,
              nomeLei: widget.nomeLei,
              siglaLei: widget.siglaLei,
              idLei: widget.idLei,
              descricaoLei: widget.descricaoLei,
              force: force,
            );
      if (!mounted) return;
      setState(() {
        _resultado = r;
        _favoritos = {...r.favoritos};
        _carregando = false;
        _atualizando = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _erro = e;
        _carregando = false;
        _atualizando = false;
      });
    }
  }

  bool _filtroBusca(JurisItemArtigo item) {
    final q = _busca.trim().toLowerCase();
    if (q.isEmpty) return true;
    return item.titulo.toLowerCase().contains(q) ||
        item.numeroProcesso.toLowerCase().contains(q) ||
        item.conteudo.toLowerCase().contains(q) ||
        item.teseFinal.toLowerCase().contains(q) ||
        item.ementaFinal.toLowerCase().contains(q);
  }

  List<JurisCategoriaArtigo> get _visiveis {
    final base = _resultado?.categorias ?? const <JurisCategoriaArtigo>[];
    return [
      for (final c in base)
        if (_aba == 'todos' || _aba == 'favoritos' || c.tribunal == _aba)
          JurisCategoriaArtigo(
            codigo: c.codigo,
            label: c.label,
            tribunal: c.tribunal,
            itens: c.itens
                .where(
                  (i) =>
                      _filtroBusca(i) &&
                      (_aba != 'favoritos' || _favoritos.contains(i.id)),
                )
                .toList(),
          ),
    ].where((c) => c.itens.isNotEmpty).toList();
  }

  Map<String, int> get _tribunais {
    final map = <String, int>{};
    for (final c in _resultado?.categorias ?? const <JurisCategoriaArtigo>[]) {
      map[c.tribunal] = (map[c.tribunal] ?? 0) + c.itens.length;
    }
    return map;
  }

  Future<void> _alternarFavorito(
    JurisCategoriaArtigo cat,
    JurisItemArtigo item,
  ) async {
    if (_semSupabase || _db.auth.currentUser == null) {
      _aviso(context, 'Faça login para favoritar');
      return;
    }
    final uid = _db.auth.currentUser!.id;
    final idNum = int.tryParse(item.id);
    try {
      if (_favoritos.contains(item.id)) {
        await _db
            .from('jurisprudencia_favoritos')
            .delete()
            .eq('user_id', uid)
            .eq('corpus_item_id', idNum ?? item.id);
        setState(() => _favoritos.remove(item.id));
      } else {
        await _db.from('jurisprudencia_favoritos').insert({
          'user_id': uid,
          'corpus_item_id': idNum,
          'categoria': cat.label,
          'titulo': item.titulo,
          'conteudo': item.conteudo,
          'url_origem': item.urlOrigem,
          'slug_local': widget.slugLei,
          'numero_artigo': _numero,
        });
        setState(() => _favoritos.add(item.id));
        if (mounted) _aviso(context, 'Adicionado aos favoritos');
      }
    } catch (_) {
      if (mounted) _aviso(context, 'Não foi possível favoritar agora');
    }
  }

  @override
  Widget build(BuildContext context) {
    final desktop = MediaQuery.sizeOf(context).width >= 1024;
    final margem = desktop ? 56.0 : 16.0;
    return Scaffold(
      backgroundColor: _fundo,
      body: Column(
        children: [
          _cabecalhoArtigo(),
          Expanded(
            child: _carregando
                ? const Center(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.4,
                            color: _verde,
                          ),
                        ),
                        SizedBox(width: 10),
                        Text(
                          'Consultando Corpus927…',
                          style: TextStyle(color: _muted),
                        ),
                      ],
                    ),
                  )
                : ListView(
                    padding: EdgeInsets.fromLTRB(margem, 16, margem, 96),
                    children: [
                      Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 1024),
                          child: _conteudo(),
                        ),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _cabecalhoArtigo() => Container(
        padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top),
        decoration: const BoxDecoration(
          color: _fundo,
          border: Border(bottom: BorderSide(color: Color(0xFF26262A))),
        ),
        child: ConstrainedBox(
          constraints:
              const BoxConstraints(minHeight: alturaCabecalhoFixoEstudos),
          child: Row(
            children: [
              const SizedBox(width: 16),
              BotaoVoltarEstudos(onPressed: () => Navigator.maybePop(context)),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text(
                      'Jurisprudência',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      '${nomeLeiBonitoJuris(_nomeLei)}, Art. $_numero',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12, color: _muted),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Atualizar cache',
                onPressed: _atualizando ? null : () => _carregar(force: true),
                icon: _atualizando
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.refresh, color: Colors.white),
              ),
              const SizedBox(width: 8),
            ],
          ),
        ),
      );

  Widget _conteudo() {
    if (_erro != null) return _cartaoErro();
    final r = _resultado;
    if (r == null) return const SizedBox.shrink();
    if (r.naoIndexada) return _cartaoNaoIndexada();
    final visiveis = _visiveis;
    final tribunais = _tribunais;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.balance_outlined, size: 16, color: _verde),
            const SizedBox(width: 6),
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: '${r.totalItens} ',
                    style: const TextStyle(
                      fontWeight: FontWeight.w400,
                      color: Colors.white,
                    ),
                  ),
                  TextSpan(
                    text: r.totalItens == 1 ? 'resultado' : 'resultados',
                    style: const TextStyle(color: _muted),
                  ),
                ],
              ),
            ),
            const Spacer(),
            const Icon(Icons.favorite_border, size: 14, color: _muted),
            const SizedBox(width: 4),
            Text(
              '${_favoritos.length}',
              style: const TextStyle(fontSize: 12, color: _muted),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (tribunais.isNotEmpty || _favoritos.isNotEmpty) ...[
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: const Color(0xFF2E3036),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: const Color(0xFF2A2A2E)),
              ),
              child: Row(
                children: [
                  _segmento('todos', 'Todos · ${r.totalItens}'),
                  for (final t in tribunais.entries)
                    _segmento(t.key, '${t.key} · ${t.value}', tribunal: t.key),
                  _segmento('favoritos', '♥ ${_favoritos.length}'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],
        TextField(
          style: const TextStyle(color: Colors.white, fontSize: 14),
          decoration: InputDecoration(
            hintText: 'Buscar por ementa, processo…',
            hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.45)),
            prefixIcon: const Icon(Icons.search, size: 18, color: _muted),
            filled: true,
            fillColor: const Color(0xFF2E3036),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(999),
              borderSide: const BorderSide(color: Color(0xFF2A2A2E)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(999),
              borderSide: const BorderSide(color: Color(0xFF2A2A2E)),
            ),
            contentPadding: const EdgeInsets.symmetric(vertical: 12),
          ),
          onChanged: (v) => setState(() => _busca = v),
        ),
        const SizedBox(height: 20),
        if (visiveis.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 56),
            child: Column(
              children: [
                Icon(
                  Icons.balance_outlined,
                  size: 40,
                  color: _muted.withValues(alpha: 0.45),
                ),
                const SizedBox(height: 12),
                Text(
                  _aba == 'favoritos'
                      ? 'Nenhum favorito ainda.'
                      : 'Nenhuma jurisprudência encontrada para este artigo.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 13.5, color: _muted),
                ),
              ],
            ),
          )
        else
          for (final trib in _ordemTribunais(visiveis)) ...[
            Row(
              children: [
                _seloTribunal(trib),
                const SizedBox(width: 10),
                const Expanded(child: Divider(color: Color(0xFF26262A))),
                const SizedBox(width: 10),
                Text(
                  '${visiveis.where((c) => c.tribunal == trib).fold<int>(0, (a, c) => a + c.itens.length)} itens',
                  style: const TextStyle(fontSize: 11, color: _muted),
                ),
              ],
            ),
            const SizedBox(height: 10),
            for (final cat in visiveis.where((c) => c.tribunal == trib)) ...[
              _cartaoCategoria(cat),
              const SizedBox(height: 8),
            ],
            const SizedBox(height: 14),
          ],
      ],
    );
  }

  List<String> _ordemTribunais(List<JurisCategoriaArtigo> cats) {
    final chaves = cats.map((c) => c.tribunal).toSet().toList();
    chaves.sort((a, b) {
      int ordem(String t) => t == 'STF' ? 0 : (t == 'STJ' ? 1 : 2);
      return ordem(a).compareTo(ordem(b));
    });
    return chaves;
  }

  Widget _segmento(String valor, String rotulo, {String? tribunal}) {
    final ativo = _aba == valor;
    final corAtiva = tribunal != null ? _corTribunal(tribunal) : _amarelo;
    return GestureDetector(
      onTap: () => setState(() => _aba = valor),
      child: Container(
        height: 36,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: ativo ? corAtiva : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          rotulo,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w400,
            color: ativo
                ? (tribunal != null ? Colors.white : Colors.black)
                : _muted,
          ),
        ),
      ),
    );
  }

  Widget _cartaoCategoria(JurisCategoriaArtigo cat) {
    final preview = cat.itens
        .map((i) => i.titulo.trim())
        .where((t) => t.isNotEmpty)
        .take(4)
        .join(' · ');
    return GestureDetector(
      onTap: () => _abrirCategoria(cat),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: _card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFF26262A)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    cat.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w400,
                      color: Colors.white,
                    ),
                  ),
                  if (preview.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      preview,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12, color: _muted),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 10),
            Container(
              constraints: const BoxConstraints(minWidth: 24),
              height: 24,
              padding: const EdgeInsets.symmetric(horizontal: 6),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: _amarelo,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                '${cat.itens.length}',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w400,
                  color: Colors.black,
                ),
              ),
            ),
            const SizedBox(width: 4),
            const Icon(Icons.chevron_right, size: 18, color: _muted),
          ],
        ),
      ),
    );
  }

  Widget _cartaoExterno(String titulo, String desc, String url, Color cor) =>
      GestureDetector(
        onTap: () => _abrirUrl(url),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: cor.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: cor.withValues(alpha: 0.45)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      titulo,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w400,
                        color: cor,
                      ),
                    ),
                    Text(
                      desc,
                      style: TextStyle(
                        fontSize: 12,
                        color: cor.withValues(alpha: 0.85),
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.open_in_new, size: 18, color: cor),
            ],
          ),
        ),
      );

  Widget _cartaoErro() => Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: const Color(0xFF451A03).withValues(alpha: 0.45),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: const Color(0xFFF59E0B).withValues(alpha: 0.35),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.balance_outlined,
                  size: 20,
                  color: Color(0xFFF59E0B),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '$_nomeLei, Art. $_numero',
                    style: const TextStyle(
                      fontWeight: FontWeight.w400,
                      color: Colors.white,
                    ),
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: () => _carregar(force: true),
                  icon: const Icon(Icons.refresh, size: 14),
                  label: const Text('Tentar novamente'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Text(
              'O portal oficial do Corpus927 (ENFAM/STJ) está temporariamente instável ou fora do ar. Consulte as decisões e acórdãos para este artigo diretamente nos tribunais:',
              style: TextStyle(fontSize: 13.5, height: 1.5, color: _muted),
            ),
            const SizedBox(height: 14),
            _cartaoExterno(
              'STF',
              'Pesquisar acórdãos no STF',
              buscaExternaJuris('stf', _nomeLei, _numero),
              _azulStf,
            ),
            const SizedBox(height: 10),
            _cartaoExterno(
              'STJ',
              'Pesquisar acórdãos no STJ',
              buscaExternaJuris('stj', _nomeLei, _numero),
              _verde,
            ),
            const SizedBox(height: 10),
            _cartaoExterno(
              'Jusbrasil',
              'Pesquisa unificada em todos os tribunais',
              buscaExternaJuris('jusbrasil', _nomeLei, _numero),
              _muted,
            ),
          ],
        ),
      );

  Widget _cartaoNaoIndexada() => Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: _card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFF26262A)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.balance_outlined, size: 20, color: _verde),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '$_nomeLei, Art. $_numero',
                    style: const TextStyle(
                      fontWeight: FontWeight.w400,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Text(
              'A jurisprudência da Constituição Federal (e de algumas leis) não é indexada pelo Corpus927. Consulte diretamente os portais oficiais do STF e STJ para este artigo:',
              style: TextStyle(fontSize: 13.5, height: 1.5, color: _muted),
            ),
            const SizedBox(height: 14),
            _cartaoExterno(
              'STF',
              'Buscar acórdãos sobre este artigo',
              buscaExternaJuris('stf', _nomeLei, _numero),
              _azulStf,
            ),
            const SizedBox(height: 10),
            _cartaoExterno(
              'STJ',
              'Buscar acórdãos sobre este artigo',
              buscaExternaJuris('stj', _nomeLei, _numero),
              _verde,
            ),
          ],
        ),
      );

  void _abrirCategoria(JurisCategoriaArtigo cat) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: _fundo,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheet) => SizedBox(
          height: MediaQuery.sizeOf(sheetContext).height * 0.90,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 12, 14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              _seloTribunal(cat.tribunal),
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF2E3036),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  '${cat.itens.length} ${cat.itens.length == 1 ? 'item' : 'itens'}',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(
                            cat.label,
                            style: const TextStyle(
                              fontSize: 21,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Fechar',
                      onPressed: () => Navigator.pop(sheetContext),
                      icon: const Icon(Icons.close, color: Colors.white),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, color: Color(0xFF26262A)),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 40),
                  children: [
                    for (final item in cat.itens) ...[
                      _cartaoItemArtigo(cat, item, () => setSheet(() {})),
                      const SizedBox(height: 12),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _cartaoItemArtigo(
    JurisCategoriaArtigo cat,
    JurisItemArtigo item,
    VoidCallback atualizar,
  ) {
    final fav = _favoritos.contains(item.id);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF26262A)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        if (item.titulo.isNotEmpty)
                          Text(
                            item.titulo,
                            style: const TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w400,
                              color: Colors.white,
                            ),
                          ),
                        if (item.situacao.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: _verde.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: _verde.withValues(alpha: 0.35),
                              ),
                            ),
                            child: Text(
                              item.situacao.toUpperCase(),
                              style: const TextStyle(
                                fontSize: 10.5,
                                letterSpacing: 0.6,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF6EE7B7),
                              ),
                            ),
                          ),
                      ],
                    ),
                    if (item.numeroProcesso.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        item.numeroProcesso,
                        style: const TextStyle(fontSize: 12.5, color: _muted),
                      ),
                    ],
                  ],
                ),
              ),
              IconButton(
                tooltip: fav ? 'Remover favorito' : 'Favoritar',
                onPressed: () async {
                  await _alternarFavorito(cat, item);
                  atualizar();
                },
                icon: Icon(
                  fav ? Icons.favorite : Icons.favorite_border,
                  color: fav ? const Color(0xFFEF4444) : _muted,
                ),
              ),
            ],
          ),
          if (item.descricaoFinal.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              item.descricaoFinal,
              style: TextStyle(
                fontSize: 14,
                height: 1.55,
                color: Colors.white.withValues(alpha: 0.85),
              ),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              if (item.teseFinal.isNotEmpty)
                Expanded(
                  child: _botaoItem(
                    'Ver tese',
                    Icons.balance_outlined,
                    _amarelo,
                    Colors.black,
                    () => _abrirDetalhe(cat, item, 'tese'),
                  ),
                ),
              if (item.teseFinal.isNotEmpty && item.ementaFinal.isNotEmpty)
                const SizedBox(width: 8),
              if (item.ementaFinal.isNotEmpty)
                Expanded(
                  child: _botaoItem(
                    'Ver ementa',
                    Icons.description_outlined,
                    const Color(0xFF2A2A2E),
                    Colors.white,
                    () => _abrirDetalhe(cat, item, 'ementa'),
                  ),
                ),
              const SizedBox(width: 8),
              Expanded(
                child: _botaoItem(
                  'Copiar',
                  Icons.copy_outlined,
                  Colors.transparent,
                  Colors.white,
                  () {
                    final txt = [
                      item.titulo,
                      item.situacao,
                      item.numeroProcesso,
                      item.descricaoFinal,
                      if (item.teseFinal.isNotEmpty) 'TESE:\n${item.teseFinal}',
                      if (item.ementaFinal.isNotEmpty)
                        'EMENTA:\n${item.ementaFinal}',
                    ].where((s) => s.isNotEmpty).join('\n\n');
                    _copiar(context, txt);
                  },
                  borda: true,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _botaoItem(
    String rotulo,
    IconData icone,
    Color fundo,
    Color cor,
    VoidCallback onTap, {
    bool borda = false,
  }) =>
      GestureDetector(
        onTap: onTap,
        child: Container(
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: fundo,
            borderRadius: BorderRadius.circular(999),
            border: borda ? Border.all(color: const Color(0xFF333338)) : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icone, size: 16, color: cor),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  rotulo,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w400,
                    color: cor,
                  ),
                ),
              ),
            ],
          ),
        ),
      );

  void _abrirDetalhe(
    JurisCategoriaArtigo cat,
    JurisItemArtigo item,
    String modo,
  ) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: _fundo,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _DetalheJurisArtigo(
        cat: cat,
        item: item,
        modo: modo,
        nomeLei: nomeLeiBonitoJuris(_nomeLei),
        numeroArtigo: _numero,
      ),
    );
  }
}

class _DetalheJurisArtigo extends StatefulWidget {
  const _DetalheJurisArtigo({
    required this.cat,
    required this.item,
    required this.modo,
    required this.nomeLei,
    required this.numeroArtigo,
  });
  final JurisCategoriaArtigo cat;
  final JurisItemArtigo item;
  final String modo;
  final String nomeLei;
  final String numeroArtigo;
  @override
  State<_DetalheJurisArtigo> createState() => _DetalheJurisArtigoState();
}

class _DetalheJurisArtigoState extends State<_DetalheJurisArtigo> {
  String? _explicacao;
  bool _explicando = false;

  bool get _mostraTese =>
      (widget.modo == 'tese' || widget.modo == 'ambos') &&
      widget.item.teseFinal.isNotEmpty;
  bool get _mostraEmenta {
    if (!(widget.modo == 'ementa' || widget.modo == 'ambos')) return false;
    final ementa = widget.item.ementaFinal;
    if (ementa.isEmpty) return false;
    String norm(String s) =>
        s.replaceAll(RegExp(r'\s+'), ' ').trim().toLowerCase();
    return norm(ementa) != norm(widget.item.teseFinal);
  }

  String get _rotulo => widget.modo == 'tese'
      ? 'Tese'
      : (widget.modo == 'ementa' ? 'Ementa' : 'Inteiro teor');

  Future<void> _explicar() async {
    if (_semSupabase) {
      _aviso(context, 'Supabase não configurado nesta build.');
      return;
    }
    setState(() {
      _explicando = true;
      _explicacao = null;
    });
    try {
      final resp = await _db.functions.invoke(
        'jurisprudencia-explicar',
        body: {
          'titulo': widget.item.titulo,
          'categoria': widget.cat.label,
          'tribunal': widget.cat.tribunal,
          'numero_processo': widget.item.numeroProcesso,
          'situacao': widget.item.situacao,
          if (_mostraTese) 'tese': widget.item.teseFinal,
          if (_mostraEmenta) 'ementa': widget.item.ementaFinal,
          'descricao': widget.item.descricaoFinal,
          'lei': widget.nomeLei,
          'artigo': 'Art. ${widget.numeroArtigo}',
        },
      ).timeout(const Duration(seconds: 60));
      final json = _mapaResposta(resp.data);
      if (_txt(json['error']).isNotEmpty) throw StateError(_txt(json['error']));
      if (!mounted) return;
      setState(() {
        _explicacao = _txt(json['explicacao']).isEmpty
            ? 'Sem explicação disponível.'
            : _txt(json['explicacao']);
        _explicando = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _explicando = false);
      _aviso(context, 'Falha ao gerar explicação');
    }
  }

  Future<void> _baixarPdf() async {
    try {
      final bytes = pdfJurisprudenciaVacatio(
        titulo: widget.item.titulo.isEmpty
            ? _rotulo
            : '${widget.item.titulo}, $_rotulo',
        secoes: [
          ('Lei', '${widget.nomeLei}, Art. ${widget.numeroArtigo}'),
          if (widget.item.numeroProcesso.isNotEmpty)
            ('Processo', widget.item.numeroProcesso),
          if (widget.item.descricaoFinal.isNotEmpty)
            ('Descrição', widget.item.descricaoFinal),
          if (_mostraTese) ('Tese', widget.item.teseFinal),
          if (_mostraEmenta) ('Ementa', widget.item.ementaFinal),
          if (widget.item.urlOrigem.isNotEmpty)
            ('Fonte', widget.item.urlOrigem),
        ],
      );
      final nomeArquivo =
          'Jurisprudência - ${widget.nomeLei} - Art. ${widget.numeroArtigo}.pdf'
              .replaceAll(RegExp(r'[\\/:*?"<>|]'), ' ')
              .replaceAll(RegExp(r'\s+'), ' ');
      await SharePlus.instance.share(ShareParams(
        files: [
          XFile.fromData(
            bytes,
            name: nomeArquivo,
            mimeType: 'application/pdf',
          ),
        ],
        // XFile.fromData ignora name na maioria das plataformas,
        // regra 87: fileNameOverrides nomeia de verdade.
        fileNameOverrides: [nomeArquivo],
        text: 'Jurisprudência, ${widget.nomeLei}, Art. ${widget.numeroArtigo}',
      ));
    } catch (_) {
      if (mounted) _aviso(context, 'Falha ao gerar PDF');
    }
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.90,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 12, 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          _seloTribunal(widget.cat.tribunal),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFF2E3036),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              widget.cat.label,
                              style: const TextStyle(
                                fontSize: 11,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          if (item.situacao.isNotEmpty)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: _verde.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: _verde.withValues(alpha: 0.35),
                                ),
                              ),
                              child: Text(
                                item.situacao.toUpperCase(),
                                style: const TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w400,
                                  color: Color(0xFF6EE7B7),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        item.titulo.isEmpty
                            ? _rotulo
                            : '${item.titulo}, $_rotulo',
                        style: const TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      if (item.descricaoFinal.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          item.descricaoFinal,
                          style: TextStyle(
                            fontSize: 14,
                            height: 1.5,
                            color: Colors.white.withValues(alpha: 0.80),
                          ),
                        ),
                      ],
                      if (item.numeroProcesso.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          item.numeroProcesso,
                          style: const TextStyle(fontSize: 12.5, color: _muted),
                        ),
                      ],
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Fechar',
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close, color: Colors.white),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: Color(0xFF26262A)),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
              children: [
                if (_mostraTese) ...[
                  _rotuloSecao('Tese'),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: _card,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFF26262A)),
                    ),
                    child: Text(
                      item.teseFinal,
                      style: TextStyle(
                        fontSize: 15,
                        height: 1.65,
                        color: Colors.white.withValues(alpha: 0.90),
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                ],
                if (_mostraEmenta) ...[
                  _rotuloSecao('Ementa'),
                  Text(
                    item.ementaFinal,
                    style: TextStyle(
                      fontSize: 15,
                      height: 1.65,
                      color: Colors.white.withValues(alpha: 0.90),
                    ),
                  ),
                  const SizedBox(height: 22),
                ],
                if (!_mostraTese && !_mostraEmenta)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 48),
                    child: Text(
                      'Sem conteúdo detalhado disponível.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: _muted),
                    ),
                  ),
                if (_explicando || _explicacao != null) ...[
                  Row(
                    children: [
                      const Icon(
                        Icons.psychology_outlined,
                        size: 16,
                        color: Color(0xFFF59E0B),
                      ),
                      const SizedBox(width: 6),
                      const Text(
                        'EXPLICAÇÃO DA IA',
                        style: TextStyle(
                          fontSize: 11,
                          letterSpacing: 1,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFFFBBF24),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Divider(
                          color:
                              const Color(0xFFF59E0B).withValues(alpha: 0.35),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF59E0B).withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: const Color(0xFFF59E0B).withValues(alpha: 0.35),
                      ),
                    ),
                    child: _explicando && _explicacao == null
                        ? const Row(
                            children: [
                              SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Color(0xFFF59E0B),
                                ),
                              ),
                              SizedBox(width: 10),
                              Text(
                                'A IA está preparando a explicação…',
                                style: TextStyle(fontSize: 13, color: _muted),
                              ),
                            ],
                          )
                        : Text(
                            _explicacao ?? '',
                            style: TextStyle(
                              fontSize: 14,
                              height: 1.6,
                              color: Colors.white.withValues(alpha: 0.90),
                            ),
                          ),
                  ),
                ],
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: Color(0xFF26262A))),
            ),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (item.urlOrigem.isNotEmpty)
                  _acaoDetalhe(
                    'Abrir no site',
                    Icons.open_in_new,
                    () => _abrirUrl(item.urlOrigem),
                  ),
                _acaoDetalhe('Baixar PDF', Icons.download_outlined, _baixarPdf),
                _acaoDetalhe(
                  'Explicar',
                  Icons.psychology_outlined,
                  _explicando ? null : _explicar,
                  fundo: const Color(0xFFFBBF24),
                  cor: const Color(0xFF451A03),
                ),
                _acaoDetalhe('Copiar tudo', Icons.copy_outlined, () {
                  final txt = [
                    item.titulo,
                    item.situacao,
                    item.numeroProcesso,
                    item.descricaoFinal,
                    if (_mostraTese) 'TESE:\n${item.teseFinal}',
                    if (_mostraEmenta) 'EMENTA:\n${item.ementaFinal}',
                  ].where((s) => s.isNotEmpty).join('\n\n');
                  _copiar(context, txt);
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _rotuloSecao(String rotulo) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Row(
          children: [
            Text(
              rotulo.toUpperCase(),
              style: const TextStyle(
                fontSize: 11,
                letterSpacing: 1,
                fontWeight: FontWeight.w600,
                color: _muted,
              ),
            ),
            const SizedBox(width: 10),
            const Expanded(child: Divider(color: Color(0xFF26262A))),
          ],
        ),
      );

  Widget _acaoDetalhe(
    String rotulo,
    IconData icone,
    VoidCallback? onTap, {
    Color? fundo,
    Color cor = Colors.white,
  }) =>
      GestureDetector(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minWidth: 120),
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: fundo ?? Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            border: fundo == null
                ? Border.all(color: const Color(0xFF333338))
                : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icone, size: 16, color: cor),
              const SizedBox(width: 6),
              Text(
                rotulo,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w400,
                  color: cor,
                ),
              ),
            ],
          ),
        ),
      );
}

// ------------------------------------------------------ pesquisas prontas

Widget _painelVerdeJuris({
  required BuildContext context,
  required String etiqueta,
  required String tituloTopo,
  required IconData icone,
  required String titulo,
  String subtitulo = '',
  Widget? busca,
  VoidCallback? onRecarregar,
  bool recarregando = false,
}) {
  return Container(
    decoration: const BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF0E7A55), Color(0xFF0B5C40), Color(0xFF06231A)],
        stops: [0, 0.55, 1],
      ),
      borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
    ),
    child: Column(
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(
            16,
            MediaQuery.paddingOf(context).top + 12,
            16,
            8,
          ),
          child: Row(
            children: [
              BotaoVoltarEstudos(onPressed: () => Navigator.maybePop(context)),
              Expanded(
                child: Column(
                  children: [
                    Text(
                      etiqueta.toUpperCase(),
                      style: TextStyle(
                        fontSize: 10,
                        letterSpacing: 2.4,
                        color: Colors.white.withValues(alpha: 0.70),
                      ),
                    ),
                    Text(
                      tituloTopo.toUpperCase(),
                      style: const TextStyle(
                        fontSize: 18,
                        letterSpacing: 1.2,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
              if (onRecarregar != null)
                GestureDetector(
                  onTap: recarregando ? null : onRecarregar,
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.black.withValues(alpha: 0.25),
                    ),
                    child: recarregando
                        ? const Padding(
                            padding: EdgeInsets.all(12),
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(
                            Icons.refresh,
                            color: Colors.white,
                            size: 18,
                          ),
                  ),
                )
              else
                const SizedBox(width: 44),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
          child: Column(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.25),
                  ),
                ),
                child: Icon(icone, size: 28, color: Colors.white),
              ),
              const SizedBox(height: 12),
              Text(
                titulo,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              if (subtitulo.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  subtitulo,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.white.withValues(alpha: 0.85),
                  ),
                ),
              ],
              if (busca != null) ...[
                const SizedBox(height: 20),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 576),
                  child: busca,
                ),
              ],
            ],
          ),
        ),
      ],
    ),
  );
}

Widget _buscaPainelJuris(
  String dica,
  ValueChanged<String> onChanged,
) =>
    Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        children: [
          Icon(Icons.search,
              size: 18, color: _verdeEscuro.withValues(alpha: 0.70)),
          Expanded(
            child: TextField(
              style: const TextStyle(color: Color(0xFF022C22), fontSize: 14),
              decoration: InputDecoration(
                hintText: dica,
                hintStyle:
                    TextStyle(color: _verdeEscuro.withValues(alpha: 0.50)),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 14,
                ),
              ),
              onChanged: onChanged,
            ),
          ),
        ],
      ),
    );

/// /jurisprudencia/prontas/:tribunal do real.
class TelaPesquisasProntasLista extends StatefulWidget {
  const TelaPesquisasProntasLista({
    super.key,
    required this.tribunal,
    this.carregar,
    this.carregarTema,
    this.carregarAcordaos,
  });
  final String tribunal;
  final CarregarProntas? carregar;
  final CarregarTemaPronto? carregarTema;
  final CarregarAcordaos? carregarAcordaos;
  @override
  State<TelaPesquisasProntasLista> createState() =>
      _TelaPesquisasProntasListaState();
}

class _TelaPesquisasProntasListaState extends State<TelaPesquisasProntasLista> {
  List<PesquisaProntaTema>? _itens;
  String _busca = '';
  final Set<String> _ramosAbertos = {};

  String get _tribunal => widget.tribunal.toUpperCase();

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  Future<void> _carregar() async {
    try {
      final itens = widget.carregar != null
          ? await widget.carregar!()
          : _semSupabase
              ? <PesquisaProntaTema>[]
              : (await _linhas(
                  _db
                      .from('jurisprudencia_prontas')
                      .select('id, tribunal, ramo, assunto, titulo, slug, query_url, ordem')
                      .eq('tribunal', _tribunal)
                      .order('ramo', ascending: true)
                      .order('assunto', ascending: true)
                      .order('ordem', ascending: true)
                      .order('titulo', ascending: true)
                      .limit(1000),
                ))
                  .map(PesquisaProntaTema.deMapa)
                  .toList();
      if (mounted) setState(() => _itens = itens);
    } catch (_) {
      if (mounted) setState(() => _itens = []);
    }
  }

  @override
  Widget build(BuildContext context) {
    final desktop = MediaQuery.sizeOf(context).width >= 1024;
    final margem = desktop ? 56.0 : 16.0;
    final meta = _tribunal == 'STF'
        ? (
            'Pesquisas Prontas, STF',
            'Temas organizados pelo Supremo Tribunal Federal',
          )
        : (
            'Pesquisas Prontas, STJ',
            'Coletâneas temáticas do Superior Tribunal de Justiça',
          );
    final q = _busca.trim().toLowerCase();
    final filtrados = (_itens ?? const <PesquisaProntaTema>[])
        .where(
          (it) =>
              q.isEmpty ||
              it.titulo.toLowerCase().contains(q) ||
              it.ramo.toLowerCase().contains(q) ||
              it.assunto.toLowerCase().contains(q),
        )
        .toList();
    final grupos = agruparProntasPorRamo(filtrados);
    return Scaffold(
      backgroundColor: _fundo,
      body: ListView(
        padding: const EdgeInsets.only(bottom: 96),
        children: [
          _painelVerdeJuris(
            context: context,
            etiqueta: 'Coleções',
            tituloTopo: _tribunal,
            icone: Icons.auto_awesome_outlined,
            titulo: meta.$1.toUpperCase(),
            subtitulo: meta.$2,
            busca: _buscaPainelJuris(
              'Buscar tema ou ramo',
              (v) => setState(() => _busca = v),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(margem, 24, margem, 0),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1024),
                child: _itens == null
                    ? const Padding(
                        padding: EdgeInsets.symmetric(vertical: 64),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                                color: _verde,
                              ),
                            ),
                            SizedBox(width: 10),
                            Text(
                              'Carregando coletâneas…',
                              style: TextStyle(color: _muted),
                            ),
                          ],
                        ),
                      )
                    : grupos.isEmpty
                        ? Container(
                            padding: const EdgeInsets.all(24),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(16),
                              border:
                                  Border.all(color: const Color(0xFF333338)),
                            ),
                            child: Column(
                              children: [
                                const Text(
                                  'Nenhum tema disponível ainda',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w400,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'A coleção de $_tribunal ainda não foi importada. Peça ao administrador para rodar a importação.',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    color: _muted,
                                  ),
                                ),
                              ],
                            ),
                          )
                        : Column(
                            children: [
                              for (final (ramo, itens) in grupos) ...[
                                _grupoRamo(ramo, itens, q.isNotEmpty),
                                const SizedBox(height: 12),
                              ],
                            ],
                          ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _grupoRamo(
    String ramo,
    List<PesquisaProntaTema> itens,
    bool buscando,
  ) {
    final aberto = buscando || _ramosAbertos.contains(ramo);
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF2E3036),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF26262A)),
      ),
      child: Column(
        children: [
          GestureDetector(
            onTap: () => setState(() {
              if (_ramosAbertos.contains(ramo)) {
                _ramosAbertos.remove(ramo);
              } else {
                _ramosAbertos.add(ramo);
              }
            }),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          ramo,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w400,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${itens.length} tema${itens.length == 1 ? '' : 's'}',
                          style: const TextStyle(fontSize: 11.5, color: _muted),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    aberto ? Icons.expand_less : Icons.expand_more,
                    size: 18,
                    color: _muted,
                  ),
                ],
              ),
            ),
          ),
          if (aberto) ...[
            const Divider(height: 1, color: Color(0xFF26262A)),
            for (var i = 0; i < itens.length; i++) ...[
              GestureDetector(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => TelaPesquisaProntaTema(
                      tribunal: _tribunal,
                      slug: itens[i].slug,
                      temaInicial: itens[i],
                      carregarTema: widget.carregarTema,
                      carregarAcordaos: widget.carregarAcordaos,
                    ),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (itens[i].assunto.isNotEmpty)
                              Text(
                                itens[i].assunto.toUpperCase(),
                                style: TextStyle(
                                  fontSize: 10.5,
                                  letterSpacing: 0.8,
                                  fontWeight: FontWeight.w600,
                                  color: _verde.withValues(alpha: 0.85),
                                ),
                              ),
                            Text(
                              itens[i].titulo,
                              style: const TextStyle(
                                fontSize: 13,
                                height: 1.4,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right, size: 18, color: _muted),
                    ],
                  ),
                ),
              ),
              if (i < itens.length - 1)
                const Divider(height: 1, color: Color(0xFF222226)),
            ],
          ],
        ],
      ),
    );
  }
}

/// /jurisprudencia/prontas/:tribunal/:slug do real.
class TelaPesquisaProntaTema extends StatefulWidget {
  const TelaPesquisaProntaTema({
    super.key,
    required this.tribunal,
    required this.slug,
    this.temaInicial,
    this.carregarTema,
    this.carregarAcordaos,
  });
  final String tribunal;
  final String slug;
  final PesquisaProntaTema? temaInicial;
  final CarregarTemaPronto? carregarTema;
  final CarregarAcordaos? carregarAcordaos;
  @override
  State<TelaPesquisaProntaTema> createState() => _TelaPesquisaProntaTemaState();
}

class _TelaPesquisaProntaTemaState extends State<TelaPesquisaProntaTema> {
  PesquisaProntaTema? _tema;
  bool _carregandoTema = true;
  List<AcordaoPronto>? _acordaos;
  bool _carregandoAc = false;
  String? _erroAc;

  String get _tribunal => widget.tribunal.toUpperCase();

  @override
  void initState() {
    super.initState();
    _tema = widget.temaInicial;
    _carregarTema();
  }

  Future<void> _carregarTema() async {
    if (_tema != null) {
      _carregandoTema = false;
      _carregarAcordaos(force: false);
      return;
    }
    try {
      PesquisaProntaTema? tema;
      if (widget.carregarTema != null) {
        tema = await widget.carregarTema!();
      } else if (!_semSupabase) {
        final rows = await _linhas(
          _db
              .from('jurisprudencia_prontas')
              .select('id, tribunal, ramo, assunto, titulo, slug, query_url, ordem')
              .eq('slug', Uri.decodeComponent(widget.slug))
              .limit(1),
        );
        if (rows.isNotEmpty) tema = PesquisaProntaTema.deMapa(rows.first);
      }
      if (!mounted) return;
      setState(() {
        _tema = tema;
        _carregandoTema = false;
      });
      if (tema != null) _carregarAcordaos(force: false);
    } catch (_) {
      if (mounted) setState(() => _carregandoTema = false);
    }
  }

  Future<void> _carregarAcordaos({required bool force}) async {
    final tema = _tema;
    if (tema == null) return;
    setState(() {
      _carregandoAc = true;
      _erroAc = null;
    });
    try {
      final lista = widget.carregarAcordaos != null
          ? await widget.carregarAcordaos!(tema, force: force)
          : await _acordaosReal(tema, force: force);
      if (!mounted) return;
      setState(() {
        _acordaos = lista;
        _carregandoAc = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _erroAc = 'Falha ao carregar acórdãos';
        _acordaos = [];
        _carregandoAc = false;
      });
    }
  }

  Future<List<AcordaoPronto>> _acordaosReal(
    PesquisaProntaTema tema, {
    required bool force,
  }) async {
    if (_semSupabase) return [];
    final resp = await _db.functions.invoke(
      'jurisprudencia-prontas-scrape',
      body: {'pesquisa_id': tema.id, 'force': force},
    ).timeout(const Duration(seconds: 60));
    final json = _mapaResposta(resp.data);
    return [
      for (final a in (json['acordaos'] as List? ?? const []))
        if (a is Map) AcordaoPronto.deMapa(a.cast<String, dynamic>()),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final desktop = MediaQuery.sizeOf(context).width >= 1024;
    final margem = desktop ? 56.0 : 16.0;
    final tema = _tema;
    return Scaffold(
      backgroundColor: _fundo,
      body: ListView(
        padding: const EdgeInsets.only(bottom: 96),
        children: [
          _painelVerdeJuris(
            context: context,
            etiqueta: 'Pesquisa Pronta',
            tituloTopo: _tribunal,
            icone: Icons.auto_awesome_outlined,
            titulo: tema?.titulo ?? '',
            subtitulo: tema == null
                ? ''
                : '${tema.ramo}${tema.assunto.isNotEmpty ? ' · ${tema.assunto}' : ''}'
                    .toUpperCase(),
            onRecarregar:
                tema == null ? null : () => _carregarAcordaos(force: true),
            recarregando: _carregandoAc,
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(margem, 24, margem, 0),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 896),
                child: _conteudo(tema),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _conteudo(PesquisaProntaTema? tema) {
    if (_carregandoTema) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 64),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2.2, color: _verde),
            ),
            SizedBox(width: 10),
            Text('Carregando tema…', style: TextStyle(color: _muted)),
          ],
        ),
      );
    }
    if (tema == null) {
      return Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFF333338)),
        ),
        child: const Column(
          children: [
            Text(
              'Tema não encontrado',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w400,
                color: Colors.white,
              ),
            ),
            SizedBox(height: 6),
            Text(
              'Talvez o link esteja quebrado ou a coletânea tenha sido reimportada.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12.5, color: _muted),
            ),
          ],
        ),
      );
    }
    final acordaos = _acordaos;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.balance_outlined, size: 14, color: _verde),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                '${tema.ramo}${tema.assunto.isNotEmpty ? ' · ${tema.assunto}' : ''}',
                style: const TextStyle(fontSize: 11.5, color: _muted),
              ),
            ),
            if (acordaos != null)
              Text(
                '${acordaos.length} ACÓRDÃO${acordaos.length == 1 ? '' : 'S'}',
                style: const TextStyle(
                  fontSize: 10,
                  letterSpacing: 1,
                  fontWeight: FontWeight.w600,
                  color: _verde,
                ),
              ),
          ],
        ),
        const SizedBox(height: 14),
        if (acordaos == null || (_carregandoAc && acordaos.isEmpty))
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 48),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.2,
                    color: _verde,
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  'Buscando acórdãos no $_tribunal…',
                  style: const TextStyle(fontSize: 13, color: _muted),
                ),
              ],
            ),
          )
        else if (_erroAc != null)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFEF4444).withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: const Color(0xFFEF4444).withValues(alpha: 0.40),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Erro ao carregar acórdãos',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w400,
                    color: Color(0xFFF87171),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _erroAc!,
                  style: const TextStyle(fontSize: 12, color: _muted),
                ),
                const SizedBox(height: 12),
                _botaoVerde(
                  'Tentar novamente',
                  Icons.refresh,
                  () => _carregarAcordaos(force: true),
                ),
              ],
            ),
          )
        else if (acordaos.isEmpty)
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFF333338)),
            ),
            child: Column(
              children: [
                const Text(
                  'Nenhum acórdão extraído',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w400,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Você ainda pode consultar diretamente no portal oficial.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: _muted),
                ),
                const SizedBox(height: 14),
                _botaoVerde(
                  'Abrir no $_tribunal',
                  Icons.open_in_new,
                  () => _abrirUrl(tema.queryUrl),
                ),
              ],
            ),
          )
        else ...[
          Container(
            decoration: BoxDecoration(
              color: const Color(0xFF2E3036),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFF2A2A2E)),
            ),
            child: Column(
              children: [
                for (var i = 0; i < acordaos.length; i++) ...[
                  GestureDetector(
                    onTap: () => _abrirAcordao(acordaos[i]),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  acordaos[i].titulo,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w400,
                                    color: Colors.white,
                                  ),
                                ),
                                if (acordaos[i].relator.isNotEmpty ||
                                    acordaos[i].dataJulgamento.isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Wrap(
                                    spacing: 10,
                                    children: [
                                      if (acordaos[i].relator.isNotEmpty)
                                        _metaAcordao(
                                          Icons.person_outline,
                                          acordaos[i].relator,
                                        ),
                                      if (acordaos[i].dataJulgamento.isNotEmpty)
                                        _metaAcordao(
                                          Icons.calendar_today_outlined,
                                          acordaos[i].dataJulgamento,
                                        ),
                                    ],
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const Icon(
                            Icons.chevron_right,
                            size: 18,
                            color: _muted,
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (i < acordaos.length - 1)
                    const Divider(height: 1, color: Color(0xFF26262A)),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          GestureDetector(
            onTap: () => _abrirUrl(tema.queryUrl),
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFF2A2A2E)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.open_in_new, size: 14, color: _muted),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      'VER TUDO NO PORTAL OFICIAL DO $_tribunal',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        letterSpacing: 0.8,
                        fontWeight: FontWeight.w600,
                        color: _muted,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _metaAcordao(IconData icone, String texto) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icone, size: 11, color: _muted),
          const SizedBox(width: 4),
          Text(texto, style: const TextStyle(fontSize: 10.5, color: _muted)),
        ],
      );

  Widget _botaoVerde(String rotulo, IconData icone, VoidCallback onTap) =>
      GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: const Color(0xFF059669),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icone, size: 13, color: Colors.white),
              const SizedBox(width: 6),
              Text(
                rotulo.toUpperCase(),
                style: const TextStyle(
                  fontSize: 11,
                  letterSpacing: 0.8,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
      );

  void _abrirAcordao(AcordaoPronto acordao) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: _fundo,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      // Regra 546: jurisprudencia ja refinada e guardada, a tela
      // mostra o texto guardado sem chamar funcao de refino.
      builder: (_) => _DetalheAcordaoPronto(acordao: acordao),
    );
  }
}

class _DetalheAcordaoPronto extends StatefulWidget {
  const _DetalheAcordaoPronto({required this.acordao});
  final AcordaoPronto acordao;
  @override
  State<_DetalheAcordaoPronto> createState() => _DetalheAcordaoProntoState();
}

class _DetalheAcordaoProntoState extends State<_DetalheAcordaoPronto> {
  late final AcordaoPronto _acordao = widget.acordao;

  Future<void> _copiarPartes(List<String> partes) async {
    final secoes = secoesAcordaoJuris(_acordao);
    const rotulos = {'ementa': 'EMENTA', 'tema': 'TEMA', 'tese': 'TESE'};
    final texto = partes
        .where((k) => (secoes[k] ?? '').isNotEmpty)
        .map((k) => '${rotulos[k]}\n\n${secoes[k]}')
        .join('\n\n---\n\n');
    if (texto.isEmpty) {
      _aviso(context, 'Nada disponível para copiar');
      return;
    }
    await _copiar(context, texto);
  }

  void _abrirCopiar() {
    final secoes = secoesAcordaoJuris(_acordao);
    final tem = {
      for (final k in ['ementa', 'tema', 'tese'])
        k: (secoes[k] ?? '').isNotEmpty,
    };
    final selecao = {'ementa': false, 'tema': false, 'tese': false};
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: _fundo,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheet) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Copiar acórdão',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w400,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              const Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Escolha uma opção rápida ou marque as partes que deseja copiar.',
                  style: TextStyle(fontSize: 12, color: _muted),
                ),
              ),
              const SizedBox(height: 16),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                childAspectRatio: 3.4,
                children: [
                  for (final (chave, rotulo) in const [
                    ('ementa', 'SÓ A EMENTA'),
                    ('tema', 'SÓ O TEMA'),
                    ('tese', 'SÓ A TESE'),
                    ('all', 'OS TRÊS (EMENTA + TEMA + TESE)'),
                  ])
                    GestureDetector(
                      onTap: (chave == 'all'
                              ? tem.values.any((v) => v)
                              : tem[chave]!)
                          ? () {
                              Navigator.pop(sheetContext);
                              _copiarPartes(
                                chave == 'all'
                                    ? [
                                        for (final k in [
                                          'ementa',
                                          'tema',
                                          'tese',
                                        ])
                                          if (tem[k]!) k,
                                      ]
                                    : [chave],
                              );
                            }
                          : null,
                      child: Container(
                        alignment: Alignment.center,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        decoration: BoxDecoration(
                          color: const Color(0xFF2E3036),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: const Color(0xFF2A2A2E)),
                        ),
                        child: Text(
                          rotulo,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 10.5,
                            letterSpacing: 0.6,
                            fontWeight: FontWeight.w600,
                            color: (chave == 'all'
                                    ? tem.values.any((v) => v)
                                    : tem[chave]!)
                                ? Colors.white
                                : _muted.withValues(alpha: 0.45),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              const Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'OU SELECIONE O QUE QUISER',
                  style: TextStyle(
                    fontSize: 10,
                    letterSpacing: 1,
                    fontWeight: FontWeight.w600,
                    color: _verde,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              for (final k in ['ementa', 'tema', 'tese']) ...[
                GestureDetector(
                  onTap: tem[k]!
                      ? () => setSheet(() => selecao[k] = !selecao[k]!)
                      : null,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF2E3036),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFF2A2A2E)),
                    ),
                    child: Row(
                      children: [
                        Checkbox(
                          value: selecao[k],
                          onChanged: tem[k]!
                              ? (v) => setSheet(() => selecao[k] = v ?? false)
                              : null,
                          activeColor: _verde,
                        ),
                        Text(
                          k.toUpperCase(),
                          style: TextStyle(
                            fontSize: 11,
                            letterSpacing: 0.8,
                            fontWeight: FontWeight.w600,
                            color: tem[k]!
                                ? Colors.white
                                : _muted.withValues(alpha: 0.45),
                          ),
                        ),
                        if (!tem[k]!) ...[
                          const Spacer(),
                          const Text(
                            'indisponível',
                            style: TextStyle(fontSize: 10, color: _muted),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 6),
              ],
              const SizedBox(height: 8),
              GestureDetector(
                onTap: selecao.values.any((v) => v)
                    ? () {
                        Navigator.pop(sheetContext);
                        _copiarPartes([
                          for (final k in ['ementa', 'tema', 'tese'])
                            if (selecao[k]! && tem[k]!) k,
                        ]);
                      }
                    : null,
                child: Container(
                  height: 48,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: selecao.values.any((v) => v)
                        ? const Color(0xFF059669)
                        : const Color(0xFF1A1A1C),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.check,
                        size: 16,
                        color: selecao.values.any((v) => v)
                            ? Colors.white
                            : _muted,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'COPIAR SELEÇÃO',
                        style: TextStyle(
                          fontSize: 12,
                          letterSpacing: 0.8,
                          fontWeight: FontWeight.w600,
                          color: selecao.values.any((v) => v)
                              ? Colors.white
                              : _muted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final a = _acordao;
    final ementa = a.ementaRefinada.isNotEmpty ? a.ementaRefinada : a.ementa;
    final observacao =
        a.observacaoRefinada.isNotEmpty ? a.observacaoRefinada : a.observacao;
    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.85,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  a.titulo,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w400,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 12,
                  runSpacing: 4,
                  children: [
                    if (a.orgao.isNotEmpty)
                      _meta(Icons.apartment_outlined, a.orgao),
                    if (a.relator.isNotEmpty)
                      _meta(Icons.person_outline, a.relator),
                    if (a.dataJulgamento.isNotEmpty)
                      _meta(Icons.calendar_today_outlined, a.dataJulgamento),
                  ],
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: Color(0xFF26262A)),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
              children: [
                if (ementa.isNotEmpty)
                  _blocoTexto(
                    'Ementa',
                    ementa,
                    selo:
                        a.ementaRefinada.isNotEmpty ? 'Refinado por IA' : null,
                  ),
                if (observacao.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  _blocoTexto('Observação', observacao),
                ],
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: Color(0xFF26262A))),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _acaoAcordao(
                    'Inteiro teor',
                    Icons.description_outlined,
                    const Color(0xFF059669),
                    Colors.white,
                    a.urlInteiroTeor.isEmpty
                        ? null
                        : () => _abrirUrl(a.urlInteiroTeor),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _acaoAcordao(
                    'Baixar PDF',
                    Icons.file_download_outlined,
                    const Color(0xFFEF4444),
                    Colors.white,
                    a.pdfFinal.isEmpty ? null : () => _abrirUrl(a.pdfFinal),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _acaoAcordao(
                    'Copiar',
                    Icons.copy_outlined,
                    const Color(0xFFF59E0B),
                    Colors.black,
                    _abrirCopiar,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _meta(IconData icone, String texto) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icone, size: 12, color: _muted),
          const SizedBox(width: 4),
          Text(texto, style: const TextStyle(fontSize: 11, color: _muted)),
        ],
      );

  Widget _blocoTexto(String rotulo, String texto, {String? selo}) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF2E3036),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFF26262A)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  rotulo.toUpperCase(),
                  style: const TextStyle(
                    fontSize: 10,
                    letterSpacing: 1,
                    fontWeight: FontWeight.w600,
                    color: _verde,
                  ),
                ),
                const Spacer(),
                if (selo != null)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: _verde.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.auto_fix_high_outlined,
                          size: 10,
                          color: Color(0xFF34D399),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          selo.toUpperCase(),
                          style: const TextStyle(
                            fontSize: 9,
                            letterSpacing: 0.6,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF34D399),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            textoRicoJuris(texto),
          ],
        ),
      );

  Widget _acaoAcordao(
    String rotulo,
    IconData icone,
    Color fundo,
    Color cor,
    VoidCallback? onTap,
  ) =>
      GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: onTap == null ? const Color(0xFF1A1A1C) : fundo,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icone, size: 16, color: onTap == null ? _muted : cor),
              const SizedBox(height: 4),
              Text(
                rotulo.toUpperCase(),
                style: TextStyle(
                  fontSize: 10,
                  letterSpacing: 0.8,
                  fontWeight: FontWeight.w600,
                  color: onTap == null ? _muted : cor,
                ),
              ),
            ],
          ),
        ),
      );
}

// ------------------------------------------------------------------- teses

/// /jurisprudencia/teses-stj e /jurisprudencia/teses-stf do real,
/// com as teses de cada edicao abrindo na folha da edicao.
class TelaTesesTribunal extends StatefulWidget {
  const TelaTesesTribunal({
    super.key,
    required this.tribunal,
    this.carregarEdicoes,
    this.carregarItens,
  });
  final String tribunal;
  final CarregarEdicoesTeses? carregarEdicoes;
  final CarregarItensTeses? carregarItens;
  @override
  State<TelaTesesTribunal> createState() => _TelaTesesTribunalState();
}

class _TelaTesesTribunalState extends State<TelaTesesTribunal> {
  List<TeseEdicao>? _edicoes;
  String _busca = '';

  String get _tribunal => widget.tribunal.toUpperCase();
  bool get _stj => _tribunal == 'STJ';
  Color get _cor => _stj ? _violetaStj : _ceuStf;
  List<Color> get _gradiente => _stj
      ? const [Color(0xFF7C3AED), Color(0xFF5B21B6), Color(0xFF2E1065)]
      : const [Color(0xFF0284C7), Color(0xFF075985), Color(0xFF082F49)];

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  Future<void> _carregar() async {
    try {
      final edicoes = widget.carregarEdicoes != null
          ? await widget.carregarEdicoes!()
          : _semSupabase
              ? <TeseEdicao>[]
              : (await _linhas(
                  _db
                      .from('jurisprudencia_teses_edicoes')
                      .select(
                        'id, tribunal, edicao, titulo, ramo, data_publicacao, total_teses',
                      )
                      .eq('tribunal', _tribunal)
                      .order('edicao', ascending: false)
                      .limit(500),
                ))
                  .map(TeseEdicao.deMapa)
                  .toList();
      if (mounted) setState(() => _edicoes = edicoes);
    } catch (_) {
      if (mounted) setState(() => _edicoes = []);
    }
  }

  @override
  Widget build(BuildContext context) {
    final desktop = MediaQuery.sizeOf(context).width >= 1024;
    final margem = desktop ? 56.0 : 16.0;
    final q = _busca.trim().toLowerCase();
    final filtradas = (_edicoes ?? const <TeseEdicao>[])
        .where(
          (e) =>
              q.isEmpty ||
              e.titulo.toLowerCase().contains(q) ||
              e.ramo.toLowerCase().contains(q) ||
              '${e.edicao}'.contains(q),
        )
        .toList();
    return Scaffold(
      backgroundColor: _fundo,
      body: ListView(
        padding: const EdgeInsets.only(bottom: 96),
        children: [
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: _gradiente,
                stops: const [0, 0.55, 1],
              ),
              borderRadius: const BorderRadius.vertical(
                bottom: Radius.circular(36),
              ),
            ),
            child: Column(
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    16,
                    MediaQuery.paddingOf(context).top + 12,
                    16,
                    8,
                  ),
                  child: Row(
                    children: [
                      BotaoVoltarEstudos(onPressed: () => Navigator.maybePop(context)),
                      Expanded(
                        child: Column(
                          children: [
                            Text(
                              'JURISPRUDÊNCIA',
                              style: TextStyle(
                                fontSize: 10,
                                letterSpacing: 2.4,
                                color: Colors.white.withValues(alpha: 0.70),
                              ),
                            ),
                            Text(
                              'TESES DO $_tribunal',
                              style: const TextStyle(
                                fontSize: 18,
                                letterSpacing: 1.2,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 48),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
                  child: Column(
                    children: [
                      Container(
                        width: 64,
                        height: 64,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.25),
                          ),
                        ),
                        child: Icon(
                          _stj
                              ? Icons.balance_outlined
                              : Icons.account_balance_outlined,
                          size: 32,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'JURISPRUDÊNCIA EM TESES',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 24,
                          letterSpacing: 1,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _stj
                            ? 'Superior Tribunal de Justiça, teses consolidadas por edição'
                            : 'Supremo Tribunal Federal, teses consolidadas por edição',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.white.withValues(alpha: 0.85),
                        ),
                      ),
                      const SizedBox(height: 20),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 576),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.95),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.search,
                                size: 18,
                                color: Colors.black.withValues(alpha: 0.60),
                              ),
                              Expanded(
                                child: TextField(
                                  style: const TextStyle(
                                    color: Colors.black,
                                    fontSize: 14,
                                  ),
                                  decoration: InputDecoration(
                                    hintText:
                                        'Buscar edição ou ramo do direito',
                                    hintStyle: TextStyle(
                                      color: Colors.black.withValues(
                                        alpha: 0.50,
                                      ),
                                    ),
                                    border: InputBorder.none,
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 14,
                                    ),
                                  ),
                                  onChanged: (v) => setState(() => _busca = v),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(margem, 24, margem, 0),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1152),
                child: _edicoes == null
                    ? const Padding(
                        padding: EdgeInsets.symmetric(vertical: 64),
                        child: Center(
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: _verde,
                          ),
                        ),
                      )
                    : filtradas.isEmpty
                        ? const Padding(
                            padding: EdgeInsets.symmetric(vertical: 40),
                            child: Text(
                              'Nenhuma edição publicada ainda.',
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 13.5, color: _muted),
                            ),
                          )
                        : desktop
                            ? GridView.count(
                                crossAxisCount: 2,
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                mainAxisSpacing: 14,
                                crossAxisSpacing: 14,
                                childAspectRatio: 4.6,
                                children: [
                                  for (final ed in filtradas) _cartaoEdicao(ed),
                                ],
                              )
                            : Column(
                                children: [
                                  for (final ed in filtradas) ...[
                                    _cartaoEdicao(ed),
                                    const SizedBox(height: 12),
                                  ],
                                ],
                              ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _cartaoEdicao(TeseEdicao ed) => GestureDetector(
        onTap: () => _abrirEdicao(ed),
        child: Container(
          decoration: BoxDecoration(
            color: const Color(0xFF2E3036),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFF26262A)),
          ),
          child: Row(
            children: [
              Container(
                width: 82,
                height: 86,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: _gradiente,
                  ),
                  borderRadius: const BorderRadius.horizontal(
                    left: Radius.circular(16),
                  ),
                ),
                child: Stack(
                  children: [
                    const Center(
                      child: Icon(
                        Icons.checklist_outlined,
                        size: 32,
                        color: Colors.white,
                      ),
                    ),
                    Positioned(
                      left: 6,
                      bottom: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.60),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          'n. ${ed.edicao}',
                          style: const TextStyle(
                            fontSize: 9,
                            letterSpacing: 0.8,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        ed.titulo,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14,
                          height: 1.3,
                          fontWeight: FontWeight.w400,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${ed.ramo.isNotEmpty ? '${ed.ramo} · ' : ''}${ed.totalTeses} tese${ed.totalTeses == 1 ? '' : 's'}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12, color: _muted),
                      ),
                    ],
                  ),
                ),
              ),
              Container(
                width: 36,
                height: 36,
                margin: const EdgeInsets.only(right: 12),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFF2E3036),
                  border: Border.all(color: const Color(0xFF2A2A2E)),
                ),
                child: const Icon(
                  Icons.chevron_right,
                  size: 18,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
      );

  void _abrirEdicao(TeseEdicao ed) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: _fundo,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _FolhaEdicaoTeses(
        tribunal: _tribunal,
        edicao: ed,
        cor: _cor,
        carregarItens: widget.carregarItens,
      ),
    );
  }
}

class _FolhaEdicaoTeses extends StatefulWidget {
  const _FolhaEdicaoTeses({
    required this.tribunal,
    required this.edicao,
    required this.cor,
    this.carregarItens,
  });
  final String tribunal;
  final TeseEdicao edicao;
  final Color cor;
  final CarregarItensTeses? carregarItens;
  @override
  State<_FolhaEdicaoTeses> createState() => _FolhaEdicaoTesesState();
}

class _FolhaEdicaoTesesState extends State<_FolhaEdicaoTeses> {
  List<TeseItem>? _itens;
  String _busca = '';

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  Future<void> _carregar() async {
    try {
      final itens = widget.carregarItens != null
          ? await widget.carregarItens!(widget.edicao)
          : _semSupabase
              ? <TeseItem>[]
              : (await _linhas(
                  _db
                      .from('jurisprudencia_teses_itens')
                      .select('id, edicao_id, edicao, numero, tese, julgados')
                      .eq('tribunal', widget.tribunal)
                      .eq('edicao', widget.edicao.edicao)
                      .order('numero', ascending: true)
                      .limit(1000),
                ))
                  .map(TeseItem.deMapa)
                  .toList();
      if (mounted) setState(() => _itens = itens);
    } catch (_) {
      if (mounted) setState(() => _itens = []);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ed = widget.edicao;
    final q = _busca.trim().toLowerCase();
    final filtrados = (_itens ?? const <TeseItem>[])
        .where(
          (i) =>
              q.isEmpty ||
              i.tese.toLowerCase().contains(q) ||
              i.julgados.toLowerCase().contains(q),
        )
        .toList();
    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.92,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: Column(
              children: [
                Row(
                  children: [
                    IconButton(
                      tooltip: 'Fechar',
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close, color: Colors.white),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'EDIÇÃO N. ${ed.edicao}${ed.ramo.isNotEmpty ? ' · ${ed.ramo.toUpperCase()}' : ''}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 10,
                              letterSpacing: 1.2,
                              fontWeight: FontWeight.w600,
                              color: _muted,
                            ),
                          ),
                          Text(
                            ed.titulo,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w400,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: widget.cor.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: widget.cor.withValues(alpha: 0.40),
                        ),
                      ),
                      child: Text(
                        '${ed.totalTeses} teses',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w400,
                          color: widget.cor,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  style: const TextStyle(color: Colors.white, fontSize: 14),
                  decoration: InputDecoration(
                    hintText: 'Buscar nesta edição…',
                    hintStyle: TextStyle(
                      color: Colors.white.withValues(alpha: 0.45),
                    ),
                    prefixIcon: const Icon(
                      Icons.search,
                      size: 18,
                      color: _muted,
                    ),
                    filled: true,
                    fillColor: const Color(0xFF2E3036),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(999),
                      borderSide: const BorderSide(color: Color(0xFF2A2A2E)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(999),
                      borderSide: const BorderSide(color: Color(0xFF2A2A2E)),
                    ),
                    contentPadding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                  onChanged: (v) => setState(() => _busca = v),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: Color(0xFF26262A)),
          Expanded(
            child: _itens == null
                ? const Center(
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: _verde,
                    ),
                  )
                : filtrados.isEmpty
                    ? const Center(
                        child: Text(
                          'Nenhuma tese encontrada.',
                          style: TextStyle(fontSize: 13.5, color: _muted),
                        ),
                      )
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(12, 12, 12, 40),
                        children: [
                          for (final item in filtrados) ...[
                            _CartaoTese(item: item, cor: widget.cor),
                            const SizedBox(height: 8),
                          ],
                        ],
                      ),
          ),
        ],
      ),
    );
  }
}

class _CartaoTese extends StatefulWidget {
  const _CartaoTese({required this.item, required this.cor});
  final TeseItem item;
  final Color cor;
  @override
  State<_CartaoTese> createState() => _CartaoTeseState();
}

class _CartaoTeseState extends State<_CartaoTese> {
  bool _aberto = false;
  bool _copiado = false;

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF2E3036),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF26262A)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(
                  item.numero.toString().padLeft(2, '0'),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w400,
                    color: widget.cor,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  item.tese,
                  style: const TextStyle(
                    fontSize: 13.5,
                    height: 1.4,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              GestureDetector(
                onTap: () async {
                  await Clipboard.setData(
                    ClipboardData(text: '${item.numero}. ${item.tese}'),
                  );
                  if (!mounted) return;
                  setState(() => _copiado = true);
                  Future<void>.delayed(const Duration(milliseconds: 1500), () {
                    if (mounted) setState(() => _copiado = false);
                  });
                },
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: Color(0xFF2E3036),
                  ),
                  child: Icon(
                    _copiado ? Icons.check : Icons.copy_outlined,
                    size: 14,
                    color: _copiado ? _verde : Colors.white,
                  ),
                ),
              ),
            ],
          ),
          if (item.julgados.isNotEmpty) ...[
            const SizedBox(height: 8),
            GestureDetector(
              onTap: () => setState(() => _aberto = !_aberto),
              child: Text(
                (_aberto ? 'Ocultar julgados' : 'Ver julgados').toUpperCase(),
                style: const TextStyle(
                  fontSize: 11,
                  letterSpacing: 1.2,
                  fontWeight: FontWeight.w600,
                  color: _muted,
                ),
              ),
            ),
            if (_aberto) ...[
              const SizedBox(height: 8),
              const Divider(height: 1, color: Color(0xFF26262A)),
              const SizedBox(height: 8),
              Text(
                item.julgados,
                style: const TextStyle(
                  fontSize: 12,
                  height: 1.6,
                  color: _muted,
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}
