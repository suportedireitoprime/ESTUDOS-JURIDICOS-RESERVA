// Capa do Vade Comentado, ordem de Mason em 2026-12-19: usar a
// nova imagem enviada por ele da familia levantando a Constituicao
// aberta diante do Congresso Nacional, com bandeira do Brasil e
// ceu verde escuro.
// A composicao larga deixa Congresso e ceu a esquerda para o titulo
// Vade Comentado e concentra Constituicao e rostos a direita.
// Correcao de Mason em 2026-12-19 a partir do print: degrade meio
// preto dentro da imagem, da esquerda para a direita, para o titulo
// sobressair, sumindo antes dos rostos. Sem veu verde ou vermelho.
// O verde continua no brilho que surge de baixo, nos botoes,
// na busca, nos risquinhos e no rodape, no mesmo verde do icone CF/88.
import 'package:material_ui/material_ui.dart';

import 'zoom_entrada_capa.dart';

/// Verde principal do Vade Mecum, exatamente o mesmo verde do
/// icone CF/88 do Dia a Dia, ordem de Mason em 2026-12-19. Vale
/// para painel, brilho, botoes, busca, risquinhos e rodape.
const corVerdeVadeMecum = Color(0xFF10B981);

/// Imagem hero do Vade Comentado no painel inteiro, atras do titulo,
/// com zoom elegante de entrada e sem capturar toque. Familia
/// levantando a Constituicao aberta diante do Congresso, na nova
/// imagem de Mason. A imagem nasce um pouco maior e diminui ate o
/// tamanho correto pelo ZoomEntradaCapa unico das capas de funcao;
/// o degrade abaixo fica parado, fora do zoom.
class CapaVadeMecumConstituicao extends StatelessWidget {
  const CapaVadeMecumConstituicao({super.key});

  @override
  Widget build(BuildContext context) {
    // Celular preserva a altura inteira e desloca um pouco para a
    // direita, sem cortar a Constituicao nem os rostos. Desktop e
    // bem mais largo que alto, entao sobe o foco para o titulo da
    // Constituicao nao sair pelo topo. O zoom usa o mesmo ponto,
    // para o assunto nao andar enquanto a escala diminui.
    final alinhamento = MediaQuery.sizeOf(context).width >= 1024
        ? const Alignment(.18, -.45)
        : const Alignment(.18, 0);
    return IgnorePointer(
      child: Stack(children: [
        Positioned.fill(
          child: ZoomEntradaCapa(
            alinhamento: alinhamento,
            child: Image.asset(
              'assets/images/vade-comentado-hero.webp',
              key: const Key('capa-vade-comentado-hero'),
              fit: BoxFit.cover,
              alignment: alinhamento,
              filterQuality: FilterQuality.medium,
              gaplessPlayback: true,
              // Asset novo nao entra no preview so com hot reload. A
              // reserva escura evita X vermelho e texto de erro ate o
              // preview ser reaberto pelo bat e empacotar a imagem.
              errorBuilder: (context, error, stackTrace) => Container(
                key: const Key('capa-vade-comentado-reserva'),
                color: const Color(0xFF06281D),
              ),
            ),
          ),
        ),
            // Degrade meio preto da esquerda para a direita, ordem
            // de Mason em 2026-12-19: escurece so o lado do titulo
            // para Vade Comentado sobressair e some antes dos rostos
            // e da Constituicao, sem cobrir a imagem inteira.
            const Positioned.fill(
              child: DecoratedBox(
                key: Key('degrade-preto-vade-comentado'),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [
                      Color(0x99000000),
                      Color(0x66000000),
                      Color(0x26000000),
                      Color(0x00000000),
                    ],
                    stops: [0, .42, .72, 1],
                  ),
                ),
              ),
            ),
      ]),
    );
  }
}
