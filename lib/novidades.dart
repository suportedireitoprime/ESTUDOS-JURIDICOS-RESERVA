import 'tela_conteudo_legado.dart' show buscarTabela, limparMarkdown;
// Novidades convertida do Vacatio real: pages/Novidades.tsx, rota
// /novidades, a tela do item Atualizacoes do menu lateral, do atalho
// Novidades do inicio e do item Novidades da sidebar desktop.
// Mesmos dados: curadoria NOVAS_LEIS_CURADAS do real mesclada com a
// resenha_diaria do mesmo Supabase da VPS, deduplicada por numero do
// ato e ordenada da data mais recente para a mais antiga. Mesma
// busca, mesmos chips por tipo de ato, carrossel de destaques com
// os 10 primeiros, grade com todas as publicacoes e folha de
// detalhe com ementa, analise de impacto e inteiro teor no app ou
// acesso ao Portal do Planalto.
import 'registro_erros.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import 'design_vacatio.dart' show voltarEstudos;
import 'motion_navegacao_estudos.dart';
import 'main.dart'
    show
        leadingBotaoVoltarEstudos, larguraLeadingBotaoVoltarEstudos, BotaoVoltarEstudos, alturaCabecalhoFixoEstudos,
        buscarTabela,
        corBorda,
        corCard,
        corFundo,
        corMuted,
        corMutedTexto,
        corPrincipal,
        corTexto,
        limparMarkdown,
        margemSeguranca;

String _s(Object? v) => v?.toString().trim() ?? '';

/// NovaLeiCardItem do real.
class NovaLeiVacatio {
  const NovaLeiVacatio({
    required this.id,
    required this.tipoAto,
    required this.numeroAto,
    required this.ano,
    required this.tituloCurto,
    required this.ementa,
    required this.dataPublicacao,
    this.dataDou = '',
    this.url = '',
    this.textoCompleto,
    this.explicacao,
    this.curada = false,
    this.destaqueBadge,
  });
  final String id;
  final String tipoAto;
  final String numeroAto;
  final String ano;
  final String tituloCurto;
  final String ementa;
  final String dataPublicacao;
  final String dataDou;
  final String url;
  final String? textoCompleto;
  final String? explicacao;
  final bool curada;
  final String? destaqueBadge;

  /// Linha da resenha_diaria, igual ao mapeamento do real.
  factory NovaLeiVacatio.deResenha(Map<String, dynamic> r) {
    final dataDou = _s(r['data_dou']);
    final dataPublicacao = _s(r['data_publicacao']);
    final numero = _s(r['numero_ato']);
    return NovaLeiVacatio(
      id: _s(r['id']),
      tipoAto: _s(r['tipo_ato']).isEmpty ? 'Lei' : _s(r['tipo_ato']),
      numeroAto: numero.isEmpty ? 'Ato Normativo' : numero,
      ano: (dataDou.isNotEmpty ? dataDou : dataPublicacao).length >= 4
          ? (dataDou.isNotEmpty ? dataDou : dataPublicacao).substring(0, 4)
          : '2026',
      tituloCurto: numero,
      ementa: _s(r['ementa']).isEmpty
          ? 'Sem ementa disponível no momento.'
          : _s(r['ementa']),
      dataPublicacao: dataPublicacao.isNotEmpty ? dataPublicacao : dataDou,
      dataDou: dataDou,
      url: _s(r['url']),
      textoCompleto: _s(r['texto_completo']).isEmpty
          ? null
          : _s(r['texto_completo']),
      explicacao: _s(r['explicacao']).isEmpty ? null : _s(r['explicacao']),
    );
  }
}

/// NOVAS_LEIS_CURADAS do real, mesmos atos, ementas, datas e links.
const novasLeisCuradasVacatio = <NovaLeiVacatio>[
  NovaLeiVacatio(
    id: 'curated-ec-140',
    tipoAto: 'Emenda Constitucional',
    numeroAto: 'EC nº 140/2026',
    ano: '2026',
    tituloCurto: 'Aposentadoria Especial de Agentes de Saúde e Endemias',
    ementa:
        'Altera o art. 198 da CF para dispor sobre a aposentadoria especial, o adicional de insalubridade e a regularização de vínculos dos Agentes Comunitários de Saúde e de Combate às Endemias.',
    dataPublicacao: '2026-10-18',
    url: 'https://www.planalto.gov.br/ccivil_03/constituicao/emendas/emc/emc140.htm',
    destaqueBadge: 'Recém Promulgada',
    curada: true,
  ),
  NovaLeiVacatio(
    id: 'curated-lc-238',
    tipoAto: 'Lei Complementar',
    numeroAto: 'LC nº 238/2026',
    ano: '2026',
    tituloCurto:
        'Normas Complementares de Assistência Financeira Previdenciária',
    ementa:
        'Estabelece normas orçamentárias e financeiras suplementares para a complementação de proventos e assistência da União aos regimes previdenciários dos entes federados.',
    dataPublicacao: '2026-10-21',
    url: 'https://www.planalto.gov.br/ccivil_03/leis/lcp/lcp238.htm',
    destaqueBadge: 'Outubro / 2026',
    curada: true,
  ),
  NovaLeiVacatio(
    id: 'curated-lc-214',
    tipoAto: 'Lei Complementar',
    numeroAto: 'LC nº 214/2025',
    ano: '2025',
    tituloCurto:
        'Instituição do IBS e da CBS (Regulamentação da Reforma Tributária)',
    ementa:
        'Institui o Imposto sobre Bens e Serviços (IBS) e a Contribuição sobre Bens e Serviços (CBS), dispondo sobre o Comitê Gestor do IBS e a transição tributária do consumo.',
    dataPublicacao: '2025-12-15',
    url: 'https://www.planalto.gov.br/ccivil_03/leis/lcp/lcp214.htm',
    destaqueBadge: 'Reforma Tributária',
    curada: true,
  ),
  NovaLeiVacatio(
    id: 'curated-lei-14994',
    tipoAto: 'Lei',
    numeroAto: 'Lei nº 14.994/2024',
    ano: '2024',
    tituloCurto:
        'Pacote Antifeminicídio: Crime Autônomo e Pena de 20 a 40 Anos',
    ementa:
        'Altera o Código Penal, a Lei de Execução Penal e a Lei dos Crimes Hediondos para tornar o feminicídio crime autônomo, aumentar a pena para 20 a 40 anos e agravar sanções.',
    dataPublicacao: '2024-10-10',
    url: 'https://www.planalto.gov.br/ccivil_03/_ato2023-2026/2024/lei/l14994.htm',
    destaqueBadge: 'Penal Rigoroso',
    curada: true,
  ),
  NovaLeiVacatio(
    id: 'curated-lei-14811',
    tipoAto: 'Lei',
    numeroAto: 'Lei nº 14.811/2024',
    ano: '2024',
    tituloCurto:
        'Combate ao Bullying, Cyberbullying e Proteção da Criança e Jovem',
    ementa:
        'Institui medidas de proteção à criança e ao adolescente contra a violência nos estabelecimentos educacionais ou similares, prevê a Política Nacional e tipifica o bullying no CP.',
    dataPublicacao: '2024-01-15',
    url: 'https://www.planalto.gov.br/ccivil_03/_ato2023-2026/2024/lei/l14811.htm',
    destaqueBadge: 'Ambiente Escolar',
    curada: true,
  ),
  NovaLeiVacatio(
    id: 'curated-lei-14790',
    tipoAto: 'Lei',
    numeroAto: 'Lei nº 14.790/2023',
    ano: '2023',
    tituloCurto: 'Regulamentação das Apostas Esportivas e Jogos Online (Bets)',
    ementa:
        'Dispõe sobre a modalidade lotérica denominada apostas de quota fixa, outorga de autorização a operadores, tributação e regras de jogo responsável.',
    dataPublicacao: '2023-12-30',
    url: 'https://www.planalto.gov.br/ccivil_03/_ato2023-2026/2023/lei/l14790.htm',
    destaqueBadge: 'Marco das Bets',
    curada: true,
  ),
  NovaLeiVacatio(
    id: 'curated-lei-14711',
    tipoAto: 'Lei',
    numeroAto: 'Lei nº 14.711/2023',
    ano: '2023',
    tituloCurto: 'Marco Legal das Garantias e Execuções Extrajudiciais',
    ementa:
        'Aprimora as regras relativas ao tratamento do crédito e garantias, permitindo execução extrajudicial de hipoteca e atuação de agentes de garantia.',
    dataPublicacao: '2023-10-31',
    url: 'https://www.planalto.gov.br/ccivil_03/_ato2023-2026/2023/lei/l14711.htm',
    destaqueBadge: 'Garantias & Crédito',
    curada: true,
  ),
  NovaLeiVacatio(
    id: 'curated-lei-14611',
    tipoAto: 'Lei',
    numeroAto: 'Lei nº 14.611/2023',
    ano: '2023',
    tituloCurto: 'Igualdade Salarial e de Remuneração entre Mulheres e Homens',
    ementa:
        'Dispõe sobre a igualdade salarial e de critérios remuneratórios entre mulheres e homens para a realização de trabalho de igual valor ou no exercício da mesma função.',
    dataPublicacao: '2023-07-04',
    url: 'https://www.planalto.gov.br/ccivil_03/_ato2023-2026/2023/lei/l14611.htm',
    destaqueBadge: 'Trabalho & Equidade',
    curada: true,
  ),
  NovaLeiVacatio(
    id: 'curated-lei-14532',
    tipoAto: 'Lei',
    numeroAto: 'Lei nº 14.532/2023',
    ano: '2023',
    tituloCurto: 'Tipificação da Injúria Racial na Lei de Crimes de Racismo',
    ementa:
        'Altera a Lei nº 7.716/1989 e o Código Penal para tipificar a injúria racial como crime de racismo, tornando-a inafiançável e imprescritível.',
    dataPublicacao: '2023-01-12',
    url: 'https://www.planalto.gov.br/ccivil_03/_ato2023-2026/2023/lei/l14532.htm',
    destaqueBadge: 'Direitos Humanos',
    curada: true,
  ),
];

/// Mesclagem do real: curadas primeiro, resenha sem repetir numero
/// de ato, tudo ordenado da data mais recente para a mais antiga.
List<NovaLeiVacatio> mesclarNovasLeisVacatio(List<NovaLeiVacatio> resenha) {
  final lista = [...novasLeisCuradasVacatio];
  final vistos = {
    for (final c in novasLeisCuradasVacatio)
      c.numeroAto.toLowerCase().replaceAll(RegExp(r'\s+'), '')
  };
  for (final r in resenha) {
    final numero = r.numeroAto.toLowerCase().replaceAll(RegExp(r'\s+'), '');
    if (numero.isNotEmpty && vistos.add(numero)) lista.add(r);
  }
  lista.sort((a, b) {
    final dataA = a.dataPublicacao.isNotEmpty ? a.dataPublicacao : a.dataDou;
    final dataB = b.dataPublicacao.isNotEmpty ? b.dataPublicacao : b.dataDou;
    return dataB.compareTo(dataA);
  });
  return lista;
}

enum TipoFiltroNovidades { todos, emenda, lei, complementar, mp, decreto }

/// Filtro por chip e busca do real, mesmos criterios.
List<NovaLeiVacatio> filtrarNovasLeisVacatio(
    List<NovaLeiVacatio> todas, TipoFiltroNovidades tipo, String busca) {
  return todas.where((item) {
    final t = item.tipoAto.toLowerCase();
    switch (tipo) {
      case TipoFiltroNovidades.emenda:
        if (!t.contains('emenda')) return false;
      case TipoFiltroNovidades.complementar:
        if (!t.contains('complementar')) return false;
      case TipoFiltroNovidades.mp:
        if (!t.contains('provisória') && !t.contains('provisoria')) {
          return false;
        }
      case TipoFiltroNovidades.decreto:
        if (!t.contains('decreto')) return false;
      case TipoFiltroNovidades.lei:
        if (t.contains('complementar') ||
            t.contains('emenda') ||
            t.contains('decreto')) {
          return false;
        }
      case TipoFiltroNovidades.todos:
        break;
    }
    final termo = busca.trim().toLowerCase();
    if (termo.isEmpty) return true;
    return item.numeroAto.toLowerCase().contains(termo) ||
        item.tituloCurto.toLowerCase().contains(termo) ||
        item.ementa.toLowerCase().contains(termo) ||
        item.tipoAto.toLowerCase().contains(termo) ||
        item.dataPublicacao.contains(termo);
  }).toList();
}

/// formatDateBr do real.
String dataBrNovidades(String? data) {
  if (data == null || data.isEmpty) return 'Recente';
  final partes = data.length >= 10 ? data.substring(0, 10).split('-') : [];
  if (partes.length == 3) return '${partes[2]}/${partes[1]}/${partes[0]}';
  return data;
}

/// TIPO_ATO_COLORS do real.
Color corTipoAtoNovidades(String tipo) {
  final t = tipo.toLowerCase();
  if (t.contains('emenda constitucional')) return const Color(0xFF10B981);
  if (t.contains('lei complementar')) return const Color(0xFFF43F5E);
  if (t.contains('medida provisória') || t.contains('medida provisoria')) {
    return const Color(0xFFA855F7);
  }
  if (t.contains('decreto')) return const Color(0xFF0EA5E9);
  return const Color(0xFFF59E0B);
}

/// Mesma consulta do real: resenha_diaria, 150 atos, data_dou desc.
Future<List<NovaLeiVacatio>> carregarResenhaNovidades() async {
  final rows = await buscarTabela('resenha_diaria',
      select:
          'id,tipo_ato,numero_ato,ementa,url,data_publicacao,data_dou,texto_completo,explicacao',
      ordem: 'data_dou',
      descendente: true,
      limite: 150);
  return rows.map(NovaLeiVacatio.deResenha).toList();
}

typedef CarregadorNovidades = Future<List<NovaLeiVacatio>> Function();

class TelaNovidades extends StatefulWidget {
  const TelaNovidades({super.key, this.carregar, this.onVoltar});
  final CarregadorNovidades? carregar;
  final VoidCallback? onVoltar;
  @override
  State<TelaNovidades> createState() => _TelaNovidadesState();
}

class _TelaNovidadesState extends State<TelaNovidades> {
  List<NovaLeiVacatio> _resenha = const [];
  bool _atualizando = false;
  String _busca = '';
  TipoFiltroNovidades _tipo = TipoFiltroNovidades.todos;
  final _campoBusca = TextEditingController();
  final _carrossel = ScrollController();

  @override
  void initState() {
    super.initState();
    _carregar();
    _marcarVista();
  }

  @override
  void dispose() {
    _campoBusca.dispose();
    _carrossel.dispose();
    super.dispose();
  }

  /// radar_novidades_last_seen do real, apaga o selo de novidade.
  Future<void> _marcarVista() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
          'radar_novidades_last_seen', DateTime.now().toIso8601String());
    } catch (erro, stack) { registrarErroEstudos(erro, stack, 'novidades'); }
  }

  Future<void> _carregar({bool atualizar = false}) async {
    if (atualizar) setState(() => _atualizando = true);
    try {
      final lista = await (widget.carregar ?? carregarResenhaNovidades)();
      if (!mounted) return;
      setState(() => _resenha = lista);
    } catch (_) {
      // Igual ao real: falha de rede mantem as curadas na tela.
    } finally {
      if (mounted && atualizar) {
        setState(() => _atualizando = false);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Leis do Planalto atualizadas!')));
      }
    }
  }

  void _abrirDetalhe(NovaLeiVacatio lei) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: corCard,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => _FolhaDetalheNovidade(lei: lei),
    );
  }

  @override
  Widget build(BuildContext context) {
    final mescladas = mesclarNovasLeisVacatio(_resenha);
    final filtradas = filtrarNovasLeisVacatio(mescladas, _tipo, _busca);
    final largura = MediaQuery.sizeOf(context).width;
    final margem = largura >= 1024 ? 56.0 : margemSeguranca;
    final colunas = largura >= 1280 ? 3 : (largura >= 768 ? 2 : 1);
    return Scaffold(
      backgroundColor: corFundo,
      appBar: _cabecalho(context),
      // Grade preguicosa de verdade: SliverGrid so monta o card
      // perto da tela. Com shrinkWrap dentro de ListView, todos
      // os atos nasciam de uma vez, fora da tela inclusive.
      body: CustomScrollView(
          scrollCacheExtent: const ScrollCacheExtent.pixels(180),
          slivers: [
        SliverToBoxAdapter(
            child: Column(children: [
        Padding(
          padding: EdgeInsets.fromLTRB(margem, 16, margem, 8),
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buscaCampo(),
                const SizedBox(height: 12),
                _chips(mescladas.length),
              ]),
        ),
        const SizedBox(height: 16),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: margem),
          child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          Container(
                              width: 8,
                              height: 8,
                              decoration: const BoxDecoration(
                                  color: Color(0xFF34D399),
                                  shape: BoxShape.circle)),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text('Novidades Legislativas do Planalto',
                                style: TextStyle(
                                    fontSize: largura >= 640 ? 18 : 16,
                                    fontWeight: FontWeight.w400,
                                    color: corTexto)),
                          ),
                          const SizedBox(width: 8),
                          MolaNumeroMotion(
                            valor: filtradas.length.toDouble(),
                            construir: (context, valor, filho) =>
                                Transform.scale(
                                    scale: 1 +
                                        (valor - filtradas.length)
                                                .abs()
                                                .clamp(0.0, 1.0) *
                                            0.08,
                                    child: filho),
                            filho: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                    color: const Color(0xFF10B981)
                                        .withValues(alpha: .3))),
                            child: Text(
                                '${filtradas.length} ${filtradas.length == 1 ? 'ato' : 'atos'}',
                                style: const TextStyle(
                                    fontSize: 10, color: Color(0xFF34D399))),
                            ),
                          ),
                        ]),
                        const SizedBox(height: 2),
                        const Text(
                            'Leis recém-publicadas no Diário Oficial da União (DOU) e Portal do Planalto',
                            style:
                                TextStyle(fontSize: 12, color: corMutedTexto)),
                      ]),
                ),
                if (largura >= 640) ...[
                  _botaoRolar(Icons.chevron_left, -340),
                  const SizedBox(width: 6),
                  _botaoRolar(Icons.chevron_right, 340),
                ],
              ]),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 196,
          child: ListView.separated(
            controller: _carrossel,
            scrollDirection: Axis.horizontal,
            scrollCacheExtent: const ScrollCacheExtent.pixels(180),
            padding: EdgeInsets.symmetric(horizontal: margem),
            itemCount: filtradas.take(10).length,
            separatorBuilder: (_, __) => const SizedBox(width: 14),
            itemBuilder: (_, i) => SizedBox(
              width: largura >= 640 ? 350 : largura * .84,
              child: _card(filtradas[i], destaque: true),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: margem),
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  const Icon(Icons.fact_check_outlined,
                      size: 16, color: Color(0xFF34D399)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                        'TODAS AS PUBLICAÇÕES RECENTES (${filtradas.length})',
                        style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            letterSpacing: .8,
                            color: corMutedTexto)),
                  ),
                  const Text('Mais recentes primeiro',
                      style: TextStyle(fontSize: 12, color: corMutedTexto)),
                ]),
                const SizedBox(height: 12),
                if (filtradas.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(32),
                    decoration: BoxDecoration(
                        color: corCard.withValues(alpha: .4),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                            color: Colors.white.withValues(alpha: .05))),
                    child: const Text(
                        'Nenhuma lei encontrada para o filtro ou termo pesquisado.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 14, color: corMutedTexto)),
                  )
              ]),
        ),
        ])),
        if (filtradas.isNotEmpty)
          SliverPadding(
            padding: EdgeInsets.symmetric(horizontal: margem),
            sliver: SliverGrid.builder(
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: colunas,
                  crossAxisSpacing: 14,
                  mainAxisSpacing: 14,
                  mainAxisExtent: 178),
              itemCount: filtradas.length,
              itemBuilder: (_, i) => _card(filtradas[i]),
            ),
          ),
        const SliverToBoxAdapter(child: SizedBox(height: 96)),
      ]),
    );
  }

  /// PageHeader do real: voltar circular, titulo e subtitulo
  /// centralizados, atualizar circular a direita.
  PreferredSizeWidget _cabecalho(BuildContext context) {
    return AppBar(
      backgroundColor: corFundo,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      toolbarHeight: alturaCabecalhoFixoEstudos,
      leadingWidth: 72,
      leading: Padding(
        padding: const EdgeInsets.only(left: margemSeguranca),
        child: Center(
          child: BotaoVoltarEstudos(onPressed: () =>
                  voltarEstudos(context, onVoltar: widget.onVoltar)),
        ),
      ),
      centerTitle: true,
      title: const Column(mainAxisSize: MainAxisSize.min, children: [
        Text('Novidades',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                letterSpacing: .4,
                color: corTexto)),
        Text(
            'Leis e atos normativos publicados no Portal do Planalto com datas oficiais',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 12, color: corMutedTexto)),
      ]),
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: margemSeguranca),
          child: Material(
            color: Colors.white.withValues(alpha: .06),
            shape: CircleBorder(
                side: BorderSide(color: Colors.white.withValues(alpha: .1))),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: _atualizando ? null : () => _carregar(atualizar: true),
              child: SizedBox(
                  width: 40,
                  height: 40,
                  child: _atualizando
                      ? const Padding(
                          padding: EdgeInsets.all(10),
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: corPrincipal))
                      : const Icon(Icons.refresh,
                          size: 16, color: corMutedTexto)),
            ),
          ),
        ),
      ],
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Container(height: 1, color: corBorda),
      ),
    );
  }

  Widget _buscaCampo() {
    return TextField(
      controller: _campoBusca,
      onChanged: (v) => setState(() => _busca = v),
      style: const TextStyle(fontSize: 14, color: corTexto),
      decoration: InputDecoration(
        hintText: 'Pesquisar por número da lei, ano, data ou ementa...',
        hintStyle:
            TextStyle(fontSize: 14, color: corMutedTexto.withValues(alpha: .7)),
        prefixIcon: const Icon(Icons.search, size: 16, color: corMutedTexto),
        suffixIcon: _busca.isEmpty
            ? null
            : IconButton(
                tooltip: 'Limpar busca',
                icon: const Icon(Icons.close, size: 16, color: corMutedTexto),
                onPressed: () {
                  _campoBusca.clear();
                  setState(() => _busca = '');
                },
              ),
        filled: true,
        fillColor: corCard.withValues(alpha: .7),
        contentPadding: const EdgeInsets.symmetric(vertical: 12),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide:
                BorderSide(color: Colors.white.withValues(alpha: .1))),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide:
                BorderSide(color: corPrincipal.withValues(alpha: .5))),
      ),
    );
  }

  Widget _chips(int total) {
    const itens = <(TipoFiltroNovidades, String, Color)>[
      (TipoFiltroNovidades.todos, 'Todas', corPrincipal),
      (TipoFiltroNovidades.emenda, 'Emendas Constitucionais',
          Color(0xFF10B981)),
      (TipoFiltroNovidades.complementar, 'Leis Complementares',
          Color(0xFFF43F5E)),
      (TipoFiltroNovidades.lei, 'Leis Ordinárias', Color(0xFFF59E0B)),
      (TipoFiltroNovidades.mp, 'Medidas Provisórias', Color(0xFFA855F7)),
      (TipoFiltroNovidades.decreto, 'Decretos', Color(0xFF0EA5E9)),
    ];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(children: [
        for (final item in itens) ...[
          Material(
            color: _tipo == item.$1
                ? item.$3
                : corCard.withValues(alpha: .7),
            shape: StadiumBorder(
                side: _tipo == item.$1
                    ? BorderSide.none
                    : BorderSide(
                        color: Colors.white.withValues(alpha: .1))),
            child: InkWell(
              customBorder: const StadiumBorder(),
              onTap: () => setState(() => _tipo = item.$1),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                child: Text(
                    item.$1 == TipoFiltroNovidades.todos
                        ? 'Todas ($total)'
                        : item.$2,
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w400,
                        color:
                            _tipo == item.$1 ? Colors.white : corMutedTexto)),
              ),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ]),
    );
  }

  Widget _botaoRolar(IconData icone, double delta) {
    return Material(
      color: corCard,
      shape: CircleBorder(
          side: BorderSide(color: Colors.white.withValues(alpha: .1))),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: () => _carrossel.animateTo(
            (_carrossel.offset + delta)
                .clamp(0, _carrossel.position.maxScrollExtent),
            duration: const Duration(milliseconds: 350),
            curve: Curves.easeOut),
        child: SizedBox(
            width: 32, height: 32, child: Icon(icone, size: 16, color: corTexto)),
      ),
    );
  }

  Widget _card(NovaLeiVacatio lei, {bool destaque = false}) {
    final cor = corTipoAtoNovidades(lei.tipoAto);
    return Material(
      color: corCard.withValues(alpha: destaque ? .85 : .8),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _abrirDetalhe(lei),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: cor.withValues(alpha: .3)),
            gradient: destaque
                ? LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      cor.withValues(alpha: .1),
                      corCard.withValues(alpha: .9)
                    ])
                : null,
          ),
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Flexible(child: _selo(lei.tipoAto, cor)),
                  const SizedBox(width: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                        color: destaque
                            ? const Color(0xFF10B981).withValues(alpha: .1)
                            : Colors.white.withValues(alpha: .05),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                            color: destaque
                                ? const Color(0xFF10B981)
                                    .withValues(alpha: .2)
                                : Colors.white.withValues(alpha: .1))),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      const Icon(Icons.calendar_today_outlined,
                          size: 12, color: Color(0xFF34D399)),
                      const SizedBox(width: 4),
                      Text(dataBrNovidades(lei.dataPublicacao),
                          style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w400,
                              color: destaque
                                  ? const Color(0xFF34D399)
                                  : corTexto.withValues(alpha: .9))),
                    ]),
                  ),
                ]),
                const SizedBox(height: 10),
                Text(lei.numeroAto,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: destaque ? 16 : 14,
                        fontWeight: FontWeight.w400,
                        color: corTexto)),
                if (destaque && lei.destaqueBadge != null) ...[
                  const SizedBox(height: 6),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                        color: const Color(0xFF10B981).withValues(alpha: .2),
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(
                            color:
                                const Color(0xFF10B981).withValues(alpha: .3))),
                    child: Text(lei.destaqueBadge!,
                        style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w400,
                            color: Color(0xFF6EE7B7))),
                  ),
                ],
                const SizedBox(height: 4),
                Expanded(
                  child: Text(lei.ementa,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 12,
                          height: 1.55,
                          color: corMutedTexto.withValues(alpha: .9))),
                ),
                Container(
                  padding: const EdgeInsets.only(top: 12),
                  decoration: BoxDecoration(
                      border: Border(
                          top: BorderSide(
                              color: Colors.white.withValues(alpha: .05)))),
                  child: Row(children: [
                    Expanded(
                      child: Text(
                          destaque
                              ? 'Ver resumo e detalhes'
                              : 'Ver detalhes',
                          style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w400,
                              color: Color(0xFF34D399))),
                    ),
                    Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: .05),
                          shape: BoxShape.circle),
                      child: const Icon(Icons.chevron_right,
                          size: 16, color: corMutedTexto),
                    ),
                  ]),
                ),
              ]),
        ),
      ),
    );
  }

  Widget _selo(String texto, Color cor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
          color: cor.withValues(alpha: .2),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: cor.withValues(alpha: .4))),
      child: Text(texto,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
              fontSize: 11, fontWeight: FontWeight.w400, color: cor)),
    );
  }
}

/// Folha de detalhe do real, ate 88% da tela.
class _FolhaDetalheNovidade extends StatelessWidget {
  const _FolhaDetalheNovidade({required this.lei});
  final NovaLeiVacatio lei;

  @override
  Widget build(BuildContext context) {
    final cor = corTipoAtoNovidades(lei.tipoAto);
    return ConstrainedBox(
      constraints:
          BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .88),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Flexible(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                          color: cor.withValues(alpha: .2),
                          borderRadius: BorderRadius.circular(999),
                          border:
                              Border.all(color: cor.withValues(alpha: .4))),
                      child: Text(lei.tipoAto,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w400,
                              color: cor)),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                      child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                        color: const Color(0xFF10B981).withValues(alpha: .1),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                            color:
                                const Color(0xFF10B981).withValues(alpha: .2))),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      const Icon(Icons.calendar_today_outlined,
                          size: 14, color: Color(0xFF34D399)),
                      const SizedBox(width: 4),
                      Flexible(
                          child: Text(
                          'Data de Publicação: ${dataBrNovidades(lei.dataPublicacao)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w400,
                              color: Color(0xFF34D399)))),
                    ]),
                  )),
                ]),
                const SizedBox(height: 6),
                Text(lei.numeroAto,
                    style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        height: 1.25,
                        color: corTexto)),
                if (lei.tituloCurto.isNotEmpty)
                  Text(lei.tituloCurto,
                      style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w400,
                          color: corMutedTexto)),
              ]),
        ),
        const Divider(height: 1, color: corBorda),
        Flexible(
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: .03),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                        color: Colors.white.withValues(alpha: .05))),
                child: Row(children: [
                  const Icon(Icons.apartment_outlined,
                      size: 16, color: Color(0xFF34D399)),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                        'Fonte: Diário Oficial da União / Portal do Planalto',
                        style: TextStyle(fontSize: 12, color: corMutedTexto)),
                  ),
                  Text(dataBrNovidades(lei.dataPublicacao),
                      style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: corTexto)),
                ]),
              ),
              const SizedBox(height: 16),
              const Text('EMENTA OFICIAL',
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      letterSpacing: .8,
                      color: corMutedTexto)),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: .03),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                        color: Colors.white.withValues(alpha: .05))),
                child: Text(lei.ementa,
                    style: TextStyle(
                        fontSize: 14,
                        height: 1.6,
                        color: corTexto.withValues(alpha: .9))),
              ),
              if (lei.explicacao != null) ...[
                const SizedBox(height: 16),
                const Row(children: [
                  Icon(Icons.auto_awesome_outlined,
                      size: 14, color: Color(0xFF34D399)),
                  SizedBox(width: 6),
                  Expanded(
                      child: Text('ANÁLISE DE IMPACTO JURÍDICO',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          letterSpacing: .8,
                          color: Color(0xFF34D399)))),
                ]),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                      color: const Color(0xFF10B981).withValues(alpha: .06),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                          color:
                              const Color(0xFF10B981).withValues(alpha: .2))),
                  child: Text(limparMarkdown(lei.explicacao!),
                      style: TextStyle(
                          fontSize: 14,
                          height: 1.6,
                          color: corTexto.withValues(alpha: .9))),
                ),
              ],
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: corBorda))),
          child: Row(children: [
            if (lei.textoCompleto != null)
              Expanded(
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF059669),
                      foregroundColor: Colors.white,
                      minimumSize: const Size(0, 48)),
                  onPressed: () {
                    Navigator.pop(context);
                    Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) =>
                                TelaInteiroTeorNovidade(lei: lei)));
                  },
                  icon: const Icon(Icons.menu_book_outlined, size: 16),
                  label: const Text('Ler Inteiro Teor no App',
                      style: TextStyle(fontWeight: FontWeight.w700)),
                ),
              )
            else if (lei.url.isNotEmpty)
              Expanded(
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF059669),
                      foregroundColor: Colors.white,
                      minimumSize: const Size(0, 48)),
                  onPressed: () => launchUrl(Uri.parse(lei.url),
                      mode: LaunchMode.externalApplication),
                  icon: const Icon(Icons.open_in_new, size: 16),
                  label: const Text('Acessar no Portal do Planalto',
                      style: TextStyle(fontWeight: FontWeight.w400)),
                ),
              ),
            const SizedBox(width: 12),
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 48),
                  side: BorderSide(color: Colors.white.withValues(alpha: .1)),
                  foregroundColor: corTexto),
              onPressed: () => Navigator.pop(context),
              child: const Text('Fechar'),
            ),
          ]),
        ),
      ]),
    );
  }
}

/// Inteiro teor no app, o LeiOrdinariaDetail do real resumido as
/// abas que a folha promete: texto completo e explicacao.
class TelaInteiroTeorNovidade extends StatelessWidget {
  const TelaInteiroTeorNovidade({super.key, required this.lei});
  final NovaLeiVacatio lei;

  @override
  Widget build(BuildContext context) {
    final paragrafos = (lei.textoCompleto ?? '')
        .split(RegExp(r'\n\s*\n'))
        .map((p) => limparMarkdown(p.trim()))
        .where((p) => p.isNotEmpty)
        .toList();
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: corFundo,
        appBar: AppBar(
          backgroundColor: corFundo,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          leadingWidth: larguraLeadingBotaoVoltarEstudos,
          leading: leadingBotaoVoltarEstudos(onPressed: () => Navigator.maybePop(context)),
          title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(lei.numeroAto,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: corTexto)),
                Text(
                    '${lei.tipoAto} · ${dataBrNovidades(lei.dataPublicacao)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style:
                        const TextStyle(fontSize: 12, color: corMutedTexto)),
              ]),
          actions: [
            if (lei.url.isNotEmpty)
              IconButton(
                icon: const Icon(Icons.open_in_new,
                    size: 20, color: corMutedTexto),
                tooltip: 'Acessar no Portal do Planalto',
                onPressed: () => launchUrl(Uri.parse(lei.url),
                    mode: LaunchMode.externalApplication),
              ),
          ],
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(48),
            child: Builder(
              builder: (context) => AbasElasticasMotion(
                controlador: DefaultTabController.of(context),
                abas: const ['Inteiro Teor', 'Explicação'],
                corSelecionada: corTexto,
                corNaoSelecionada: corMutedTexto,
                corIndicador: corPrincipal,
                tamanhoFonte: 14,
              ),
            ),
          ),
        ),
        body: TabBarView(children: [
          ListView(
            padding: const EdgeInsets.fromLTRB(
                margemSeguranca, 16, margemSeguranca, 96),
            children: [
              Text(lei.ementa,
                  style: const TextStyle(
                      fontSize: 14,
                      height: 1.6,
                      fontStyle: FontStyle.italic,
                      color: corMutedTexto)),
              const SizedBox(height: 16),
              for (final p in paragrafos) ...[
                Text(p,
                    style: TextStyle(
                        fontSize: 15,
                        height: 1.65,
                        color: corTexto.withValues(alpha: .92))),
                const SizedBox(height: 12),
              ],
            ],
          ),
          ListView(
            padding: const EdgeInsets.fromLTRB(
                margemSeguranca, 16, margemSeguranca, 96),
            children: [
              Text(
                  lei.explicacao == null
                      ? 'Sem análise de impacto para este ato ainda.'
                      : limparMarkdown(lei.explicacao!),
                  style: TextStyle(
                      fontSize: 15,
                      height: 1.65,
                      color: corTexto.withValues(alpha: .92))),
            ],
          ),
        ]),
      ),
    );
  }
}
