import 'dart:math' as math;

// Ordem de preparacao das paginas do PDF da Biblioteca.
//
// A abertura mostra as tres primeiras paginas sem esperar o livro
// inteiro. O restante e preparado em segundo plano, em ordem.
// Ao reabrir, se a pessoa escolher continuar, a pagina salva e as
// vizinhas vem primeiro, depois o restante volta para a ordem normal.

/// Quantidade de paginas preparadas logo na abertura.
const paginasIniciaisPdf = 3;

/// Vizinhas de cada lado da pagina salva ao continuar a leitura.
const vizinhasRetomadaPdf = 2;

bool devePerguntarContinuarPdf({required int paginaSalva, required int total}) =>
    total > 0 && paginaSalva > 1 && paginaSalva <= total;

/// Paginas preparadas antes do restante, sem repetir e dentro do livro.
List<int> paginasPrioritariasPdf({
  required int total,
  int paginaPrioritaria = 1,
  int quantidade = paginasIniciaisPdf,
}) {
  if (total <= 0) return const [];
  final prioridade = paginaPrioritaria.clamp(1, total);
  final paginas = <int>[];
  void adicionar(int pagina) {
    if (pagina >= 1 && pagina <= total && !paginas.contains(pagina)) {
      paginas.add(pagina);
    }
  }

  if (prioridade == 1) {
    for (var pagina = 1; pagina <= quantidade; pagina++) {
      adicionar(pagina);
    }
    return paginas;
  }

  // Pagina salva primeiro, depois vizinhas alternando frente e tras:
  // salva, salva + 1, salva - 1, salva + 2, salva - 2.
  adicionar(prioridade);
  for (var distancia = 1; distancia <= vizinhasRetomadaPdf; distancia++) {
    adicionar(prioridade + distancia);
    adicionar(prioridade - distancia);
  }
  return paginas;
}

/// Fila completa: prioritarias primeiro e todo o restante em ordem
/// crescente de pagina, sem repetir nenhuma.
List<int> ordemPreparacaoPdf({
  required int total,
  int paginaPrioritaria = 1,
  int quantidadePrioritaria = paginasIniciaisPdf,
}) {
  if (total <= 0) return const [];
  final ordem = paginasPrioritariasPdf(
    total: total,
    paginaPrioritaria: paginaPrioritaria,
    quantidade: quantidadePrioritaria,
  );
  final vistas = ordem.toSet();
  for (var pagina = 1; pagina <= total; pagina++) {
    if (vistas.add(pagina)) ordem.add(pagina);
  }
  return ordem;
}

/// Qualidade maxima pratica da pagina inteira do PDF.
///
/// O padrao do pdfrx renderiza a previa em 200 dpi e ainda corta o
/// maior lado em 2000 pixels. Numa folha A4 isso cai para cerca de
/// 171 dpi, por isso a letra parecia lavada ao abrir e ao rolar,
/// antes de o recorte visivel em tamanho real terminar. A meta
/// aqui e 360 dpi, com teto de 4096 pixels no maior lado e de
/// 12 megapixels por pagina, para nao estourar a memoria nem a
/// textura da GPU em pagina gigante. No zoom, o pdfrx continua
/// renderizando o recorte visivel na resolucao fisica da tela.
const dpiRenderizacaoPdf = 360;
const escalaRenderizacaoPdf = dpiRenderizacaoPdf / 72;

/// Primeira pintura legivel, refinada logo depois pelo recorte
/// visivel ate a qualidade final acima. Sem isso, a folha ficava
/// branca esperando o bitmap inteiro de 360 dpi.
const escalaPrimeiraPinturaPdf = 2.5;
const maiorLadoRenderizacaoPdf = 4096;
const maximoPixelsPaginaPdf = 12 * 1024 * 1024;
const zoomMaximoPdf = 12.0;
const cacheMemoriaPdf = 256 * 1024 * 1024;
const larguraMiniaturaPdf = 384;

/// Escala da pagina inteira: nunca abaixo da meta de qualidade,
/// nunca acima dos tetos de lado e de pixels.
double escalaPaginaPdf({
  required double larguraPagina,
  required double alturaPagina,
  required double escalaEstimada,
}) {
  if (!larguraPagina.isFinite ||
      !alturaPagina.isFinite ||
      larguraPagina <= 0 ||
      alturaPagina <= 0) {
    return escalaRenderizacaoPdf;
  }
  var escala = math.max(escalaEstimada, escalaRenderizacaoPdf);
  escala = math.min(
    escala,
    maiorLadoRenderizacaoPdf / math.max(larguraPagina, alturaPagina),
  );
  escala = math.min(
    escala,
    math.sqrt(maximoPixelsPaginaPdf / (larguraPagina * alturaPagina)),
  );
  // Folga de ponto flutuante: a raiz quadrada do teto de pixels,
  // multiplicada de volta pela pagina gigante, passava do teto por
  // 0,000000002. A reducao de 1e-9 nao muda a qualidade visivel e
  // garante lado e pixels dentro do teto.
  return escala * (1 - 1e-9);
}
