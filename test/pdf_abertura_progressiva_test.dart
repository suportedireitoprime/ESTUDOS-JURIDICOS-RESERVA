import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:estudos_juridicos_flutter/pdf_abertura_progressiva.dart';

void main() {
  group('abertura progressiva do PDF', () {
    test('prepara as tres primeiras e o restante em ordem', () {
      expect(paginasPrioritariasPdf(total: 10), [1, 2, 3]);
      expect(ordemPreparacaoPdf(total: 10), [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]);
    });

    test('livro curto nao inventa pagina', () {
      expect(paginasPrioritariasPdf(total: 2), [1, 2]);
      expect(ordemPreparacaoPdf(total: 0), isEmpty);
    });

    test('continuar prepara pagina salva e vizinhas primeiro', () {
      expect(
        paginasPrioritariasPdf(total: 20, paginaPrioritaria: 10),
        [10, 11, 9, 12, 8],
      );
      expect(
        ordemPreparacaoPdf(total: 12, paginaPrioritaria: 10),
        [10, 11, 9, 12, 8, 1, 2, 3, 4, 5, 6, 7],
      );
    });

    test('vizinhas respeitam comeco e fim do livro', () {
      expect(paginasPrioritariasPdf(total: 5, paginaPrioritaria: 5),
          [5, 4, 3]);
      expect(paginasPrioritariasPdf(total: 5, paginaPrioritaria: 2),
          [2, 3, 1, 4]);
    });

    test('pergunta continuar so com pagina salva valida', () {
      expect(devePerguntarContinuarPdf(paginaSalva: 1, total: 10), isFalse);
      expect(devePerguntarContinuarPdf(paginaSalva: 6, total: 10), isTrue);
      expect(devePerguntarContinuarPdf(paginaSalva: 11, total: 10), isFalse);
      expect(devePerguntarContinuarPdf(paginaSalva: 6, total: 0), isFalse);
    });
  });

  group('qualidade maxima do PDF', () {
    test('A4 sai do teto antigo de 2000 pixels e chega perto de 360 dpi', () {
      final escala = escalaPaginaPdf(
        larguraPagina: 595,
        alturaPagina: 842,
        escalaEstimada: 200 / 72,
      );
      expect(595 * escala, greaterThan(2800));
      expect(842 * escala, lessThanOrEqualTo(4096));
      expect(595 * escala * 842 * escala,
          lessThanOrEqualTo(maximoPixelsPaginaPdf));
      expect(escala * 72, greaterThan(340));
    });

    test('pagina gigante respeita lado, pixels e zoom', () {
      final escala = escalaPaginaPdf(
        larguraPagina: 4000,
        alturaPagina: 4000,
        escalaEstimada: 200 / 72,
      );
      expect(4000 * escala, lessThanOrEqualTo(4096));
      expect(4000 * escala * 4000 * escala,
          lessThanOrEqualTo(maximoPixelsPaginaPdf));
      expect(zoomMaximoPdf, 12);
      expect(larguraMiniaturaPdf, 384);
    });

    test('primeira pintura nao espera bitmap final de 360 dpi', () {
      expect(escalaPrimeiraPinturaPdf, lessThan(escalaRenderizacaoPdf));
      expect(escalaPrimeiraPinturaPdf * 72, greaterThanOrEqualTo(180));
    });
  });

  test('pdfrx atual e abertura sem trabalho concorrente', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final main = File('lib/tela_artigo_aberto.dart').readAsStringSync();
    expect(pubspec, contains('pdfrx: ^3.8.2'));
    expect(main, contains('layoutStrategy: SequentialPagesLayout('));
    expect(main, contains('_fonteResolvida'));
    expect(main, contains('onDocumentLoadFinished'));
    expect(main, contains('verticalCacheExtent: 0.35'));
    expect(main, isNot(contains('layoutPages:')));
    expect(main, isNot(contains('loadPagesProgressively')));
    expect(main, isNot(contains('_prepararPagina')));
  });
}
