// Ferramentas sem repetir o rodape nem o Aprenda do seu jeito,
// 8 funcoes: Dicionario, Noticias, Boletins, Radar Juridico,
// Tematica, Blog, Locais Juridicos e Desktop. Desktop entrou
// em 2026-12-19 para a pessoa saber da versao no computador.
// Chat Juridico saiu daqui em 2026-12-19, ele ja mora ao lado
// do Professor no Inicio. Horus e Offline sairam em
// 2026-12-23, ordem de Wesley: Offline mora no menu lateral
// esquerdo e Horus continua fora de Ferramentas, regra 534.
import 'package:material_ui/material_ui.dart';

import 'boletins.dart';
import 'catalogo_ferramentas.dart';
import 'ferramentas_painel.dart';
export 'ferramentas_painel.dart';
import 'design_vacatio.dart';
import 'desktop_promo.dart';
import 'dicionario.dart';
import 'documentos_prime.dart' show TelaDocumentosPrime;
import 'feed.dart';
import 'motion_navegacao_estudos.dart';
import 'google_lugares.dart';
import 'rolagem_fluida.dart' show MarcaBarraFlutuanteEstudos;
import 'rotas_deferred.dart'
    show
        TelaBlogDeferred,
        TelaFilmesJuridicosDeferred,
        TelaRadar360;
import 'tema_estudos.dart';

// Tokens unicos de tema_estudos.dart, mesmo valor dos literais.
const _fundo = corFundo;
const _card = corCard;
const _muted = corMutedTexto;

class TelaFerramentasVacatio extends StatefulWidget {
  const TelaFerramentasVacatio({super.key, required this.abrirBiblioteca, this.onVoltar});
  final Widget Function(BuildContext) abrirBiblioteca;
  final VoidCallback? onVoltar;

  @override
  State<TelaFerramentasVacatio> createState() =>
      _TelaFerramentasVacatioState();
}

class _TelaFerramentasVacatioState
    extends State<TelaFerramentasVacatio> {
  // Regra 660, mostrar aos poucos: destaques na tela e o resto
  // atras do botao Mais, expansivel no mesmo lugar.
  bool _maisAberto = false;

  @override
  Widget build(BuildContext context) {
    // So o que Mason listou, sem repetir Inicio, Vade Mecum,
    // Praticar, Biblioteca, Tutoriais nem o Aprenda do seu jeito.
    final destinos = <String, Widget Function(BuildContext)>{
      'dicionario': (_) => const TelaDicionario(),
      'documentos': (_) => const TelaDocumentosPrime(),
      'noticias': (_) => const TelaFeed(),
      'boletins': (_) => const TelaBoletins(),
      'radar-juridico': (_) => const TelaRadar360(),
      'tematica': (_) => const TelaFilmesJuridicosDeferred(),
      'blog': (_) => const TelaBlogDeferred(),
      'locais-juridicos': (_) => const TelaLugaresPertoEstudos(),
      'desktop': (_) => const TelaDesktopPromoVacatio(),
    };
    final todas = [
      for (final ferramenta
          in ferramentasVisiveis(MediaQuery.sizeOf(context).width))
        FerramentaPainel(ferramenta, destinos[ferramenta.id]!),
    ];
const destaqueIds = [
  'dicionario',
  'documentos',
  'noticias',
  'boletins',
  'radar-juridico'
];
    final destaques = [
      for (final id in destaqueIds) todas.firstWhere((t) => t.id == id)
    ];
    final mais = todas.where((t) => !destaqueIds.contains(t.id)).toList();

    return Scaffold(
      backgroundColor: _fundo,
      body: ListView(padding: EdgeInsets.zero, children: [
        PainelFuncaoVacatio(
          titulo: 'Ferramentas',
          subtitulo: 'Recursos para potencializar seus estudos, tudo num lugar só.',
          cor: const Color(0xFF0F766E),
          icone: Icons.build_outlined,
          onVoltar: widget.onVoltar,
        ),
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1152),
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                  MediaQuery.sizeOf(context).width >= 1024
                      ? 56
                      : (MediaQuery.sizeOf(context).width >= 640 ? 32 : 24),
                  24,
                  MediaQuery.sizeOf(context).width >= 1024
                      ? 56
                      : (MediaQuery.sizeOf(context).width >= 640 ? 32 : 24),
                  96),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _secao(context, 'Destaques', destaques),
                const SizedBox(height: 24),
                if (!_maisAberto)
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      key: const Key('ferramentas-mais-botao'),
                      onPressed: () =>
                          setState(() => _maisAberto = true),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(48, 52),
                        foregroundColor: Colors.white,
                        side: const BorderSide(
                            color: Color(0xFF444852)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: const Icon(Icons.expand_more),
                      label: Text(
                          'Mais ferramentas (${mais.length})'),
                    ),
                  )
                else ...[
                  _secao(context, 'Mais ferramentas', mais),
                  const SizedBox(height: 12),
                  TextButton.icon(
                    key: const Key('ferramentas-menos-botao'),
                    onPressed: () =>
                        setState(() => _maisAberto = false),
                    style: TextButton.styleFrom(
                      minimumSize: const Size(48, 48),
                    ),
                    icon: const Icon(Icons.expand_less),
                    label: const Text('Mostrar menos'),
                  ),
                ],
              ]),
            ),
          ),
        ),
      ]),
    );
  }


  Widget _secao(BuildContext context, String titulo, List<FerramentaPainel> tools) {
    final largura = MediaQuery.sizeOf(context).width;
    final colunas = largura >= 1280 ? 4 : (largura >= 1024 ? 3 : 2);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(4, 0, 4, 4),
        decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: Color(0x66333333)))),
        child: Row(children: [
          const FormaMorfanteMotion(
            forma: FormaGeometricaMotion.quadradoArredondado,
            tamanho: 16,
            cores: [Color(0xFF0F766E), Color(0xFF2DD4BF)],
          ),
          const SizedBox(width: 8),
          // Titulo inteiro em tela estreita com fonte ampliada:
          // encolhe ate caber em vez de estourar a linha.
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(titulo,
                maxLines: 1,
                style: const TextStyle(
                    fontFamily: 'PlayfairDisplay',
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: Colors.white)),
            ),
          ),
        ]),
      ),
      const SizedBox(height: 12),
      GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: tools.length,
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: colunas,
          crossAxisSpacing: largura >= 1024 ? 16 : 12,
          mainAxisSpacing: largura >= 1024 ? 16 : 12,
          mainAxisExtent: 118,
        ),
        itemBuilder: (context, i) {
          final t = tools[i];
          void abrir() {
            Navigator.push(context, MaterialPageRoute(builder: t.tela));
          }

          // Leitor de tela ouve um botao so, com nome e descricao,
          // igual ao carrossel. Visual nao muda.
          return MolaNumeroMotion(
            valor: 1,
            de: 0.96,
            filho: Semantics(
            label: '${t.label}, ${t.desc}',
            button: true,
            onTap: abrir,
            child: ExcludeSemantics(
                child: Material(
            color: _card,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: const BorderSide(color: Color(0x99333333))),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: abrir,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(t.icone, size: 32, color: t.cor),
                            const Spacer(),
                            const Icon(Icons.chevron_right,
                                size: 20, color: Color(0x669E9E9E)),
                          ]),
                      Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(t.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontFamily: 'PlayfairDisplay',
                                    fontSize: 14,
                                    fontWeight: FontWeight.w400,
                                    height: 1.25,
                                    color: Colors.white,
                                    shadows:
                                        sombrasContornoTituloCardEstudos)),
                            const SizedBox(height: 2),
                            Text(t.desc,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w400,
                                    color: _muted)),
                          ]),
                    ]),
              ),
            ),
                )),
            ),
            construir: (context, escala, filho) =>
                Transform.scale(scale: escala, child: filho),
          );
        },
      ),
    ]);
  }
}
