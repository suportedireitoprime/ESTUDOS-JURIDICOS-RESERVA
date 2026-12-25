import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter/webview_flutter.dart';

import 'atlas_juridico_web_stub.dart'
    if (dart.library.js_interop) 'atlas_juridico_web.dart';
import 'modelos_lei.dart' show Lei;
import 'registro_erros.dart';

const catalogoAtlas = <Lei>[
  Lei(id: 'cp', nome: 'Código Penal', sigla: 'CP', descricao: 'Decreto-Lei nº 2.848/1940', tabela: 'CP_CODIGO_PENAL', cor: Color(0xFFDC2626), artigos: []),
  Lei(id: 'cf88', nome: 'Constituição Federal de 1988', sigla: 'CF', descricao: 'Constituição Cidadã de 1988', tipo: 'constituicao', tabela: 'cf', cor: Color(0xFF10B981), artigos: []),
  Lei(id: 'cc', nome: 'Código Civil', sigla: 'CC', descricao: 'Lei nº 10.406/2002', tabela: 'CC_CODIGO_CIVIL', cor: Color(0xFF3B82F6), artigos: []),
  Lei(id: 'cpc', nome: 'Código de Processo Civil', sigla: 'CPC', descricao: 'Lei nº 13.105/2015', tabela: 'CPC_CODIGO_PROCESSO_CIVIL', cor: Color(0xFF2563EB), artigos: []),
  Lei(id: 'cpp', nome: 'Código de Processo Penal', sigla: 'CPP', descricao: 'Decreto-Lei nº 3.689/1941', tabela: 'CPP_CODIGO_PROCESSO_PENAL', cor: Color(0xFFE11D48), artigos: []),
  Lei(id: 'clt', nome: 'Consolidação das Leis do Trabalho', sigla: 'CLT', descricao: 'Decreto-Lei nº 5.452/1943', tabela: 'CLT_CONSOLIDACAO_LEIS_TRABALHO', cor: Color(0xFF0D9488), artigos: []),
  Lei(id: 'cdc', nome: 'Código de Defesa do Consumidor', sigla: 'CDC', descricao: 'Lei nº 8.078/1990', tabela: 'CDC_CODIGO_DEFESA_CONSUMIDOR', cor: Color(0xFF0284C7), artigos: []),
  Lei(id: 'eca', nome: 'Estatuto da Criança e do Adolescente', sigla: 'ECA', descricao: 'Lei nº 8.069/1990', tipo: 'estatuto', tabela: 'ECA_ESTATUTO_CRIANCA_ADOLESCENTE', cor: Color(0xFFF43F5E), artigos: []),
  Lei(id: 'ctn', nome: 'Código Tributário Nacional', sigla: 'CTN', descricao: 'Lei nº 5.172/1966', tabela: 'CTN_CODIGO_TRIBUTARIO_NACIONAL', cor: Color(0xFFD97706), artigos: []),
];

enum TipoBuscaAtlas { leis, materias }

class MateriaAtlas {
  const MateriaAtlas(this.nome, this.leiId, this.artigoPadrao, this.termos);
  final String nome;
  final String leiId;
  final int artigoPadrao;
  final List<String> termos;
}

const materiasAtlas = <MateriaAtlas>[
  MateriaAtlas('Penal', 'cp', 5, ['penal', 'crime', 'pena']),
  MateriaAtlas('Constitucional', 'cf88', 5, ['constitucional', 'constituição', 'direitos fundamentais']),
  MateriaAtlas('Civil', 'cc', 1, ['civil', 'contrato', 'família']),
  MateriaAtlas('Processo Civil', 'cpc', 1, ['processo civil', 'processual civil']),
  MateriaAtlas('Processo Penal', 'cpp', 1, ['processo penal', 'processual penal', 'inquérito']),
  MateriaAtlas('Trabalho', 'clt', 1, ['trabalho', 'trabalhista', 'clt']),
  MateriaAtlas('Consumidor', 'cdc', 1, ['consumidor', 'cdc']),
  MateriaAtlas('Criança e Adolescente', 'eca', 1, ['criança', 'adolescente', 'eca']),
  MateriaAtlas('Tributário', 'ctn', 1, ['tributário', 'tributo', 'imposto', 'ctn']),
];

/// Atlas Jurídico limpo, regra 588. O globo Three.js literal, a
/// mão de Têmis, os nós, o movimento, a câmera e a luz seguem do
/// código original. Sem terras laterais Viajar, sem rodapé
/// interno, sem topo duplicado e sem voltar dentro do Atlas.
/// Título, busca por leis ou matérias e voltar são do Flutter.
/// Sem menu de alternância embaixo: só os nós do globo, grandes
/// e legíveis, abrem direto a função filtrada pela lei e pelo
/// artigo escolhido.
class NoAtlas {
  const NoAtlas(this.id, this.rotulo, this.icone, this.cor, this.rota);
  final String id;
  final String rotulo;
  final IconData icone;
  final Color cor;
  final String rota;
}

const nosAtlas = <NoAtlas>[
  NoAtlas('flashcards', 'Flashcards', Icons.style_outlined, Color(0xFF60A5FA), '/flashcards'),
  NoAtlas('ler-artigo', 'Ler artigo', Icons.menu_book_outlined, Color(0xFF38BDF8), '/vade-mecum'),
  NoAtlas('questoes', 'Questões', Icons.quiz_outlined, Color(0xFFF87171), '/questoes'),
  NoAtlas('licao', 'Lição', Icons.school_outlined, Color(0xFF4ADE80), '/licoes'),
  NoAtlas('resumo', 'Resumo', Icons.summarize_outlined, Color(0xFFFACC15), '/resumos-juridicos'),
  NoAtlas('lei-seca', 'Lei Seca', Icons.headphones_outlined, Color(0xFFC084FC), '/lei-seca-audio'),
  NoAtlas('mapa', 'Mapa', Icons.account_tree_outlined, Color(0xFF2DD4BF), '/mapas-mentais'),
  NoAtlas('chat', 'Chat', Icons.forum_outlined, Color(0xFFFB923C), '/chat-juridico'),
];

typedef AbrirFuncaoAtlas = Future<void> Function(
  BuildContext context,
  NoAtlas funcao,
  Map<String, Object?> argumentos,
);

String _semAcentoAtlas(String valor) => valor
    .toLowerCase()
    .replaceAll(RegExp(r'[áàâã]'), 'a')
    .replaceAll(RegExp(r'[éê]'), 'e')
    .replaceAll('í', 'i')
    .replaceAll(RegExp(r'[óôõ]'), 'o')
    .replaceAll('ú', 'u')
    .replaceAll('ç', 'c');

({Lei lei, int artigo, MateriaAtlas? materia, String termo})?
    interpretarBuscaAtlas(
  String texto, {
  TipoBuscaAtlas tipo = TipoBuscaAtlas.leis,
  MateriaAtlas? materiaSelecionada,
}) {
  final t = _semAcentoAtlas(texto.trim());
  final m = RegExp(r'(\d+)').firstMatch(t);
  final numero = m == null ? null : int.parse(m.group(1)!);
  if (tipo == TipoBuscaAtlas.materias) {
    MateriaAtlas? materia = materiaSelecionada;
    for (final candidata in materiasAtlas) {
      if (t.contains(_semAcentoAtlas(candidata.nome)) ||
          candidata.termos.any((termo) => t.contains(_semAcentoAtlas(termo)))) {
        materia = candidata;
        break;
      }
    }
    materia ??= materiasAtlas.first;
    final lei = catalogoAtlas.firstWhere((l) => l.id == materia!.leiId,
        orElse: () => catalogoAtlas.first);
    return (
      lei: lei,
      artigo: numero ?? materia.artigoPadrao,
      materia: materia,
      termo: texto.trim(),
    );
  }
  Lei? achada;
  for (final lei in catalogoAtlas) {
    final sigla = _semAcentoAtlas(lei.sigla);
    if ((sigla.length >= 2 &&
            RegExp('(^|[^a-z0-9])${RegExp.escape(sigla)}([^a-z0-9]|\$)')
                .hasMatch(t)) ||
        t.contains(_semAcentoAtlas(lei.nome))) {
      achada = lei;
      break;
    }
  }
  achada ??= catalogoAtlas.firstWhere((l) => l.id == 'cp',
      orElse: () => catalogoAtlas.first);
  return (lei: achada, artigo: numero ?? 5, materia: null, termo: texto.trim());
}

String perguntaChatAtlas({
  required Lei lei,
  required int artigo,
  MateriaAtlas? materia,
  String termo = '',
}) {
  final contextoMateria =
      materia == null ? '' : ' na matéria de ${materia.nome}';
  final contextoTermo = termo.trim().isEmpty
      ? ''
      : ' Considere também este tema da minha busca: ${termo.trim()}.';
  return 'Explique o artigo $artigo da lei ${lei.nome} (${lei.sigla})$contextoMateria de forma simples, com a ideia principal, um exemplo prático, as pegadinhas de prova e a base legal.$contextoTermo';
}

class TelaAtlasJuridicoAdmin extends StatefulWidget {
  const TelaAtlasJuridicoAdmin({super.key, this.onAbrirFuncao});

  static const assetHtml = 'assets/atlas-juridico/index.html';
  final AbrirFuncaoAtlas? onAbrirFuncao;

  @override
  State<TelaAtlasJuridicoAdmin> createState() => _Estado();
}

class _Estado extends State<TelaAtlasJuridicoAdmin> {
  Lei _lei = catalogoAtlas.firstWhere((l) => l.id == 'cp',
      orElse: () => catalogoAtlas.first);
  int _artigo = 5;
  TipoBuscaAtlas _tipo = TipoBuscaAtlas.leis;
  MateriaAtlas _materia = materiasAtlas.first;
  String _termo = '';
  final _busca = TextEditingController(text: 'artigo 5 do Código Penal');

  late final WebViewController? _controle = kIsWeb
      ? null
      : () {
          final c = WebViewController()
            ..setJavaScriptMode(JavaScriptMode.unrestricted)
            ..setBackgroundColor(const Color(0xFF05070F))
            ..addJavaScriptChannel(
              'AtlasBridge',
              onMessageReceived: (mensagem) => _mensagemAtlas(mensagem.message),
            );
          c.loadFlutterAsset(TelaAtlasJuridicoAdmin.assetHtml).catchError(
            (Object erro, StackTrace stack) {
              registrarErroEstudos(erro, stack, 'atlas_literal_asset');
              return null;
            },
          );
          return c;
        }();

  @override
  void dispose() {
    _busca.dispose();
    super.dispose();
  }

  void _mensagemAtlas(String mensagem) {
    if (!mounted || !mensagem.startsWith('atlas-funcao:')) return;
    final id = mensagem.substring('atlas-funcao:'.length);
    for (final no in nosAtlas) {
      if (no.id == id) {
        _abrirNo(no);
        return;
      }
    }
  }

  void _pesquisar() {
    final r = interpretarBuscaAtlas(
      _busca.text,
      tipo: _tipo,
      materiaSelecionada: _materia,
    );
    if (r != null) {
      setState(() {
        _lei = r.lei;
        _artigo = r.artigo;
        if (r.materia != null) _materia = r.materia!;
        _termo = r.termo;
      });
    }
  }

  Map<String, Object?> get _argumentos => {
        'leiId': _lei.id,
        'leiNome': _lei.nome,
        'leiSigla': _lei.sigla,
        'leiDescricao': _lei.descricao,
        'leiTipo': _lei.tipo,
        'leiTabela': _lei.tabela,
        'leiCor': _lei.cor.toARGB32(),
        'artigo': _artigo,
        'tipoBusca': _tipo.name,
        'materia': _tipo == TipoBuscaAtlas.materias ? _materia.nome : null,
        'termo': _termo,
        'origem': 'atlas',
        'perguntaChat': perguntaChatAtlas(
          lei: _lei,
          artigo: _artigo,
          materia: _tipo == TipoBuscaAtlas.materias ? _materia : null,
          termo: _termo,
        ),
      };

  Future<void> _abrirNo(NoAtlas no) async {
    final abrir = widget.onAbrirFuncao;
    if (abrir != null) {
      await abrir(context, no, _argumentos);
      return;
    }
    await Navigator.of(context).pushNamed(no.rota, arguments: _argumentos);
  }

  @override
  Widget build(BuildContext context) {
    final materias = _tipo == TipoBuscaAtlas.materias;
    return Scaffold(
      backgroundColor: const Color(0xFF05070F),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text('Atlas Jurídico'),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 2, 16, 6),
              child: Row(
                children: [
                  ChoiceChip(
                    key: const Key('atlas-busca-leis'),
                    label: const Text('Leis'),
                    selected: !materias,
                    onSelected: (_) => setState(() {
                      _tipo = TipoBuscaAtlas.leis;
                      _termo = '';
                    }),
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    key: const Key('atlas-busca-materias'),
                    label: const Text('Matérias'),
                    selected: materias,
                    onSelected: (_) => setState(() {
                      _tipo = TipoBuscaAtlas.materias;
                      _termo = '';
                    }),
                  ),
                ],
              ),
            ),
            if (materias)
              SizedBox(
                height: 42,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: materiasAtlas.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (context, i) {
                    final materia = materiasAtlas[i];
                    return ChoiceChip(
                      key: Key('atlas-materia-${materia.leiId}'),
                      label: Text(materia.nome),
                      selected: _materia.nome == materia.nome,
                      onSelected: (_) {
                        setState(() => _materia = materia);
                        _pesquisar();
                      },
                    );
                  },
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 2, 16, 6),
              child: TextField(
                key: const Key('atlas-busca'),
                controller: _busca,
                onSubmitted: (_) => _pesquisar(),
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: materias
                      ? 'Pesquisar matéria, tema ou artigo, exemplo Penal artigo 5'
                      : 'Pesquisar lei e artigo, exemplo artigo 5 do Código Penal',
                  hintStyle: const TextStyle(color: Colors.white54),
                  prefixIcon: const Icon(Icons.search, color: Colors.white70),
                  suffixIcon: IconButton(
                    tooltip: 'Pesquisar',
                    icon: const Icon(Icons.arrow_forward,
                        color: Color(0xFFFACC15)),
                    onPressed: _pesquisar,
                  ),
                  filled: true,
                  fillColor: Colors.white10,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  materias
                      ? '${_materia.nome} · ${_lei.nome}, artigo $_artigo'
                      : '${_lei.nome}, artigo $_artigo',
                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                ),
              ),
            ),
            Expanded(
              child: kIsWeb
                  ? atlasLiteralWeb(
                      TelaAtlasJuridicoAdmin.assetHtml,
                      onMensagem: _mensagemAtlas,
                    )
                  : WebViewWidget(controller: _controle!),
            ),
          ],
        ),
      ),
    );
  }
}
