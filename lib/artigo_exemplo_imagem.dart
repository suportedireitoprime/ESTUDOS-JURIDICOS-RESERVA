import 'package:material_ui/material_ui.dart';

import 'artigo_folha_mapa_cp.dart' show ZoomEntradaImagemFolha;
import 'conteudo_remoto.dart';
import 'artigo_micro_animacao.dart';
import 'tema_estudos.dart';

/// Imagem propria que representa o exemplo pratico de cada artigo
/// do Codigo Penal. A Cena do Exemplo tem fundo branco completo,
/// preenchendo todo o quadro da imagem, ordem nova de Mason em
/// 2026-12-20 as 14:14 a partir do print Disparo hoje, morte
/// depois: mesmo sendo de exemplo, completar tudo com o fundo
/// branco de antes para nao ficar vazado sobre o fundo escuro.
/// Isso substitui a parte da Cena do Exemplo da regra 244, que
/// mandava a cena vazada flutuando sobre o cinza global. O
/// personagem do Entenda usa a mesma imagem, e o
/// arquivo da cena e o mesmo JPG branco do mapa mental do
/// artigo, correcao de Mason em 2026-12-20 as 15:43 a partir
/// do print da personagem pixelada generica: Cena do Exemplo
/// usa a imagem propria do mapa mental, mesmo estilo e
/// qualidade, nunca variante vazada, capa da lei nem desenho
/// generico repetido. Lei sem lote mostra aviso honesto no
/// mesmo quadro branco, sem fingir cena do artigo.
/// URL da cena no R2, com cache local na exibicao. Nada
/// pesado na build, arquitetura de Mason em 2026-12-21.
String imagemExemploArtigoCp(int numero) {
  final caminho = switch (numero) {
    1 => 'mapas/personagem-codigo-penal-art1-legalidade.jpg',
    2 => 'mapas/personagem-codigo-penal-art2-tempo.jpg',
    >= 3 && <= 20 => 'mapas/cp/personagem-cp-art-$numero.jpg',
    _ => '',
  };
  return caminho.isEmpty ? '' : urlR2Conteudo(caminho);
}

class ImagemExemploArtigoCp extends StatelessWidget {
  const ImagemExemploArtigoCp({
    super.key,
    required this.numero,
    required this.titulo,
    this.assetImagem,
    this.rotuloArtigo,
    this.identificador,
  });

  final int numero;
  final String titulo;
  // Generalizacao de 2026-12-20: mesma Cena do Exemplo aprovada
  // para qualquer lei da tabela, imagem propria do mapa mental
  // do artigo quando o lote existe. Sem lote, assetImagem vazio
  // mostra aviso honesto no quadro branco, nunca capa da lei,
  // personagem pixelada nem imagem de outro artigo.
  final String? assetImagem;
  final String? rotuloArtigo;
  final String? identificador;

  String get _id => identificador ?? 'cp-art$numero';
  String get _rotulo => rotuloArtigo ?? 'artigo $numero';

  @override
  Widget build(BuildContext context) {
    final imagem = assetImagem ?? imagemExemploArtigoCp(numero);

    return Semantics(
      image: true,
      label: 'Imagem do exemplo prático do $_rotulo: $titulo',
      child: Container(
        key: Key('exemplo-imagem-$_id'),
        // Moldura elegante da foto, correcao de Mason em
        // 2026-12-20 as 15:57: respiro em volta da cena, borda
        // arredondada visivel e sombra suave, igual a moldura
        // do Entenda, para a foto nao ficar solta nem feia.
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: const Color(0xFF2E3036),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: corPrincipalClara.withValues(alpha: .48),
            width: 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: .34),
              blurRadius: 26,
              offset: const Offset(0, 12),
            ),
            BoxShadow(
              color: corPrincipal.withValues(alpha: .13),
              blurRadius: 30,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Container(
          key: Key('moldura-cena-exemplo-$_id'),
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: corFundo,
            borderRadius: BorderRadius.circular(17),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              LayoutBuilder(
                builder: (context, constraints) {
                  final largura = constraints.maxWidth;
                  final altura = (largura * .74).clamp(220.0, 360.0).toDouble();
                  return SizedBox(
                    height: altura,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        // Fundo branco completo preenchendo todo o
                        // quadro da imagem, ordem de Mason em
                        // 2026-12-20: completar tudo para a cena nao
                        // ficar vazada sobre o fundo escuro, sem
                        // buraco vazio nas bordas.
                        ColoredBox(
                          key: Key('exemplo-fundo-branco-$_id'),
                          color: Colors.white,
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(10, 10, 10, 6),
                          child: imagem.isEmpty
                              ? Center(
                                  key: Key('exemplo-sem-imagem-$_id'),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.image_outlined,
                                        size: 54,
                                        color: corMutedTexto,
                                      ),
                                      const SizedBox(height: 12),
                                      Text(
                                        'Imagem do exemplo ainda não gerada para esta lei.',
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(
                                          color: corMutedTexto,
                                          fontSize: 14,
                                          height: 1.4,
                                          fontWeight: FontWeight.w400,
                                        ),
                                      ),
                                    ],
                                  ),
                                )
                              : ZoomEntradaImagemFolha(
                                  key: Key('zoom-cena-exemplo-$_id'),
                                  child: ImagemConteudoRemoto(
                                    url: imagem,
                                    fit: BoxFit.contain,
                                    alignment: Alignment.center,
                                    cacheWidth: (largura * 2).round().clamp(
                                      480,
                                      1080,
                                    ),
                                    filterQuality: FilterQuality.high,
                                    semanticLabel:
                                        'Cena que representa o exemplo do $_rotulo',
                                    erro: const Center(
                                      child: Icon(
                                        Icons.image_outlined,
                                        size: 54,
                                        color: corMutedTexto,
                                      ),
                                    ),
                                  ),
                                ),
                        ),
                        Positioned(
                          top: 14,
                          left: 14,
                          child: EntradaElegante(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFF111827)
                                    .withValues(alpha: .88),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  PulsoSuave(
                                    child: Icon(
                                      Icons.image_outlined,
                                      size: 15,
                                      color: Colors.white,
                                    ),
                                  ),
                                  SizedBox(width: 6),
                                  Text(
                                    'CENA DO EXEMPLO',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                      height: 1,
                                      fontWeight: FontWeight.w600,
                                      letterSpacing: .7,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
              EntradaElegante(
                indice: 1,
                child: Container(
                  padding: const EdgeInsets.fromLTRB(18, 13, 18, 16),
                  decoration: const BoxDecoration(
                    color: corFundo,
                    border: Border(top: BorderSide(color: corFundo)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: corPrincipal.withValues(alpha: .16),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.play_circle_outline,
                          size: 21,
                          color: corPrincipalClara,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              titulo,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                height: 1.3,
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                            const SizedBox(height: 3),
                            const Text(
                              'A cena do caso, antes da decisão.',
                              style: TextStyle(
                                color: corMutedTexto,
                                fontSize: 13.5,
                                height: 1.4,
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
