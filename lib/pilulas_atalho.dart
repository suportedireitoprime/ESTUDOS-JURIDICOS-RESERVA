// Parte de pilulas.dart, regra 598: arquivo gigante quebrado por
// tela, lista, player e dados, mesma biblioteca, sem mudar
// comportamento. Nao importar direto, importar pilulas.dart.

part of 'pilulas.dart';

class _TelaAtalhoAprendaAudio extends StatefulWidget {
  const _TelaAtalhoAprendaAudio({
    required this.chave,
    required this.titulo,
    required this.descricao,
    required this.icone,
    required this.cor,
    required this.itens,
    required this.textoVazio,
  });

  final String chave;
  final String titulo;
  final String descricao;
  final IconData icone;
  final Color cor;
  final List<ItemFolhaAtalhoAprendaAudio> itens;
  final String textoVazio;

  @override
  State<_TelaAtalhoAprendaAudio> createState() =>
      _TelaAtalhoAprendaAudioState();
}

class _TelaAtalhoAprendaAudioState extends State<_TelaAtalhoAprendaAudio> {
  final _buscaCtrl = TextEditingController();
  String _termo = '';

  @override
  void dispose() {
    _buscaCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final termo = _normalizarBuscaTelaAtalho(_termo.trim());
    final filtrados = termo.isEmpty
        ? widget.itens
        : widget.itens
              .where(
                (item) => _normalizarBuscaTelaAtalho(
                  '${item.titulo} ${item.subtitulo}',
                ).contains(termo),
              )
              .toList();
    return Scaffold(
      key: Key('tela-atalho-aprenda-audio-${widget.chave}'),
      backgroundColor: _fundo,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 860),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 20, 0),
                  child: Row(
                    children: [
                      BotaoVoltarEstudos(
                        key: Key('voltar-tela-atalho-${widget.chave}'),
                        onPressed: () => Navigator.of(context).maybePop(),
                      ),
                      const SizedBox(width: 12),
                      Icon(widget.icone, color: widget.cor, size: 28),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          widget.titulo,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (widget.itens.isNotEmpty)
                        Text(
                          '${filtrados.length} de ${widget.itens.length}',
                          style: const TextStyle(
                            color: Color(0xFFB8BCC6),
                            fontSize: 12.5,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                  child: Text(
                    widget.descricao,
                    style: const TextStyle(
                      color: Color(0xFFB8BCC6),
                      fontSize: 13.5,
                      height: 1.45,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
                  child: TextField(
                    key: Key('busca-tela-atalho-${widget.chave}'),
                    controller: _buscaCtrl,
                    textInputAction: TextInputAction.search,
                    style: const TextStyle(color: Colors.white),
                    onChanged: (valor) => setState(() => _termo = valor),
                    decoration: InputDecoration(
                      hintText: 'Buscar em ${widget.titulo}',
                      hintStyle: const TextStyle(color: Color(0xFFB8BCC6)),
                      prefixIcon: const Icon(
                        Icons.search,
                        color: Color(0xFFB8BCC6),
                      ),
                      suffixIcon: _termo.isEmpty
                          ? null
                          : IconButton(
                              key: Key(
                                'limpar-busca-tela-atalho-${widget.chave}',
                              ),
                              tooltip: 'Limpar busca',
                              icon: const Icon(
                                Icons.close,
                                color: Color(0xFFB8BCC6),
                              ),
                              onPressed: () {
                                _buscaCtrl.clear();
                                setState(() => _termo = '');
                              },
                            ),
                      filled: true,
                      fillColor: Color(0xFF2E3036),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide.none,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide.none,
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide(color: widget.cor),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: filtrados.isEmpty
                      ? Padding(
                          padding: const EdgeInsets.fromLTRB(20, 36, 20, 20),
                          child: Text(
                            widget.itens.isEmpty
                                ? (widget.textoVazio.isEmpty
                                      ? 'Nada aqui ainda.'
                                      : widget.textoVazio)
                                : 'Nada encontrado para "${_termo.trim()}" em ${widget.titulo}. Limpe a busca para ver tudo.',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Color(0xFFB8BCC6),
                              height: 1.45,
                            ),
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                          itemCount: filtrados.length,
                          itemBuilder: (contexto, i) {
                            final item = filtrados[i];
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: Material(
                                color: Color(0xFF2E3036),
                                borderRadius: BorderRadius.circular(16),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(16),
                                  onTap: item.onTap == null
                                      ? null
                                      : () {
                                          Navigator.of(contexto).pop();
                                          item.onTap!();
                                        },
                                  child: Padding(
                                    padding: const EdgeInsets.all(14),
                                    child: Row(
                                      children: [
                                        Icon(
                                          item.icone,
                                          color: item.cor ?? widget.cor,
                                          size: 26,
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                item.titulo,
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 15.5,
                                                  fontWeight: FontWeight.w400,
                                                ),
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                item.subtitulo,
                                                style: const TextStyle(
                                                  color: Color(0xFFB8BCC6),
                                                  fontSize: 12.5,
                                                  height: 1.35,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        if (item.onTap != null)
                                          const Icon(
                                            Icons.chevron_right,
                                            color: Color(0xFFB8BCC6),
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
