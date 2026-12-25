// PageHeader do aplicativo real (components/vademecum/PageHeader.tsx):
// fixo no topo, 64 de altura, voltar circular de 48, titulo e subtitulo
// centralizados com laterais flexiveis iguais, borda inferior.
import 'package:material_ui/material_ui.dart';

import 'design_vacatio.dart' show voltarEstudos;
import 'rolagem_fluida.dart' show MarcaBarraFlutuanteEstudos;
import 'main.dart'
    show
        BotaoVoltarEstudos,
        alturaCabecalhoFixoEstudos,
        corBorda,
        corFundo,
        corMutedTexto,
        corTexto,
        margemSeguranca,
        tituloCabecalhoEstudos;

/// Usar no topo do corpo, acima da area rolavel, igual ao sticky do real.
class CabecalhoPaginaVacatio extends StatelessWidget {
  const CabecalhoPaginaVacatio({
    super.key,
    required this.titulo,
    this.subtitulo,
    this.onVoltar,
    this.leading,
    this.acaoDireita,
  });

  final String titulo;
  final String? subtitulo;
  final VoidCallback? onVoltar;

  /// Conteudo ao lado do voltar, como o icone de e-mail da Newsletter.
  final Widget? leading;
  final Widget? acaoDireita;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: corFundo,
      padding: EdgeInsets.only(
        top: MediaQuery.paddingOf(context).top,
        left: margemSeguranca,
        right: margemSeguranca,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Cabecalho fixo com voltar proprio: sem barra
          // flutuante duplicando, regra de Mason.
          const MarcaBarraFlutuanteEstudos.cabecalhoFixo(),
          // Titulo com a largura quase toda, botoes nas pontas por
          // cima. Antes laterais Expanded iguais davam so um terco
          // da tela ao centro e cortava Radar Juridico e o
          // subtitulo com reticencias, print de Wesley 2026-12-24.
          ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: alturaCabecalhoFixoEstudos,
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 64),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        titulo,
                        maxLines: 2,
                        softWrap: true,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontFamily: 'PlusJakartaSans',
                          fontSize: tituloCabecalhoEstudos,
                          height: 1.25,
                          fontWeight: FontWeight.w600,
                          letterSpacing: .4,
                          color: corTexto,
                        ),
                      ),
                      if (subtitulo != null)
                        Text(
                          subtitulo!,
                          maxLines: 2,
                          softWrap: true,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 12,
                            height: 1.25,
                            color: corMutedTexto,
                          ),
                        ),
                    ],
                  ),
                ),
                Positioned(
                  left: 0,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Semantics(
                        button: true,
                        label: 'Voltar',
                        child: BotaoVoltarEstudos(
                          key: const Key('cabecalho-pagina-voltar'),
                          onPressed: () =>
                              voltarEstudos(context, onVoltar: onVoltar),
                        ),
                      ),
                      if (leading != null) ...[
                        const SizedBox(width: 8),
                        leading!,
                      ],
                    ],
                  ),
                ),
                if (acaoDireita != null)
                  Positioned(right: 0, child: acaoDireita!),
              ],
            ),
          ),
          Container(height: 1, color: corBorda),
        ],
      ),
    );
  }
}
