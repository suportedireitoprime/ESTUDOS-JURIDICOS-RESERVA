// Radar convertido do Vacatio real, uma tela por rota:
// /radares pages/Radares.tsx, /radar e /radar-legislativo
// pages/RadarLegislativo.tsx, /radar-360 pages/Radar360.tsx e os
// paineis em radar_paineis.dart. Mesmo Supabase da VPS e mesmas APIs
// oficiais da Camara e do Senado, design igual ao real.
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import 'main.dart'
    show corBorda, corCard, corMuted, corMutedTexto, corPrincipal, corTexto;
import 'motion_navegacao_estudos.dart';
import 'radar_comum.dart';
import 'radar_dados.dart';
import 'radar_resenha.dart';

export 'radar_dados.dart';
export 'radar_paineis.dart';
export 'radar_resenha.dart';

/// Largura de decodificacao da imagem do painel pelo tamanho
/// exibido: conteudo de ate 768 menos margens, imagem em 78
/// por cento da largura, vezes a densidade da tela, teto no
/// tamanho do arquivo.
int _larguraCacheImagemRadar(BuildContext context) {
  final larguraTela = MediaQuery.sizeOf(context).width;
  final larguraConteudo = larguraTela > 768 ? 768.0 : larguraTela;
  final exibida = (larguraConteudo - 32) * .78;
  final pixels = (exibida * MediaQuery.devicePixelRatioOf(context)).round();
  return pixels < 1 ? 1 : (pixels > 900 ? 900 : pixels);
}

/// Entrada antiga do menu lateral e do painel: /radar do real.
typedef TelaRadar = TelaRadarLegislativo;

// ------------------------------------------------------------------ /radares

class TelaRadares extends StatelessWidget {
  const TelaRadares({
    super.key,
    this.onVoltar,
    this.onAbrirRadar360,
    this.onAbrirResenha,
  });
  final VoidCallback? onVoltar;
  final VoidCallback? onAbrirRadar360;
  final VoidCallback? onAbrirResenha;

  @override
  Widget build(BuildContext context) {
    return TelaBaseRadar(
      titulo: 'Radares',
      subtitulo: 'Panorama legislativo em tempo real',
      onVoltar: onVoltar,
      corpo: ConteudoRadar(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 112),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: AspectRatio(
              aspectRatio: 16 / 10,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        center: Alignment(0, -.4),
                        radius: 1.1,
                        colors: [
                          Color(0xFF3A0F0A),
                          Color(0xFF1A0605),
                          Color(0xFF080303),
                        ],
                        stops: [0, .45, 1],
                      ),
                    ),
                  ),
                  Center(
                    child: FractionallySizedBox(
                      widthFactor: .78,
                      heightFactor: .92,
                      // Regra 705 B: decodifica no tamanho
                      // exibido, nao nos 900 por 900 do arquivo.
                      child: Image.asset(
                        'assets/images/radar/radar-leis.webp',
                        fit: BoxFit.contain,
                        cacheWidth: _larguraCacheImagemRadar(context),
                      ),
                    ),
                  ),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Color(0x80000000),
                          Colors.transparent,
                          Colors.transparent,
                          Color(0xD9000000),
                        ],
                        stops: [0, .25, .6, 1],
                      ),
                    ),
                  ),
                  Positioned(
                    left: 16,
                    right: 16,
                    bottom: 16,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: corPrincipal,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.radar, size: 14, color: Colors.white),
                              SizedBox(width: 6),
                              Text(
                                'PROJETOS EM TRAMITAÇÃO',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: .5,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Radar 360',
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w800,
                            height: 1.15,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Acompanha em tempo real os Projetos de Lei e PECs em tramitação na Câmara dos Deputados e no Senado Federal que podem alterar artigos e leis vigentes.',
            style: TextStyle(
              fontSize: 16,
              height: 1.55,
              color: corTexto.withValues(alpha: .8),
            ),
          ),
          const SizedBox(height: 20),
          for (final bullet in const [
            'Projetos de Lei (PL, PLP, PEC) em tramitação',
            'Deputados e Senadores autores das proposições',
            'Destaque para projetos que alteram Leis e Códigos',
          ]) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: corMuted.withValues(alpha: .4),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: corBorda),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.check_circle_outline,
                    size: 20,
                    color: corPrincipal,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      bullet,
                      style: const TextStyle(fontSize: 14, color: corTexto),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
          const SizedBox(height: 12),
          SizedBox(
            height: 56,
            child: FilledButton(
              onPressed: onAbrirRadar360 ??
                  () => empurrarRadar(context, const TelaRadarLegislativo()),
              style: FilledButton.styleFrom(
                backgroundColor: corPrincipal,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Abrir Radar 360',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w400),
                  ),
                  SizedBox(width: 8),
                  Icon(Icons.arrow_forward, size: 20),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          // Resenha Diaria dentro dos Radares, ordem de Mason em
          // 2026-12-19: scrape-resenha-diaria nossa alimenta a
          // tabela e esta entrada abre os atos do DOU por dia.
          SizedBox(
            height: 56,
            child: OutlinedButton(
              key: const Key('radares-resenha-diaria'),
              onPressed: onAbrirResenha ??
                  () => empurrarRadar(context, const TelaRadar360()),
              style: OutlinedButton.styleFrom(
                foregroundColor: corTexto,
                side: BorderSide(color: corPrincipal.withValues(alpha: .6)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.newspaper_outlined, size: 20),
                  SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      'Resenha Diária do DOU',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.w400),
                    ),
                  ),
                  SizedBox(width: 8),
                  Icon(Icons.arrow_forward, size: 20),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ------------------------------------------------- /radar e /radar-legislativo

typedef CarregadorTramitandoRadar = Future<List<ProposicaoTramitandoRadar>>
    Function(bool forcar);
typedef CarregadorHistoricoRadar = Future<List<PassoTramitacaoRadar>> Function(
  ProposicaoTramitandoRadar proposicao,
);

class TelaRadarLegislativo extends StatefulWidget {
  const TelaRadarLegislativo({
    super.key,
    this.onVoltar,
    this.carregar,
    this.carregarHistorico,
  });
  final VoidCallback? onVoltar;
  final CarregadorTramitandoRadar? carregar;
  final CarregadorHistoricoRadar? carregarHistorico;

  @override
  State<TelaRadarLegislativo> createState() => _TelaRadarLegislativoState();
}

class _TelaRadarLegislativoState extends State<TelaRadarLegislativo> {
  List<ProposicaoTramitandoRadar> _itens = const [];
  bool _carregando = true;
  bool _atualizando = false;
  bool _erroCarregar = false;
  bool _infoAberta = false;
  String _busca = '';
  CategoriaNormaRadar _categoria = CategoriaNormaRadar.todas;
  CasaRadar? _casa;
  String _tipo = 'todos';
  String _ano = 'todos';
  String _parlamentar = 'todos';
  bool _apenasAlteracao = false;
  final _buscaController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _carregar(false);
  }

  @override
  void dispose() {
    _buscaController.dispose();
    super.dispose();
  }

  Future<void> _carregar(bool forcar) async {
    setState(() {
      _erroCarregar = false;
      if (forcar) {
        _atualizando = true;
      } else {
        _carregando = true;
      }
    });
    try {
      final dados =
          await (widget.carregar ?? ((f) => buscarTramitandoRadar(forcar: f)))(
        forcar,
      );
      if (!mounted) return;
      setState(() => _itens = dados);
      if (forcar) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Radar 360 atualizado com sucesso!')),
        );
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _erroCarregar = true);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Não foi possível sincronizar os dados do Congresso.'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _carregando = false;
          _atualizando = false;
        });
      }
    }
  }

  bool get _temFiltro =>
      _busca.isNotEmpty ||
      _categoria != CategoriaNormaRadar.todas ||
      _casa != null ||
      _tipo != 'todos' ||
      _ano != 'todos' ||
      _parlamentar != 'todos' ||
      _apenasAlteracao;

  void _limparFiltros() {
    setState(() {
      _busca = '';
      _buscaController.clear();
      _categoria = CategoriaNormaRadar.todas;
      _casa = null;
      _tipo = 'todos';
      _ano = 'todos';
      _parlamentar = 'todos';
      _apenasAlteracao = false;
    });
  }

  List<ProposicaoTramitandoRadar> get _filtrados => filtrarTramitandoRadar(
        _itens,
        busca: _busca,
        categoria: _categoria,
        casa: _casa,
        tipo: _tipo,
        ano: _ano,
        parlamentar: _parlamentar,
        apenasAlteracao: _apenasAlteracao,
      );

  Map<CategoriaNormaRadar, int> get _contagens {
    final mapa = {for (final c in CategoriaNormaRadar.values) c: 0};
    mapa[CategoriaNormaRadar.todas] = _itens.length;
    for (final item in _itens) {
      final cat = categoriaProposicaoRadar(item);
      mapa[cat] = (mapa[cat] ?? 0) + 1;
    }
    return mapa;
  }

  List<(String, int)> get _parlamentares {
    final mapa = <String, int>{};
    for (final i in _itens) {
      if (i.autorNome.isNotEmpty &&
          i.autorNome != 'Deputado(a) Federal' &&
          i.autorNome != 'Senador(a)') {
        mapa[i.autorNome] = (mapa[i.autorNome] ?? 0) + 1;
      }
    }
    final lista = mapa.entries.map((e) => (e.key, e.value)).toList()
      ..sort((a, b) => b.$2.compareTo(a.$2));
    return lista;
  }

  List<String> get _anos {
    final anos = _itens
        .map((i) => i.ano)
        .where((a) => a.isNotEmpty)
        .toSet()
        .toList()
      ..sort((a, b) => b.compareTo(a));
    return anos;
  }

  Color _corTipo(String tipo) => switch (tipo.toUpperCase()) {
        'PLP' => corAmbarRadar,
        'PEC' => corRosaRadar,
        _ => corAzulRadar,
      };

  (String, Color) _badgeCategoria(CategoriaNormaRadar cat) => switch (cat) {
        CategoriaNormaRadar.constituicao => ('Constituição', corRosaRadar),
        CategoriaNormaRadar.codigos => ('Código', corIndigoRadar),
        CategoriaNormaRadar.estatutos => ('Estatuto', corAmbarRadar),
        _ => ('Lei Ordinária', corVerdeRadar),
      };

  void _abrirDetalhe(ProposicaoTramitandoRadar item) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: corCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _DetalheTramitandoRadar(
        item: item,
        carregarHistorico:
            widget.carregarHistorico ?? buscarHistoricoTramitacaoRadar,
      ),
    );
  }

  String _valorEstatistica(int valor) =>
      _carregando && _itens.isEmpty
          ? '...'
          : _erroCarregar && _itens.isEmpty
              ? '—'
              : '$valor';

  int? _contagemChip(int? valor) =>
      (_carregando || _erroCarregar) && _itens.isEmpty ? null : valor;

  Widget _estatistica(String rotulo, int valor, IconData icone, Color cor) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: corCard.withValues(alpha: .4),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: .05)),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icone, size: 12, color: cor),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  rotulo,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w400,
                    color:
                        rotulo == 'Altera Leis' ? corAmbarRadar : corMutedTexto,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          ValoresAnimadosMotion(
            valores: [valor.toDouble()],
            deZero: true,
            construir: (context, valores) => Text(
            _valorEstatistica(valores.first.round()),
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w400,
              color:
                  rotulo == 'Altera Leis' ? const Color(0xFFFCD34D) : corTexto,
            ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _cartaoProposicao(ProposicaoTramitandoRadar item) {
    final ehCamara = item.casa == CasaRadar.camara;
    final (rotuloCategoria, corCategoria) = _badgeCategoria(
      categoriaProposicaoRadar(item),
    );
    return CartaoRadar(
      onTap: () => _abrirDetalhe(item),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 6,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              TagRadar(
                texto: ehCamara ? 'Câmara' : 'Senado',
                cor: ehCamara ? corAzulRadar : corVerdeRadar,
                icone: ehCamara ? Icons.business : Icons.account_balance,
              ),
              TagRadar(texto: item.siglaTipo, cor: _corTipo(item.siglaTipo)),
              TagRadar(
                texto: rotuloCategoria,
                cor: corCategoria,
                maiusculas: true,
              ),
              Text(
                item.codigoIdentificacao,
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w400,
                  color: corTexto,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: corAmbarRadar.withValues(alpha: .10),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: corAmbarRadar.withValues(alpha: .2),
                  ),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.circle, size: 6, color: corAmbarRadar),
                    SizedBox(width: 4),
                    Text(
                      'Em tramitação',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w400,
                        color: corAmbarRadar,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (item.alteraLegislacao && item.leiAlvo.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    corAmbarRadar.withValues(alpha: .15),
                    corAmbarRadar.withValues(alpha: .04),
                  ],
                ),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: corAmbarRadar.withValues(alpha: .35)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: corAmbarRadar.withValues(alpha: .2),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: corAmbarRadar.withValues(alpha: .3),
                      ),
                    ),
                    child: const Icon(
                      Icons.balance,
                      size: 16,
                      color: corAmbarRadar,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'ALTERA LEGISLAÇÃO:',
                          style: TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 1,
                            color: corAmbarRadar,
                          ),
                        ),
                        Text(
                          item.leiAlvo,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w400,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: corAmbarRadar,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Text(
                      'Impacto Direto',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w400,
                        color: Colors.black,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 10),
          Text(
            item.ementa,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13,
              height: 1.5,
              color: corTexto.withValues(alpha: .9),
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.only(top: 10),
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(color: Colors.white.withValues(alpha: .05)),
              ),
            ),
            child: Row(
              children: [
                AvatarRadar(
                  nome: item.autorNome,
                  fotoUrl: item.autorFotoUrl,
                  tamanho: 24,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    item.autorPartido.isEmpty
                        ? item.autorNome
                        : '${item.autorNome} (${item.autorPartido}${item.autorUf.isEmpty ? '' : '/${item.autorUf}'})',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w400,
                      color: corTexto,
                    ),
                  ),
                ),
                const Text(
                  'Ver tramitação',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w400,
                    color: corRoxoRadar,
                  ),
                ),
                const Icon(Icons.chevron_right, size: 14, color: corRoxoRadar),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final contagens = _contagens;
    final filtrados = _filtrados;
    return TelaBaseRadar(
      titulo: 'Radar 360',
      subtitulo: 'Projetos em tramitação no Congresso Nacional',
      onVoltar: widget.onVoltar,
      acaoDireita: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          BotaoIconeRadar(
            icone: Icons.info_outline,
            rotulo: 'Sobre o Radar 360',
            ativo: _infoAberta,
            onTap: () => setState(() => _infoAberta = !_infoAberta),
          ),
          const SizedBox(width: 6),
          BotaoIconeRadar(
            icone: Icons.refresh,
            rotulo: 'Atualizar dados',
            habilitado: !_atualizando && !_carregando,
            onTap: () => _carregar(true),
          ),
        ],
      ),
      corpo: ConteudoRadar(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 112),
        children: [
          if (_infoAberta) ...[
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: corCard.withValues(alpha: .8),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: corRoxoRadar.withValues(alpha: .3)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.radar, size: 16, color: corRoxoRadar),
                      SizedBox(width: 8),
                      Text(
                        'Como funciona o Radar 360?',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w400,
                          color: corTexto,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'O Radar 360 acompanha em tempo real as proposições legislativas (PL, PLP, PEC) em tramitação na Câmara dos Deputados e no Senado Federal.',
                    style: TextStyle(
                      fontSize: 12.5,
                      height: 1.55,
                      color: corMutedTexto,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Focado nas matérias que ainda estão tramitando e que alteram Códigos (Penal, Civil, CLT, Processo, etc.), a Constituição ou Estatutos (ECA, OAB, Idoso).',
                    style: TextStyle(
                      fontSize: 12.5,
                      height: 1.55,
                      color: corMutedTexto,
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Row(
                    children: [
                      Icon(Icons.auto_awesome, size: 14, color: corRoxoRadar),
                      SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Dados oficiais sincronizados em tempo real com a Câmara e o Senado',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w400,
                            color: corRoxoRadar,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
          Row(
            children: [
              Expanded(
                child: _estatistica(
                  'Câmara',
                  _itens.where((i) => i.casa == CasaRadar.camara).length,
                  Icons.business,
                  corAzulRadar,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _estatistica(
                  'Senado',
                  _itens.where((i) => i.casa == CasaRadar.senado).length,
                  Icons.account_balance,
                  corVerdeRadar,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _estatistica(
                  'Altera Leis',
                  _itens.where((i) => i.alteraLegislacao).length,
                  Icons.balance,
                  corAmbarRadar,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          CampoBuscaRadar(
            controller: _buscaController,
            hint:
                'Buscar por número (ex: PL 5539), parlamentar, código, estatuto...',
            onChanged: (v) => setState(() => _busca = v),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(Icons.layers, size: 14, color: corRoxoRadar),
              const SizedBox(width: 6),
              const Text(
                'LEGISLAÇÃO AFETADA',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  letterSpacing: .8,
                  color: Color(0xFFD8B4FE),
                ),
              ),
              const Spacer(),
              if (_categoria != CategoriaNormaRadar.todas)
                GestureDetector(
                  onTap: () =>
                      setState(() => _categoria = CategoriaNormaRadar.todas),
                  child: const Text(
                    'ver todas',
                    style: TextStyle(
                      fontSize: 10,
                      color: corRoxoRadar,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          LinhaChipsRadar(
            children: [
              ChipFiltroRadar(
                texto: 'Todas as Leis',
                ativo: _categoria == CategoriaNormaRadar.todas,
                corAtivo: corRoxoForteRadar,
                contagem: _contagemChip(contagens[CategoriaNormaRadar.todas]),
                onTap: () =>
                    setState(() => _categoria = CategoriaNormaRadar.todas),
              ),
              ChipFiltroRadar(
                texto: 'Códigos',
                icone: Icons.balance,
                ativo: _categoria == CategoriaNormaRadar.codigos,
                corAtivo: const Color(0xFF4F46E5),
                corTextoInativo: const Color(0xFFA5B4FC),
                contagem: _contagemChip(contagens[CategoriaNormaRadar.codigos]),
                onTap: () =>
                    setState(() => _categoria = CategoriaNormaRadar.codigos),
              ),
              ChipFiltroRadar(
                texto: 'Constituição',
                icone: Icons.account_balance,
                ativo: _categoria == CategoriaNormaRadar.constituicao,
                corAtivo: const Color(0xFFE11D48),
                corTextoInativo: const Color(0xFFFDA4AF),
                contagem: _contagemChip(contagens[CategoriaNormaRadar.constituicao]),
                onTap: () => setState(
                  () => _categoria = CategoriaNormaRadar.constituicao,
                ),
              ),
              ChipFiltroRadar(
                texto: 'Estatutos',
                icone: Icons.description_outlined,
                ativo: _categoria == CategoriaNormaRadar.estatutos,
                corAtivo: const Color(0xFFD97706),
                corTextoInativo: const Color(0xFFFCD34D),
                contagem: _contagemChip(contagens[CategoriaNormaRadar.estatutos]),
                onTap: () =>
                    setState(() => _categoria = CategoriaNormaRadar.estatutos),
              ),
              ChipFiltroRadar(
                texto: 'Leis Ordinárias',
                icone: Icons.description_outlined,
                ativo: _categoria == CategoriaNormaRadar.leis,
                corAtivo: const Color(0xFF059669),
                corTextoInativo: const Color(0xFF6EE7B7),
                contagem: _contagemChip(contagens[CategoriaNormaRadar.leis]),
                onTap: () =>
                    setState(() => _categoria = CategoriaNormaRadar.leis),
              ),
            ],
          ),
          const SizedBox(height: 8),
          LinhaChipsRadar(
            children: [
              ChipFiltroRadar(
                texto: 'Congresso (Todas)',
                ativo: _casa == null,
                corAtivo: corRoxoForteRadar,
                raio: 8,
                onTap: () => setState(() => _casa = null),
              ),
              ChipFiltroRadar(
                texto: 'Câmara dos Deputados',
                icone: Icons.business,
                ativo: _casa == CasaRadar.camara,
                corAtivo: const Color(0xFF2563EB),
                raio: 8,
                onTap: () => setState(() => _casa = CasaRadar.camara),
              ),
              ChipFiltroRadar(
                texto: 'Senado Federal',
                icone: Icons.account_balance,
                ativo: _casa == CasaRadar.senado,
                corAtivo: const Color(0xFF059669),
                raio: 8,
                onTap: () => setState(() => _casa = CasaRadar.senado),
              ),
            ],
          ),
          const SizedBox(height: 8),
          LinhaChipsRadar(
            children: [
              ChipFiltroRadar(
                texto: 'TODOS OS TIPOS',
                ativo: _tipo == 'todos',
                raio: 6,
                fonte: 11,
                onTap: () => setState(() => _tipo = 'todos'),
              ),
              for (final t in const ['PL', 'PLP', 'PEC'])
                ChipFiltroRadar(
                  texto: t,
                  ativo: _tipo == t,
                  corAtivo: _corTipo(t).withValues(alpha: .85),
                  corTextoInativo: _corTipo(t),
                  raio: 6,
                  fonte: 11,
                  onTap: () => setState(() => _tipo = t),
                ),
              ChipFiltroRadar(
                texto: 'Altera Legislação',
                icone: Icons.balance,
                ativo: _apenasAlteracao,
                corAtivo: corAmbarRadar,
                corTextoInativo: const Color(0xFFFCD34D),
                raio: 6,
                fonte: 11,
                onTap: () =>
                    setState(() => _apenasAlteracao = !_apenasAlteracao),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.only(top: 8),
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(color: Colors.white.withValues(alpha: .05)),
              ),
            ),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const Icon(Icons.calendar_today, size: 12, color: corRoxoRadar),
                ChipFiltroRadar(
                  texto: 'Todos',
                  ativo: _ano == 'todos',
                  raio: 4,
                  fonte: 11,
                  onTap: () => setState(() => _ano = 'todos'),
                ),
                for (final ano in _anos.take(4))
                  ChipFiltroRadar(
                    texto: ano,
                    ativo: _ano == ano,
                    raio: 4,
                    fonte: 11,
                    onTap: () => setState(() => _ano = ano),
                  ),
                SizedBox(
                  width: 210,
                  height: 36,
                  child: DropdownButtonFormField<String>(
                    initialValue: _parlamentar,
                    isExpanded: true,
                    dropdownColor: corCard,
                    style: const TextStyle(fontSize: 11, color: corTexto),
                    decoration: InputDecoration(
                      prefixIcon: const Icon(
                        Icons.person,
                        size: 14,
                        color: corAzulRadar,
                      ),
                      filled: true,
                      fillColor: corMuted.withValues(alpha: .5),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(
                          color: Colors.white.withValues(alpha: .10),
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(
                          color: Colors.white.withValues(alpha: .10),
                        ),
                      ),
                    ),
                    items: [
                      const DropdownMenuItem(
                        value: 'todos',
                        child: Text('Todos os parlamentares'),
                      ),
                      for (final p in _parlamentares)
                        DropdownMenuItem(
                          value: p.$1,
                          child: Text(
                            '${p.$1} (${p.$2})',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (v) =>
                        setState(() => _parlamentar = v ?? 'todos'),
                  ),
                ),
                if (_temFiltro)
                  GestureDetector(
                    onTap: _limparFiltros,
                    child: const Text(
                      'Limpar filtros',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w400,
                        color: corRosaRadar,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (_carregando)
            const CarregandoRadar(
              texto: 'Conectando aos dados da Câmara e do Senado...',
            )
          else if (filtrados.isEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 48),
              decoration: BoxDecoration(
                color: corCard.withValues(alpha: .2),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: corBorda),
              ),
              child: Column(
                children: [
                  Icon(
                      _erroCarregar && _itens.isEmpty
                          ? Icons.cloud_off_outlined
                          : Icons.radar,
                      size: 40,
                      color: corMutedTexto),
                  const SizedBox(height: 12),
                  Text(
                    _erroCarregar && _itens.isEmpty
                        ? 'Não foi possível carregar o Radar'
                        : 'Nenhuma proposição encontrada',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w400,
                      color: corTexto,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _erroCarregar && _itens.isEmpty
                        ? 'A conexão com os dados da Câmara e do Senado falhou. Verifique a internet e tente de novo.'
                        : 'Tente ajustar os filtros ou digitar outro termo de pesquisa (como número ou assunto).',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12, color: corMutedTexto),
                  ),
                  if (_erroCarregar && _itens.isEmpty) ...[
                    const SizedBox(height: 14),
                    FilledButton.icon(
                      onPressed: () => _carregar(true),
                      icon: const Icon(Icons.refresh),
                      label: const Text('Tentar de novo'),
                    ),
                  ] else if (_temFiltro) ...[
                    const SizedBox(height: 14),
                    OutlinedButton(
                      onPressed: _limparFiltros,
                      child: const Text('Limpar todos os filtros'),
                    ),
                  ],
                ],
              ),
            )
          else
            for (final item in filtrados) ...[
              _cartaoProposicao(item),
              const SizedBox(height: 12),
            ],
        ],
      ),
    );
  }
}

class _DetalheTramitandoRadar extends StatefulWidget {
  const _DetalheTramitandoRadar({
    required this.item,
    required this.carregarHistorico,
  });
  final ProposicaoTramitandoRadar item;
  final CarregadorHistoricoRadar carregarHistorico;

  @override
  State<_DetalheTramitandoRadar> createState() =>
      _DetalheTramitandoRadarState();
}

class _DetalheTramitandoRadarState extends State<_DetalheTramitandoRadar> {
  List<PassoTramitacaoRadar> _historico = const [];
  bool _carregandoHistorico = true;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  Future<void> _carregar() async {
    try {
      final passos = await widget.carregarHistorico(widget.item);
      if (mounted) setState(() => _historico = passos);
    } catch (_) {
      // falha nao critica, igual ao real
    } finally {
      if (mounted) setState(() => _carregandoHistorico = false);
    }
  }

  Widget _blocoDetalhe({
    required IconData icone,
    required Color corIcone,
    required String rotulo,
    required String valor,
    required String detalhe,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: corMuted.withValues(alpha: .2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: corBorda),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icone, size: 14, color: corIcone),
              const SizedBox(width: 6),
              Text(
                rotulo,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  letterSpacing: .6,
                  color: corMutedTexto,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            valor,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w400,
              color: corTexto,
            ),
          ),
          if (detalhe.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              detalhe,
              style: const TextStyle(fontSize: 12, color: corMutedTexto),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final ehCamara = item.casa == CasaRadar.camara;
    return SizedBox(
      height: MediaQuery.sizeOf(context).height * .9,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(20, 20, 12, 16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  const Color(0xFF581C87).withValues(alpha: .25),
                  Colors.transparent,
                ],
              ),
              border: Border(bottom: BorderSide(color: corBorda)),
            ),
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
                          TagRadar(
                            texto: ehCamara
                                ? 'Câmara dos Deputados'
                                : 'Senado Federal',
                            cor: ehCamara ? corAzulRadar : corVerdeRadar,
                            icone: ehCamara
                                ? Icons.business
                                : Icons.account_balance,
                          ),
                          TagRadar(
                            texto: item.siglaTipo,
                            cor: switch (item.siglaTipo.toUpperCase()) {
                              'PLP' => corAmbarRadar,
                              'PEC' => corRosaRadar,
                              _ => corAzulRadar,
                            },
                          ),
                          const TagRadar(
                            texto: 'Em tramitação',
                            cor: corAmbarRadar,
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        item.codigoIdentificacao,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: corTexto,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Compartilhar',
                  onPressed: () => SharePlus.instance.share(ShareParams(
                    text: textoCompartilharRadar(item),
                    subject: item.codigoIdentificacao,
                  )),
                  icon: const Icon(Icons.share, size: 18, color: corMutedTexto),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              children: [
                if (item.alteraLegislacao) ...[
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: corAmbarRadar.withValues(alpha: .10),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: corAmbarRadar.withValues(alpha: .3),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.balance,
                          size: 20,
                          color: corAmbarRadar,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'IMPACTO LEGISLATIVO DIRETO',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: .6,
                                  color: Color(0xFFFCD34D),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Este projeto altera ou revoga dispositivos de: ${item.leiAlvo.isEmpty ? 'legislação em vigor' : item.leiAlvo}. Se aprovado pelo Congresso e sancionado, modificará o texto da lei.',
                                style: TextStyle(
                                  fontSize: 13,
                                  height: 1.45,
                                  color: const Color(0xFFFDE68A)
                                      .withValues(alpha: .9),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                const Text(
                  'EMENTA OFICIAL',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    letterSpacing: .8,
                    color: corRoxoRadar,
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: corMuted.withValues(alpha: .3),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: .05),
                    ),
                  ),
                  child: Text(
                    item.ementa,
                    style: const TextStyle(
                      fontSize: 14,
                      height: 1.6,
                      color: corTexto,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final autor = _blocoDetalhe(
                      icone: Icons.person,
                      corIcone: corPrincipal,
                      rotulo: 'PARLAMENTAR AUTOR',
                      valor: item.autorNome,
                      detalhe: item.autorPartido.isEmpty
                          ? ''
                          : '${item.autorPartido}${item.autorUf.isEmpty ? '' : ' · ${item.autorUf}'} · ${item.autorCargo}',
                    );
                    final situacao = _blocoDetalhe(
                      icone: Icons.schedule,
                      corIcone: corRoxoRadar,
                      rotulo: 'SITUAÇÃO ATUAL',
                      valor: item.situacao,
                      detalhe: item.orgao.isEmpty
                          ? ''
                          : 'Órgão / Comissão: ${item.orgao}',
                    );
                    if (constraints.maxWidth < 560) {
                      return Column(
                        children: [autor, const SizedBox(height: 12), situacao],
                      );
                    }
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: autor),
                        const SizedBox(width: 12),
                        Expanded(child: situacao),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    const Icon(Icons.schedule, size: 14, color: corRoxoRadar),
                    const SizedBox(width: 6),
                    const Text(
                      'HISTÓRICO DE TRAMITAÇÃO',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        letterSpacing: .8,
                        color: corRoxoRadar,
                      ),
                    ),
                    const Spacer(),
                    if (_carregandoHistorico)
                      const Text(
                        'Carregando...',
                        style: TextStyle(fontSize: 12, color: corMutedTexto),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                if (!_carregandoHistorico && _historico.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: corMuted.withValues(alpha: .2),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: .05),
                      ),
                    ),
                    child: Text(
                      'Proposição recente. Última fase registrada: ${item.situacao}.',
                      style: const TextStyle(
                        fontSize: 12,
                        color: corMutedTexto,
                      ),
                    ),
                  )
                else
                  for (final passo in _historico.take(15))
                    Padding(
                      padding: const EdgeInsets.only(left: 20, bottom: 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.circle,
                                size: 10,
                                color: corRoxoForteRadar,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                passo.dataHora.isEmpty
                                    ? 'Data não informada'
                                    : dataBrRadar(passo.dataHora),
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w400,
                                  color: Color(0xFFD8B4FE),
                                ),
                              ),
                              if (passo.siglaOrgao.isNotEmpty) ...[
                                const SizedBox(width: 8),
                                TagRadar(
                                  texto: passo.siglaOrgao,
                                  cor: corMutedTexto,
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            passo.descricao,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w400,
                              height: 1.4,
                              color: corTexto,
                            ),
                          ),
                          if (passo.despacho.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: .2),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: .05),
                                ),
                              ),
                              child: Text(
                                passo.despacho,
                                style: const TextStyle(
                                  fontSize: 12,
                                  height: 1.55,
                                  color: corMutedTexto,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: corCard,
              border: Border(top: BorderSide(color: corBorda)),
            ),
            child: Row(
              children: [
                if (item.urlInteiroTeor.isNotEmpty ||
                    item.urlTramitacao.isNotEmpty) ...[
                  Expanded(
                    child: SizedBox(
                      height: 44,
                      child: FilledButton.icon(
                        onPressed: () => abrirUrlRadar(
                          item.urlInteiroTeor.isNotEmpty
                              ? item.urlInteiroTeor
                              : item.urlTramitacao,
                        ),
                        style: FilledButton.styleFrom(
                          backgroundColor: corRoxoForteRadar,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: Icon(
                          item.urlInteiroTeor.isNotEmpty
                              ? Icons.description_outlined
                              : Icons.account_balance,
                          size: 16,
                        ),
                        label: Text(
                          item.urlInteiroTeor.isNotEmpty
                              ? 'Abrir Inteiro Teor Oficial'
                              : 'Ver no Portal do Congresso',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                SizedBox(
                  height: 44,
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: corTexto,
                      side: BorderSide(color: corBorda),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text('Fechar'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
