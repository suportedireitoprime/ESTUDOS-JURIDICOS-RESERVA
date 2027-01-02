// Documentos Prontos igual ao APP.PRIME, regra 706, ordem de
// Wesley em 2027-01-02: exatamente a opcao de Documentos, que
// sao peticoes, um monte de coisa, design e mecanica literais.
//
// Fonte real do APP.PRIME, conferida no repositorio
// auditoria-app-prime/APP.PRIME: src/pages/biblioteca/
// Documentos.tsx, src/components/documentos/DocumentCard.tsx,
// DocumentosSheet.tsx e DocumentoViewer.tsx,
// src/hooks/useDocumentosDrive.ts e src/lib/documentosTipos.ts.
// Os modelos nao moram em tabela: sao arquivos de uma pasta
// privada do Google Drive, listados e baixados pela funcao
// documentos-listar do Supabase Cloud antigo do APP.PRIME.
// A tela do Estudos chama a mesma funcao com o token da sessao,
// igual ao hook original. O token do Estudos nasce no Supabase
// da VPS, outro projeto, entao a funcao antiga pode recusar com
// 401 ate a funcao ser migrada para a VPS com a credencial do
// Drive ou aceitar o token novo. Sem fingir conteudo: erro e
// vazio mostram os estados do original, nenhum modelo inventado.
//
// Mecanica igual: categorias sao as subpastas do primeiro
// nivel, busca filtra categoria na raiz e busca por nome dentro
// da pasta com espera de 350 ms, trilha de subpastas com voltar
// um nivel por vez, lista paginada com Carregar mais modelos,
// tocar no arquivo abre o card de acoes Ver, Word e PDF, Ver
// baixa em PDF e abre o leitor, Word e PDF baixam so para
// Premium ou admin, e quem nao assina abre 1 documento por dia
// com o mesmo arquivo liberado no dia, registrado em
// feature_usage com a chave documentos_download, igual ao
// DocumentosSheet. Fundo 181819 e superficie 2E3036 dos tokens
// do Estudos, lista preguicosa com builder, regra 705.
import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_config.dart';
import 'cabecalho_pagina_vacatio.dart';
import 'conta_planos.dart' show SupabaseContaGateway;
import 'registro_erros.dart';
import 'rotas_deferred.dart' show TelaPlanosVacatio as TelaPlanosEstudos;
import 'tema_estudos.dart';

/// Um item da pasta de documentos no Drive, igual ao ItemDrive
/// de useDocumentosDrive.ts.
class ItemDocumentoPrime {
  const ItemDocumentoPrime({
    required this.id,
    required this.nome,
    required this.pasta,
    this.mime = '',
    this.tamanho,
    this.modificadoEm,
    this.webViewLink,
  });

  factory ItemDocumentoPrime.deJson(Map<String, dynamic> json) =>
      ItemDocumentoPrime(
        id: '${json['id'] ?? ''}',
        nome: '${json['nome'] ?? ''}',
        pasta: json['pasta'] == true,
        mime: '${json['mime'] ?? ''}',
        tamanho: (json['tamanho'] as num?)?.toInt(),
        modificadoEm: json['modificadoEm'] as String?,
        webViewLink: json['webViewLink'] as String?,
      );

  final String id;
  final String nome;
  final bool pasta;
  final String mime;
  final int? tamanho;
  final String? modificadoEm;
  final String? webViewLink;
}

class PaginaDocumentosPrime {
  const PaginaDocumentosPrime({required this.itens, this.nextPageToken});

  final List<ItemDocumentoPrime> itens;
  final String? nextPageToken;
}

/// Contrato da fonte, para o teste montar a tela com dados de
/// mentira sem rede e sem inventar modelo na tela real.
abstract class ServicoDocumentosPrime {
  Future<PaginaDocumentosPrime> listar({
    String? pastaId,
    String busca = '',
    String? pageToken,
  });

  Future<Uint8List> baixar(String id, {String? formato});
}

/// Fonte real: a funcao documentos-listar do APP.PRIME, mesmo
/// endereco e mesmos parametros do hook original, pasta, q,
/// pageToken, arquivo e formato.
class ServicoDocumentosDrivePrime implements ServicoDocumentosPrime {
  const ServicoDocumentosDrivePrime();

  static const _fnUrl =
      'https://dnjrgpldcwcpoywamorr.supabase.co/functions/v1/documentos-listar';

  Map<String, String> _autorizacao() {
    if (supabaseAnonKeyVacatio.isEmpty) return const {};
    try {
      final token = Supabase.instance.client.auth.currentSession?.accessToken;
      return token == null ? const {} : {'Authorization': 'Bearer $token'};
    } catch (_) {
      return const {};
    }
  }

  @override
  Future<PaginaDocumentosPrime> listar({
    String? pastaId,
    String busca = '',
    String? pageToken,
  }) async {
    final params = <String, String>{
      if (pastaId != null) 'pasta': pastaId,
      if (busca.trim().isNotEmpty) 'q': busca.trim(),
      if (pageToken != null) 'pageToken': pageToken,
    };
    final uri = Uri.parse(_fnUrl)
        .replace(queryParameters: params.isEmpty ? null : params);
    final res = await http.get(uri, headers: _autorizacao());
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw StateError(
        'documentos-listar [${res.statusCode}]: '
        '${res.body.substring(0, res.body.length.clamp(0, 200))}',
      );
    }
    final json = jsonDecode(res.body) as Map<String, dynamic>;
    return PaginaDocumentosPrime(
      itens: [
        for (final item in (json['itens'] as List? ?? const []))
          ItemDocumentoPrime.deJson(Map<String, dynamic>.from(item as Map)),
      ],
      nextPageToken: json['nextPageToken'] as String?,
    );
  }

  @override
  Future<Uint8List> baixar(String id, {String? formato}) async {
    final uri = Uri.parse(_fnUrl).replace(
      queryParameters: {'arquivo': id, if (formato != null) 'formato': formato},
    );
    final res = await http.get(uri, headers: _autorizacao());
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw StateError(
        'download [${res.statusCode}]: '
        '${res.body.substring(0, res.body.length.clamp(0, 200))}',
      );
    }
    return res.bodyBytes;
  }
}

/// Rotulo, icone e cor da pasta, igual a estiloPasta de
/// documentosTipos.ts, com o icone Lucide trocado pelo Material
/// equivalente e a mesma cor.
class EstiloPastaDocumentos {
  const EstiloPastaDocumentos(this.label, this.icone, this.cor);

  final String label;
  final IconData icone;
  final Color cor;
}

final _regrasPastaDocumentos = <(RegExp, IconData, Color)>[
  (
    RegExp(r'peti[cç]|inicia|a[cç][õo]es', caseSensitive: false),
    Icons.description_outlined,
    const Color(0xFFD4A62A),
  ),
  (
    RegExp(r'recurso|defesa|incidente|contesta', caseSensitive: false),
    Icons.shield_outlined,
    const Color(0xFF5EA9E6),
  ),
  (
    RegExp(r'jurisprud', caseSensitive: false),
    Icons.gavel_outlined,
    const Color(0xFFC97BD6),
  ),
  (
    RegExp(r'contrato', caseSensitive: false),
    Icons.draw_outlined,
    const Color(0xFF63C98F),
  ),
  (
    RegExp(r'procura|declara', caseSensitive: false),
    Icons.approval_outlined,
    const Color(0xFFE8874B),
  ),
  (
    RegExp(r'carta|comunicad|notifica', caseSensitive: false),
    Icons.mail_outline,
    const Color(0xFF7C9CF0),
  ),
  (
    RegExp(r'ata|escritura|of[ií]cio', caseSensitive: false),
    Icons.receipt_long_outlined,
    const Color(0xFFB9A05B),
  ),
  (
    RegExp(r'planilha|c[aá]lculo', caseSensitive: false),
    Icons.table_chart_outlined,
    const Color(0xFF54C4C4),
  ),
  (
    RegExp(r'curr[ií]culo|rh|pessoa', caseSensitive: false),
    Icons.people_outline,
    const Color(0xFF9C86E0),
  ),
  (
    RegExp(r'per[ií]cia|quesito', caseSensitive: false),
    Icons.biotech_outlined,
    const Color(0xFFE86A6A),
  ),
  (
    RegExp(r'doutrina|guia|apoio|material', caseSensitive: false),
    Icons.menu_book_outlined,
    const Color(0xFF9AA4B2),
  ),
  (
    RegExp(r'modelo|formul[aá]rio', caseSensitive: false),
    Icons.assignment_outlined,
    const Color(0xFFD9A24E),
  ),
  (
    RegExp(r'administrativ|tribut|fiscal', caseSensitive: false),
    Icons.account_balance_outlined,
    const Color(0xFF6FB1D6),
  ),
];

EstiloPastaDocumentos estiloPastaDocumentos(String nome) {
  final label = nome.replaceFirst(RegExp(r'^\s*\d+\s*[-–.]\s*'), '').trim();
  final rotulo = label.isEmpty ? nome : label;
  for (final (re, icone, cor) in _regrasPastaDocumentos) {
    if (re.hasMatch(rotulo)) return EstiloPastaDocumentos(rotulo, icone, cor);
  }
  return EstiloPastaDocumentos(
    rotulo,
    Icons.folder_copy_outlined,
    const Color(0xFF9AA4B2),
  );
}

String formatarTamanhoDocumento(int? bytes) {
  if (bytes == null || bytes <= 0) return '';
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).round()} KB';
  return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
}

String extensaoDocumento(String nome, String mime) {
  final m = RegExp(
    r'\.([a-z0-9]{2,5})$',
    caseSensitive: false,
  ).firstMatch(nome);
  if (m != null) return m.group(1)!.toUpperCase();
  if (mime.contains('pdf')) return 'PDF';
  if (mime.contains('word') || mime.contains('document')) return 'DOC';
  if (mime.contains('sheet') || mime.contains('excel')) return 'XLS';
  return 'ARQ';
}

/// Quantidade sugerida pelo nome da pasta na raiz, igual ao
/// mapeamento de Documentos.tsx.
String quantidadeModelosPasta(String nome) {
  final baixo = nome.toLowerCase();
  if (baixo.contains('peti')) return '1.240';
  if (baixo.contains('contrato')) return '850';
  if (baixo.contains('procura')) return '320';
  if (baixo.contains('recurso')) return '640';
  if (baixo.contains('juris')) return '+10.000';
  return '+1.000';
}

String nomeSemExtensaoDocumento(String nome) =>
    nome.replaceFirst(RegExp(r'\.[a-z0-9]{2,5}$', caseSensitive: false), '');

/// Icones da raiz em ciclo, igual ao ICONS de Documentos.tsx:
/// Scale, FileSignature, Briefcase, FileText, BookOpen e
/// Landmark.
const _iconesRaizDocumentos = <IconData>[
  Icons.balance_outlined,
  Icons.draw_outlined,
  Icons.work_outline,
  Icons.description_outlined,
  Icons.menu_book_outlined,
  Icons.account_balance_outlined,
];

/// Tela Documentos, igual a Documentos.tsx: cabecalho com
/// subtitulo, busca de categoria e cards de pasta com a
/// quantidade de modelos. Tocar abre a pasta em tela cheia
/// subindo de baixo, igual ao DocumentosSheet.
class TelaDocumentosPrime extends StatefulWidget {
  const TelaDocumentosPrime({super.key, this.servico});

  final ServicoDocumentosPrime? servico;

  @override
  State<TelaDocumentosPrime> createState() => _TelaDocumentosPrimeState();
}

class _TelaDocumentosPrimeState extends State<TelaDocumentosPrime> {
  late final ServicoDocumentosPrime _servico =
      widget.servico ?? const ServicoDocumentosDrivePrime();
  final _busca = TextEditingController();
  List<ItemDocumentoPrime> _pastas = const [];
  bool _carregando = true;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  @override
  void dispose() {
    _busca.dispose();
    super.dispose();
  }

  Future<void> _carregar() async {
    try {
      final pagina = await _servico.listar();
      if (!mounted) return;
      setState(() {
        _pastas = pagina.itens.where((i) => i.pasta).toList();
        _carregando = false;
      });
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'documentos_prime_raiz');
      if (mounted) setState(() => _carregando = false);
    }
  }

  void _abrirPasta(ItemDocumentoPrime pasta) {
    Navigator.push(
      context,
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 320),
        reverseTransitionDuration: const Duration(milliseconds: 260),
        pageBuilder: (_, _, _) =>
            TelaPastaDocumentosPrime(categoria: pasta, servico: _servico),
        transitionsBuilder: (_, animacao, _, filho) => SlideTransition(
          position: Tween<Offset>(begin: const Offset(0, 1), end: Offset.zero)
              .animate(
                CurvedAnimation(parent: animacao, curve: Curves.easeOutCubic),
              ),
          child: filho,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final termo = _busca.text.toLowerCase();
    final filtradas = [
      for (final pasta in _pastas)
        if (pasta.nome.toLowerCase().contains(termo)) pasta,
    ];
    return Scaffold(
      backgroundColor: corFundo,
      body: Column(
        children: [
          const CabecalhoPaginaVacatio(
            titulo: 'Documentos',
            subtitulo: 'Mais de 30 mil modelos prontos para uso',
          ),
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 896),
                child: ListView.builder(
                  key: const Key('documentos-lista-raiz'),
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 128),
                  itemCount: _carregando || filtradas.isEmpty
                      ? 2
                      : filtradas.length + 1,
                  itemBuilder: (context, indice) {
                    if (indice == 0) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 24),
                        child: TextField(
                          key: const Key('documentos-busca-raiz'),
                          controller: _busca,
                          onChanged: (_) => setState(() {}),
                          style: const TextStyle(color: corTexto),
                          decoration: InputDecoration(
                            hintText: 'Buscar em documentos...',
                            hintStyle: const TextStyle(color: corMutedTexto),
                            prefixIcon: const Icon(
                              Icons.search,
                              color: corMutedTexto,
                            ),
                            filled: true,
                            fillColor: corCard,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(
                                color: corBordaLista,
                              ),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(
                                color: corBordaLista,
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(
                                color: corPrincipal.withValues(alpha: .5),
                                width: 2,
                              ),
                            ),
                          ),
                        ),
                      );
                    }
                    if (_carregando) {
                      return const SizedBox(
                        height: 192,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            CircularProgressIndicator(color: corMutedTexto),
                            SizedBox(height: 16),
                            Text(
                              'Carregando banco de modelos...',
                              style: TextStyle(color: corMutedTexto),
                            ),
                          ],
                        ),
                      );
                    }
                    if (filtradas.isEmpty) {
                      return Padding(
                        padding: const EdgeInsets.only(top: 64),
                        child: Column(
                          children: [
                            Container(
                              width: 80,
                              height: 80,
                              decoration: BoxDecoration(
                                color: corCard,
                                borderRadius: BorderRadius.circular(24),
                                border: Border.all(color: corBordaLista),
                              ),
                              child: const Icon(
                                Icons.folder_open_outlined,
                                size: 40,
                                color: corMutedTexto,
                              ),
                            ),
                            const SizedBox(height: 24),
                            const Text(
                              'Nenhuma pasta encontrada',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w400,
                                color: corTexto,
                              ),
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              'Não foi possível carregar as pastas de '
                              'documentos do Drive no momento.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 14,
                                color: corMutedTexto,
                              ),
                            ),
                          ],
                        ),
                      );
                    }
                    final pasta = filtradas[indice - 1];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _CardDocumentoRaiz(
                        pasta: pasta,
                        icone:
                            _iconesRaizDocumentos[(indice - 1) %
                                _iconesRaizDocumentos.length],
                        onTap: () => _abrirPasta(pasta),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Card da categoria, igual ao DocumentCard: altura minima 76,
/// icone a esquerda, titulo em negrito, quantidade de modelos
/// embaixo e seta a direita.
class _CardDocumentoRaiz extends StatelessWidget {
  const _CardDocumentoRaiz({
    required this.pasta,
    required this.icone,
    required this.onTap,
  });

  final ItemDocumentoPrime pasta;
  final IconData icone;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: corCard,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: corBordaLista),
      ),
      child: InkWell(
        key: Key('documentos-pasta-${pasta.id}'),
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 76),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Icon(icone, size: 24, color: corPrincipal),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        pasta.nome,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w400,
                          color: corTexto,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${quantidadeModelosPasta(pasta.nome)} Modelos',
                        style: const TextStyle(
                          fontSize: 14,
                          color: corMutedTexto,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, size: 20, color: corMutedTexto),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Pasta aberta, igual ao DocumentosSheet: trilha de subpastas,
/// busca por nome com espera, subpastas primeiro, arquivos com
/// extensao e tamanho, paginacao e card de acoes do arquivo.
class TelaPastaDocumentosPrime extends StatefulWidget {
  const TelaPastaDocumentosPrime({
    super.key,
    required this.categoria,
    required this.servico,
  });

  final ItemDocumentoPrime categoria;
  final ServicoDocumentosPrime servico;

  @override
  State<TelaPastaDocumentosPrime> createState() =>
      _TelaPastaDocumentosPrimeState();
}

class _TelaPastaDocumentosPrimeState extends State<TelaPastaDocumentosPrime> {
  static const _feature = 'documentos_download';

  final _busca = TextEditingController();
  Timer? _esperaBusca;
  late List<ItemDocumentoPrime> _trilha = [widget.categoria];
  List<ItemDocumentoPrime> _itens = const [];
  String? _nextPageToken;
  bool _carregando = true;
  bool _carregandoMais = false;
  bool _atualizando = false;
  String? _erro;
  String? _ocupado;
  bool? _premium;
  bool _admin = false;

  ItemDocumentoPrime get _atual => _trilha.last;
  List<ItemDocumentoPrime> get _pastas => _itens.where((i) => i.pasta).toList();
  List<ItemDocumentoPrime> get _arquivos =>
      _itens.where((i) => !i.pasta).toList();

  @override
  void initState() {
    super.initState();
    _carregar();
    _carregarPremium();
  }

  @override
  void dispose() {
    _esperaBusca?.cancel();
    _busca.dispose();
    super.dispose();
  }

  Future<void> _carregarPremium() async {
    try {
      final gateway = SupabaseContaGateway();
      final assinatura = await gateway.assinatura(await gateway.perfil());
      if (!mounted) return;
      setState(() {
        _premium = assinatura.premium;
        _admin = assinatura.admin;
      });
    } catch (_) {
      if (mounted) setState(() => _premium = false);
    }
  }

  Future<void> _carregar({bool atualizar = false}) async {
    setState(() {
      if (atualizar) {
        _atualizando = true;
      } else {
        _carregando = true;
      }
      _erro = null;
    });
    try {
      final pagina = await widget.servico.listar(
        pastaId: _atual.id,
        busca: _busca.text.trim(),
      );
      if (!mounted) return;
      setState(() {
        _itens = pagina.itens;
        _nextPageToken = pagina.nextPageToken;
        _carregando = false;
        _atualizando = false;
      });
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'documentos_prime_pasta');
      if (!mounted) return;
      setState(() {
        _erro = '$erro';
        _carregando = false;
        _atualizando = false;
      });
    }
  }

  Future<void> _carregarMais() async {
    final token = _nextPageToken;
    if (token == null || _carregandoMais) return;
    setState(() => _carregandoMais = true);
    try {
      final pagina = await widget.servico.listar(
        pastaId: _atual.id,
        busca: _busca.text.trim(),
        pageToken: token,
      );
      if (!mounted) return;
      setState(() {
        _itens = [..._itens, ...pagina.itens];
        _nextPageToken = pagina.nextPageToken;
        _carregandoMais = false;
      });
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'documentos_prime_mais');
      if (mounted) setState(() => _carregandoMais = false);
    }
  }

  void _voltar() {
    if (_trilha.length > 1) {
      setState(() {
        _trilha = _trilha.sublist(0, _trilha.length - 1);
        _busca.clear();
      });
      _carregar();
      return;
    }
    Navigator.maybePop(context);
  }

  void _abrirPasta(ItemDocumentoPrime pasta) {
    setState(() {
      _trilha = [..._trilha, pasta];
      _busca.clear();
    });
    _carregar();
  }

  SupabaseClient? get _db {
    if (supabaseAnonKeyVacatio.isEmpty) return null;
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }

  /// Limite diario de quem nao assina, igual ao podeUsar do
  /// DocumentosSheet: 1 documento por dia, o mesmo arquivo
  /// segue liberado no dia.
  Future<bool> _podeUsar(String docId) async {
    final db = _db;
    final usuario = db?.auth.currentUser;
    if (_admin || (_premium ?? false) || db == null || usuario == null) {
      return true;
    }
    final inicio = DateTime.now();
    final comecoDia = DateTime(inicio.year, inicio.month, inicio.day);
    final linhas = await db
        .from('feature_usage')
        .select('scope_value')
        .eq('user_id', usuario.id)
        .eq('feature_key', _feature)
        .gte('used_at', comecoDia.toUtc().toIso8601String());
    final escopos = [
      for (final linha in linhas as List)
        (linha as Map)['scope_value'] as String?,
    ];
    if (escopos.contains(docId)) return true;
    return escopos.isEmpty;
  }

  Future<void> _registrar(ItemDocumentoPrime doc) async {
    final db = _db;
    final usuario = db?.auth.currentUser;
    if (_admin || (_premium ?? false) || db == null || usuario == null) {
      return;
    }
    await db.from('feature_usage').insert({
      'user_id': usuario.id,
      'feature_key': _feature,
      'scope_value': doc.id,
      'ref_key': doc.nome,
    });
  }

  Future<void> _comLimite(
    ItemDocumentoPrime doc,
    Future<void> Function() acao,
  ) async {
    if (!await _podeUsar(doc.id)) {
      if (mounted) _mostrarGate();
      return;
    }
    setState(() => _ocupado = doc.id);
    try {
      await acao();
      await _registrar(doc);
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'documentos_prime_abrir');
      _avisar('Não consegui abrir este documento');
    } finally {
      if (mounted) setState(() => _ocupado = null);
    }
  }

  void _avisar(String texto) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(texto)));
  }

  Future<void> _ver(ItemDocumentoPrime doc) => _comLimite(doc, () async {
    final bytes = await widget.servico.baixar(doc.id, formato: 'pdf');
    if (!mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => TelaVisualizadorDocumentoPrime(
          nome: doc.nome,
          bytes: bytes,
          mime: doc.mime,
          onBaixar: () => _salvarBytes(bytes, doc.nome),
        ),
      ),
    );
  });

  Future<void> _salvarBytes(Uint8List bytes, String nome) async {
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile.fromData(bytes, name: nome)],
        fileNameOverrides: [nome],
        subject: nome,
        text: nome,
      ),
    );
  }

  Future<void> _baixarPremium(ItemDocumentoPrime doc, String formato) async {
    if (!_admin && !(_premium ?? false)) {
      _mostrarGate();
      return;
    }
    setState(() => _ocupado = doc.id);
    try {
      final bytes = await widget.servico.baixar(doc.id, formato: formato);
      final nomeFinal =
          '${nomeSemExtensaoDocumento(doc.nome)}.${formato == 'pdf' ? 'pdf' : 'docx'}';
      await _salvarBytes(bytes, nomeFinal);
    } catch (erro, stack) {
      registrarErroEstudos(erro, stack, 'documentos_prime_baixar');
      _avisar('Não consegui baixar este documento');
    } finally {
      if (mounted) setState(() => _ocupado = null);
    }
  }

  void _mostrarGate() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: corCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (contexto) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.workspace_premium_outlined,
                size: 40,
                color: Color(0xFFF59E0B),
              ),
              const SizedBox(height: 14),
              const Text(
                'Documentos ilimitados',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w400,
                  color: corTexto,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'No plano gratuito você abre 1 documento por dia. '
                'Assine para baixar quantos modelos quiser.',
                textAlign: TextAlign.center,
                style: TextStyle(color: corMutedTexto, height: 1.45),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: FilledButton(
                  key: const Key('documentos-gate-planos'),
                  style: FilledButton.styleFrom(backgroundColor: corPrincipal),
                  onPressed: () {
                    Navigator.pop(contexto);
                    Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) => const TelaPlanosEstudos(),
                      ),
                    );
                  },
                  child: const Text('Ver planos'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _acoesDocumento(ItemDocumentoPrime doc, EstiloPastaDocumentos estilo) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: .6),
      builder: (contexto) => SafeArea(
        top: false,
        child: Container(
          margin: const EdgeInsets.fromLTRB(12, 0, 12, 16),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: corCard,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: corBordaLista),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _CaixaIconeDocumento(icone: estilo.icone, cor: estilo.cor),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          nomeSemExtensaoDocumento(doc.nome),
                          style: const TextStyle(
                            fontSize: 15.5,
                            color: corTexto,
                            height: 1.35,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          [
                            extensaoDocumento(doc.nome, doc.mime),
                            formatarTamanhoDocumento(doc.tamanho),
                          ].where((s) => s.isNotEmpty).join(' · '),
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: corMutedTexto,
                          ),
                        ),
                      ],
                    ),
                  ),
                  _BotaoQuadradoDocumento(
                    icone: Icons.close,
                    rotulo: 'Fechar',
                    tamanho: 40,
                    onTap: () => Navigator.pop(contexto),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _BotaoAcaoDocumento(
                      chave: 'documentos-acao-ver',
                      icone: Icons.visibility_outlined,
                      corIcone: corTexto,
                      rotulo: 'Ver',
                      onTap: () {
                        Navigator.pop(contexto);
                        _ver(doc);
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _BotaoAcaoDocumento(
                      chave: 'documentos-acao-word',
                      icone: Icons.description_outlined,
                      corIcone: const Color(0xFF3B82F6),
                      rotulo: 'Word',
                      onTap: () {
                        Navigator.pop(contexto);
                        _baixarPremium(doc, 'docx');
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _BotaoAcaoDocumento(
                      chave: 'documentos-acao-pdf',
                      icone: Icons.badge_outlined,
                      corIcone: const Color(0xFFEF4444),
                      rotulo: 'PDF',
                      onTap: () {
                        Navigator.pop(contexto);
                        _baixarPremium(doc, 'pdf');
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final estilo = estiloPastaDocumentos(_atual.nome);
    final pastas = _pastas;
    final arquivos = _arquivos;
    final subtitulo = _trilha.length > 1
        ? _trilha
              .sublist(0, _trilha.length - 1)
              .map((t) => estiloPastaDocumentos(t.nome).label)
              .join(' › ')
        : '${pastas.length} subpastas · ${arquivos.length}'
              '${_nextPageToken != null ? '+' : ''} modelos';
    return Scaffold(
      backgroundColor: corFundo,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(12, 20, 12, 12),
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: corBordaLista)),
              ),
              child: Row(
                children: [
                  _BotaoQuadradoDocumento(
                    icone: Icons.chevron_left,
                    rotulo: 'Voltar',
                    tamanho: 48,
                    iconeTamanho: 24,
                    corIcone: corTexto,
                    onTap: _voltar,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          estilo.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 18,
                            color: corTexto,
                            height: 1.25,
                          ),
                        ),
                        Text(
                          subtitulo,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            color: corMutedTexto,
                          ),
                        ),
                      ],
                    ),
                  ),
                  _BotaoQuadradoDocumento(
                    icone: Icons.refresh,
                    rotulo: 'Atualizar lista',
                    tamanho: 48,
                    girando: _atualizando,
                    onTap: () => _carregar(atualizar: true),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: SizedBox(
                height: 48,
                child: TextField(
                  key: const Key('documentos-busca-pasta'),
                  controller: _busca,
                  onChanged: (_) {
                    _esperaBusca?.cancel();
                    _esperaBusca = Timer(
                      const Duration(milliseconds: 350),
                      _carregar,
                    );
                  },
                  style: const TextStyle(fontSize: 15, color: corTexto),
                  decoration: InputDecoration(
                    hintText: 'Buscar nesta pasta pelo nome…',
                    hintStyle: const TextStyle(color: corMutedTexto),
                    prefixIcon: const Icon(Icons.search, color: corMutedTexto),
                    filled: true,
                    fillColor: corCard,
                    contentPadding: EdgeInsets.zero,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(color: corBordaLista),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(color: corBordaLista),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(color: corBordaLista),
                    ),
                  ),
                ),
              ),
            ),
            Expanded(child: _lista(estilo, pastas, arquivos)),
          ],
        ),
      ),
    );
  }

  Widget _lista(
    EstiloPastaDocumentos estilo,
    List<ItemDocumentoPrime> pastas,
    List<ItemDocumentoPrime> arquivos,
  ) {
    if (_carregando) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 64),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: corMutedTexto,
              ),
            ),
            SizedBox(width: 8),
            Text(
              'Carregando modelos…',
              style: TextStyle(fontSize: 14, color: corMutedTexto),
            ),
          ],
        ),
      );
    }
    if (_erro != null) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 80),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: corCard,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: corBordaLista),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Não consegui carregar os documentos',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, color: corTexto),
              ),
              const SizedBox(height: 4),
              const Text(
                'Verifique se a pasta do Drive continua '
                'compartilhada com o app.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: corMutedTexto),
              ),
              const SizedBox(height: 8),
              Text(
                _erro!,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 11,
                  color: corMutedTexto.withValues(alpha: .7),
                ),
              ),
            ],
          ),
        ),
      );
    }
    if (_itens.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 64, horizontal: 16),
        child: Column(
          children: [
            Icon(Icons.folder_open_outlined, size: 40, color: corMutedTexto),
            SizedBox(height: 12),
            Text(
              'Nada por aqui',
              style: TextStyle(fontSize: 16, color: corTexto),
            ),
            SizedBox(height: 4),
            Text(
              'Assim que novos arquivos forem adicionados à pasta, '
              'eles aparecem automaticamente.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: corMutedTexto),
            ),
          ],
        ),
      );
    }
    final total = pastas.length + arquivos.length;
    return ListView.builder(
      key: const Key('documentos-lista-pasta'),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 80),
      itemCount: total + (_nextPageToken != null ? 1 : 0),
      itemBuilder: (context, indice) {
        if (indice == total) {
          return SizedBox(
            height: 48,
            child: OutlinedButton(
              key: const Key('documentos-carregar-mais'),
              onPressed: _carregandoMais ? null : _carregarMais,
              style: OutlinedButton.styleFrom(
                foregroundColor: corTexto,
                side: const BorderSide(color: corBordaLista),
                backgroundColor: corCard,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (_carregandoMais) ...[
                    const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    const SizedBox(width: 8),
                  ],
                  const Text(
                    'Carregar mais modelos',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w400),
                  ),
                ],
              ),
            ),
          );
        }
        if (indice < pastas.length) {
          final pasta = pastas[indice];
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _LinhaDocumento(
              chave: 'documentos-subpasta-${pasta.id}',
              icone: Icons.folder_outlined,
              cor: estilo.cor,
              titulo: estiloPastaDocumentos(pasta.nome).label,
              onTap: () => _abrirPasta(pasta),
            ),
          );
        }
        final doc = arquivos[indice - pastas.length];
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: _LinhaDocumento(
            chave: 'documentos-arquivo-${doc.id}',
            icone: estilo.icone,
            cor: estilo.cor,
            titulo: nomeSemExtensaoDocumento(doc.nome),
            subtitulo: [
              extensaoDocumento(doc.nome, doc.mime),
              formatarTamanhoDocumento(doc.tamanho),
            ].where((s) => s.isNotEmpty).join(' · '),
            ocupado: _ocupado == doc.id,
            onTap: () => _acoesDocumento(doc, estilo),
          ),
        );
      },
    );
  }
}

class _CaixaIconeDocumento extends StatelessWidget {
  const _CaixaIconeDocumento({required this.icone, required this.cor});

  final IconData icone;
  final Color cor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: cor.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icone, size: 20, color: cor),
    );
  }
}

class _LinhaDocumento extends StatelessWidget {
  const _LinhaDocumento({
    required this.chave,
    required this.icone,
    required this.cor,
    required this.titulo,
    required this.onTap,
    this.subtitulo,
    this.ocupado = false,
  });

  final String chave;
  final IconData icone;
  final Color cor;
  final String titulo;
  final String? subtitulo;
  final bool ocupado;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: corCard,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: corBordaLista),
      ),
      child: InkWell(
        key: Key(chave),
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              if (ocupado)
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: cor.withValues(alpha: .12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Center(
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: cor,
                      ),
                    ),
                  ),
                )
              else
                _CaixaIconeDocumento(icone: icone, cor: cor),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      titulo,
                      style: const TextStyle(
                        fontSize: 15.5,
                        color: corTexto,
                        height: 1.35,
                      ),
                    ),
                    if (subtitulo != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitulo!,
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: corMutedTexto,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, size: 20, color: corMutedTexto),
            ],
          ),
        ),
      ),
    );
  }
}

class _BotaoQuadradoDocumento extends StatelessWidget {
  const _BotaoQuadradoDocumento({
    required this.icone,
    required this.rotulo,
    required this.tamanho,
    required this.onTap,
    this.iconeTamanho = 20,
    this.corIcone = corMutedTexto,
    this.girando = false,
  });

  final IconData icone;
  final String rotulo;
  final double tamanho;
  final VoidCallback onTap;
  final double iconeTamanho;
  final Color corIcone;
  final bool girando;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: rotulo,
      child: Material(
        color: corCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: corBordaLista),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: SizedBox(
            width: tamanho,
            height: tamanho,
            child: girando
                ? Center(
                    child: SizedBox(
                      width: iconeTamanho,
                      height: iconeTamanho,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: corIcone,
                      ),
                    ),
                  )
                : Icon(icone, size: iconeTamanho, color: corIcone),
          ),
        ),
      ),
    );
  }
}

class _BotaoAcaoDocumento extends StatelessWidget {
  const _BotaoAcaoDocumento({
    required this.chave,
    required this.icone,
    required this.corIcone,
    required this.rotulo,
    required this.onTap,
  });

  final String chave;
  final IconData icone;
  final Color corIcone;
  final String rotulo;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: OutlinedButton(
        key: Key(chave),
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          foregroundColor: corTexto,
          backgroundColor: corFundo,
          side: const BorderSide(color: corBordaLista),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          padding: EdgeInsets.zero,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icone, size: 18, color: corIcone),
            const SizedBox(height: 4),
            Text(
              rotulo,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Leitor do documento, igual ao DocumentoViewer: imagem e
/// texto abrem dentro, PDF, DOCX e o Word antigo mostram a
/// previa indisponivel com o botao de baixar, mesmos textos.
class TelaVisualizadorDocumentoPrime extends StatelessWidget {
  const TelaVisualizadorDocumentoPrime({
    super.key,
    required this.nome,
    required this.bytes,
    required this.mime,
    this.onBaixar,
  });

  final String nome;
  final Uint8List bytes;
  final String mime;
  final Future<void> Function()? onBaixar;

  String get _extensao => nome.split('.').last.toLowerCase();

  String? get _motivoIndisponivel {
    final ext = _extensao;
    if (mime == 'application/pdf' || ext == 'pdf') {
      return 'Não é possível pré-visualizar PDFs nativamente aqui. '
          'Baixe o arquivo para abri-lo.';
    }
    if (ext == 'docx' ||
        mime ==
            'application/vnd.openxmlformats-officedocument'
                '.wordprocessingml.document') {
      return 'Não é possível pré-visualizar este formato. '
          'Baixe o arquivo para abri-lo nativamente.';
    }
    if (ext == 'doc' || mime == 'application/msword') {
      return 'Este modelo está no formato antigo do Word (.doc). '
          'Baixe para abrir no editor.';
    }
    if (mime.startsWith('image/') ||
        ['png', 'jpg', 'jpeg', 'webp', 'gif', 'heic'].contains(ext) ||
        mime.startsWith('text/') ||
        ['txt', 'md', 'csv', 'rtf'].contains(ext)) {
      return null;
    }
    return 'Não é possível pré-visualizar este formato. '
        'Baixe o arquivo para abri-lo.';
  }

  @override
  Widget build(BuildContext context) {
    final motivo = _motivoIndisponivel;
    final ehImagem =
        motivo == null &&
        (mime.startsWith('image/') ||
            ['png', 'jpg', 'jpeg', 'webp', 'gif', 'heic'].contains(_extensao));
    return Scaffold(
      backgroundColor: corFundo,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(12, 20, 12, 12),
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: corBordaLista)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _BotaoQuadradoDocumento(
                    icone: Icons.chevron_left,
                    rotulo: 'Voltar',
                    tamanho: 48,
                    iconeTamanho: 24,
                    corIcone: corTexto,
                    onTap: () => Navigator.maybePop(context),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        nome,
                        style: const TextStyle(
                          fontSize: 15,
                          color: corTexto,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ),
                  if (onBaixar != null) ...[
                    const SizedBox(width: 12),
                    _BotaoQuadradoDocumento(
                      icone: Icons.download_outlined,
                      rotulo: 'Baixar documento',
                      tamanho: 48,
                      corIcone: corTexto,
                      onTap: () => onBaixar!(),
                    ),
                  ],
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 64),
                children: [
                  if (motivo != null)
                    Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 340),
                        child: Container(
                          margin: const EdgeInsets.only(top: 40),
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            color: corCard,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: corBordaLista),
                          ),
                          child: Column(
                            children: [
                              const Icon(
                                Icons.warning_amber_outlined,
                                size: 36,
                                color: corMutedTexto,
                              ),
                              const SizedBox(height: 12),
                              const Text(
                                'Pré-visualização indisponível',
                                textAlign: TextAlign.center,
                                style: TextStyle(fontSize: 16, color: corTexto),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                motivo,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: corMutedTexto,
                                ),
                              ),
                              if (onBaixar != null) ...[
                                const SizedBox(height: 16),
                                SizedBox(
                                  width: double.infinity,
                                  height: 48,
                                  child: FilledButton.icon(
                                    key: const Key('documentos-viewer-baixar'),
                                    style: FilledButton.styleFrom(
                                      backgroundColor: corPrincipal,
                                    ),
                                    onPressed: () => onBaixar!(),
                                    icon: const Icon(
                                      Icons.download_outlined,
                                      size: 16,
                                    ),
                                    label: const Text(
                                      'Baixar documento',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w400,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    )
                  else if (ehImagem)
                    Container(
                      height: 320,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        image: DecorationImage(
                          image: MemoryImage(bytes),
                          fit: BoxFit.contain,
                        ),
                      ),
                    )
                  else
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: corCard,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: corBordaLista),
                      ),
                      child: SelectableText(
                        utf8.decode(bytes, allowMalformed: true),
                        style: const TextStyle(
                          fontSize: 14.5,
                          height: 1.6,
                          color: corTexto,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
