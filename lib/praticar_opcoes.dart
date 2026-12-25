import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'estudo.dart' show TelaFlashcards, TelaLicoes, TelaQuestoes;
import 'simulados_prime_pagina.dart';
import 'transicoes_pagina.dart' show estiloFolhaResponsivaEstudos;

/// Praticar do rodape, ordem de Mason em 2026-12-18: sai Professor do
/// dock, entra Praticar e o toque abre quatro caminhos reais do APP.PRIME, Questoes,
/// Flashcards, Simulado e Licoes. Professor continua acessivel pelo card do Inicio.
class _OpcaoPraticar {
  const _OpcaoPraticar(
      this.id, this.titulo, this.descricao, this.tela, this.icone, this.cor);
  final String id;
  final String titulo;
  final String descricao;
  final Widget tela;
  final IconData icone;
  final Color cor;
  String get caminho => '/estudos/$id';
}

const _opcoesPraticar = <_OpcaoPraticar>[
  _OpcaoPraticar(
      'questoes',
      'Questões',
      'Banco completo por matéria e banca',
      TelaQuestoes(),
      Icons.quiz_outlined,
      Color(0xFFE11D48)),
  _OpcaoPraticar(
      'flashcards',
      'Flashcards',
      'Memorização ativa com repetição espaçada',
      TelaFlashcards(),
      Icons.style_outlined,
      Color(0xFF38BDF8)),
  _OpcaoPraticar(
      'simulado',
      'Simulado',
      'Provas completas e estatísticas',
      TelaSimuladosPrimePagina(),
      Icons.assignment_outlined,
      Color(0xFF34D399)),
  _OpcaoPraticar(
      'licoes',
      'Lições',
      'Estudo guiado artigo por artigo',
      TelaLicoes(),
      Icons.menu_book_outlined,
      Color(0xFFFBBF24)),
];

void _abrirOpcao(BuildContext context, _OpcaoPraticar opcao) {
  HapticFeedback.selectionClick();
  Navigator.of(context).push(MaterialPageRoute(
      settings: RouteSettings(name: opcao.caminho),
      builder: (_) => opcao.tela));
}

class _CartaoOpcaoPraticar extends StatelessWidget {
  const _CartaoOpcaoPraticar({required this.opcao, required this.onTap});
  final _OpcaoPraticar opcao;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.transparent,
        child: InkWell(
          key: Key('praticar-opcao-${opcao.id}'),
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Ink(
            // Altura fixa igual nos quatro botoes, ordem de Mason em
            // 2026-12-18: a descricao do Flashcards quebra em duas linhas
            // e as outras em uma, entao altura pelo conteudo deixava os
            // cartoes desiguais. 100 comporta titulo e descricao de duas
            // linhas com fonte ampliada sem overflow e a folha continua rolavel.
            height: 100,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFF2E3036),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(opcao.titulo,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: 'PlusJakartaSans',
                            fontSize: 16,
                            fontWeight: FontWeight.w400,
                            color: Colors.white,
                          )),
                      const SizedBox(height: 2),
                      Text(opcao.descricao,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            height: 1.3,
                            color: Colors.white.withValues(alpha: 0.68),
                          )),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
}

class _ConteudoPraticar extends StatelessWidget {
  const _ConteudoPraticar({required this.onEscolher, this.onFechar});
  final void Function(_OpcaoPraticar opcao) onEscolher;
  final VoidCallback? onFechar;

  @override
  Widget build(BuildContext context) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: [
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Praticar',
                      style: TextStyle(
                        fontFamily: 'PlusJakartaSans',
                        fontSize: 23,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      )),
                  SizedBox(height: 2),
                  Text('Escolha como treinar agora',
                      style: TextStyle(fontSize: 12.5, color: Color(0xFFA1A1AA))),
                ],
              ),
            ),
            if (onFechar != null)
              IconButton(
                key: const Key('praticar-fechar'),
                tooltip: 'Fechar',
                onPressed: onFechar,
                icon: const Icon(Icons.close, color: Colors.white),
                style: IconButton.styleFrom(
                  backgroundColor: Colors.white.withValues(alpha: 0.07),
                ),
              ),
          ]),
          const SizedBox(height: 16),
          const Text('TODAS AS OPÇÕES',
              style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.6,
                  color: Color(0xFFA1A1AA))),
          const SizedBox(height: 10),
          for (var i = 0; i < _opcoesPraticar.length; i++) ...[
            _CartaoOpcaoPraticar(
              opcao: _opcoesPraticar[i],
              onTap: () => onEscolher(_opcoesPraticar[i]),
            ),
            if (i < _opcoesPraticar.length - 1) const SizedBox(height: 9),
          ],
          const SizedBox(height: 16),
          const Text('SOBRE',
              style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.6,
                  color: Color(0xFFA1A1AA))),
          const SizedBox(height: 9),
          Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                  color: const Color(0xFF2E3036),
                  borderRadius: BorderRadius.circular(18),
                  border:
                      Border.all(color: Colors.white.withValues(alpha: 0.10))),
              child: const Text(
                  'Reúne Questões comentadas, Flashcards de memorização espaçada, Simulados completos e Lições artigo por artigo.',
                  style: TextStyle(
                      fontSize: 13.5, height: 1.45, color: Color(0xFFD4D4D8)))),
        ],
      );
}

/// Folha do celular expansiva: abre de baixo para cima em 460ms, ordem de
/// Mason em 2026-12-18, perceptivel e fluida, encostada nas laterais e na
/// base sem respiro nem imagem lateral, em 86% da tela, arrasta para
/// expandir ate 96% ou recolher, conteudo rolavel por dentro para nunca
/// estourar a altura, fecha no X, arrastando para baixo ou tocando fora, e
/// cada opcao abre a funcao real. Correcao de 2026-12-18: a folha era
/// Column fixa sem rolagem nem altura maxima e estourou 91px no preview,
/// cortando o Sobre.
Future<void> mostrarFolhaPraticarVacatio(BuildContext context) {
  final navegador = Navigator.of(context);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: 0.62),
    sheetAnimationStyle: estiloFolhaResponsivaEstudos(context),
    builder: (folhaContext) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.86,
      minChildSize: 0.45,
      maxChildSize: 0.96,
      snap: true,
      snapSizes: const [0.86, 0.96],
      builder: (contextoFolha, controladorRolagem) => Align(
        alignment: Alignment.bottomCenter,
        child: Container(
          key: const Key('folha-praticar'),
          width: double.infinity,
          constraints: const BoxConstraints(maxWidth: 560),
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 14),
          decoration: BoxDecoration(
            color: const Color(0xFF2E3036),
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(28)),
            border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
            boxShadow: const [
              BoxShadow(
                  color: Color(0x99000000),
                  blurRadius: 42,
                  offset: Offset(0, 18)),
            ],
          ),
          child: Column(children: [
            Container(
              width: 44,
              height: 5,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.28),
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: ScrollConfiguration(
                behavior: ScrollConfiguration.of(contextoFolha)
                    .copyWith(scrollbars: false),
                child: SingleChildScrollView(
                  controller: controladorRolagem,
                  physics: const ClampingScrollPhysics(),
                  child: _ConteudoPraticar(
                    onFechar: () => Navigator.of(folhaContext).pop(),
                    onEscolher: (opcao) {
                      Navigator.of(folhaContext).pop();
                      navegador.push(MaterialPageRoute(
                          settings: RouteSettings(name: opcao.caminho),
                          builder: (_) => opcao.tela));
                    },
                  ),
                ),
              ),
            ),
          ]),
        ),
      ),
    ),
  );
}

/// Mesmas quatro opcoes no desktop, dentro da area de conteudo ao lado do
/// menu lateral, sem folha sobre o menu.
class TelaPraticarOpcoesVacatio extends StatelessWidget {
  const TelaPraticarOpcoesVacatio({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: const Color(0xFF181819),
        body: SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 28, 20, 32),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: _ConteudoPraticar(
                  onEscolher: (opcao) => _abrirOpcao(context, opcao),
                ),
              ),
            ),
          ),
        ),
      );
}
