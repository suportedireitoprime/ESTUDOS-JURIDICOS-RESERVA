// Parte de pilulas.dart, regra 598: apoio da tela de Pilulas,
// mesma biblioteca, sem mudar comportamento. Metodos do estado
// em extensao para a tela caber no teto da regra 597.
part of 'pilulas.dart';

extension _ApoioTelaPilulas on _TelaPilulasVacatioState {
  LeiPilulas? _leiPorId(String id) {
    if (ehConstituicaoAntiga(id: id)) return null;
    for (final lei in catalogoLeisPilulas) {
      if (lei.id == id) return lei;
    }
    return null;
  }

  Future<void> _carregarPessoais() async {
    final resultado = await _pessoais.carregar();
    if (!mounted) return;
    _atualizar(() {
      _favoritos = resultado.favoritos;
      _recentes = resultado.recentes;
    });
  }

  /// Progresso da conta, funcao pilulas. Favorito que so
  /// existia no aparelho sobe para a estrutura e favorito da
  /// conta volta para a lista pessoal, sem apagar nenhum lado.
  Future<void> _carregarProgressoEstrutura() async {
    final progresso = await ServicoEstruturaProgressoEstudos.ler('pilulas');
    if (!mounted) return;
    _atualizar(() => _progressoEstrutura = progresso);
    for (final favorito in _favoritos) {
      if (progresso[favorito.pilulaId]?.favorito != true) {
        unawaited(
          ServicoEstruturaProgressoEstudos.registrar(
            'pilulas',
            favorito.pilulaId,
            favorito: true,
          ),
        );
      }
    }
  }

  /// Posicao real do player global vira percentual na conta,
  /// concluida aos 95 por cento, sem apagar conclusao anterior
  /// quando a pessoa ouve de novo do inicio.
  void _aoMudarPlayerPilulas() {
    final faixa = _player.faixaAtual;
    if (faixa == null) return;
    final partes = faixa.id.split(':');
    if (partes.length != 2) return;
    final lei = _leiPorId(partes[0]);
    final area = lei == null ? null : areaDaLeiPilulas(lei.id);
    final numero = int.tryParse(partes[1]);
    if (lei == null || area == null || numero == null) return;
    if (pilulaDisponivelDe(area.id, numero) == null) return;
    final duracao = _player.duracao?.inMilliseconds ?? 0;
    if (duracao <= 0) return;
    final percentual = ((_player.posicao.inMilliseconds / duracao) * 100)
        .round()
        .clamp(0, 100);
    final anterior = _progressoEstrutura[faixa.id];
    final concluida = (anterior?.concluida ?? false) || percentual >= 95;
    if (anterior?.percentual != percentual ||
        anterior?.concluida != concluida) {
      if (mounted) {
        _atualizar(
          () => _progressoEstrutura = {
            ..._progressoEstrutura,
            faixa.id: ProgressoEstruturaEstudos(
              percentual: percentual,
              concluida: concluida,
              favorito: anterior?.favorito ?? _ehFavorita(faixa.id),
              aberturas: anterior?.aberturas ?? 0,
            ),
          },
        );
      }
    }
    _salvarPosicaoPilula();
  }

  void _salvarPosicaoPilula({bool forcado = false}) {
    final faixa = _player.faixaAtual;
    if (faixa == null) return;
    final progresso = _progressoEstrutura[faixa.id];
    if (progresso == null) return;
    final ultimo = _ultimoPercentualSalvoCache;
    final mesmaFaixa = _ultimaChavePosicaoCache == faixa.id;
    if (!forcado &&
        mesmaFaixa &&
        ultimo != null &&
        _player.tocando &&
        (progresso.percentual - ultimo).abs() < 5 &&
        !(progresso.concluida && ultimo < 95)) {
      return;
    }
    _ultimaChavePosicaoCache = faixa.id;
    _ultimoPercentualSalvoCache = progresso.percentual;
    unawaited(
      ServicoEstruturaProgressoEstudos.registrar(
        'pilulas',
        faixa.id,
        percentual: progresso.percentual,
        concluida: progresso.concluida,
      ),
    );
  }

  bool _ehFavorita(String pilulaId) =>
      _favoritos.any((f) => f.pilulaId == pilulaId);

  Future<void> _alternarFavorita(PilulaSnapshotVacatio snapshot) async {
    await _pessoais.alternarFavorita(snapshot);
    final favoritos = await _pessoais.lerFavoritosLocais();
    final favorita = favoritos.any((f) => f.pilulaId == snapshot.pilulaId);
    final anterior = _progressoEstrutura[snapshot.pilulaId];
    if (mounted) {
      _atualizar(() {
        _favoritos = favoritos;
        _progressoEstrutura = {
          ..._progressoEstrutura,
          snapshot.pilulaId: ProgressoEstruturaEstudos(
            percentual: anterior?.percentual ?? 0,
            concluida: anterior?.concluida ?? false,
            favorito: favorita,
            aberturas: anterior?.aberturas ?? 0,
          ),
        };
      });
    }
    unawaited(
      ServicoEstruturaProgressoEstudos.registrar(
        'pilulas',
        snapshot.pilulaId,
        favorito: favorita,
      ),
    );
  }
  /// Atalhos do painel abrindo tela nova dedicada, igual
  /// Lei Seca: Em Alta com as pilulas mais ouvidas tocaveis,
  /// Favoritos e Recentes reais do aparelho e Desempenho com a
  /// contagem real do catalogo e das pilulas prontas.
  Future<void> _abrirAtalho(String chave) async {
    const cor = Color(0xFF8A2BE2);
    switch (chave) {
      case 'alta':
        // Em Alta real da conta de todos os alunos, agregado
        // por chave. Sem abertura registrada, estado honesto,
        // nunca lista fixa fingindo ranking.
        final alta = await ServicoEstruturaProgressoEstudos.emAlta('pilulas');
        if (!mounted) return;
        await _abrirTelaAtalhoAprendaAudio(
          context,
          chave: 'pilulas-em-alta',
          titulo: 'Em Alta',
          descricao: 'As pílulas mais ouvidas por todos os alunos.',
          icone: Icons.local_fire_department_outlined,
          cor: cor,
          textoVazio: 'Ainda sem pílulas ouvidas registradas. O ranking nasce das ouvidas de verdade.',
          itens: [
            for (final linha in alta)
              if (_pilulaPorChave('${linha['chave']}') case final resolvida?)
                ItemFolhaAtalhoAprendaAudio(
                  titulo: '${resolvida.$3.artigo} · ${resolvida.$3.titulo}',
                  subtitulo:
                      '${resolvida.$1.nome} · ${linha['aberturas']} aberturas · ${linha['pessoas']} alunos',
                  icone: Icons.local_fire_department_outlined,
                  cor: resolvida.$2.cor,
                  onTap: () =>
                      _tocarPilula(resolvida.$1, resolvida.$2, resolvida.$3),
                ),
          ],
        );
      case 'favoritos':
        await _abrirTelaAtalhoAprendaAudio(
          context,
          chave: 'pilulas-favoritos',
          titulo: 'Favoritos',
          descricao: 'Pílulas que você guardou com o coração.',
          icone: Icons.favorite_border,
          cor: cor,
          textoVazio: 'Nenhum favorito ainda. Toque no coração de uma pílula para guardar aqui.',
          itens: [
            for (final item in _favoritos)
              ItemFolhaAtalhoAprendaAudio(
                titulo: '${item.artigoRotulo} · ${item.titulo}',
                subtitulo: item.duracao == null
                    ? item.leiNome
                    : '${item.leiNome} · ${item.duracao}',
                icone: Icons.favorite,
                cor: item.cor,
                onTap: () => _abrirPessoal(item),
              ),
          ],
        );
      case 'recentes':
        await _abrirTelaAtalhoAprendaAudio(
          context,
          chave: 'pilulas-recentes',
          titulo: 'Recentes',
          descricao: 'O que você ouviu por último nas Pílulas.',
          icone: Icons.history,
          cor: cor,
          textoVazio: 'Nada ouvido ainda. Comece pelos códigos principais ou pelo Em Alta.',
          itens: [
            for (final item in _recentes)
              ItemFolhaAtalhoAprendaAudio(
                titulo: '${item.artigoRotulo} · ${item.titulo}',
                subtitulo: item.duracao == null
                    ? item.leiNome
                    : '${item.leiNome} · ${item.duracao}',
                icone: Icons.headphones,
                cor: item.cor,
                onTap: () => _abrirPessoal(item),
              ),
          ],
        );
      case 'desempenho':
        final totalLeis = categoriasPilulas.fold<int>(
          0,
          (soma, c) => soma + leisDaCategoriaPilulas(c.id).length,
        );
        final concluidas = _progressoEstrutura.values
            .where((p) => p.concluida)
            .length;
        final emAndamento = _progressoEstrutura.values
            .where((p) => !p.concluida && p.percentual > 0)
            .length;
        final aberturas = _progressoEstrutura.values.fold<int>(
          0,
          (soma, p) => soma + p.aberturas,
        );
        await _abrirTelaAtalhoAprendaAudio(
          context,
          chave: 'pilulas-desempenho',
          titulo: 'Desempenho',
          descricao: 'Seu avanço nas Pílulas, salvo na sua conta.',
          icone: Icons.bar_chart_outlined,
          cor: cor,
          itens: [
            ItemFolhaAtalhoAprendaAudio(
              titulo:
                  '$concluidas de ${pilulasDisponiveis.length} pílulas concluídas',
              subtitulo: concluidas == 0
                  ? 'Ouça uma pílula até 95% para concluir a primeira.'
                  : 'Concluída é pílula ouvida até 95% ou mais.',
              icone: Icons.emoji_events_outlined,
            ),
            ItemFolhaAtalhoAprendaAudio(
              titulo: '$emAndamento em andamento',
              subtitulo: emAndamento == 0
                  ? 'Pílula começada e não concluída aparece aqui.'
                  : 'Continue de onde parou pelos Recentes.',
              icone: Icons.headphones,
              onTap: () => _abrirAtalho('recentes'),
            ),
            ItemFolhaAtalhoAprendaAudio(
              titulo: '$aberturas aberturas registradas',
              subtitulo: 'Plays das pílulas salvos na sua conta.',
              icone: Icons.play_circle_outline,
            ),
            ItemFolhaAtalhoAprendaAudio(
              titulo: '${pilulasDisponiveis.length} pílulas prontas',
              subtitulo:
                  'Áudio curto de um artigo por vez, nas leis com área pronta.',
              icone: Icons.headphones,
            ),
            ItemFolhaAtalhoAprendaAudio(
              titulo: '$totalLeis leis no catálogo',
              subtitulo:
                  'Códigos principais primeiro, depois o Explorar Catálogo.',
              icone: Icons.menu_book_outlined,
            ),
            ItemFolhaAtalhoAprendaAudio(
              titulo: '${_favoritos.length} favoritos',
              subtitulo: _favoritos.isEmpty
                  ? 'Toque no coração de uma pílula para guardar.'
                  : 'Pílulas guardadas para ouvir de novo.',
              icone: Icons.favorite_border,
              onTap: () => _abrirAtalho('favoritos'),
            ),
            ItemFolhaAtalhoAprendaAudio(
              titulo: '${_recentes.length} recentes',
              subtitulo: _recentes.isEmpty
                  ? 'O que você ouvir aparece aqui.'
                  : 'Últimas pílulas ouvidas.',
              icone: Icons.history,
              onTap: () => _abrirAtalho('recentes'),
            ),
          ],
        );
    }
  }

  /// Lista de leis de uma categoria do Explorar Catalogo, ou de
  /// todas no Ver todos. Tocar na lei volta e abre os artigos
  /// dela, com audio real onde a pilula ja existe.
  void _abrirListaLeis(String titulo, List<LeiPilulas> leis) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (contextoPagina) {
          final topo = MediaQuery.paddingOf(contextoPagina).top;
          return Scaffold(
            backgroundColor: _fundo,
            body: ListView(
              padding: EdgeInsets.fromLTRB(16, topo + 8, 16, 28),
              children: [
                Row(
                  children: [
                    BotaoVoltarEstudos(
                      onPressed: () => Navigator.of(contextoPagina).maybePop(),
                    ),
                    Expanded(
                      child: Text(
                        titulo,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 19,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Text(
                      '${leis.length} ${leis.length == 1 ? 'lei' : 'leis'}',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: .55),
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (leis.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 32),
                    child: Text(
                      'Nenhuma lei nesta categoria no catálogo.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: .55),
                      ),
                    ),
                  )
                else
                  _gradeLista(
                    contextoPagina,
                    leis,
                    onLei: (lei) {
                      Navigator.of(contextoPagina).pop();
                      _abrirLei(lei);
                    },
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _tituloSecao(String texto, {IconData? icone, Color? corBarra}) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 20,
          decoration: BoxDecoration(
            color: corBarra ?? _vermelho,
            borderRadius: BorderRadius.circular(999),
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            texto.toUpperCase(),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w700,
              letterSpacing: .4,
              height: 1.1,
            ),
          ),
        ),
        if (icone != null) ...[
          const SizedBox(width: 8),
          Icon(icone, size: 16, color: const Color(0xFFFBBF24)),
        ],
      ],
    );
  }

}

/// Tela nova dedicada de atalho do Aprenda em audio, ordem de
/// Wesley em 2026-12-23: atalho abaixo da busca abre tela nova
/// com titulo, voltar e busca propria, nunca a mesma tela nem
/// folha. Conteudo e estado vazio honesto vem de quem chama,
/// com os mesmos dados reais de conta, progresso e player.
/// Tocar num item volta para a tela de origem e so entao roda
/// a acao, igual ao comportamento anterior, para o player e a
/// navegacao de destino nascerem da origem.
Future<void> _abrirTelaAtalhoAprendaAudio(
  BuildContext context, {
  required String chave,
  required String titulo,
  required String descricao,
  required IconData icone,
  required Color cor,
  List<ItemFolhaAtalhoAprendaAudio> itens = const [],
  String textoVazio = '',
}) {
  return Navigator.of(context).push<void>(
    MaterialPageRoute<void>(
      settings: RouteSettings(name: 'atalho-$chave'),
      builder: (_) => _TelaAtalhoAprendaAudio(
        chave: chave,
        titulo: titulo,
        descricao: descricao,
        icone: icone,
        cor: cor,
        itens: itens,
        textoVazio: textoVazio,
      ),
    ),
  );
}

/// Duracao da pilula em segundos, do texto real gravado,
/// como 2 min 29 s.
int _segundosDuracaoPilulas(String duracao) {
  final numeros = RegExp(r'\d+')
      .allMatches(duracao)
      .map((m) => int.parse(m.group(0)!))
      .toList();
  if (numeros.isEmpty) return 0;
  if (duracao.contains('h')) {
    return numeros.first * 3600 + (numeros.length > 1 ? numeros[1] * 60 : 0);
  }
  if (numeros.length == 1) return numeros.first;
  return numeros.first * 60 + numeros[1];
}

String _tempoPilulas(int segundos) {
  if (segundos < 60) return '$segundos s';
  final minutos = (segundos / 60).round();
  if (minutos < 60) return '$minutos min';
  final horas = minutos ~/ 60;
  final resto = minutos % 60;
  return resto == 0
      ? '$horas h'
      : '$horas h ${resto.toString().padLeft(2, '0')} min';
}

String _normalizarBuscaTelaAtalho(String texto) {
  const trocas = {
    'á': 'a',
    'à': 'a',
    'â': 'a',
    'ã': 'a',
    'ä': 'a',
    'é': 'e',
    'è': 'e',
    'ê': 'e',
    'ë': 'e',
    'í': 'i',
    'ì': 'i',
    'î': 'i',
    'ï': 'i',
    'ó': 'o',
    'ò': 'o',
    'ô': 'o',
    'õ': 'o',
    'ö': 'o',
    'ú': 'u',
    'ù': 'u',
    'û': 'u',
    'ü': 'u',
    'ç': 'c',
    'ñ': 'n',
  };
  final limpo = StringBuffer();
  for (final letra in texto.toLowerCase().split('')) {
    limpo.write(trocas[letra] ?? letra);
  }
  return limpo.toString();
}
