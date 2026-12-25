import 'package:material_ui/material_ui.dart';

/// Capas de Filmes Juridicos compartilhadas entre a tela de Filmes
/// (deferred) e Meu Espaco, na abertura, sem arrastar a tela
/// inteira para o pacote inicial. Extraido de
/// filmes_juridicos.dart na leva deferred de 2026-12-23, mesmo
/// mapa de capas embutidas e mesmos providers.
/// Capa instantanea da Tematica, ordem de Mason em 2026-12-20.
/// O card tem 132 logicos de largura, entao w342 ja entrega cerca
/// de 2,6x para tela retina. Baixar w500 para esse card gastava
/// quase o dobro de rede e de memoria de decode sem ganho visivel:
/// nas 18 capas da reserva, w500 soma 1.430 KB e w342 soma 757 KB.
const larguraCachePosterFilmeJuridico = 342;
const quantidadePrecacheCapasFilmeJuridico = 24;
const lotePrecacheCapasFilmeJuridico = 6;

/// Reescreve qualquer tamanho do TMDB para o tamanho do card.
/// URL de outra origem passa intacta, sem inventar endereco.
String urlPosterFilmeInstantanea(String url) => url.replaceFirstMapped(
      RegExp(r'(image\.tmdb\.org/t/p/)(?:w\d+|original)/'),
      (m) => '${m[1]}w342/',
    );

/// Todas as capas da Tematica embutidas na build, ordem de Mason
/// em 2026-12-20, igual as capas da Biblioteca em assets/capas:
/// a capa nasce do aplicativo, sem rede, e a rede so entra para
/// obra nova do banco que ainda nao tem capa embutida. Poster e
/// backdrop da reserva sao o mesmo arquivo do TMDB em tamanhos
/// diferentes, entao um WebP por obra serve card, painel e
/// detalhe. O indice completo fica em
/// assets/tematica/filmes/indice.json, chave pelo nome do
/// arquivo do TMDB para casar com a URL que vem do banco.
const capasFilmeEmbutidas = <String, String>{
  'hKEWugvbTwi1Dt6NFbXi2ZZI2uK.jpg':
      'assets/tematica/filmes/reserva-12-homens.webp',
  'rLOk4z9zL1tTukIYV56P94aZXKk.jpg':
      'assets/tematica/filmes/reserva-questao-honra.webp',
  'eMs20iUQyZVs05Ck7Q0LNnRsstr.jpg':
      'assets/tematica/filmes/reserva-erin.webp',
  'b6vYatvui1EXeFYfpDX4rcbueuP.jpg':
      'assets/tematica/filmes/reserva-nuremberg.webp',
  'fC2HDm5t0kHl7mTm7jxMR31b7by.jpg':
      'assets/tematica/filmes/reserva-saul.webp',
  'rV15ooTsZrGyfHCwY1VmU4wRNrL.jpg':
      'assets/tematica/filmes/reserva-suits.webp',
  '7AVzq5kRt6reBH4fJMi2tLivx9H.jpg':
      'assets/tematica/filmes/reserva-poderoso.webp',
  'g3qav44s4d26hGWYkaGUt6rGAtm.jpg':
      'assets/tematica/filmes/reserva-advogado-diabo.webp',
  'jhWEZEcR639aNiNdGvIhjc8JLHP.jpg':
      'assets/tematica/filmes/reserva-filadelfia.webp',
  'o5icF9TCe8Ld5bWy19rPwsNyLLv.jpg':
      'assets/tematica/filmes/reserva-matar-passaro.webp',
  'llEtOsaRoVoNN0dtsYenAvelNxX.jpg':
      'assets/tematica/filmes/reserva-how-get-away.webp',
  'jfzUd2PFv66J7cMnTMdUVu7dacE.jpg':
      'assets/tematica/filmes/reserva-law-order.webp',
  'm3DdNJZfBcsTiFe0SwsLChWavrG.jpg':
      'assets/tematica/filmes/reserva-veredito.webp',
  'ArX2aYf4qlZJRw9ML2HqVOobkDS.jpg':
      'assets/tematica/filmes/reserva-rede-social.webp',
  'isuQWbJPbjybBEWdcCaBUPmU0XO.jpg':
      'assets/tematica/filmes/reserva-grande-aposta.webp',
  'bkq8RsbCb7ugW0ZmsD8SYEvQWSp.jpg':
      'assets/tematica/filmes/reserva-carandiru.webp',
  '9why6lawCQ61LBH4mf6Qob7ifc5.jpg':
      'assets/tematica/filmes/reserva-tropa.webp',
  'mxPuOyRJQbfopmXxHrY8d5lrMlK.jpg':
      'assets/tematica/filmes/reserva-central.webp',
};

/// Asset embutido da capa desta URL, ou null se a obra ainda
/// nao tem capa na build e precisa vir da rede.
String? assetCapaFilmeEmbutida(String url) {
  final nome = Uri.tryParse(url)?.pathSegments.lastOrNull;
  if (nome == null || nome.isEmpty) return null;
  return capasFilmeEmbutidas[nome];
}

/// Provider da capa do card: embutida quando existe na build,
/// rede no tamanho do card quando a obra e nova no banco.
ImageProvider providerCapaFilmeJuridico(String url,
    {int largura = larguraCachePosterFilmeJuridico}) {
  final asset = assetCapaFilmeEmbutida(url);
  if (asset != null) return ResizeImage(AssetImage(asset), width: largura);
  return ResizeImage(NetworkImage(urlPosterFilmeInstantanea(url)),
      width: largura);
}

/// Provider do fundo do painel e do detalhe: mesmo WebP
/// embutido decodificando no maximo em 780, rede so para obra
/// nova do banco.
ImageProvider providerFundoFilmeJuridico(String url) {
  final asset = assetCapaFilmeEmbutida(url);
  if (asset != null) return ResizeImage(AssetImage(asset), width: 780);
  return ResizeImage(NetworkImage(url), width: 780);
}
