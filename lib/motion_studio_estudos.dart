// Piloto flutter_motion_studio 0.5.0, regra 655, ordem de
// Wesley em 2026-12-26: aplicar as animacoes do pacote ao pe
// da letra onde couber, sem quebrar a fluidez. Este arquivo e
// o unico lugar que importa o pacote, e so telas deferred
// importam este arquivo, para o pacote nao pesar a abertura.
//
// Componentes do piloto, todos leves, sem shader e sem loop:
// LikeButton no favorito do artigo, BookmarkButton no
// marcador do PDF e FlowProgressBar nos progressos do PDF e
// da aula. Parametros exatamente como a documentacao oficial
// do pacote mostra. Reduzir movimento do aparelho e respeitado
// pelo proprio componente, que vai direto ao estado final.
//
// Fora do piloto de proposito: SharedAxisRoute e as outras
// rotas do pacote tem fade, e a transicao do Estudos e pagina
// solida deslizando sem fade, regra de Mason. Shaders, 3D e
// particulas tambem ficam fora ate Wesley aprovar o piloto e
// medir no Galaxy dele.
import 'package:flutter_motion_studio/flutter_motion_studio.dart';
import 'package:material_ui/material_ui.dart';

/// Coracao de favorito animado do pacote, LikeButton.
/// A pessoa guarda o valor, o componente guarda a animacao.
class BotaoFavoritoMotionEstudos extends StatelessWidget {
  const BotaoFavoritoMotionEstudos({
    super.key,
    required this.favorito,
    required this.onChanged,
    this.tamanho = 26,
    this.cor = const Color(0xFFF43F5E),
    this.corParado,
  });

  final bool favorito;
  final ValueChanged<bool> onChanged;
  final double tamanho;
  final Color cor;
  final Color? corParado;

  @override
  Widget build(BuildContext context) => LikeButton(
        liked: favorito,
        onChanged: onChanged,
        size: tamanho,
        color: cor,
        idleColor: corParado,
        semanticLabel: favorito ? 'Remover dos favoritos' : 'Favoritar',
      );
}

/// Marcador salvo animado do pacote, BookmarkButton.
class BotaoMarcadorMotionEstudos extends StatelessWidget {
  const BotaoMarcadorMotionEstudos({
    super.key,
    required this.salvo,
    required this.onChanged,
    this.tamanho = 24,
    this.cor,
    this.rotulo = 'Marcar esta página',
  });

  final bool salvo;
  final ValueChanged<bool> onChanged;
  final double tamanho;
  final Color? cor;
  final String rotulo;

  @override
  Widget build(BuildContext context) => BookmarkButton(
        saved: salvo,
        onChanged: onChanged,
        size: tamanho,
        color: cor,
        semanticLabel: rotulo,
      );
}

/// Barra de progresso animada do pacote, FlowProgressBar.
/// Valor de 0 a 1, preso nas pontas para nunca passar.
class BarraProgressoMotionEstudos extends StatelessWidget {
  const BarraProgressoMotionEstudos({
    super.key,
    required this.valor,
    required this.cor,
  });

  final double valor;
  final Color cor;

  @override
  Widget build(BuildContext context) => FlowProgressBar(
        value: valor.clamp(0.0, 1.0).toDouble(),
        color: cor,
        // Sem o rotulo viajante do pacote: quem usa a barra ja
        // mostra a porcentagem ao lado, e os dois juntos
        // duplicavam o 0% no card da area e no leitor.
        showLabel: false,
        duration: const Duration(milliseconds: 900),
        curve: Curves.easeOutBack,
      );
}
