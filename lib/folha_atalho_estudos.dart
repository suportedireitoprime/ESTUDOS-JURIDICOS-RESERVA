// Folha de atalho de baixo para cima, regra 569: atalho de
// Desempenho, Favoritos, Recentes e Em Alta de Licoes, e os
// atalhos irmaos de Flashcards e Questoes, nunca abrem em
// 100% da tela. A folha sobe ate 90%, o fundo atras fica
// ofuscado, arrastar o topo para baixo fecha e o botao do
// lado direito abaixa a folha. O conteudo dedicado de cada
// atalho, titulo, busca propria e rolagem, continua o mesmo
// dentro da folha, emenda a regra 548 so nestas tres telas.
import 'package:material_ui/material_ui.dart';

import 'tema_estudos.dart';
import 'transicoes_pagina.dart' show estiloFolhaResponsivaEstudos;

/// Teto da folha de atalho: 90% da altura da tela, nunca 100%.
const alturaMaximaFolhaAtalhoEstudos = 0.90;

/// Abre o conteudo dedicado do atalho numa folha de baixo
/// para cima com teto de 90% e fundo ofuscado atras.
Future<void> abrirFolhaAtalhoEstudos(
  BuildContext context, {
  required WidgetBuilder builder,
  Color fundo = corFundo,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  barrierColor: Colors.black.withValues(alpha: .62),
  backgroundColor: Colors.transparent,
  sheetAnimationStyle: estiloFolhaResponsivaEstudos(context),
  builder: (_) => _FolhaAtalhoEstudos(fundo: fundo, builder: builder),
);

class _FolhaAtalhoEstudos extends StatefulWidget {
  const _FolhaAtalhoEstudos({required this.fundo, required this.builder});

  final Color fundo;
  final WidgetBuilder builder;

  @override
  State<_FolhaAtalhoEstudos> createState() => _FolhaAtalhoEstudosState();
}

class _FolhaAtalhoEstudosState extends State<_FolhaAtalhoEstudos> {
  // Fracao propria: o conteudo de cada atalho tem rolagem
  // propria e nunca anexa o controlador da folha, entao
  // DraggableScrollableController ficava sem cliente e o
  // arrasto do topo nao movia nada.
  double _fracao = alturaMaximaFolhaAtalhoEstudos;

  void _arrastar(DragUpdateDetails detalhe) {
    final altura = MediaQuery.sizeOf(context).height;
    if (altura <= 0) return;
    final novo = (_fracao - detalhe.delta.dy / altura)
        .clamp(0.0, alturaMaximaFolhaAtalhoEstudos)
        .toDouble();
    setState(() => _fracao = novo);
    if (novo < .55) Navigator.of(context).maybePop();
  }

  void _soltar(DragEndDetails detalhe) {
    final velocidade = detalhe.primaryVelocity ?? 0;
    if (velocidade > 700 || _fracao < .68) {
      Navigator.of(context).maybePop();
      return;
    }
    setState(() => _fracao = alturaMaximaFolhaAtalhoEstudos);
  }

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.bottomCenter,
    child: FractionallySizedBox(
      heightFactor: _fracao,
      widthFactor: 1,
      child: Builder(
        builder: (contextoFolha) => Container(
          key: const Key('folha-atalho-90'),
          decoration: BoxDecoration(
            color: widget.fundo,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            border: const Border(top: BorderSide(color: corBordaLista)),
          ),
          clipBehavior: Clip.antiAlias,
          child: AnimatedPadding(
            duration: const Duration(milliseconds: 180),
            padding: EdgeInsets.only(
              bottom: MediaQuery.viewInsetsOf(context).bottom,
            ),
            child: Column(
              children: [
                GestureDetector(
                  key: const Key('folha-atalho-arrastar'),
                  behavior: HitTestBehavior.opaque,
                  onVerticalDragUpdate: _arrastar,
                  onVerticalDragEnd: _soltar,
                  onVerticalDragCancel: () => _soltar(DragEndDetails()),
                  child: SizedBox(
                    height: 48,
                    child: Stack(
                      children: [
                        Center(
                          child: Container(
                            width: 44,
                            height: 5,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: .35),
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ),
                        ),
                        Align(
                          alignment: Alignment.centerRight,
                          child: IconButton(
                            key: const Key('folha-atalho-abaixar'),
                            tooltip: 'Abaixar',
                            constraints: const BoxConstraints(
                              minWidth: 48,
                              minHeight: 48,
                            ),
                            icon: const Icon(
                              Icons.expand_more,
                              color: Colors.white,
                              size: 28,
                            ),
                            onPressed: () =>
                                Navigator.of(contextoFolha).maybePop(),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Expanded(child: widget.builder(contextoFolha)),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
