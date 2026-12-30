import 'registro_erros.dart';
import 'motion_estudo_estudos.dart';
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
import 'google_servicos.dart';
import 'google_leitura.dart';
import 'google_lugares.dart';
import 'videoaula_artigo.dart';
import 'busca_buraco_negro.dart';
import 'busca_universal.dart';
import 'conteudo_remoto.dart';
import 'deep_links.dart';
import 'compartilhado.dart';
import 'inicio.dart';
import 'pdf_abertura_progressiva.dart';
import 'player_global.dart';
import 'player_notificacao.dart';
import 'numero_artigo_helper.dart';
import 'conta_servicos.dart';
import 'desktop_promo.dart';
import 'desktop_vacatio.dart';
import 'ferramentas_carrossel.dart';
import 'design_vacatio.dart';
import 'login.dart';
import 'onboarding.dart';
import 'player_audio.dart';
import 'notificacoes_central.dart';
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


/// Anotacoes da conta, convertidas de Anotacoes.tsx e NovaAnotacaoSheet
/// do Vacatio real: le e grava em artigos_anotacoes no Supabase,
/// agrupamento por lei, filtro, criar em categoria, lei e artigo,
/// excluir com desfazer e clique abrindo o artigo.
class AnotacaoContaVacatio {
  const AnotacaoContaVacatio({
    required this.id,
    required this.tabela,
    required this.numeroArtigo,
    required this.texto,
    required this.atualizadaEm,
    this.artigoId = '',
  });
  final String id;
  final String tabela;
  final String numeroArtigo;
  final String texto;
  final DateTime atualizadaEm;
  final String artigoId;

  factory AnotacaoContaVacatio.deMapa(Map<String, dynamic> m) =>
      AnotacaoContaVacatio(
        id: '${m['id'] ?? ''}',
        tabela: '${m['tabela_codigo'] ?? ''}',
        numeroArtigo: '${m['numero_artigo'] ?? ''}',
        texto: '${m['anotacao'] ?? ''}',
        atualizadaEm:
            DateTime.tryParse('${m['updated_at'] ?? ''}') ?? DateTime.now(),
        artigoId: '${m['artigo_id'] ?? ''}',
      );

  Map<String, dynamic> paraInsert(String userId) => {
        if (id.isNotEmpty) 'id': id,
        'tabela_codigo': tabela,
        'numero_artigo': numeroArtigo,
        'artigo_id':
            artigoId.isEmpty ? '$tabela::$numeroArtigo' : artigoId,
        'anotacao': texto,
        'user_id': userId,
      };
}

abstract class FonteAnotacoesVacatio {
  Future<List<AnotacaoContaVacatio>> listar();
  Future<void> criar(AnotacaoContaVacatio anotacao);
  Future<void> excluir(AnotacaoContaVacatio anotacao);
  Future<void> restaurar(AnotacaoContaVacatio anotacao);
}

class FonteAnotacoesSupabase implements FonteAnotacoesVacatio {
  SupabaseClient get _db => Supabase.instance.client;
  String? get _userId =>
      supabaseAnonKey.isEmpty ? null : _db.auth.currentUser?.id;

  @override
  Future<List<AnotacaoContaVacatio>> listar() async {
    final uid = _userId;
    if (uid == null) return const [];
    // Paginado: sem range, o teto do PostgREST cortava a
    // lista de anotacoes em silencio.
    final anotacoes = <AnotacaoContaVacatio>[];
    const passo = 400;
    for (var inicio = 0; ; inicio += passo) {
      final dados = await _db
          .from('artigos_anotacoes')
          .select(
              'id, tabela_codigo, numero_artigo, artigo_id, anotacao, updated_at')
          .eq('user_id', uid)
          .order('updated_at', ascending: false)
          .order('id', ascending: false)
          .range(inicio, inicio + passo - 1);
      final lote = dados as List;
      anotacoes.addAll([
        for (final linha in lote)
          AnotacaoContaVacatio.deMapa(
              Map<String, dynamic>.from(linha as Map)),
      ]);
      if (lote.length < passo) break;
    }
    return anotacoes;
  }

  @override
  Future<void> criar(AnotacaoContaVacatio anotacao) async {
    final uid = _userId;
    if (uid == null) throw StateError('sem-login');
    await _db.from('artigos_anotacoes').insert(anotacao.paraInsert(uid));
  }

  @override
  Future<void> excluir(AnotacaoContaVacatio anotacao) async {
    await _db.from('artigos_anotacoes').delete().eq('id', anotacao.id);
  }

  @override
  Future<void> restaurar(AnotacaoContaVacatio anotacao) => criar(anotacao);
}

/// Sincroniza a anotacao do artigo aberto com a conta. Sem login,
/// devolve false e o aparelho continua sendo a copia local.
Future<bool> sincronizarAnotacaoArtigoVacatio(
    Lei lei, Artigo artigo, String texto) async {
  if (supabaseAnonKey.isEmpty) return false;
  final db = Supabase.instance.client;
  final uid = db.auth.currentUser?.id;
  if (uid == null) return false;
  final numero = artigo.numero.replaceAll('Art.', '').trim();
  try {
    await db.from('artigos_anotacoes').delete()
        .eq('user_id', uid)
        .eq('tabela_codigo', lei.tabela)
        .eq('numero_artigo', numero);
    if (texto.trim().isNotEmpty) {
      await db.from('artigos_anotacoes').insert({
        'tabela_codigo': lei.tabela,
        'numero_artigo': numero,
        'artigo_id': '${lei.tabela}::$numero',
        'anotacao': texto.trim(),
        'user_id': uid,
      });
    }
    return true;
  } catch (_) {
    return false;
  }
}

Future<String?> lerAnotacaoArtigoContaVacatio(
    Lei lei, Artigo artigo) async {
  if (supabaseAnonKey.isEmpty) return null;
  final db = Supabase.instance.client;
  final uid = db.auth.currentUser?.id;
  if (uid == null) return null;
  final numero = artigo.numero.replaceAll('Art.', '').trim();
  try {
    final dados = await db
        .from('artigos_anotacoes')
        .select('anotacao')
        .eq('user_id', uid)
        .eq('tabela_codigo', lei.tabela)
        .eq('numero_artigo', numero)
        .order('updated_at', ascending: false)
        .limit(1);
    final lista = dados as List;
    if (lista.isEmpty) return null;
    return '${(lista.first as Map)['anotacao'] ?? ''}';
  } catch (_) {
    return null;
  }
}

class TelaAnotacoesVacatio extends StatefulWidget {
  const TelaAnotacoesVacatio({super.key, this.fonte, this.iniciais});
  final FonteAnotacoesVacatio? fonte;
  final List<AnotacaoContaVacatio>? iniciais;
  @override
  State<TelaAnotacoesVacatio> createState() => _TelaAnotacoesVacatioState();
}

class _TelaAnotacoesVacatioState extends State<TelaAnotacoesVacatio> {
  late final FonteAnotacoesVacatio _fonte =
      widget.fonte ?? FonteAnotacoesSupabase();
  List<AnotacaoContaVacatio> _itens = const [];
  bool _carregando = true;
  String _filtro = '';
  static const _ambar = Color(0xFFF59E0B);

  @override
  void initState() {
    super.initState();
    if (widget.iniciais != null) {
      _itens = widget.iniciais!;
      _carregando = false;
    } else {
      _carregar();
    }
  }

  Future<void> _carregar() async {
    try {
      final lista = await _fonte.listar();
      if (mounted) {
        setState(() {
          _itens = lista;
          _carregando = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _carregando = false);
    }
  }

  Lei? _leiDaTabela(String tabela) {
    for (final lei in catalogoInicial) {
      if (lei.tabela == tabela) return lei;
    }
    return null;
  }

  List<AnotacaoContaVacatio> get _filtradas {
    final termo = normalizarBuscaLei(_filtro);
    if (termo.isEmpty) return _itens;
    return _itens.where((a) {
      final lei = _leiDaTabela(a.tabela);
      return normalizarBuscaLei(
              '${lei?.nome ?? a.tabela} ${lei?.sigla ?? ''} ${a.numeroArtigo} ${a.texto}')
          .contains(termo);
    }).toList();
  }

  Future<void> _abrir(AnotacaoContaVacatio anotacao) async {
    final lei = _leiDaTabela(anotacao.tabela);
    if (lei == null) return;
    final artigos = await LeisEmbutidas.carregar(lei);
    if (!mounted) return;
    final alvo = normalizarBuscaLei(anotacao.numeroArtigo)
        .replaceAll('º', '')
        .replaceAll('.', '');
    Artigo? artigo;
    for (final a in artigos) {
      final numero = normalizarBuscaLei(a.numero.replaceAll('Art.', ''))
          .replaceAll('º', '')
          .replaceAll('.', '')
          .trim();
      if (numero == alvo.trim()) {
        artigo = a;
        break;
      }
    }
    if (artigo == null) {
      Navigator.push(context,
          MaterialPageRoute(builder: (_) => TelaLeiAberta(lei: lei)));
      return;
    }
    abrirArtigoFolhaVacatio(context, lei, artigo, artigos);
  }

  Future<void> _excluir(AnotacaoContaVacatio anotacao) async {
    final indice = _itens.indexOf(anotacao);
    setState(() => _itens = [..._itens]..remove(anotacao));
    try {
      await _fonte.excluir(anotacao);
    } catch (_) {
      if (mounted) {
        setState(() => _itens = [..._itens]..insert(indice, anotacao));
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Não foi possível excluir.')));
      }
      return;
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: const Text('Anotação excluída.'),
      action: SnackBarAction(
        label: 'Desfazer',
        onPressed: () async {
          await _fonte.restaurar(anotacao);
          if (mounted) {
            setState(() => _itens = [..._itens]
              ..insert(indice.clamp(0, _itens.length), anotacao));
          }
        },
      ),
    ));
  }

  Future<void> _nova() async {
    final criada = await showModalBottomSheet<AnotacaoContaVacatio>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _FolhaNovaAnotacaoVacatio(),
    );
    if (criada == null) return;
    try {
      await _fonte.criar(criada);
      await _carregar();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Anotação salva!')));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Entre na sua conta para salvar a anotação.')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final desktop = MediaQuery.sizeOf(context).width >= 1024;
    final filtradas = _filtradas;
    final grupos = <String, List<AnotacaoContaVacatio>>{};
    for (final a in filtradas) {
      (grupos[a.tabela] ??= []).add(a);
    }
    return Scaffold(
      appBar: AppBar(
        leadingWidth: desktop ? null : larguraLeadingBotaoVoltarEstudos,
        leading: desktop
            ? null
            : leadingBotaoVoltarEstudos(onPressed: () => Navigator.maybePop(context)),
        title: Row(children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
                color: _ambar.withValues(alpha: .15),
                shape: BoxShape.circle),
            child: const Icon(Icons.sticky_note_2_outlined,
                color: _ambar, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                const Text('Minhas anotações',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style:
                        TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                Text(
                    '${_itens.length} ${_itens.length == 1 ? 'item' : 'itens'}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style:
                        const TextStyle(fontSize: 12, color: corMutedTexto)),
              ])),
        ]),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _nova,
        backgroundColor: _ambar,
        foregroundColor: Colors.white,
        tooltip: 'Nova anotação',
        child: const Icon(Icons.add),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: desktop ? 1024 : 672),
          child: _carregando
              ? const Center(child: CircularProgressIndicator(color: _ambar))
              : ListView(
                  padding: EdgeInsets.fromLTRB(
                      desktop ? 24 : 16, 16, desktop ? 24 : 16, 112),
                  children: [
                    TextField(
                      onChanged: (v) => setState(() => _filtro = v),
                      decoration: const InputDecoration(
                        hintText: 'Filtrar anotações',
                        prefixIcon: Icon(Icons.search, size: 20),
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Motion studio: paragrafos em foco com os
                    // textos reais das anotacoes filtradas.
                    if (filtradas.any((a) => a.texto.isNotEmpty)) ...[
                      ParagrafosFocoMotion(
                        paragrafos: [
                          for (final a in filtradas
                              .where((a) => a.texto.isNotEmpty)
                              .take(8))
                            a.texto,
                        ],
                        atual: null,
                        onFocar: (_) {},
                        altura: 260,
                        estilo: const TextStyle(
                            fontSize: 15, height: 1.55, color: Colors.white),
                      ),
                      const SizedBox(height: 16),
                    ],
                    if (filtradas.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 80),
                        child: Column(children: [
                          // Motion studio: pasta recebendo as
                          // anotacoes que ainda vao chegar.
                          PastaRecebendoMotion(
                            itens: const [
                              Icon(Icons.sticky_note_2_outlined,
                                  size: 40, color: Color(0xFFF59E0B)),
                              Icon(Icons.menu_book_outlined,
                                  size: 40, color: Colors.white70),
                            ],
                            rotulo: const Text('Suas anotações',
                                style: TextStyle(color: Colors.white)),
                            rotuloSemantico: 'Pasta de anotações',
                          ),
                          const SizedBox(height: 12),
                          const Text('Nenhuma anotação ainda.',
                              style: TextStyle(color: corMutedTexto)),
                          const SizedBox(height: 4),
                          const Text(
                              'Toque no ícone de anotação em qualquer artigo para começar.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                  fontSize: 12, color: corMutedTexto)),
                        ]),
                      ),
                    for (final entrada in grupos.entries) ...[
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Text(
                          '${(_leiDaTabela(entrada.key)?.nome ?? entrada.key).toUpperCase()} · ${entrada.value.length}',
                          style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              letterSpacing: .8,
                              color: corMutedTexto),
                        ),
                      ),
                      for (final a in entrada.value)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Dismissible(
                            key: ValueKey(a.id.isEmpty
                                ? '${a.tabela}-${a.numeroArtigo}-${a.texto}'
                                : a.id),
                            direction: DismissDirection.endToStart,
                            background: Container(
                              alignment: Alignment.centerRight,
                              padding: const EdgeInsets.only(right: 20),
                              decoration: BoxDecoration(
                                  color: corPrincipal,
                                  borderRadius: BorderRadius.circular(16)),
                              child: const Icon(Icons.delete_outline,
                                  color: Colors.white),
                            ),
                            onDismissed: (_) => _excluir(a),
                            child: Card(
                              margin: EdgeInsets.zero,
                              child: InkWell(
                                borderRadius: BorderRadius.circular(16),
                                onTap: () => _abrir(a),
                                child: Padding(
                                  padding: const EdgeInsets.all(14),
                                  child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Container(
                                          width: 44,
                                          height: 44,
                                          decoration: BoxDecoration(
                                              color: _ambar.withValues(
                                                  alpha: .15),
                                              borderRadius:
                                                  BorderRadius.circular(12)),
                                          child: const Icon(
                                              Icons.sticky_note_2_outlined,
                                              color: _ambar,
                                              size: 20),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                    a.numeroArtigo == 'geral'
                                                        ? 'Anotação geral'
                                                        : 'Art. ${a.numeroArtigo}',
                                                    style: const TextStyle(
                                                        fontSize: 14,
                                                        fontWeight:
                                                            FontWeight.w400)),
                                                if (a.texto.isNotEmpty)
                                                  Padding(
                                                    padding:
                                                        const EdgeInsets.only(
                                                            top: 4),
                                                    child: Text(a.texto,
                                                        maxLines: 3,
                                                        overflow: TextOverflow
                                                            .ellipsis,
                                                        style: const TextStyle(
                                                            fontSize: 13,
                                                            height: 1.45,
                                                            color:
                                                                corMutedTexto)),
                                                  ),
                                                Padding(
                                                  padding:
                                                      const EdgeInsets.only(
                                                          top: 8),
                                                  child: Text(
                                                      '${a.atualizadaEm.day.toString().padLeft(2, '0')}/${a.atualizadaEm.month.toString().padLeft(2, '0')}/${a.atualizadaEm.year}',
                                                      style: TextStyle(
                                                          fontSize: 10,
                                                          letterSpacing: .8,
                                                          color: corMutedTexto
                                                              .withValues(
                                                                  alpha: .7))),
                                                ),
                                              ]),
                                        ),
                                        IconButton(
                                          icon: const Icon(
                                              Icons.delete_outline,
                                              size: 20,
                                              color: corMutedTexto),
                                          tooltip: 'Apagar anotação',
                                          onPressed: () => _excluir(a),
                                        ),
                                        const Padding(
                                          padding: EdgeInsets.only(top: 8),
                                          child: Icon(Icons.chevron_right,
                                              size: 16,
                                              color: corMutedTexto),
                                        ),
                                      ]),
                                ),
                              ),
                            ),
                          ),
                        ),
                      const SizedBox(height: 16),
                    ],
                  ],
                ),
        ),
      ),
    );
  }
}

class _FolhaNovaAnotacaoVacatio extends StatefulWidget {
  const _FolhaNovaAnotacaoVacatio();
  @override
  State<_FolhaNovaAnotacaoVacatio> createState() =>
      _FolhaNovaAnotacaoVacatioState();
}

class _FolhaNovaAnotacaoVacatioState
    extends State<_FolhaNovaAnotacaoVacatio> {
  String _passo = 'categoria';
  String _categoria = '';
  Lei? _lei;
  final _artigo = TextEditingController();
  final _texto = TextEditingController();

  @override
  void dispose() {
    _artigo.dispose();
    _texto.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const categorias = [
      ('constituicao', 'Constituição'),
      ('codigo', 'Códigos'),
      ('estatuto', 'Estatutos'),
      ('lei-especial', 'Outras Leis'),
    ];
    final leis = catalogoInicial.where((l) => l.tipo == _categoria).toList();
    return Container(
      constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * .92),
      decoration: const BoxDecoration(
        color: Color(0xFF181819),
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
            child: Row(children: [
              if (_passo != 'categoria')
                BotaoVoltarEstudos(onPressed: () => setState(() =>
                        _passo = _passo == 'artigo' ? 'lei' : 'categoria'))
              else
                const SizedBox(width: 48),
              const Expanded(
                  child: Text('Nova anotação',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontSize: 18, fontWeight: FontWeight.w700))),
              IconButton(
                  tooltip: 'Fechar',
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context)),
            ]),
          ),
          Flexible(
            child: ListView(
              padding: EdgeInsets.fromLTRB(16, 8, 16,
                  MediaQuery.viewInsetsOf(context).bottom + 24),
              children: [
                if (_passo == 'categoria') ...[
                  const Text('Escolha a categoria',
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w400,
                          color: corMutedTexto)),
                  const SizedBox(height: 12),
                  // Motion studio: bolhas das mesmas categorias,
                  // toque segue o mesmo passo da folha.
                  BolhasTemasMotion(
                    altura: 200,
                    raio: 38,
                    temas: [
                      for (final (tipo, rotulo) in categorias)
                        TemaBolhaEstudos(rotulo, const Color(0xFFF59E0B)),
                    ],
                    selecionados: const {},
                    onAlternar: (i) => setState(() {
                      _categoria = categorias[i].$1;
                      _passo = 'lei';
                    }),
                  ),
                  const SizedBox(height: 12),
                  for (final (tipo, rotulo) in categorias)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Card(
                        margin: EdgeInsets.zero,
                        child: ListTile(
                          title: Text(rotulo),
                          onTap: () => setState(() {
                            _categoria = tipo;
                            _passo = 'lei';
                          }),
                        ),
                      ),
                    ),
                ] else if (_passo == 'lei') ...[
                  const Text('Selecione a lei',
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w400,
                          color: corMutedTexto)),
                  const SizedBox(height: 12),
                  for (final lei in leis)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Card(
                        margin: EdgeInsets.zero,
                        child: ListTile(
                          title: Text(lei.sigla,
                              style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w400)),
                          subtitle: Text(lei.nome,
                              style: const TextStyle(fontSize: 12)),
                          onTap: () => setState(() {
                            _lei = lei;
                            _passo = 'artigo';
                          }),
                        ),
                      ),
                    ),
                ] else ...[
                  const Text('Artigo (Opcional)',
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w400,
                          color: corMutedTexto)),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _artigo,
                    decoration: const InputDecoration(
                        hintText:
                            'Ex: 121 (Deixe vazio para anotar sobre a lei toda)'),
                  ),
                  const SizedBox(height: 16),
                  const Text('Sua anotação',
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w400,
                          color: corMutedTexto)),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _texto,
                    minLines: 5,
                    maxLines: 8,
                    decoration: const InputDecoration(
                        hintText: 'Escreva sua anotação ou resumo...'),
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: () {
                      if (_texto.text.trim().isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                                content: Text('Digite sua anotação')));
                        return;
                      }
                      final numero = _artigo.text.trim().isEmpty
                          ? 'geral'
                          : _artigo.text.trim();
                      Navigator.pop(
                          context,
                          AnotacaoContaVacatio(
                            id: '',
                            tabela: _lei!.tabela,
                            numeroArtigo: numero,
                            texto: _texto.text.trim(),
                            atualizadaEm: DateTime.now(),
                          ));
                    },
                    icon: const Icon(Icons.save_outlined),
                    label: const Text('Salvar anotação'),
                  ),
                ],
              ],
            ),
          ),
        ]),
      ),
    );
  }
}
