import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'tema_estudos.dart' show leadingBotaoVoltarEstudos, larguraLeadingBotaoVoltarEstudos, BotaoVoltarEstudos;
import 'package:webview_flutter/webview_flutter.dart';

import 'design_vacatio.dart'
    show ItemFolhaAtalhoAprendaAudio, PainelAprendaAudioEstudos;
import 'direito_desenhado_web_stub.dart'
    if (dart.library.js_interop) 'direito_desenhado_web.dart';
import 'rolagem_fluida.dart' show RolagemPaginaEstudos, fisicaCarrosselEstudos;

/// Direito Desenhado nas funcoes Admin, ordem de Mason em
/// 2026-12-23: painel e funcoes iguais as Aulas Interativas,
/// areas juridicas criadas, vazias por enquanto, Direito Penal
/// ja com a materia Noçoes Gerais e a primeira aula dentro.
class AreaDireitoDesenhado {
  const AreaDireitoDesenhado(this.id, this.nome, this.cor, this.icone,
      {this.materias = const []});
  final String id, nome;
  final Color cor;
  final IconData icone;
  final List<MateriaDireitoDesenhado> materias;
  int get totalAulas =>
      materias.fold(0, (soma, materia) => soma + materia.aulas.length);
}

class MateriaDireitoDesenhado {
  const MateriaDireitoDesenhado(this.titulo, this.descricao, this.aulas);
  final String titulo, descricao;
  final List<AulaDireitoDesenhado> aulas;
}

class AulaDireitoDesenhado {
  const AulaDireitoDesenhado(this.titulo, this.descricao, this.assetHtml);
  final String titulo, descricao, assetHtml;
}

const areasDireitoDesenhado = <AreaDireitoDesenhado>[
  AreaDireitoDesenhado('penal', 'Direito Penal', Color(0xFFE23E57),
      Icons.gavel_outlined,
      materias: [
        MateriaDireitoDesenhado(
          'Noções Gerais de Direito Penal',
          'A base da matéria, aula por aula, desenhada na lousa.',
          [
            AulaDireitoDesenhado(
              'Aula 1 · Direito Penal',
              'O que é, bem jurídico, sistema penal e onde estão as normas.',
              'assets/direito-desenhado/penal-nocoes-gerais-aula-1/index.html',
            ),
            AulaDireitoDesenhado(
              'Aula 2 · Criminologia e Política Criminal',
              'Três olhares sobre o crime, causas e escolhas de prevenção.',
              'assets/direito-desenhado/penal-nocoes-gerais-aula-2/index.html',
            ),
            AulaDireitoDesenhado(
              'Aula 3 · Movimentos de Política Criminal',
              'Abolicionismo, garantismo, lei e ordem e justiça restaurativa.',
              'assets/direito-desenhado/penal-nocoes-gerais-aula-3/index.html',
            ),
            AulaDireitoDesenhado(
              'Aula 4 · Positivismo Criminológico',
              'Lombroso, Ferri, Garofalo e a ideia do criminoso nato.',
              'assets/direito-desenhado/penal-nocoes-gerais-aula-4/index.html',
            ),
            AulaDireitoDesenhado(
              'Aula 5 · Variantes do Positivismo',
              'Meio social, cidade, aprendizagem, anomia e rotulagem.',
              'assets/direito-desenhado/penal-nocoes-gerais-aula-5/index.html',
            ),
            AulaDireitoDesenhado(
              'Aula 6 · Princípio da Legalidade',
              'Sem lei anterior, não há crime nem pena.',
              'assets/direito-desenhado/penal-nocoes-gerais-aula-6/index.html',
            ),
            AulaDireitoDesenhado(
              'Aula 7 · Intervenção Mínima',
              'Direito Penal como último recurso, subsidiário e fragmentário.',
              'assets/direito-desenhado/penal-nocoes-gerais-aula-7/index.html',
            ),
            AulaDireitoDesenhado(
              'Aula 8 · Lesividade e Humanidade',
              'Só pune lesão real, sempre respeitando a dignidade.',
              'assets/direito-desenhado/penal-nocoes-gerais-aula-8/index.html',
            ),
            AulaDireitoDesenhado(
              'Aula 9 · Adequação Social',
              'Conduta aceita pela sociedade e tipicidade material.',
              'assets/direito-desenhado/penal-nocoes-gerais-aula-9/index.html',
            ),
            AulaDireitoDesenhado(
              'Aula 10 · Culpabilidade',
              'Imputabilidade, consciência da ilicitude e exigibilidade.',
              'assets/direito-desenhado/penal-nocoes-gerais-aula-10/index.html',
            ),
          ],
        ),
      ]),
  AreaDireitoDesenhado('constitucional', 'Direito Constitucional',
      Color(0xFF22C55E), Icons.account_balance_outlined),
  AreaDireitoDesenhado('administrativo', 'Direito Administrativo',
      Color(0xFFD9A00A), Icons.apartment_outlined),
  AreaDireitoDesenhado(
      'civil', 'Direito Civil', Color(0xFF38BDF8), Icons.handshake_outlined),
  AreaDireitoDesenhado('processual-civil', 'Processo Civil',
      Color(0xFF818CF8), Icons.description_outlined),
  AreaDireitoDesenhado('processual-penal', 'Processo Penal',
      Color(0xFFF472B6), Icons.policy_outlined),
  AreaDireitoDesenhado('trabalho', 'Direito do Trabalho',
      Color(0xFFA855F7), Icons.work_outline),
  AreaDireitoDesenhado('processual-trabalho', 'Processo do Trabalho',
      Color(0xFFC084FC), Icons.badge_outlined),
  AreaDireitoDesenhado('tributario', 'Direito Tributário',
      Color(0xFFF59E0B), Icons.receipt_long_outlined),
  AreaDireitoDesenhado('empresarial', 'Direito Empresarial',
      Color(0xFF2DD4BF), Icons.business_center_outlined),
  AreaDireitoDesenhado('previdenciario', 'Direito Previdenciário',
      Color(0xFF60A5FA), Icons.health_and_safety_outlined),
  AreaDireitoDesenhado('financeiro', 'Direito Financeiro',
      Color(0xFF34D399), Icons.account_balance_wallet_outlined),
  AreaDireitoDesenhado('ambiental', 'Direito Ambiental', Color(0xFF4ADE80),
      Icons.eco_outlined),
  AreaDireitoDesenhado('direitos-humanos', 'Direitos Humanos',
      Color(0xFFFB7185), Icons.diversity_3_outlined),
  AreaDireitoDesenhado('filosofia', 'Filosofia do Direito',
      Color(0xFFFACC15), Icons.psychology_outlined),
  AreaDireitoDesenhado('lei-penal-especial', 'Leis Penais Especiais',
      Color(0xFFEF4444), Icons.shield_outlined),
  AreaDireitoDesenhado('politicas-publicas', 'Políticas Públicas',
      Color(0xFF93C5FD), Icons.campaign_outlined),
  AreaDireitoDesenhado('formacao-complementar', 'Formação Complementar',
      Color(0xFFA78BFA), Icons.school_outlined),
  AreaDireitoDesenhado(
      'portugues', 'Português', Color(0xFFFDBA74), Icons.translate_outlined),
  AreaDireitoDesenhado('urbanistico', 'Direito Urbanístico',
      Color(0xFF67E8F9), Icons.location_city_outlined),
  AreaDireitoDesenhado('desportivo', 'Direito Desportivo',
      Color(0xFF86EFAC), Icons.sports_soccer_outlined),
  AreaDireitoDesenhado('internacional-privado',
      'Direito Internacional Privado', Color(0xFF7DD3FC), Icons.public_outlined),
];

const _fundo = Color(0xFF181819);
const _card = Color(0xFF2E3036);
const _borda = Color(0xFF444852);
const _muted = Color(0xFFB8BCC6);
const _cor = Color(0xFFFACC15);
const _corClara = Color(0xFFFDE68A);

class TelaDireitoDesenhadoAdmin extends StatefulWidget {
  const TelaDireitoDesenhadoAdmin({super.key});
  static const rota = '/admin-direito-desenhado';
  @override
  State<TelaDireitoDesenhadoAdmin> createState() =>
      _TelaDireitoDesenhadoAdminState();
}

class _TelaDireitoDesenhadoAdminState
    extends State<TelaDireitoDesenhadoAdmin> {
  final _buscaCtrl = TextEditingController();
  String _busca = '';
  String _vista = 'areas';

  @override
  void dispose() {
    _buscaCtrl.dispose();
    super.dispose();
  }


  /// Atalho abaixo da busca abre tela nova dedicada, ordem de
  /// Wesley em 2026-12-23. Nada de folha subindo nem de trocar
  /// o conteudo na mesma tela.
  Future<void> _abrirAtalho(String chave) async {
    const corAtalho = Color(0xFFFACC15);
    switch (chave) {
      case 'desempenho':
        await _empurrarTelaAtalho(
            chave: 'direito-desenhado-desempenho',
            titulo: 'Desempenho',
            descricao: 'Números reais desta função.',
            icone: Icons.bar_chart_outlined,
            cor: corAtalho,
            itens: [ItemFolhaAtalhoAprendaAudio(
                titulo: '${areasDireitoDesenhado.length} áreas do Direito',
                subtitulo:
                    '${areasDireitoDesenhado.fold<int>(0, (soma, area) => soma + area.totalAulas)} aulas desenhadas prontas, Direito Penal primeiro.',
                icone: Icons.draw_outlined),
              for (final area in areasDireitoDesenhado)
                ItemFolhaAtalhoAprendaAudio(
                  titulo: area.nome,
                  subtitulo: area.totalAulas == 0
                      ? 'Área criada, aulas em produção.'
                      : '${area.totalAulas} aulas prontas.',
                  icone: area.icone,
                  cor: area.cor,
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => _TelaAreaDireitoDesenhado(area: area),
                  )),
                )]);
      case 'favoritos':
        await _empurrarTelaAtalho(
            chave: 'direito-desenhado-favoritos',
            titulo: 'Favoritos',
            descricao: 'O que você marcou para voltar depois.',
            icone: Icons.bookmark_border,
            cor: corAtalho,
            textoVazio:
                'Nenhum favorito ainda. Favorite um item e ele aparece aqui.');
      case 'recentes':
        await _empurrarTelaAtalho(
            chave: 'direito-desenhado-recentes',
            titulo: 'Recentes',
            descricao: 'O que você abriu por último aqui.',
            icone: Icons.history,
            cor: corAtalho,
            textoVazio: 'Nada recente ainda. Comece por Em Alta.');
      case 'alta':
        await _empurrarTelaAtalho(
            chave: 'direito-desenhado-em-alta',
            titulo: 'Em Alta',
            descricao: 'Comece pelo mais importante.',
            icone: Icons.local_fire_department_outlined,
            cor: corAtalho,
            itens: [for (final area in areasDireitoDesenhado.where((a) => a.totalAulas > 0))
                ItemFolhaAtalhoAprendaAudio(
                  titulo: area.nome,
                  subtitulo: '${area.totalAulas} aulas desenhadas prontas.',
                  icone: area.icone,
                  cor: area.cor,
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => _TelaAreaDireitoDesenhado(area: area),
                  )),
                )]);
    }
  }



  Future<void> _empurrarTelaAtalho({
    required String chave,
    required String titulo,
    required String descricao,
    required IconData icone,
    required Color cor,
    List<ItemFolhaAtalhoAprendaAudio> itens = const [],
    String textoVazio = '',
  }) {
    return Navigator.of(context).push(MaterialPageRoute(
      settings: RouteSettings(name: '/direito-desenhado/$chave'),
      builder: (contextoTela) => Scaffold(
        key: Key('tela-atalho-$chave'),
        backgroundColor: _fundo,
        appBar: AppBar(
          leadingWidth:
              Navigator.canPop(contextoTela) ? larguraLeadingBotaoVoltarEstudos : null,
          leading: Navigator.canPop(contextoTela)
              ? leadingBotaoVoltarEstudos(
                  onPressed: () => Navigator.maybePop(contextoTela))
              : null,
          backgroundColor: _fundo,
          foregroundColor: Colors.white,
          title: Row(children: [
            Icon(icone, color: cor, size: 24),
            const SizedBox(width: 10),
            Expanded(child: Text(titulo)),
          ]),
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            Text(descricao,
                style: const TextStyle(
                    color: _muted, fontSize: 13.5, height: 1.45)),
            const SizedBox(height: 18),
            if (itens.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 28),
                child: Text(textoVazio,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: _muted, height: 1.45)),
              )
            else
              for (final item in itens) ...[
                Material(
                  color: _card,
                  borderRadius: BorderRadius.circular(16),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: item.onTap == null
                        ? null
                        : () {
                            Navigator.of(contextoTela).pop();
                            item.onTap!();
                          },
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(children: [
                        Icon(item.icone, color: item.cor ?? cor, size: 26),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(item.titulo,
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 15.5,
                                      fontWeight: FontWeight.w400)),
                              const SizedBox(height: 2),
                              Text(item.subtitulo,
                                  style: const TextStyle(
                                      color: _muted,
                                      fontSize: 12.5,
                                      height: 1.35)),
                            ],
                          ),
                        ),
                        if (item.onTap != null)
                          const Icon(Icons.chevron_right, color: _muted),
                      ]),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
              ],
          ],
        ),
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final termo = _busca.trim().toLowerCase();
    final areas = areasDireitoDesenhado
        .where((a) => termo.isEmpty || a.nome.toLowerCase().contains(termo))
        .toList();
    final largura = MediaQuery.sizeOf(context).width;
    final margem = largura >= 1024 ? 32.0 : 16.0;
    return Scaffold(
      backgroundColor: _fundo,
      body: RolagemPaginaEstudos(
        child: CustomScrollView(
          physics: fisicaCarrosselEstudos,
          slivers: [
            SliverToBoxAdapter(
              child: PainelAprendaAudioEstudos(
                chave: 'direito-desenhado-admin',
                tituloPrimeiraLinha: 'Direito',
                tituloSegundaLinha: 'Desenhado',
                descricao:
                    'A aula nasce na lousa, parte por parte, com lápis, imagens e narração.',
                imagem: 'assets/images/aulas-interativas-hero.webp',
                cor: _cor,
                corClara: _corClara,
                buscaPlaceholder: 'Buscar área do Direito',
                buscaSubtitulo:
                    'Escolha a área, depois a matéria e a aula desenhada',
                buscaController: _buscaCtrl,
                onBuscaChanged: (v) => setState(() => _busca = v),
                acoes: [
                  (Icons.bar_chart_outlined, 'Desempenho',
                      () => _abrirAtalho('desempenho'), false),
                  (Icons.bookmark_border, 'Favoritos',
                      () => _abrirAtalho('favoritos'),
                      false),
                  (Icons.history, 'Recentes',
                      () => _abrirAtalho('recentes'),
                      false),
                  (Icons.local_fire_department_outlined, 'Em Alta',
                      () => _abrirAtalho('alta'), false),
                ],
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(margem, 18, margem, 12),
                child: Row(children: [
                  const Expanded(
                    child: Text('Áreas do Direito',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w700)),
                  ),
                  Text(
                    '${areasDireitoDesenhado.length} áreas · '
                    '${areasDireitoDesenhado.fold<int>(0, (s, a) => s + a.totalAulas)} aulas',
                    style: const TextStyle(color: _muted, fontSize: 12.5),
                  ),
                ]),
              ),
            ),
            if (_vista != 'areas' || areas.isEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(margem, 24, margem, 48),
                  child: Text(
                    false
                        ? 'Nenhuma aula favoritada ainda.'
                        : false
                            ? 'Nenhuma aula recente ainda.'
                            : 'Nenhuma área encontrada para essa busca.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: _muted),
                  ),
                ),
              )
            else
              SliverPadding(
                padding: EdgeInsets.fromLTRB(margem, 2, margem, 48),
                sliver: SliverGrid.builder(
                  itemCount: areas.length,
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: largura >= 768 ? 2 : 1,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    mainAxisExtent: 132,
                  ),
                  itemBuilder: (context, i) => _cardArea(areas[i]),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _cardArea(AreaDireitoDesenhado area) {
    final vazio = area.materias.isEmpty;
    return Material(
      color: _card,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        key: Key('direito-desenhado-area-${area.id}'),
        borderRadius: BorderRadius.circular(20),
        onTap: () => Navigator.of(context).push(MaterialPageRoute(
          builder: (_) => _TelaAreaDireitoDesenhado(area: area),
        )),
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: _borda),
          ),
          child: Row(children: [
            Icon(area.icone, color: area.cor, size: 34),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(area.nome,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.w700)),
                  const SizedBox(height: 6),
                  Text(
                    vazio
                        ? 'Em breve, nenhuma matéria ainda'
                        : '${area.materias.length} matéria · ${area.totalAulas} aulas',
                    style: const TextStyle(color: _muted, fontSize: 13),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: _muted),
          ]),
        ),
      ),
    );
  }
}

class _TelaAreaDireitoDesenhado extends StatelessWidget {
  const _TelaAreaDireitoDesenhado({required this.area});
  final AreaDireitoDesenhado area;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _fundo,
      appBar: AppBar(
        leadingWidth: Navigator.canPop(context) ? larguraLeadingBotaoVoltarEstudos : null,
        leading: Navigator.canPop(context)
            ? leadingBotaoVoltarEstudos(
                onPressed: () => Navigator.maybePop(context))
            : null,
        backgroundColor: _fundo,
        foregroundColor: Colors.white,
        title: Text(area.nome),
      ),
      body: area.materias.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Text(
                  'Esta área ainda está vazia.\nAs matérias entram aqui conforme as aulas forem produzidas.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: _muted, height: 1.45),
                ),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: area.materias.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, i) {
                final materia = area.materias[i];
                return Material(
                  color: _card,
                  borderRadius: BorderRadius.circular(20),
                  child: InkWell(
                    key: Key('direito-desenhado-materia-${materia.titulo}'),
                    borderRadius: BorderRadius.circular(20),
                    onTap: () =>
                        Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) => _TelaMateriaDireitoDesenhado(
                          area: area, materia: materia),
                    )),
                    child: Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: _borda),
                      ),
                      child: Row(children: [
                        Icon(Icons.draw_outlined, color: area.cor, size: 32),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(materia.titulo,
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 17,
                                      fontWeight: FontWeight.w700)),
                              const SizedBox(height: 6),
                              Text(materia.descricao,
                                  style: const TextStyle(
                                      color: _muted, fontSize: 13)),
                              const SizedBox(height: 8),
                              Text('${materia.aulas.length} aulas',
                                  style: TextStyle(
                                      color: area.cor,
                                      fontWeight: FontWeight.w400)),
                            ],
                          ),
                        ),
                        const Icon(Icons.chevron_right, color: _muted),
                      ]),
                    ),
                  ),
                );
              },
            ),
    );
  }
}

class _TelaMateriaDireitoDesenhado extends StatelessWidget {
  const _TelaMateriaDireitoDesenhado(
      {required this.area, required this.materia});
  final AreaDireitoDesenhado area;
  final MateriaDireitoDesenhado materia;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _fundo,
      appBar: AppBar(
        leadingWidth: Navigator.canPop(context) ? larguraLeadingBotaoVoltarEstudos : null,
        leading: Navigator.canPop(context)
            ? leadingBotaoVoltarEstudos(
                onPressed: () => Navigator.maybePop(context))
            : null,
        backgroundColor: _fundo,
        foregroundColor: Colors.white,
        title: Text(materia.titulo),
      ),
      body: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: materia.aulas.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, i) {
          final aula = materia.aulas[i];
          return Material(
            color: _card,
            borderRadius: BorderRadius.circular(20),
            child: InkWell(
              key: const Key('direito-desenhado-aula-1-penal'),
              borderRadius: BorderRadius.circular(20),
              onTap: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => _TelaAulaDireitoDesenhado(aula: aula),
              )),
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: _borda),
                ),
                child: Row(children: [
                  Icon(Icons.play_circle_outline, color: area.cor, size: 36),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(aula.titulo,
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 17,
                                fontWeight: FontWeight.w700)),
                        const SizedBox(height: 6),
                        Text(aula.descricao,
                            style:
                                const TextStyle(color: _muted, fontSize: 13)),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right, color: _muted),
                ]),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _TelaAulaDireitoDesenhado extends StatefulWidget {
  const _TelaAulaDireitoDesenhado({required this.aula});
  final AulaDireitoDesenhado aula;
  @override
  State<_TelaAulaDireitoDesenhado> createState() =>
      _TelaAulaDireitoDesenhadoState();
}

class _TelaAulaDireitoDesenhadoState
    extends State<_TelaAulaDireitoDesenhado> {
  late final WebViewController? _controle = kIsWeb
      ? null
      : (WebViewController()
          ..setJavaScriptMode(JavaScriptMode.unrestricted)
          ..setBackgroundColor(const Color(0xFF10161F))
          ..loadFlutterAsset(widget.aula.assetHtml));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF10161F),
      body: Column(children: [
        SafeArea(
          bottom: false,
          child: SizedBox(
            height: 52,
            child: Row(children: [
              BotaoVoltarEstudos(key: const ValueKey('voltar-direito-desenhado'), onPressed: () => Navigator.of(context).maybePop()),
              const Text('Voltar',
                  style: TextStyle(
                      color: Colors.white, fontWeight: FontWeight.w400)),
            ]),
          ),
        ),
        Expanded(
          child: kIsWeb
              ? direitoDesenhadoWeb(widget.aula.assetHtml)
              : WebViewWidget(controller: _controle!),
        ),
      ]),
    );
  }
}
