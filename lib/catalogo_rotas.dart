import 'package:material_ui/material_ui.dart';

import 'rotas_canonicas.dart';
import 'tema_estudos.dart';

/// Uma rota real do aplicativo no catalogo de Todas as funcoes.
/// [abrir] monta a tela de verdade. Rota dinamica ou ainda sem
/// tela migrada fica sem [abrir] e o preview mostra a ficha da
/// rota, nunca uma tela inventada passando pela real.
class RotaCatalogoEstudos {
  const RotaCatalogoEstudos({
    required this.icone,
    required this.nome,
    required this.rota,
    required this.grupo,
    this.oculta = false,
    this.dinamica = false,
    this.previewSeguro = true,
    this.observacao,
    this.abrir,
  });

  /// Caminho canonico quando esta rota e alias ou referencia
  /// Admin, regra 597. Nulo quando a rota ja e a principal.
  String? get canonica {
    final destino = canonicalizarRotaEstudos(rota);
    return destino == rota ? null : destino;
  }

  final IconData icone;
  final String nome;
  final String rota;
  final String grupo;
  final bool oculta;
  final bool dinamica;
  final bool previewSeguro;
  final String? observacao;
  final Widget Function(BuildContext context)? abrir;

  bool get temTela => abrir != null;
}

/// Catalogo completo de rotas, ordem de Mason em 2026-12-21:
/// todas as rotas do codigo, inclusive ocultas, agrupadas pela
/// rota principal. Tocar num grupo abre a tela das subrotas e
/// tocar numa subrota vai para ela. O preview mostra as telas
/// uma a uma deslizando para o lado, numeradas, para identificar
/// rapido qual e qual.
class TelaCatalogoRotasEstudos extends StatefulWidget {
  const TelaCatalogoRotasEstudos({
    super.key,
    required this.rotas,
    required this.onAbrir,
  });

  final List<RotaCatalogoEstudos> rotas;
  final void Function(BuildContext context, RotaCatalogoEstudos rota) onAbrir;

  @override
  State<TelaCatalogoRotasEstudos> createState() =>
      _TelaCatalogoRotasEstudosState();
}

class _TelaCatalogoRotasEstudosState extends State<TelaCatalogoRotasEstudos> {
  final _busca = TextEditingController();
  bool _preview = false;

  @override
  void dispose() {
    _busca.dispose();
    super.dispose();
  }

  Map<String, List<RotaCatalogoEstudos>> get _grupos {
    final grupos = <String, List<RotaCatalogoEstudos>>{};
    for (final rota in widget.rotas) {
      grupos.putIfAbsent(rota.grupo, () => []).add(rota);
    }
    return grupos;
  }

  List<RotaCatalogoEstudos> get _filtradas {
    final termo = _busca.text.trim().toLowerCase();
    if (termo.isEmpty) return widget.rotas;
    return widget.rotas
        .where((r) =>
            r.nome.toLowerCase().contains(termo) ||
            r.rota.toLowerCase().contains(termo) ||
            r.grupo.toLowerCase().contains(termo))
        .toList();
  }

  void _abrirPreview(List<RotaCatalogoEstudos> rotas, {int inicial = 0}) {
    if (rotas.isEmpty) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => TelaPreviewRotasEstudos(
          rotas: rotas,
          inicial: inicial,
          onAbrir: widget.onAbrir,
        ),
      ),
    );
  }

  void _tocarRota(RotaCatalogoEstudos rota, List<RotaCatalogoEstudos> lista) {
    if (_preview) {
      _abrirPreview(lista, inicial: lista.indexOf(rota));
    } else {
      widget.onAbrir(context, rota);
    }
  }

  @override
  Widget build(BuildContext context) {
    final grupos = _grupos;
    final filtradas = _filtradas;
    final buscando = _busca.text.trim().isNotEmpty;
    final ocultas = widget.rotas.where((r) => r.oculta).length;
    final dinamicas = widget.rotas.where((r) => r.dinamica).length;
    return Scaffold(
      appBar: AppBar(
        leadingWidth: Navigator.canPop(context) ? larguraLeadingBotaoVoltarEstudos : null,
        leading: Navigator.canPop(context)
            ? leadingBotaoVoltarEstudos(
                onPressed: () => Navigator.maybePop(context))
            : null,
        title: const Text('Todas as funções'),
        actions: [
          Row(mainAxisSize: MainAxisSize.min, children: [
            const Text('Preview', style: TextStyle(fontSize: 13)),
            Switch(
              key: const Key('catalogo-rotas-preview'),
              value: _preview,
              onChanged: (valor) {
                setState(() => _preview = valor);
                if (valor) _abrirPreview(filtradas);
              },
            ),
          ]),
        ],
      ),
      body: ListView.builder(
        padding:
            const EdgeInsets.fromLTRB(margemSeguranca, 12, margemSeguranca, 48),
        itemCount: (buscando ? filtradas.length : grupos.length) + 1,
        itemBuilder: (context, indice) {
          if (indice == 0) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${widget.rotas.length} rotas do código, $ocultas ocultas '
                    'e $dinamicas dinâmicas, em ${grupos.length} grupos. '
                    'Toque num grupo para ver as subrotas. '
                    'Ative o Preview para passar tela por tela.',
                    style: const TextStyle(color: corMutedTexto, height: 1.45),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    key: const Key('catalogo-rotas-busca'),
                    controller: _busca,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      hintText: 'Buscar rota, função ou grupo',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: buscando
                          ? IconButton(
                              tooltip: 'Limpar busca',
                              icon: const Icon(Icons.close),
                              onPressed: () =>
                                  setState(() => _busca.clear()),
                            )
                          : null,
                      filled: true,
                      fillColor: corSuperficieLista,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: corBordaLista),
                      ),
                    ),
                  ),
                  if (buscando) ...[
                    const SizedBox(height: 8),
                    Text('${filtradas.length} rotas encontradas',
                        style: const TextStyle(color: corMutedTexto)),
                  ],
                ],
              ),
            );
          }
          if (buscando) {
            final rota = filtradas[indice - 1];
            return _CartaoRotaCatalogo(
              rota: rota,
              numero: indice,
              onTap: () => _tocarRota(rota, filtradas),
            );
          }
          final grupo = grupos.keys.elementAt(indice - 1);
          final rotasGrupo = grupos[grupo]!;
          final principal = rotasGrupo.first;
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Card(
              color: corSuperficieLista,
              child: ListTile(
                key: Key('catalogo-grupo-$grupo'),
                leading: Icon(principal.icone, color: corPrincipal),
                title: Text(grupo,
                    style: const TextStyle(fontWeight: FontWeight.w400)),
                subtitle: Text(
                  '${principal.rota} · ${rotasGrupo.length} '
                  '${rotasGrupo.length == 1 ? 'rota' : 'rotas'}'
                  '${rotasGrupo.length > 1 ? ', ${rotasGrupo.length - 1} subrotas' : ''}',
                  style: const TextStyle(color: corMutedTexto),
                ),
                trailing:
                    const Icon(Icons.chevron_right, color: corMutedTexto),
                onTap: () {
                  if (_preview) {
                    _abrirPreview(rotasGrupo);
                    return;
                  }
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => TelaSubrotasCatalogoEstudos(
                        grupo: grupo,
                        rotas: rotasGrupo,
                        onAbrir: widget.onAbrir,
                      ),
                    ),
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Tela das subrotas de um grupo: a principal primeiro, depois
/// cada subrota com o caminho inteiro. Tocar vai para a tela.
class TelaSubrotasCatalogoEstudos extends StatelessWidget {
  const TelaSubrotasCatalogoEstudos({
    super.key,
    required this.grupo,
    required this.rotas,
    required this.onAbrir,
  });

  final String grupo;
  final List<RotaCatalogoEstudos> rotas;
  final void Function(BuildContext context, RotaCatalogoEstudos rota) onAbrir;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leadingWidth: Navigator.canPop(context) ? larguraLeadingBotaoVoltarEstudos : null,
        leading: Navigator.canPop(context)
            ? leadingBotaoVoltarEstudos(
                onPressed: () => Navigator.maybePop(context))
            : null,
        title: Text(grupo),
        actions: [
          IconButton(
            key: const Key('subrotas-preview'),
            tooltip: 'Preview das telas',
            icon: const Icon(Icons.swipe_outlined),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) =>
                    TelaPreviewRotasEstudos(rotas: rotas, onAbrir: onAbrir),
              ),
            ),
          ),
        ],
      ),
      body: ListView.builder(
        padding:
            const EdgeInsets.fromLTRB(margemSeguranca, 12, margemSeguranca, 48),
        itemCount: rotas.length + 1,
        itemBuilder: (context, indice) {
          if (indice == 0) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Text(
                '${rotas.length} ${rotas.length == 1 ? 'rota' : 'rotas'} '
                'em $grupo. A primeira é a principal, as demais são '
                'subrotas. Toque para ir direto.',
                style: const TextStyle(color: corMutedTexto, height: 1.45),
              ),
            );
          }
          final rota = rotas[indice - 1];
          return _CartaoRotaCatalogo(
            rota: rota,
            numero: indice,
            principal: indice == 1,
            onTap: () => onAbrir(context, rota),
          );
        },
      ),
    );
  }
}

class _CartaoRotaCatalogo extends StatelessWidget {
  const _CartaoRotaCatalogo({
    required this.rota,
    required this.numero,
    required this.onTap,
    this.principal = false,
  });

  final RotaCatalogoEstudos rota;
  final int numero;
  final VoidCallback onTap;
  final bool principal;

  @override
  Widget build(BuildContext context) {
    final selos = <String>[
      if (principal) 'principal',
      if (rota.oculta) 'oculta',
      if (rota.dinamica) 'dinâmica',
      if (rota.canonica != null &&
          ehReferenciaAdminRotaEstudos(rota.rota))
        'referência, abre ${rota.canonica}',
      if (rota.canonica != null && ehAliasRotaEstudos(rota.rota))
        'alias de ${rota.canonica}',
      if (!rota.temTela && rota.canonica == null) 'sem tela direta',
    ];
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        color: corSuperficieLista,
        child: ListTile(
          key: Key('catalogo-rota-${rota.rota}'),
          leading: Icon(rota.icone, color: corPrincipal),
          title: Text('$numero. ${rota.nome}',
              style: const TextStyle(fontWeight: FontWeight.w400)),
          subtitle: Text(
            [rota.rota, ...selos, if (rota.observacao != null) rota.observacao!]
                .join(' · '),
            style: const TextStyle(color: corMutedTexto),
          ),
          trailing: const Icon(Icons.chevron_right, color: corMutedTexto),
          onTap: onTap,
        ),
      ),
    );
  }
}

/// Preview tela por tela: desliza para o lado, numero e total
/// sempre visiveis, nome e rota no topo. A tela real monta so
/// na pagina atual, sem toque, para nao disparar acao nenhuma.
/// Rota dinamica, sem tela migrada ou com audio e video mostra
/// a ficha da rota com botao de abrir, nunca tela inventada.
class TelaPreviewRotasEstudos extends StatefulWidget {
  const TelaPreviewRotasEstudos({
    super.key,
    required this.rotas,
    required this.onAbrir,
    this.inicial = 0,
  });

  final List<RotaCatalogoEstudos> rotas;
  final void Function(BuildContext context, RotaCatalogoEstudos rota) onAbrir;
  final int inicial;

  @override
  State<TelaPreviewRotasEstudos> createState() =>
      _TelaPreviewRotasEstudosState();
}

class _TelaPreviewRotasEstudosState extends State<TelaPreviewRotasEstudos> {
  late final PageController _paginas;
  late int _atual;

  @override
  void initState() {
    super.initState();
    _atual = widget.inicial.clamp(0, widget.rotas.length - 1);
    _paginas = PageController(initialPage: _atual);
  }

  @override
  void dispose() {
    _paginas.dispose();
    super.dispose();
  }

  void _irPara(int pagina) {
    final destino = pagina.clamp(0, widget.rotas.length - 1);
    _paginas.animateToPage(
      destino,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final rota = widget.rotas[_atual];
    return Scaffold(
      appBar: AppBar(
        leadingWidth: Navigator.canPop(context) ? larguraLeadingBotaoVoltarEstudos : null,
        leading: Navigator.canPop(context)
            ? leadingBotaoVoltarEstudos(
                onPressed: () => Navigator.maybePop(context))
            : null,
        title: Text('Preview ${_atual + 1} de ${widget.rotas.length}'),
      ),
      body: Column(children: [
        Container(
          width: double.infinity,
          color: corSuperficieLista,
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${_atual + 1}. ${rota.nome}',
                  style: const TextStyle(
                      fontSize: 17, fontWeight: FontWeight.w700)),
              Text(
                [rota.rota, rota.grupo, if (rota.oculta) 'oculta']
                    .join(' · '),
                style: const TextStyle(color: corMutedTexto),
              ),
            ],
          ),
        ),
        Expanded(
          child: PageView.builder(
            key: const Key('preview-rotas-paginas'),
            controller: _paginas,
            itemCount: widget.rotas.length,
            onPageChanged: (pagina) => setState(() => _atual = pagina),
            itemBuilder: (context, indice) {
              final item = widget.rotas[indice];
              if (!item.temTela || !item.previewSeguro) {
                return _FichaPreviewRota(
                  rota: item,
                  numero: indice + 1,
                  total: widget.rotas.length,
                  onAbrir: () => widget.onAbrir(context, item),
                );
              }
              return AbsorbPointer(
                key: Key('preview-rota-${item.rota}'),
                child: Builder(builder: item.abrir!),
              );
            },
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
            child: Row(children: [
              IconButton.filledTonal(
                key: const Key('preview-rota-anterior'),
                tooltip: 'Tela anterior',
                onPressed: _atual == 0 ? null : () => _irPara(_atual - 1),
                icon: const Icon(Icons.arrow_back),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  key: const Key('preview-rota-abrir'),
                  onPressed: () => widget.onAbrir(context, rota),
                  icon: const Icon(Icons.open_in_new),
                  label: const Text('Abrir esta tela'),
                ),
              ),
              const SizedBox(width: 10),
              IconButton.filledTonal(
                key: const Key('preview-rota-proxima'),
                tooltip: 'Próxima tela',
                onPressed: _atual == widget.rotas.length - 1
                    ? null
                    : () => _irPara(_atual + 1),
                icon: const Icon(Icons.arrow_forward),
              ),
            ]),
          ),
        ),
      ]),
    );
  }
}

class _FichaPreviewRota extends StatelessWidget {
  const _FichaPreviewRota({
    required this.rota,
    required this.numero,
    required this.total,
    required this.onAbrir,
  });

  final RotaCatalogoEstudos rota;
  final int numero;
  final int total;
  final VoidCallback onAbrir;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Card(
          color: corSuperficieLista,
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Icon(rota.icone, size: 52, color: corPrincipal),
              const SizedBox(height: 14),
              Text('Tela $numero de $total',
                  style: const TextStyle(color: corMutedTexto)),
              const SizedBox(height: 6),
              Text(rota.nome,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 22, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Text(rota.rota,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: corMutedTexto)),
              const SizedBox(height: 12),
              Text(
                rota.observacao ??
                    (rota.dinamica
                        ? 'Rota dinâmica: abre com o item escolhido, '
                            'por isso o preview mostra a ficha.'
                        : 'Preview protegido para não iniciar áudio, '
                            'vídeo ou sessão sozinho.'),
                textAlign: TextAlign.center,
                style: const TextStyle(height: 1.4),
              ),
              const SizedBox(height: 18),
              FilledButton.icon(
                onPressed: onAbrir,
                icon: const Icon(Icons.open_in_new),
                label: const Text('Abrir esta tela'),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
