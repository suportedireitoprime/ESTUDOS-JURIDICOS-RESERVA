import 'rolagem_fluida.dart' show MarcaBarraFlutuanteEstudos;
import 'transicoes_pagina.dart';
import 'design_vacatio.dart';
import 'catalogo_ferramentas.dart';
// Painel leve das Ferramentas usado na abertura, separado de
// ferramentas.dart na leva deferred de 2026-12-23.
import 'package:material_ui/material_ui.dart';

import 'tema_estudos.dart';

const _fundo = corFundo;
const _card = corCard;
const _muted = corMutedTexto;

/// PainelFuncao do real: degrade 135deg na cor da funcao, circulo vazado
/// no canto, marca d'agua Landmark, voltar em pilula, icone ambar acima
/// do titulo serifado italico e subtitulo com barrinha.
class PainelFuncaoVacatio extends StatelessWidget {
  const PainelFuncaoVacatio({
    super.key,
    required this.titulo,
    this.subtitulo,
    required this.cor,
    required this.icone,
    this.onVoltar,
  });
  final String titulo;
  final String? subtitulo;
  final Color cor;
  final IconData icone;
  final VoidCallback? onVoltar;

  @override
  Widget build(BuildContext context) {
    final largura = MediaQuery.sizeOf(context).width;
    final desktop = largura >= 1024;
    final altura = alturaPainelImagemEstudos(context);
    return Container(
      constraints: BoxConstraints(minHeight: altura),
      width: double.infinity,
      decoration: BoxDecoration(
        color: shadeVacatio(cor, -.78),
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(32)),
        boxShadow: const [
          BoxShadow(color: Color(0x99000000), blurRadius: 24, offset: Offset(0, 12)),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(children: [
        // Painel com imagem e voltar dentro: libera a barra
        // flutuante ao rolar, regra de Mason.
        const MarcaBarraFlutuanteEstudos.buscaOuPainelImagem(),
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [shadeVacatio(cor, -.62), cor, shadeVacatio(cor, -.78)],
                stops: const [0, .55, 1],
              ),
            ),
          ),
        ),
        Positioned(
          right: -64,
          top: -64,
          child: Container(
            width: 256,
            height: 256,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white.withValues(alpha: .10), width: 34),
            ),
          ),
        ),
        if (largura >= 640)
          Positioned(
            right: 32,
            top: 28,
            child: Icon(Icons.account_balance_outlined,
                size: 80, color: Colors.white.withValues(alpha: .07)),
          ),
        // Onda animada da base igual a da Biblioteca, ordem de
        // Mason em 2026-12-19: azul em Tutoriais e na cor da
        // funcao nas demais telas deste painel, atras do titulo.
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: OndaPainelVacatio(
            key: const Key('painel-funcao-onda'),
            cor: cor,
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(desktop ? 56 : (largura >= 640 ? 32 : 24),
              16, desktop ? 56 : (largura >= 640 ? 32 : 24), 40),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Material(
                color: Colors.black.withValues(alpha: .35),
                shape: StadiumBorder(
                    side: BorderSide(color: Colors.white.withValues(alpha: .30))),
                child: InkWell(
                  key: const Key('painel-funcao-voltar'),
                  customBorder: const StadiumBorder(),
                  onTap: () => voltarEstudos(context, onVoltar: onVoltar),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(Icons.arrow_back, size: 16, color: Colors.white),
                      SizedBox(width: 8),
                      Text('Voltar',
                          style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w400,
                              color: Colors.white)),
                    ]),
                  ),
                ),
              ),
            SizedBox(height: desktop ? 4 : 32),
            Icon(icone,
                size: 36,
                color: const Color(0xFFFDE68A),
                shadows: const [Shadow(color: Color(0xA6FBBF24), blurRadius: 7)]),
            const SizedBox(height: 10),
            Text(titulo,
                style: TextStyle(
                    fontFamily: 'PlayfairDisplay',
                    fontStyle: FontStyle.italic,
                    fontWeight: FontWeight.w400,
                    fontSize: largura >= 640 ? 40 : 32,
                    height: 1.05,
                    color: Colors.white)),
            if (subtitulo != null) ...[
              const SizedBox(height: 12),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 576),
                child: IntrinsicHeight(
                  child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Container(
                        width: 2,
                        decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: .70),
                            borderRadius: BorderRadius.circular(999))),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(subtitulo!,
                          style: TextStyle(
                              fontFamily: 'PlayfairDisplay',
                              fontStyle: FontStyle.italic,
                              fontSize: largura >= 640 ? 15 : 14,
                              height: 1.625,
                              color: Colors.white.withValues(alpha: .85))),
                    ),
                  ]),
                ),
              ),
            ],
          ]),
        ),
      ]),
    );
  }
}

/// Ferramenta do catalogo unico com o destino desta tela. Rotulo,
/// descricao, cor e icone vem de catalogo_ferramentas.dart.
class FerramentaPainel {
  const FerramentaPainel(this.catalogo, this.tela);
  final FerramentaCatalogo catalogo;
  final Widget Function(BuildContext) tela;
  String get id => catalogo.id;
  String get label => catalogo.label;
  String get desc => catalogo.desc;
  IconData get icone => catalogo.iconeNaTela;
  Color get cor => catalogo.corNaTela;
}

/// Tela Ferramentas, mobile e desktop: painel teal, Destaques e
/// Mais ferramentas, sem repetir funcao do rodape ou do Aprenda.
